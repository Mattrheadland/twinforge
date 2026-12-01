"""Records a story character's own voice (Pip, the Galactic Hunter, Czernobog), one clip
per phrase, for Sound.say(text, slow, voice).

  python3 tools/char_voice_build.py KEYS.json OUT_DIR
    KEYS.json from: godot --headless -s res://tools/char_voice_keys.gd -- IN.json KEYS.json
    writes OUT_DIR/<voice>/c/<hash>.mp3 (copy into the site's voice/ folder) and merges
    the keys into godot/data/voice_<voice>.json (shipped with the game).

Free tools only: Kokoro (kokoro-q8.onnx + voices.npz) and ffmpeg with rubberband.
Recipes are the ones Matt picked (all locked Dec 1 2026):
  hunter: round 2 "B, brute tracker"
  pip: round 3 "A, little star"
  czernobog: round 3 "B, mountain echo"
"""
import hashlib, json, os, subprocess, sys, tempfile
import numpy as np, soundfile as sf
from kokoro_onnx import Kokoro
from kokoro_onnx.trim import trim as ktrim

KOKORO = os.environ.get('KOKORO_DIR', '/tmp/claude-0/kokoro')
SR = 24000
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K = None

def synth(text, voice, lang, speed):
    if '+' in voice:   # blend two voices' styles
        a, b = voice.split('+'); style = (K.get_voice_style(a) + K.get_voice_style(b)) / 2
    else:
        style = K.get_voice_style(voice)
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

def alien(x, base, octave_gain, grit, room_s, room_wet):
    a = shift(x, base)
    lay = shift(x, base - 12) * octave_gain           # octave-down growl layer
    n = max(len(a), len(lay)); a = np.pad(a, (0, n - len(a))); lay = np.pad(lay, (0, n - len(lay)))
    y = a + lay
    chain = ['equalizer=f=110:t=q:w=1.0:g=4', 'equalizer=f=1800:t=q:w=1.2:g=2.5', 'equalizer=f=6000:t=q:w=1:g=-3']
    if grit: chain += [f'volume={grit*3:.1f}dB', 'asoftclip=type=atan', f'volume=-{grit*3:.1f}dB']
    chain.append('acompressor=threshold=-20dB:ratio=4:attack=5:release=120:makeup=4')
    y = ff(y / max(1e-4, np.abs(y).max()) * 0.7, SR, ','.join(chain))
    if room_s: y = conv(y, ir(SR, room_s, 6.0 / room_s), room_wet)
    return y

def hunter(text):
    x = synth(text, 'am_onyx+am_michael', 'en-us', 0.88)
    y = alien(x, base=-4, octave_gain=0.7, grit=3.5, room_s=0.5, room_wet=0.2)
    return np.concatenate([np.zeros(int(0.04 * SR), np.float32), y.astype(np.float32)])

def pad_mix(parts):
    n = max(len(p) for p in parts); return sum(np.pad(p, (0, n - len(p))) for p in parts)

def trim_tail(y):
    # the echo tail rings out, then the silence after it goes (phrases are joined with their own gap)
    return ff(y, SR, 'areverse,silenceremove=start_periods=1:start_threshold=-52dB:start_silence=0.05,areverse')

def pip(text):
    """Round 3 "A, little star": speak slower, then play back faster, so pitch and voice size
    go up together with no pitch-shifter warble."""
    rate = 1.42
    x = synth(text, 'af_heart', 'en-us', 1.0 / rate)
    y = ff(x, SR, f'asetrate={int(SR * rate)},aresample={SR}')
    y = ff(y, SR, 'highpass=f=160,equalizer=f=5500:t=q:w=1:g=1.5,acompressor=threshold=-22dB:ratio=2.5:attack=6:release=120:makeup=2')
    return np.concatenate([np.zeros(int(0.03 * SR), np.float32), y.astype(np.float32)])

def czernobog(text):
    """Round 3 "B, mountain echo": a big clean voice booming down a mountain, its echo rolling back."""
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

RECIPES = {'hunter': ('hb1', hunter), 'pip': ('pa3', pip), 'czernobog': ('cb3', czernobog)}

def main():
    global K
    keys, out = json.load(open(sys.argv[1])), sys.argv[2]
    chunk = os.environ.get('CHUNK')   # "i/n": record every n-th job from i, for parallel runs; no manifest write
    if chunk:
        i, n = map(int, chunk.split('/')); keys = keys[i::n]
    K = Kokoro(os.path.join(KOKORO, 'kokoro-q8.onnx'), os.path.join(KOKORO, 'voices.npz'))
    mans = {}
    for j in keys:
        v = j['voice']
        if v not in RECIPES:
            print('no recipe yet for', v, '-', j['text']); continue
        tag, fn = RECIPES[v]
        h = hashlib.sha1((j['key'] + '#' + tag).encode()).hexdigest()[:10]
        d = os.path.join(out, v, 'c'); os.makedirs(d, exist_ok=True)
        path = os.path.join(d, h + '.mp3')
        if not os.path.exists(path):
            with tempfile.NamedTemporaryFile(suffix='.wav') as t:
                sf.write(t.name, fn(j.get('say', j['text'])), SR)
                subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', t.name, '-af', 'loudnorm=I=-18:TP=-1.5:LRA=11',
                                '-ac', '1', '-ar', str(SR), '-b:a', '96k', path], check=True)
        mp = os.path.join(ROOT, 'godot', 'data', 'voice_%s.json' % v)
        if v not in mans:
            mans[v] = json.load(open(mp)) if os.path.exists(mp) else {'voice': v, 'recipe': tag, 'clips': {}}
        mans[v]['clips'][j['key']] = h
        print(v, h, j['text'], flush=True)
    for v, m in ({} if chunk else mans).items():
        with open(os.path.join(ROOT, 'godot', 'data', 'voice_%s.json' % v), 'w') as f:
            json.dump(m, f, indent=1, sort_keys=True); f.write('\n')

if __name__ == '__main__':
    main()
