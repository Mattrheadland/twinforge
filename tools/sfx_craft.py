"""Makes the kids' crowd cheer and the crowd "ooh" (its simple whooshes were replaced by tools/sfx_design.py).
Everything here is generated from noise and from Kokoro voices, so the game owns it outright.
  python tools/sfx_craft.py <out dir> --model kokoro.onnx --voices voices.npz
"""
import argparse, os, subprocess, tempfile
import numpy as np

SR = 44100
rng = np.random.default_rng(20261128)

def onepole_lp(x, fc):
    """Low-pass with a per-sample cutoff (fc may be an array)."""
    fc = np.broadcast_to(np.asarray(fc, float), x.shape)
    a = np.exp(-2 * np.pi * fc / SR)
    y = np.empty_like(x); s = 0.0
    for i in range(len(x)):
        s = (1 - a[i]) * x[i] + a[i] * s; y[i] = s
    return y

def bandpass(x, fc, q=1.5):
    """State-variable band-pass with a moving centre."""
    fc = np.broadcast_to(np.asarray(fc, float), x.shape)
    f = 2 * np.sin(np.pi * np.minimum(fc, SR / 6) / SR)
    lo = bp = 0.0; y = np.empty_like(x); damp = 1 / q
    for i in range(len(x)):
        hi = x[i] - lo - damp * bp
        bp += f[i] * hi; lo += f[i] * bp; y[i] = bp
    return y

def norm(x, peak=0.9):
    m = np.max(np.abs(x)) or 1
    return x * (peak / m)

def fade(x, a=0.004, b=0.03):
    n = len(x); ia, ib = int(a * SR), int(b * SR)
    ra, rb = np.linspace(0, 1, ia), np.linspace(1, 0, ib)
    if x.ndim == 2: ra, rb = ra[:, None], rb[:, None]
    x[:ia] *= ra; x[n - ib:] *= rb
    return x

def whoosh(dur, f0, f1, peak_at=0.45, width=1.8):
    n = int(dur * SR); t = np.linspace(0, 1, n)
    env = np.exp(-((t - peak_at) ** 2) / (2 * (0.18 * width / 1.8) ** 2))
    sweep = f0 * (f1 / f0) ** t                     # rising-then-passing pitch, like air going by
    noise = rng.standard_normal(n)
    body = bandpass(noise, sweep, q=1.2) * env
    air = bandpass(rng.standard_normal(n), sweep * 2.6, q=2.5) * env ** 1.5 * 0.35
    l = body + air
    # a little stereo motion: pan left to right as it passes
    pan = np.clip(t * 1.4 - 0.2, 0, 1)
    return fade(np.stack([norm(l) * np.sqrt(1 - pan) * 1.2, norm(l) * np.sqrt(pan) * 1.2], 1))

def applause(dur, claps_per_s=90, tail=0.8):
    n = int((dur + tail) * SR); out = np.zeros((n, 2))
    clap_n = int(0.03 * SR)
    for _ in range(int(claps_per_s * dur)):
        st = int(rng.uniform(0, dur) * SR)
        burst = bandpass(rng.standard_normal(clap_n), rng.uniform(900, 2600), q=1.1)
        burst *= np.exp(-np.linspace(0, 9, clap_n)) * rng.uniform(0.3, 1)
        p = rng.uniform(0.15, 0.85)
        e = min(n, st + clap_n)
        out[st:e, 0] += burst[: e - st] * np.sqrt(1 - p); out[st:e, 1] += burst[: e - st] * np.sqrt(p)
    env = np.minimum(1, np.linspace(0, dur + tail, n) / 0.15) * np.clip((dur + tail - np.linspace(0, dur + tail, n)) / (tail + 0.4), 0, 1)
    return out * env[:, None]

def voices_layer(kokoro, words, voice_ids, dur, pitch_range, tmp, gain=1.0):
    """Many voices shouting short words, pitched up into kids' range and scattered in time and space."""
    n = int(dur * SR); out = np.zeros((n, 2))
    for i in range(len(voice_ids) * 2):
        v = voice_ids[i % len(voice_ids)]; w = words[i % len(words)]
        audio, sr = kokoro.create(w, voice=v, speed=rng.uniform(1.0, 1.25), lang='en-us')
        raw = os.path.join(tmp, f'v{i}.f32'); outp = os.path.join(tmp, f'v{i}o.f32')
        np.asarray(audio, np.float32).tofile(raw)
        p = rng.uniform(*pitch_range)
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-f', 'f32le', '-ar', str(sr), '-ac', '1', '-i', raw,
                        '-af', f'asetrate={int(sr * p)},aresample={SR},atempo={1 / p:.4f}', '-f', 'f32le', '-ac', '1', outp], check=True)
        s = np.fromfile(outp, np.float32).astype(float)
        s = norm(s, rng.uniform(0.35, 0.8))
        st = int(rng.uniform(0, max(0.01, dur * 0.35)) * SR); e = min(n, st + len(s))
        pan = rng.uniform(0.1, 0.9)
        out[st:e, 0] += s[: e - st] * np.sqrt(1 - pan); out[st:e, 1] += s[: e - st] * np.sqrt(pan)
    return out * gain

def write(path, stereo, kbps='96k'):
    raw = path + '.f32'
    np.clip(stereo, -1, 1).astype(np.float32).tofile(raw)
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', raw,
                    '-b:a', kbps, path], check=True)
    os.unlink(raw)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('out'); ap.add_argument('--model'); ap.add_argument('--voices')
    a = ap.parse_args(); os.makedirs(a.out, exist_ok=True)
    write(os.path.join(a.out, 'whoosh.mp3'), whoosh(0.42, 300, 2400) * 0.9)
    write(os.path.join(a.out, 'whoosh-big.mp3'), whoosh(0.75, 160, 1800, peak_at=0.5, width=2.4))
    from kokoro_onnx import Kokoro
    k = Kokoro(a.model, a.voices)
    kids = ['af_heart', 'af_bella', 'af_sky', 'af_nicole', 'bf_emma', 'bf_lily', 'bf_isabella', 'af_kore', 'am_puck', 'am_echo', 'bf_alice', 'af_nova']
    with tempfile.TemporaryDirectory() as tmp:
        cheer = voices_layer(k, ['Yay!', 'Woo hoo!', 'Hooray!', 'Yeah!', 'Woo!'], kids, 2.4, (1.18, 1.42), tmp)
        claps = applause(1.8)
        n = max(len(cheer), len(claps)); mix = np.zeros((n, 2))
        mix[: len(cheer)] += norm(cheer, 0.85); mix[: len(claps)] += norm(claps, 0.5)
        write(os.path.join(a.out, 'cheer.mp3'), fade(norm(mix, 0.9), b=0.35))
        ooh = voices_layer(k, ['Ooooh!', 'Whoa!', 'Ohhh!'], kids[:8], 1.6, (1.15, 1.35), tmp)
        write(os.path.join(a.out, 'ooh.mp3'), fade(norm(ooh, 0.8), b=0.3))

if __name__ == '__main__':
    main()
