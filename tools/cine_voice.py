"""Cutscene voices for any scene of the locked script (tools/cine_prologue_voice.py is the opening
film's wrapper): Emma (bf_emma 0.92, the voice_rerecord.py chain) for the narrator and the toys, the
locked Hunter B (round 2 alien chain), and the locked Pip A "little star" and Czernobog B "mountain echo"
(copied from tools/char_voice_build.py on the twinforge port branch, Dec 1 2026). Kokoro is deterministic,
so a re-record is byte-identical.
    python tools/cine_voice.py <scene> [out_dir] [voice ...]
        records voice-lines-locked-2026-12-01.json's lines for <scene> (e.g. ch1) into
        godot/cine/voice/<scene>/NN.mp3 (NN = shot), plus the grown-up "playing as" swaps
        (scene 'variant_player_is_<hero>:<scene>') as NN_<hero>.mp3, e.g. ch1/05_roo.mp3.
        Name voices ("pip", "emma") to record only those. Needs kokoro-q8.onnx, voices.npz and
        ~/vs2/round2.py."""
import json, os, re, subprocess, sys, tempfile
import numpy as np, soundfile as sf
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))   # voice_rerecord.py + voice_fix.py
import voice_rerecord as vr
LINES = '/mnt/project-files/twinforge/story/scripts/locked/voice-lines-locked-2026-12-01.json'
vr.init('/tmp/claude-0/kokoro/kokoro-q8.onnx', '/tmp/claude-0/kokoro/voices.npz', 'bf_emma', 0.92)
SR = vr.SR
def mp3(y, path, extra=None, kbps='64k'):
    with tempfile.NamedTemporaryFile(suffix='.wav') as t:
        sf.write(t.name, y, SR)
        cmd = ['ffmpeg', '-loglevel', 'error', '-y', '-i', t.name]
        if extra: cmd += ['-af', extra]
        cmd += ['-ac', '1', '-ar', str(SR), '-b:a', kbps, path]
        subprocess.run(cmd, check=True)
def emma(text):
    ph = vr.K.tokenizer.phonemize(text, 'en-gb')
    for w in set(re.findall(r"[a-z']+", text.lower())) & set(vr.FIXES):
        bad, good = vr.FIXES[w]
        if bad in ph: ph = ph.replace(bad, good)
    y = vr.edges(vr.synth(ph), False)
    for _ in range(3):
        z = vr.tail_click(y)
        if len(z) == len(y): break
        y = z
    y = vr.level(y)
    fi, fo = int(0.008 * SR), int(0.015 * SR)
    y[:fi] *= np.linspace(0, 1, fi); y[-fo:] *= np.linspace(1, 0, fo)
    return y
sys.path.insert(0, os.path.expanduser('~/vs2'))
def hunter(text):
    import importlib.util
    src = open(os.path.expanduser('~/vs2/round2.py')).read()
    src = src.split("OPTS = {")[0]   # the helpers only, no bake-off run
    g = {}; exec(src, g)
    x = g['synth'](text, 'am_onyx+am_michael', 'en-us', 0.88)
    y = g['alien'](x, base=-4, octave_gain=0.7, grit=3.5, warble=None, room_s=0.5, room_wet=0.2)
    pad = np.zeros(int(0.04 * SR), np.float32)
    return np.concatenate([pad, y.astype(np.float32)])
# ---- Pip A and Czernobog B, as in char_voice_build.py (same Kokoro, same ffmpeg chains)
K = vr.K
def synth(text, voice, lang, speed):
    if '+' in voice:
        a, b = voice.split('+'); style = (K.get_voice_style(a) + K.get_voice_style(b)) / 2
    else:
        style = K.get_voice_style(voice)
    from kokoro_onnx.trim import trim as ktrim
    ph = K.tokenizer.phonemize(text, lang)
    parts = []
    for bt in K._split_phonemes(ph):
        t = K.tokenizer.tokenize(bt)
        o = K.sess.run(None, {'input_ids': [[0, *t, 0]], 'style': np.array(style[len(t)], np.float32),
                              'speed': np.array([speed], np.float32)})[0]
        parts.append(ktrim(np.asarray(o, np.float32).reshape(-1))[0])
    return np.concatenate(parts)
def ff(x, sr, af):
    with tempfile.NamedTemporaryFile(suffix='.wav') as i, tempfile.NamedTemporaryFile(suffix='.wav') as o:
        sf.write(i.name, x, sr)
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', i.name, '-af', af, '-ar', str(sr), '-ac', '1', o.name], check=True)
        y, _ = sf.read(o.name, dtype='float32')
    return y
def ir(sr, secs, decay, seed=3, pre=0.012):
    r = np.random.default_rng(seed); n = int(secs * sr)
    t = np.arange(n) / sr
    h = r.standard_normal(n) * np.exp(-t * decay)
    for i in range(1, n): h[i] = 0.55 * h[i] + 0.45 * h[i - 1]
    h = np.concatenate([np.zeros(int(pre * sr)), h]); return (h / np.abs(h).max()).astype(np.float32)
def conv(x, h, wet):
    y = np.convolve(x, h)[: len(x) + len(h) - 1] * 0.08
    x = np.pad(x, (0, len(y) - len(x)))
    return x * (1 - wet * 0.5) + y * wet
def shift(x, semi, formant='shifted'):
    return ff(x, SR, f'rubberband=pitch={2 ** (semi / 12):.5f}:formant={formant}:transients=smooth')
def pad_mix(parts):
    n = max(len(p) for p in parts); return sum(np.pad(p, (0, n - len(p))) for p in parts)
def trim_tail(y):
    return ff(y, SR, 'areverse,silenceremove=start_periods=1:start_threshold=-52dB:start_silence=0.05,areverse')
def pip(text):
    """Round 3 "A, little star": speak slower, then play back faster."""
    rate = 1.42
    x = synth(text, 'af_heart', 'en-us', 1.0 / rate)
    y = ff(x, SR, f'asetrate={int(SR * rate)},aresample={SR}')
    y = ff(y, SR, 'highpass=f=160,equalizer=f=5500:t=q:w=1:g=1.5,acompressor=threshold=-22dB:ratio=2.5:attack=6:release=120:makeup=2')
    return np.concatenate([np.zeros(int(0.03 * SR), np.float32), y.astype(np.float32)])
def radio(y):
    """Czernobog over the Hunter's radio (v5 opening shot 12, "over the radio, filtered"): his dry,
    clear voice through a phone-band filter (300-3400 Hz) with a little presence, then level it to
    his other lines (-18.4 LUFS). Clear, never echoey (Matt, Dec 6). The V6 opening has no radio line."""
    return ff(y, SR, 'highpass=f=300,highpass=f=300,lowpass=f=3400,lowpass=f=3400,'
              'equalizer=f=1800:t=q:w=1.2:g=3,acompressor=threshold=-20dB:ratio=3:attack=5:release=120:makeup=2')


def czernobog(text):
    """Czernobog B, "mountain echo", made clear (Matt, Dec 6: it was too echoey and choppy to
    understand). The two 420/820 ms echo repeats and the 2.4 s hall are gone: they repeated each word
    over the next one. He keeps his size from the three-semitone drop and a lighter sub-octave rumble,
    with the mud cut and the consonants lifted, in a short stone room that stops under half a second."""
    x = synth(text, 'bm_george', 'en-gb', 0.8)
    lead = shift(x, -3, 'preserved')
    sub = ff(shift(x, -15, 'shifted'), SR, 'lowpass=f=220,lowpass=f=220') * 0.3
    y = pad_mix([lead, sub])
    y = ff(y / np.abs(y).max() * 0.7, SR, 'highpass=f=45,equalizer=f=320:t=q:w=1.2:g=-5,equalizer=f=2600:t=q:w=1.2:g=5,'
           'equalizer=f=4200:t=q:w=1.4:g=2,acompressor=threshold=-20dB:ratio=3:attack=8:release=160:makeup=3')
    y = np.pad(y, (0, int(SR * 0.6)))
    y = trim_tail(conv(y, ir(SR, 0.7, 7.5, pre=0.02), 0.12))
    return np.concatenate([np.zeros(int(0.04 * SR), np.float32), y.astype(np.float32)])
def wanda(text):
    """Wicked Wanda's own voice (Matt, Dec 3: she sounded like the narrator; she should sound like a
    wicked witch). Isabella (not Emma) a touch slow, three semitones up with the formants kept (higher
    and pinched, not a chipmunk) and a nasal crone EQ. Dec 6 (Matt: too echoey, choppy, hard to
    understand): no room at all, the warble cut to a faint shimmer and the grit taken out, so every
    word lands dry and smooth while she still sounds like a witch."""
    x = synth(text, 'bf_isabella', 'en-gb', 0.9)
    y = ff(x, SR, f'rubberband=pitch={2 ** (3 / 12):.5f}:formant=preserved:transients=smooth')
    y = ff(y, SR, 'highpass=f=180,equalizer=f=1400:t=q:w=1.0:g=5,equalizer=f=3200:t=q:w=1.4:g=3,'
           'equalizer=f=500:t=q:w=1:g=-3,vibrato=f=5.0:d=0.03,'
           'acompressor=threshold=-22dB:ratio=2.5:attack=6:release=120:makeup=2')
    return np.concatenate([np.zeros(int(0.03 * SR), np.float32), (y / np.abs(y).max() * 0.8).astype(np.float32)])


def jobs_for(scene):
    """the scene's story lines, plus its grown-up "playing as" swaps ('variant_player_is_<hero>:<scene>')"""
    J = json.load(open(LINES))
    return [j for j in J if j.get('scene') == scene or str(j.get('scene', '')).endswith(':' + scene)]

def hero_of(j):
    """the hero id of a variant job ('variant_player_is_roo:ch1' -> 'roo'), '' for a story line"""
    sc = str(j.get('scene', ''))
    return sc.split(':')[0].replace('variant_player_is_', '') if ':' in sc else ''

def scene_name(j):
    """NN.mp3 for a story line, NN_<hero>.mp3 for a playing-as swap"""
    h = hero_of(j)
    return '%02d%s.mp3' % (int(j['shot']), '_' + h if h else '')

def record(jobs, out, name, only=()):
    """record each job into out/name(job); `only` limits it to those voices"""
    os.makedirs(out, exist_ok=True)
    for j in jobs:
        n = int(j['shot']); txt = j.get('say_as') or j['text']
        path = os.path.join(out, name(j))
        v = 'wanda' if j.get('who') == 'witch' else j['voice']   # Wanda has her own voice (Dec 3)
        if only and v not in only:
            continue
        if v == 'wanda':
            # mastered to Emma's level (about -22.7 LUFS), since the film plays the witch's lines untrimmed
            mp3(wanda(txt), path, 'loudnorm=I=-22.7:TP=-2:LRA=11', '96k')
        elif j['voice'] == 'emma':
            mp3(emma(txt), path)
        elif j['voice'] == 'hunter':
            mp3(hunter(txt), path, 'loudnorm=I=-18:TP=-1.5:LRA=11', '96k')
        elif j['voice'] in ('pip', 'czernobog'):
            mp3((pip if j['voice'] == 'pip' else czernobog)(txt), path, 'loudnorm=I=-18:TP=-1.5:LRA=11', '96k')
        else:
            continue
        d = float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', path], capture_output=True, text=True).stdout)
        print(os.path.basename(path), v, round(d, 2), txt, flush=True)

if __name__ == '__main__':
    scene = sys.argv[1]
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = sys.argv[2] if len(sys.argv) > 2 and sys.argv[2] not in ('emma', 'pip', 'hunter', 'czernobog', 'wanda') else os.path.join(here, 'godot', 'cine', 'voice', scene)
    only = set(a for a in sys.argv[2:] if a in ('emma', 'pip', 'hunter', 'czernobog', 'wanda'))
    record(jobs_for(scene), out, scene_name, only)
