"""The cauldron coming to life in "Wanda's Message" (cine/styles/arrival_lore_wanda.gd, shot 2):
a thick brew starting to bubble. Made from scratch here (no samples, no paid tools): a low
gloopy rumble under a few dozen little "bloops" (a sine that rises in pitch as the bubble pops),
sparse at first, then busier.
    python tools/wanda_bubble_sfx.py   -> godot/cine/audio/bubble.mp3 (then godot --headless --import)"""
import os, subprocess, tempfile, wave
import numpy as np
SR = 32000
DUR = 4.2
rng = np.random.default_rng(7)
n = int(SR * DUR)
t = np.arange(n) / SR
y = np.zeros(n, np.float32)
# the rumble: brown-ish noise, low-passed by a running mean, swelling in
w = np.cumsum(rng.standard_normal(n)).astype(np.float32)
w -= np.convolve(w, np.ones(SR // 8) / (SR // 8), 'same')
w = np.convolve(w, np.ones(64) / 64, 'same')
w /= np.abs(w).max() + 1e-9
y += 0.22 * w * np.clip(t / 1.6, 0, 1) ** 1.5
# the bloops: more and more as it wakes up
k = 0.0
while k < DUR - 0.15:
    gap = np.interp(k, [0, 1.2, 2.5, DUR], [0.42, 0.22, 0.09, 0.07]) * rng.uniform(0.5, 1.5)
    k += gap
    if k >= DUR - 0.15:
        break
    f0 = rng.uniform(170, 420)
    ln = rng.uniform(0.04, 0.09)
    m = int(ln * SR)
    tt = np.arange(m) / SR
    f = f0 * (1 + 1.4 * (tt / ln) ** 1.6)
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.sin(np.pi * np.clip(tt / ln, 0, 1)) ** 0.6 * np.exp(-tt * 18)
    b = (np.sin(ph) * env * rng.uniform(0.35, 0.8)).astype(np.float32)
    i = int(k * SR)
    y[i:i + m] += b[: n - i]
y[: int(0.02 * SR)] *= np.linspace(0, 1, int(0.02 * SR))
y[-int(0.5 * SR):] *= np.linspace(1, 0, int(0.5 * SR))
y = 0.8 * y / np.abs(y).max()
out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'godot', 'cine', 'audio', 'bubble.mp3')
with tempfile.NamedTemporaryFile(suffix='.wav') as f:
    with wave.open(f.name, 'wb') as wv:
        wv.setnchannels(1); wv.setsampwidth(2); wv.setframerate(SR)
        wv.writeframes((np.clip(y, -1, 1) * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', f.name, '-af', 'lowpass=f=5000,loudnorm=I=-20:TP=-2',
                    '-ac', '1', '-ar', str(SR), '-b:a', '64k', out], check=True)
print(out)
