"""Re-records Emma's clips that contain words she mispronounces, with a phoneme fix.

    python tools/voice_fix.py MANIFEST.json OUT_DIR --model kokoro-q8.onnx --voices voices.npz

Same voice, speed, trim, loudness and encoding as tools/voice_build.py; only the pronunciation of
the words in FIXES changes. Fixed clips get new file names (old name + '#p1' hashed) so phones that
cached the old clip fetch the new one. Writes OUT_DIR/c/*.mp3, OUT_DIR/manifest.json (full, updated)
and OUT_DIR/changed.json (key -> [old, new]).
"""
import argparse, hashlib, json, os, re, subprocess, tempfile
import numpy as np, soundfile as sf
from kokoro_onnx import Kokoro

# word as it appears in a manifest key -> (what espeak gives, what Emma should say)
FIXES = {
    "ragin'":    ("ɹˈadʒɪn", "ɹˈeɪdʒɪn"),     # "RAJ-in" -> "RAY-jin" (Matt, Dec 1)
    "bassford":  ("bˈeɪsfəd", "bˈasfəd"),     # bass the fish, not the guitar
    "remy":      ("ɹɪmˈaɪ", "ɹˈɛmi"),         # "rih-MY" -> "REM-ee"
    "remy's":    ("ɹɪmˈaɪz", "ɹˈɛmiz"),
    "rexlet":    ("ɹɪkslˈɛt", "ɹˈɛkslət"),    # stress on Rex, like Battle Rex
    "capt'n":    ("kˈaptn", "kˈaptən"),       # "capt-n" cluster -> "cap-tən"
    "ii":        ("ɹˌəʊmən tˈuː", "tˈuː"),    # "Evolution roman two" -> "Evolution two"
    "10s":       ("tˈɛn z", "tˈɛnz"),         # "ten z" -> "tens"
    "2s":        ("tˈuː z", "tˈuːz"),
    "5s":        ("fˈaɪv z", "fˈaɪvz"),
    "z":         ("zˈɛd", "zˈiː"),            # letter Z for an American kid
    "lives":     ("lˈaɪvz", "lˈɪvz"),          # story: "Wanda lives here" (not "nine lives")
    "yeah":      ("jˈɛh", "jˈeə"),
    "ava":       ("ˈɑːvə", "ˈeɪvə"),           # AY-vuh, the usual US way
}

# whole lines read from a respelled text (for words a per-word swap cannot fix, like the numeral I)
LINE_FIXES = {
    "evolution i|.": "Evolution one.",            # gear level 1, shown as "Evolution I" (was "Evolution eye")
}

ap = argparse.ArgumentParser()
ap.add_argument('manifest'); ap.add_argument('out')
ap.add_argument('--model', required=True); ap.add_argument('--voices', required=True)
ap.add_argument('--old', help='folder of the current clips, to match each clip\'s room')
a = ap.parse_args()

man = json.load(open(a.manifest))
voice, speed, lang, SR, TARGET_RMS = man['voice'], man['speed'], 'en-gb', 24000, 0.085
k = Kokoro(a.model, a.voices)
from kokoro_onnx.trim import trim as kokoro_trim
STYLE = k.get_voice_style(voice)


def synth(ph):
    """What Kokoro.create does for one line, run directly: kokoro-onnx 0.4.x sends this export's
    speed as int32 (0.92 would become 0) and trims a 2-D array, so both are done right here."""
    parts = []
    for batch in k._split_phonemes(ph):
        t = k.tokenizer.tokenize(batch)
        out = k.sess.run(None, {'input_ids': [[0, *t, 0]], 'style': np.array(STYLE[len(t)], np.float32),
                                'speed': np.array([speed], np.float32)})[0]
        parts.append(kokoro_trim(np.asarray(out, np.float32).reshape(-1))[0])
    return np.concatenate(parts)


os.makedirs(os.path.join(a.out, 'c'), exist_ok=True)


def trim(x, keep):
    e = np.convolve(np.abs(x), np.ones(240) / 240, mode='same')
    on = np.where(e > 0.012)[0]
    if not len(on):
        return x
    pad = int(keep * SR)
    return x[max(0, on[0] - pad): min(len(x), on[-1] + pad)]


def level(x):
    frames = x[: len(x) // 480 * 480].reshape(-1, 480)
    rms = np.sqrt((frames ** 2).mean(1))
    voiced = rms[rms > 0.02]
    g = TARGET_RMS / (np.sqrt((voiced ** 2).mean()) if len(voiced) else max(1e-4, rms.max()))
    y = x * g
    peak = np.abs(y).max()
    return y * (0.95 / peak) if peak > 0.95 else y


def text_of(key):
    words, end = key.rsplit('|', 1)
    t = words[0].upper() + words[1:]
    return t + end


def phonemes(key):
    words, end = key.rsplit('|', 1)
    out = []
    for w in words.split():
        if w in FIXES:
            bad, good = FIXES[w]
            got = k.tokenizer.phonemize(w, lang)
            assert got == bad, (w, got)
            out.append(good)
        else:
            out.append(None)
    # phonemize the whole line (keeps espeak's sentence stress), then swap the fixed words in
    ph = k.tokenizer.phonemize(text_of(key), lang)
    for w in set(words.split()) & set(FIXES):
        bad, good = FIXES[w]
        if bad not in ph:
            raise SystemExit(f'{key!r}: {bad!r} not in {ph!r}')
        ph = ph.replace(bad, good)
    return ph


def room(path):
    """Seconds of quiet before the first sound in an existing clip (0.05 lines vs 0.012 pieces)."""
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 'f32le', '-ac', '1', '-'],
                         capture_output=True).stdout
    x = np.frombuffer(raw, np.float32)
    e = np.convolve(np.abs(x), np.ones(240) / 240, mode='same')
    on = np.where(e > 0.012)[0]
    return on[0] / SR if len(on) else 0


pat = re.compile(r'(?<![\w\'])(' + '|'.join(re.escape(w) for w in FIXES) + r')(?![\w\'])')
changed = {}
for key, old in sorted(man['clips'].items()):
    if not pat.search(key.rsplit('|', 1)[0]):
        continue
    ph = phonemes(key)
    keep = 0.05
    if a.old and os.path.exists(os.path.join(a.old, old + '.mp3')):
        keep = 0.05 if room(os.path.join(a.old, old + '.mp3')) > 0.03 else 0.012
    audio = synth(ph)
    y = level(trim(audio.astype(np.float32), keep))
    fade = int(0.006 * SR)
    y[:fade] *= np.linspace(0, 1, fade); y[-fade:] *= np.linspace(1, 0, fade)
    new = hashlib.sha1((key + '#p1').encode()).hexdigest()[:10]
    with tempfile.NamedTemporaryFile(suffix='.wav') as t:
        sf.write(t.name, y, SR)
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', t.name, '-ac', '1', '-ar', str(SR),
                        '-b:a', '48k', os.path.join(a.out, 'c', new + '.mp3')], check=True)
    man['clips'][key] = new
    changed[key] = [old, new]
    print(f'{key}  ->  {ph}', flush=True)

json.dump(man, open(os.path.join(a.out, 'manifest.json'), 'w'), separators=(',', ':'), sort_keys=True)
json.dump(changed, open(os.path.join(a.out, 'changed.json'), 'w'), indent=1, ensure_ascii=False)
print(f'done: {len(changed)} clips re-recorded')
