"""Prologue voice: Emma (bf_emma 0.92, the voice_rerecord.py chain) for the narrator and Wanda, the locked
Hunter B (round 2 alien chain), and the locked Pip A "little star" and Czernobog B "mountain echo" (copied
from tools/char_voice_build.py on the twinforge port branch, Dec 1 2026).
    python tools/cine_prologue_voice.py godot/cine/voice [voice ...]   (needs kokoro-q8.onnx, voices.npz
    and ~/vs2/round2.py; name voices, e.g. "pip", to record only those)"""
import json, os, re, subprocess, sys, tempfile
import numpy as np, soundfile as sf
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))   # voice_rerecord.py + voice_fix.py
import voice_rerecord as vr
OUT = sys.argv[1]
J = json.load(open('/mnt/project-files/twinforge/story/scripts/locked/voice-lines-locked-2026-12-01.json'))
# story lines, plus the grown-up "playing as" swaps (scene 'variant_player_is_<hero>:prologue'),
# recorded as pNN<first letter of the hero>.mp3, e.g. p17w.mp3 for a Wanda run
jobs = [j for j in J if j.get('scene') == 'prologue' or str(j.get('scene', '')).endswith(':prologue')]
def suffix(j):
    sc = str(j.get('scene', ''))
    return sc.split(':')[0].replace('variant_player_is_', '')[:1] if ':' in sc else ''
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
def czernobog(text):
    """Round 3 "B, mountain echo"."""
    x = synth(text, 'bm_george', 'en-gb', 0.8)
    lead = shift(x, -3, 'preserved')
    sub = ff(shift(x, -15, 'shifted'), SR, 'lowpass=f=260,lowpass=f=260') * 0.45
    y = pad_mix([lead, sub])
    y = ff(y / np.abs(y).max() * 0.7, SR, 'highpass=f=40,equalizer=f=320:t=q:w=1.2:g=-3,equalizer=f=2600:t=q:w=1.2:g=4,'
           'acompressor=threshold=-20dB:ratio=3:attack=8:release=160:makeup=3')
    y = np.pad(y, (0, int(SR * 1.6)))
    y = ff(y, SR, 'aecho=0.9:0.7:420|820:0.32|0.16')
    y = trim_tail(conv(y, ir(SR, 2.4, 6.0 / 2.4, pre=0.05), 0.22))
    return np.concatenate([np.zeros(int(0.04 * SR), np.float32), y.astype(np.float32)])

ONLY = set(sys.argv[2:])
for j in jobs:
    n = int(j['shot']); txt = j.get('say_as') or j['text']
    if ONLY and j['voice'] not in ONLY:
        continue
    path = os.path.join(OUT, 'p%02d%s.mp3' % (n, suffix(j)))
    if j['voice'] == 'emma':
        mp3(emma(txt), path)
    elif j['voice'] == 'hunter':
        mp3(hunter(txt), path, 'loudnorm=I=-18:TP=-1.5:LRA=11', '96k')
    elif j['voice'] in ('pip', 'czernobog'):
        mp3((pip if j['voice'] == 'pip' else czernobog)(txt), path, 'loudnorm=I=-18:TP=-1.5:LRA=11', '96k')
    else:
        continue
    d = float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', path], capture_output=True, text=True).stdout)
    print(n, j['voice'], round(d, 2), txt, flush=True)
