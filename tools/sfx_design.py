"""Designs TwinForge's sound effects in layers, the way game sound designers build them.

Each sound is a stack: a sharp transient so it reads instantly, a body in the 300 Hz to 4 kHz range
so it carries on a phone speaker, a sub or shimmer layer for weight or sparkle, then a short stereo
room and a limiter. Recorded CC0 layers from the Kenney packs give the hits real texture; everything
else is synthesised here, so the game owns it outright.

  python tools/sfx_design.py <kenney sfx dir> <out dir>

Writes one mp3 per sound (and hit-1..3 round-robin takes). Sources and licences: docs/ASSET_RIGHTS.md.
"""
import os, subprocess, sys
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
rng = np.random.default_rng(20261128)

# ---------------------------------------------------------------- building blocks

def T(d):
    return np.arange(int(d * SR)) / SR

def dec(d, tau, attack=0.0):
    """Exponential decay envelope with an optional linear attack."""
    t = T(d)
    e = np.exp(-t / tau)
    if attack > 0:
        e *= np.minimum(1, t / attack)
    return e

def sweep(f0, f1, d, curve=1.0):
    """Instantaneous frequency moving from f0 to f1 (exponential glide, curve > 1 bends it early)."""
    x = np.linspace(0, 1, int(d * SR)) ** (1 / curve)
    return f0 * (f1 / f0) ** x

def osc(freq, kind='sine', d=None, phase=0.0):
    f = np.broadcast_to(np.asarray(freq, float), (int(d * SR),)) if d is not None else np.asarray(freq, float)
    ph = 2 * np.pi * np.cumsum(f) / SR + phase
    if kind == 'sine':
        return np.sin(ph)
    if kind == 'saw':  # band-limited by summing harmonics under 16 kHz
        out = np.zeros_like(ph)
        top = int(16000 / max(1.0, float(np.max(f))))
        for k in range(1, max(2, top) + 1):
            out += np.sin(k * ph) / k
        return out * 0.6
    if kind == 'tri':
        out = np.zeros_like(ph)
        for i, k in enumerate(range(1, 16, 2)):
            out += ((-1) ** i) * np.sin(k * ph) / (k * k)
        return out * 0.8
    raise ValueError(kind)

def noise(d, color='white'):
    n = rng.standard_normal(int(d * SR))
    if color == 'pink':
        n = sosfilt(butter(1, 1200, 'low', fs=SR, output='sos'), n) * 2 + n * 0.25
    if color == 'brown':
        n = np.cumsum(n); n -= np.convolve(n, np.ones(441) / 441, 'same'); n /= (np.std(n) + 1e-9)
    return n

def filt(x, kind, f, order=2):
    if kind == 'band':
        sos = butter(order, [f[0], f[1]], 'bandpass', fs=SR, output='sos')
    else:
        sos = butter(order, f, kind, fs=SR, output='sos')
    if x.ndim == 2:
        return np.stack([sosfilt(sos, x[:, 0]), sosfilt(sos, x[:, 1])], 1)
    return sosfilt(sos, x)

def svf(x, fc, q=1.0, mode='bp'):
    """State-variable filter with a cutoff that can move every sample (for sweeps)."""
    fc = np.broadcast_to(np.asarray(fc, float), x.shape)
    g = np.tan(np.pi * np.clip(fc, 20, SR * 0.45) / SR)
    k = 1 / q
    a1 = 1 / (1 + g * (g + k)); a2 = g * a1; a3 = g * a2
    ic1 = ic2 = 0.0
    y = np.empty_like(x)
    pick = {'bp': 1, 'lp': 2, 'hp': 0}[mode]
    for i in range(len(x)):
        v3 = x[i] - ic2
        v1 = a1[i] * ic1 + a2[i] * v3
        v2 = ic2 + a2[i] * ic1 + a3[i] * v3
        ic1 = 2 * v1 - ic1; ic2 = 2 * v2 - ic2
        y[i] = (x[i] - k * v1 - v2) if pick == 0 else (v1 if pick == 1 else v2)
    return y

def sat(x, drive=2.0):
    return np.tanh(drive * x) / np.tanh(drive)

def fit(x, n):
    out = np.zeros(n) if x.ndim == 1 else np.zeros((n, x.shape[1]))
    m = min(n, len(x)); out[:m] = x[:m]
    return out

def over(*sigs):
    """Sum signals of different lengths (shorter ones padded with silence)."""
    n = max(len(a) for a in sigs)
    return sum(fit(a, n) for a in sigs)

def trim(x, floor_db=-62):
    """Cut the silent end of the reverb tail so files stay small."""
    mag = np.max(np.abs(st(x)), 1)
    above = np.nonzero(mag > 10 ** (floor_db / 20))[0]
    end = min(len(x), (above[-1] if len(above) else len(x)) + int(0.01 * SR))
    return x[:end]

def norm(x, peak=1.0):
    m = np.max(np.abs(x))
    return x * (peak / m) if m > 0 else x

def st(x, pan=0.0):
    """Mono to stereo, equal-power pan (-1 left .. 1 right)."""
    if x.ndim == 2:
        return x
    a = (pan + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1) * np.sqrt(2)

def wide(x, ms=0.011, amt=0.35):
    """Stereo width from a short decorrelated copy, kept mono-safe (phone speakers sum to mono)."""
    m = x if x.ndim == 1 else x.mean(1)
    side = filt(m, 'high', 300)
    dly = int(ms * SR)
    side = np.concatenate([np.zeros(dly), side])[: len(m)] - side
    base = st(m) if x.ndim == 1 else x
    return base + np.stack([side, -side], 1) * amt

def room(x, decay=0.6, mix=0.18, damp=5000, pre=0.012, width=1.0):
    """Synthetic stereo room: decorrelated noise tails, darker as they fade, plus early reflections."""
    x = st(x)
    n = int((decay * 1.4 + pre) * SR)
    t = np.arange(n) / SR
    ir = np.zeros((n, 2))
    for c in range(2):
        tail = rng.standard_normal(n) * np.exp(-6.9 * t / decay)
        bright = filt(tail, 'low', damp) * 0.7 + filt(tail, 'low', damp * 0.35) * 0.3
        hf_fade = np.exp(-t / (decay * 0.35))
        tail = bright * (1 - hf_fade) + tail * hf_fade * 0.5
        tail[: int(pre * SR)] = 0
        for k in range(6):  # early reflections
            at = int((pre + rng.uniform(0.003, 0.03)) * SR)
            if at < n:
                ir[at, c] += rng.uniform(0.25, 0.6) * (1 if rng.random() > 0.5 else -1)
        ir[:, c] += tail * 0.12
    ir[:, 1] = ir[:, 1] * width + ir[:, 0] * (1 - width)
    wet = np.stack([fftconvolve(x[:, 0], ir[:, 0]), fftconvolve(x[:, 1], ir[:, 1])], 1)
    wet = norm(wet, np.max(np.abs(x)) * 0.9)
    out = np.zeros((len(wet), 2)); out[: len(x)] += x
    return out + wet * mix

def limit(x, ceil_db=-1.0, release=0.06):
    """Look-ahead peak limiter so layered sounds hit hard without clipping."""
    ceil = 10 ** (ceil_db / 20)
    mag = np.max(np.abs(st(x)), 1)
    look = int(0.002 * SR)
    from scipy.ndimage import maximum_filter1d
    pk = maximum_filter1d(mag, size=2 * look + 1)
    gain = np.minimum(1, ceil / np.maximum(pk, 1e-9))
    a = np.exp(-1 / (release * SR)); g = np.empty_like(gain); s = 1.0
    for i in range(len(gain)):
        s = gain[i] if gain[i] < s else a * s + (1 - a) * gain[i]; g[i] = s
    y = st(x) * g[:, None]
    return np.clip(y, -ceil, ceil)

def glue(x, thresh_db=-18, ratio=3.0, att=0.004, rel=0.12, makeup_db=4):
    """Bus compressor: pulls layers together and lifts the body under the transient."""
    xs = st(x); lvl = np.max(np.abs(xs), 1)
    aa, ar = np.exp(-1 / (att * SR)), np.exp(-1 / (rel * SR))
    env = np.empty_like(lvl); s = 0.0
    for i in range(len(lvl)):
        c = aa if lvl[i] > s else ar
        s = c * s + (1 - c) * lvl[i]; env[i] = s
    db = 20 * np.log10(env + 1e-9)
    over = np.maximum(0, db - thresh_db)
    gain = 10 ** ((-over * (1 - 1 / ratio) + makeup_db) / 20)
    return xs * gain[:, None]

def mix(length, *layers):
    """layers: (signal, start seconds, gain[, pan])."""
    out = np.zeros((int(length * SR), 2))
    for lay in layers:
        sig, at, g = lay[:3]; pan = lay[3] if len(lay) > 3 else 0.0
        s = st(sig, pan) * g
        k = min(len(s), int(0.012 * SR))   # every layer ends with a short fade, so none ends in a click
        s = s.copy(); s[len(s) - k:] *= np.linspace(1, 0, k)[:, None]
        i = int(at * SR); e = min(len(out), i + len(s))
        if e > i:
            out[i:e] += s[: e - i]
    return out

def fade_out(x, d=0.05):
    n = int(d * SR); x = x.copy()
    x[-n:] *= np.linspace(1, 0, n)[:, None] if x.ndim == 2 else np.linspace(1, 0, n)
    return x

def load(path):
    raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', path, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype=np.float32).astype(float)
    i = np.argmax(np.abs(x) > 0.02 * np.max(np.abs(x)))  # trim leading silence
    return norm(x[max(0, i - 20):])

def repitch(x, ratio):
    idx = np.arange(0, len(x) - 1, ratio)
    return np.interp(idx, np.arange(len(x)), x)

def bell(f, d, ratio=3.5, index=3.0, tau=0.35, itau=0.08, bright=1.0):
    """FM bell: a sine carrier modulated by an inharmonic partner whose depth fades fast."""
    t = T(d)
    mod = np.sin(2 * np.pi * f * ratio * t) * index * np.exp(-t / itau) * bright
    return tailfade(np.sin(2 * np.pi * f * t + mod) * dec(d, tau, 0.001))

def mallet(f, d, tau=0.25, hard=1.0):
    """Marimba-like bar: fundamental plus its 4th and 10th partials, the upper ones dying quickly."""
    return tailfade(np.sin(2 * np.pi * f * T(d)) * dec(d, tau, 0.0015)
            + 0.45 * hard * np.sin(2 * np.pi * f * 3.93 * T(d)) * dec(d, tau * 0.18)
            + 0.18 * hard * np.sin(2 * np.pi * f * 9.2 * T(d)) * dec(d, tau * 0.06))

def tailfade(x, frac=0.35):
    """Smoothly bring a ringing tone to zero over the last part of its length (no audible step)."""
    n = int(len(x) * frac); x = x.copy()
    x[len(x) - n:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, n))
    return x

def click(d=0.006, hp=3000):
    return filt(noise(d), 'high', hp) * dec(d, d / 4)

def thump(f0, f1, d, tau, drive=3.0, glide=0.08):
    """Kick-style body: a falling sine, saturated so its harmonics carry on small speakers."""
    n = int(d * SR)
    g = int(glide * SR)
    f = np.concatenate([sweep(f0, f1, glide), np.full(max(0, n - g), f1)])[:n]
    # saturating flattens the decay, so the envelope is applied again afterwards to keep it a punch
    return sat(osc(f) * dec(d, tau, 0.0008), drive) * dec(d, tau * 1.6)

def harmonics(x, lo=150, hi=900, drive=4.0):
    """Bass enhancer: harmonics of the low end, so a phone that can't play the sub still feels it."""
    return filt(sat(filt(x, 'low', 160) * 3, drive), 'band', (lo, hi))

def sparkle(d, density=60, lo=5000, hi=11000, grow=0.0):
    """Scattered glints of high bell tones, for magic and rewards."""
    out = np.zeros(int(d * SR))
    count = int(density * d)
    for _ in range(count):
        at = d * rng.uniform() ** (1 / (1 + grow))   # grow > 0 crowds the glints toward the end
        f = rng.uniform(lo, hi)
        g = bell(f, 0.12, ratio=1.41, index=1.2, tau=0.03, itau=0.01) * rng.uniform(0.2, 1)
        i = int(at * SR)
        e = min(len(out), i + len(g)); out[i:e] += g[: e - i]
    return out

def unison(freq, d, voices=7, cents=14, kind='saw'):
    out = np.zeros(int(d * SR))
    for v in range(voices):
        det = 2 ** ((v - (voices - 1) / 2) / ((voices - 1) / 2 or 1) * cents / 1200)
        out += osc(np.asarray(freq) * det, kind, d=d, phase=rng.uniform(0, 6.28))
    return out / np.sqrt(voices)

def master(x, tail=0.04, verb=None, comp=True, drive=3.0, ceil=-1.0):
    """Room, then bus compression, then drive into the limiter (drive dB) for loudness and punch."""
    if verb:
        x = room(x, **verb)
    x = norm(filt(st(x), 'high', 28))  # no inaudible rumble eating speaker headroom
    if comp:
        x = norm(glue(x, thresh_db=-16, ratio=4, att=0.003, rel=0.1, makeup_db=0))
    return fade_out(trim(limit(x * 10 ** (drive / 20), ceil)), tail)

# ---------------------------------------------------------------- the sounds

def snd_hit(kenney, take):
    """Everyday hit: a leather crack, a punchy body and a thwack, slightly different every take."""
    p = [1.0, 0.94, 1.07][take]
    snap = repitch(load(os.path.join(kenney, 'hit.ogg')), p)
    crack = filt(noise(0.03), 'high', 2500 * p) * dec(0.03, 0.006)
    body = thump(200 * p, 72 * p, 0.35, 0.045, drive=3.5)
    thwack = filt(noise(0.12), 'band', (450 * p, 1600 * p)) * dec(0.12, 0.024, 0.001)
    slap = filt(noise(0.05), 'band', (1500 * p, 4200 * p)) * dec(0.05, 0.01, 0.0005)
    x = mix(0.42, (crack, 0, 0.35, -0.1), (snap, 0.002, 0.8), (body, 0, 0.6), (thwack, 0.001, 1.0, 0.1),
            (slap, 0.001, 0.45, -0.1), (harmonics(body), 0, 1.0))
    return master(x, verb=dict(decay=0.32, mix=0.10, damp=6000))

def snd_impact(kenney):
    """Heavy hit: crack, deep punch, a short superhero ring and debris settling."""
    k = load(os.path.join(kenney, 'impact.ogg'))
    crack = over(filt(noise(0.04), 'high', 3000) * dec(0.04, 0.008), click(0.004) * 0.8)
    punch = thump(160, 46, 0.6, 0.14, drive=4.5, glide=0.12)
    thwack = filt(noise(0.2), 'band', (380, 1400)) * dec(0.2, 0.05, 0.001)
    ring = over(bell(1180, 0.5, ratio=2.37, index=2.2, tau=0.12, itau=0.03) * 0.6, bell(1770, 0.4, ratio=1.73, index=1.5, tau=0.09) * 0.4)
    debris = svf(noise(0.9), sweep(2400, 300, 0.9), q=0.7, mode='lp') * dec(0.9, 0.22, 0.02)
    crunch = sat(filt(noise(0.25), 'band', (300, 2200)) * dec(0.25, 0.06, 0.001) * 3, 2.5)
    x = mix(1.3, (crack, 0, 0.5), (k, 0.001, 0.8), (punch, 0, 0.85), (harmonics(punch, 120, 800), 0, 1.0),
            (thwack, 0.002, 1.1), (crunch, 0.002, 0.6), (ring, 0.004, 0.22, 0.25), (wide(debris), 0.01, 0.35))
    return master(x, verb=dict(decay=0.9, mix=0.20, damp=4500))

def snd_boom():
    """Special-move explosion: crack, blast that darkens as it rolls out, sub drop and crackle."""
    d = 2.6
    crack = over(filt(noise(0.05), 'high', 2000) * dec(0.05, 0.01), click(0.005, 1500))
    blast = svf(noise(d, 'pink'), sweep(9000, 220, d, curve=2.2), q=0.6, mode='lp') * dec(d, 0.55, 0.004)
    blast = sat(blast * 1.6, 2.0)
    sub = thump(80, 30, d, 0.6, drive=3.0, glide=1.1)
    rumble = filt(noise(d, 'brown'), 'low', 220) * dec(d, 0.9, 0.05)
    crackle = np.zeros(int(d * SR))
    for _ in range(70):
        at = rng.uniform(0.02, 1.3) ** 1.6
        g = filt(noise(0.006), 'band', (1800, 7000)) * dec(0.006, 0.0015) * rng.uniform(0.2, 1) * np.exp(-at * 2)
        i = int(at * SR); crackle[i:i + len(g)] += g[: len(crackle) - i]
    crunch = sat(filt(noise(0.6), 'band', (250, 2500)) * dec(0.6, 0.18, 0.003) * 3, 2.5)
    x = mix(d + 0.4, (crack, 0, 0.7), (wide(blast, 0.013, 0.5), 0, 1.0), (sub, 0, 0.75),
            (harmonics(sub, 100, 700), 0, 1.0), (rumble, 0.03, 0.4), (wide(crunch, 0.01, 0.6), 0, 0.6),
            (wide(crackle, 0.007, 0.8), 0.02, 0.6))
    return master(x, tail=0.4, verb=dict(decay=2.0, mix=0.22, damp=3500))

def snd_land(kenney):
    """Landing: a soft-floor thud with a puff of dust and grit."""
    k = load(os.path.join(kenney, 'land.ogg'))
    body = thump(120, 52, 0.4, 0.09, drive=2.5)
    dust = svf(noise(0.35), sweep(1400, 350, 0.35), q=0.8, mode='bp') * dec(0.35, 0.07, 0.003)
    grit = filt(noise(0.12), 'high', 3500) * dec(0.12, 0.025)
    knock = filt(noise(0.1), 'band', (280, 900)) * dec(0.1, 0.03, 0.001)
    x = mix(0.6, (k, 0, 0.7), (body, 0, 0.75), (harmonics(body), 0, 0.95), (knock, 0, 0.8), (wide(dust), 0.003, 0.9), (grit, 0.005, 0.22))
    return master(x, verb=dict(decay=0.4, mix=0.12, damp=5000))

def whoosh_core(d, f0, fpeak, f1, peak_at, q_tone=3.5):
    n = int(d * SR); t = np.linspace(0, 1, n)
    env = np.exp(-((t - peak_at) ** 2) / (2 * (0.2 ** 2))) * np.minimum(1, t / 0.08)
    fc = np.where(t < peak_at, f0 * (fpeak / f0) ** (t / peak_at), fpeak * (f1 / fpeak) ** ((t - peak_at) / (1 - peak_at)))
    body = svf(noise(d, 'pink'), fc, q=0.9) * env
    swish = svf(noise(d), fc * 1.8, q=q_tone) * env ** 1.4 * 0.6
    air = filt(noise(d), 'high', 6000) * env ** 2 * 0.15
    m = norm(body) + norm(swish) * 0.55 + norm(air) * 0.4
    pan = np.clip((t - 0.1) / 0.8, 0, 1) * 1.6 - 0.8      # sweeps left to right as it passes
    a = (pan + 1) * np.pi / 4
    return np.stack([m * np.cos(a), m * np.sin(a)], 1) * np.sqrt(2)

def snd_whoosh():
    x = whoosh_core(0.5, 350, 2600, 900, 0.5)
    return master(x, verb=dict(decay=0.4, mix=0.12), comp=False)

def snd_whoosh_big():
    """Special-move swoosh: a deep swell, a ringing swish and a trail of sparkle."""
    d = 1.1
    core = whoosh_core(d, 160, 1900, 500, 0.55, q_tone=4.5)
    swell = filt(noise(d, 'brown'), 'low', 300) * np.sin(np.pi * np.clip(np.linspace(0, 1.15, int(d * SR)), 0, 1)) ** 2
    trail = sparkle(0.8, density=70, lo=4000, hi=9000)
    x = mix(d + 0.3, (core, 0, 1.0), (swell, 0, 0.5), (wide(trail, 0.009, 0.8), 0.45, 0.22))
    return master(x, tail=0.2, verb=dict(decay=1.2, mix=0.22, damp=6000), comp=False)

def snd_power_up():
    """Power-up: a rising unison sweep, a bell arpeggio over the top and a burst of sparkle."""
    d = 1.6
    rise = unison(sweep(196, 523, 0.75), 0.75, voices=7, cents=16)
    rise = svf(rise, sweep(500, 7000, 0.75), q=1.2, mode='lp') * np.minimum(1, T(0.75) / 0.6) ** 1.5
    notes = [523.25, 659.25, 783.99, 1046.5, 1318.5]
    arp = [(bell(f, 0.9, ratio=2.0, index=2.5, tau=0.28, itau=0.06), 0.48 + i * 0.065, 0.45 - i * 0.03, (i - 2) * 0.25) for i, f in enumerate(notes)]
    pad = sum(osc(f, 'tri', d=0.9) for f in (523.25, 659.25, 783.99)) * dec(0.9, 0.35, 0.02)
    sp = sparkle(1.0, density=90, lo=5000, hi=12000)
    x = mix(d + 0.3, (rise, 0, 0.5), *arp, (pad, 0.75, 0.25), (wide(sp, 0.008, 0.9), 0.55, 0.3))
    return master(x, tail=0.3, verb=dict(decay=1.6, mix=0.28, damp=7000))

def snd_gem():
    """Star collect: a glassy two-layer ping with glints (pitched up per star in the game)."""
    g = over(bell(1318.5, 0.9, ratio=2.76, index=2.0, tau=0.3, itau=0.05), 0.5 * bell(2637, 0.6, ratio=1.0, index=0.6, tau=0.18))
    sp = sparkle(0.5, density=40, lo=6000, hi=11000)
    x = mix(1.1, (g, 0, 0.8), (wide(sp, 0.008, 0.9), 0.02, 0.25))
    return master(x, tail=0.2, verb=dict(decay=1.1, mix=0.25, damp=8000), comp=False)

def snd_coin():
    """Coin: the classic two-note pick-up, as bright metal bells instead of a beep."""
    a = bell(987.77, 0.12, ratio=3.0, index=1.8, tau=0.06, itau=0.02)
    b = over(bell(1318.5, 0.7, ratio=3.0, index=1.8, tau=0.22, itau=0.03), 0.35 * bell(2637, 0.5, ratio=1.0, index=0.4, tau=0.12))
    x = mix(0.95, (click(0.003, 5000), 0, 0.4), (a, 0, 0.7, -0.15), (b, 0.07, 0.8, 0.15))
    return master(x, tail=0.15, verb=dict(decay=0.8, mix=0.2, damp=8000), comp=False)

def chime(notes, gap, tau, hard, glint, verb, length):
    lay = []
    for i, f in enumerate(notes):
        lay.append((mallet(f, 1.0, tau=tau, hard=hard), i * gap, 0.7, (i - (len(notes) - 1) / 2) * 0.3))
        lay.append((bell(f * 2, 0.8, ratio=3.0, index=1.0, tau=tau * 0.7, itau=0.03), i * gap + 0.002, 0.18, (i - 1) * 0.3))
    if glint:
        lay.append((wide(sparkle(0.6, density=glint, lo=6000, hi=12000), 0.008, 0.9), gap * (len(notes) - 1), 0.25))
    return master(mix(length, *lay), tail=0.25, verb=verb, comp=False)

def snd_success():
    return chime([1046.5, 1318.5, 1568.0, 2093.0], 0.07, 0.32, 1.0, 60, dict(decay=1.1, mix=0.24, damp=8000), 1.4)

def snd_reward():
    return chime([783.99, 1046.5, 1318.5], 0.09, 0.3, 0.6, 25, dict(decay=1.0, mix=0.2, damp=6500), 1.3)

def snd_retry():
    """Try again: a soft, friendly two-note wooden 'oops', never a buzzer."""
    x = mix(0.8, (mallet(659.25, 0.6, tau=0.16, hard=0.5), 0, 0.7, -0.1), (mallet(523.25, 0.7, tau=0.2, hard=0.4), 0.13, 0.7, 0.1))
    x = filt(x, 'low', 3500)
    return master(x, tail=0.15, verb=dict(decay=0.5, mix=0.12, damp=4000), comp=False)

def snd_press():
    """Button tap: a crisp click on a small wooden pluck, short enough to never get in the way."""
    pl = osc(sweep(1150, 850, 0.06), d=0.06) * dec(0.06, 0.018, 0.0005)
    body = osc(320, d=0.05) * dec(0.05, 0.012)
    x = mix(0.12, (click(0.004, 4000), 0, 0.18), (pl, 0, 0.75), (body, 0, 0.4))
    return master(x, tail=0.02, comp=False)

def snd_select():
    """Select: a brighter bubbly tick with a glint, so choosing feels good."""
    tone = osc(sweep(1200, 1560, 0.03), d=0.03)
    pl = np.concatenate([tone, osc(1560, d=0.17, phase=0)]) * np.concatenate([np.ones(len(tone)), dec(0.17, 0.045)])
    x = mix(0.3, (click(0.004, 4500), 0, 0.35), (pl, 0, 0.55), (bell(3120, 0.15, ratio=1.0, index=0.5, tau=0.035), 0.01, 0.15, 0.2))
    return master(x, tail=0.05, verb=dict(decay=0.35, mix=0.12, damp=8000), comp=False)

def snd_start():
    """Special ready: a shimmering rise into a bright two-bell 'ding-ding', with a drum under it."""
    rise = unison(sweep(392, 784, 0.35), 0.35, voices=5, cents=12)
    rise = svf(rise, sweep(800, 6000, 0.35), q=1.0, mode='lp') * np.minimum(1, T(0.35) / 0.3) ** 2
    drum = thump(110, 60, 0.4, 0.1, drive=2.5)
    skin = filt(noise(0.12), 'band', (180, 600)) * dec(0.12, 0.03)
    dings = [(bell(f, 1.0, ratio=2.0, index=2.0, tau=0.35, itau=0.05), 0.33 + i * 0.09, 0.55, (i - 0.5) * 0.4) for i, f in enumerate((1318.5, 1975.5))]
    cym = filt(noise(0.9), 'high', 6500) * dec(0.9, 0.22, 0.003)
    x = mix(1.5, (rise, 0, 0.45), (drum, 0.33, 0.8), (harmonics(drum), 0.33, 0.4), (skin, 0.33, 0.4), *dings,
            (wide(cym, 0.009, 0.8), 0.33, 0.18), (wide(sparkle(0.7, 60), 0.008, 0.8), 0.36, 0.22))
    return master(x, tail=0.3, verb=dict(decay=1.3, mix=0.24, damp=7000))

def snd_warning():
    """Watch out: two dark brassy pulses with a rising edge. Tense, not harsh."""
    def pulse(f):
        p = unison(f, 0.22, voices=3, cents=10)
        p = svf(p, sweep(500, 1900, 0.22) * 1.0, q=1.6, mode='lp') * dec(0.22, 0.12, 0.012)
        return p + 0.6 * sat(osc(f / 2, d=0.22) * dec(0.22, 0.1, 0.01), 2)
    x = mix(0.8, (pulse(311.1), 0, 0.7, -0.15), (pulse(277.2), 0.2, 0.7, 0.15))
    return master(x, tail=0.2, verb=dict(decay=0.6, mix=0.16, damp=4500))

def snd_step():
    """Countdown tick: a resonant wood block (pitched up per number in the game)."""
    blk = norm(svf(fit(click(0.003, 500) * 8, int(0.25 * SR)), 1760, q=12, mode='bp')) * dec(0.25, 0.045)
    knock = osc(sweep(1900, 1700, 0.08), d=0.08) * dec(0.08, 0.02, 0.0005)
    x = mix(0.3, (blk, 0, 0.8), (knock, 0, 0.5), (bell(3520, 0.15, ratio=1.0, index=0.3, tau=0.03), 0, 0.12), (click(0.003), 0, 0.12))
    return master(x, tail=0.05, verb=dict(decay=0.3, mix=0.1, damp=7000), comp=False)

def snd_streak():
    """Perfect: a fast rising run of bells, a whoosh up and a burst of sparkle. The biggest 'yes'."""
    notes = [783.99, 987.77, 1174.7, 1568.0, 1975.5, 2349.3]
    lay = [(bell(f, 0.9, ratio=2.0, index=2.2, tau=0.3, itau=0.05), i * 0.045, 0.5, (i - 2.5) * 0.25) for i, f in enumerate(notes)]
    up = whoosh_core(0.4, 600, 4000, 3500, 0.85, q_tone=3)
    sp = sparkle(0.9, density=120, lo=5000, hi=13000)
    x = mix(1.6, *lay, (up, 0, 0.3), (wide(sp, 0.008, 0.9), 0.2, 0.32),
            (mallet(1568, 1.0, tau=0.4, hard=0.6), 0.27, 0.4))
    return master(x, tail=0.3, verb=dict(decay=1.5, mix=0.28, damp=8000))

def snd_charge():
    """Charging up: a rising unison hum, energy that pulses faster and sparkle that thickens."""
    d = 1.2
    t = T(d)
    hum = unison(sweep(98, 392, d), d, voices=7, cents=18)
    hum = svf(hum, sweep(400, 5000, d), q=2.0, mode='lp')
    trem = 0.7 + 0.3 * np.sin(2 * np.pi * np.cumsum(4 + 22 * (t / d) ** 2) / SR)
    zap = svf(noise(d), sweep(600, 5000, d), q=4, mode='bp') * 0.5
    sp = sparkle(d, density=80, lo=4000, hi=10000, grow=2.0)
    env = np.minimum(1, t / 0.15) * (0.4 + 0.6 * t / d)
    x = mix(d + 0.1, (hum * trem * env, 0, 0.6), (zap * env * trem, 0, 0.3), (wide(sp, 0.008, 0.9), 0, 0.22),
            (harmonics(hum * env), 0, 0.3))
    return master(x, tail=0.08, verb=dict(decay=0.8, mix=0.18, damp=6000))

def snd_jump():
    """Jump: a springy cloth whoosh up."""
    up = whoosh_core(0.3, 400, 2800, 2200, 0.7, q_tone=2.5)
    boing = tailfade(osc(sweep(260, 620, 0.22, curve=2), d=0.22) * dec(0.22, 0.08, 0.004) * (1 + 0.15 * np.sin(2 * np.pi * 28 * T(0.22))), 0.5)
    x = mix(0.4, (up, 0, 0.8), (boing, 0, 0.3), (click(0.004, 2000), 0, 0.2))
    return master(x, tail=0.06, comp=False)

def snd_fall():
    """Fall: a descending whoosh with a slide."""
    down = whoosh_core(0.55, 2600, 1800, 260, 0.25, q_tone=3)
    slide = tailfade(osc(sweep(1100, 220, 0.5), d=0.5) * dec(0.5, 0.25, 0.01), 0.5)
    x = mix(0.65, (down, 0, 0.8), (slide, 0, 0.18))
    return master(x, tail=0.1, verb=dict(decay=0.5, mix=0.14), comp=False)

def snd_block():
    """Shield block: a metallic energy clang with a thump behind it and a short shimmer."""
    f = 520
    clang = tailfade(sum(np.sin(2 * np.pi * f * r * T(0.8)) * dec(0.8, tau) * a
                for r, tau, a in ((1, 0.35, 1.0), (2.32, 0.22, 0.7), (4.25, 0.14, 0.5), (6.63, 0.08, 0.35), (8.9, 0.05, 0.25))))
    crack = filt(noise(0.03), 'high', 3000) * dec(0.03, 0.006)
    body = thump(170, 80, 0.25, 0.06, drive=3)
    sh = filt(noise(0.6), 'band', (3000, 9000)) * dec(0.6, 0.12, 0.01) * (0.6 + 0.4 * np.sin(2 * np.pi * 17 * T(0.6)))
    x = mix(1.0, (crack, 0, 0.45), (clang, 0.001, 0.6), (body, 0, 0.6), (harmonics(body), 0, 0.6), (wide(sh, 0.009, 0.9), 0.01, 0.2))
    return master(x, tail=0.2, verb=dict(decay=0.8, mix=0.2, damp=6000))

def snd_pop():
    """Pop: a round bubble pop."""
    bub = osc(sweep(420, 1400, 0.09, curve=4), d=0.09) * dec(0.09, 0.025, 0.002)
    x = mix(0.15, (click(0.003, 3000), 0, 0.3), (bub, 0, 0.8))
    return master(x, tail=0.03, comp=False)

def snd_turn():
    """Your turn: two bright, rising bells."""
    x = mix(0.8, (mallet(659.25, 0.7, tau=0.22), 0, 0.6, -0.2), (mallet(987.77, 0.7, tau=0.26), 0.08, 0.6, 0.2),
            (bell(1975.5, 0.5, ratio=3.0, index=0.8, tau=0.15), 0.08, 0.15, 0.2))
    return master(x, tail=0.15, verb=dict(decay=0.7, mix=0.18, damp=7000), comp=False)

def snd_foe_turn():
    """Their turn: two lower, darker falling wooden notes."""
    x = mix(0.8, (mallet(523.25, 0.7, tau=0.2, hard=0.9), 0, 0.7, 0.2), (mallet(392.0, 0.7, tau=0.24, hard=0.9), 0.09, 0.7, -0.2))
    x = x + st(harmonics(filt(x.mean(1), 'low', 400), 200, 900)) * 0.2
    return master(filt(x, 'low', 4000), tail=0.15, verb=dict(decay=0.6, mix=0.14, damp=4000), comp=False)

def snd_thunder():
    """Thunder: a sharp crack, then a rolling rumble that wanders across the sky."""
    d = 2.8
    crack = filt(noise(0.25), 'band', (900, 7000)) * dec(0.25, 0.04, 0.001)
    n = int(d * SR)
    roll = filt(noise(d, 'brown'), 'low', 500) * dec(d, 0.9, 0.12)
    am = np.interp(np.arange(n), np.linspace(0, n, 30), rng.uniform(0.35, 1.0, 30))
    roll = svf(roll * am, sweep(700, 120, d), q=0.7, mode='lp')
    mid = filt(noise(d), 'band', (250, 1500)) * dec(d, 0.6, 0.05) * am * 0.8
    sub = thump(55, 32, d, 0.9, drive=2, glide=1.5)
    x = mix(d + 0.4, (crack, 0, 0.7, -0.3), (wide(roll, 0.015, 0.6), 0.08, 1.0), (wide(mid, 0.012, 0.7), 0.06, 0.6),
            (sub, 0.1, 0.6), (harmonics(sub, 80, 400), 0.1, 0.3))
    return master(x, tail=0.5, verb=dict(decay=2.4, mix=0.25, damp=3000, width=1.0))

# ---------------------------------------------------------------- output

def write(path, x, kbps='112k'):
    raw = path + '.f32'
    x = fit(st(x), max(len(x), int(0.25 * SR)))  # very short mp3s don't decode everywhere
    np.clip(st(x), -1, 1).astype(np.float32).tofile(raw)
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', raw,
                    '-b:a', kbps, path], check=True)
    os.unlink(raw)

def main():
    kenney, out = sys.argv[1:3]
    os.makedirs(out, exist_ok=True)
    sounds = {
        'hit-1': lambda: snd_hit(kenney, 0), 'hit-2': lambda: snd_hit(kenney, 1), 'hit-3': lambda: snd_hit(kenney, 2),
        'impact': lambda: snd_impact(kenney), 'boom': snd_boom, 'land': lambda: snd_land(kenney),
        'whoosh': snd_whoosh, 'whoosh-big': snd_whoosh_big, 'level-up': snd_power_up, 'gem': snd_gem,
        'coin': snd_coin, 'success': snd_success, 'reward': snd_reward, 'retry': snd_retry, 'press': snd_press,
        'select': snd_select, 'start': snd_start, 'warning': snd_warning, 'step': snd_step, 'streak': snd_streak,
        'charge': snd_charge, 'jump': snd_jump, 'fall': snd_fall, 'block': snd_block, 'pop': snd_pop,
        'turn': snd_turn, 'foe-turn': snd_foe_turn, 'thunder': snd_thunder,
    }
    only = set(sys.argv[3:])
    for name, fn in sounds.items():
        if only and name not in only:
            continue
        x = fn()
        small = name in ('press', 'select', 'pop', 'step', 'jump', 'turn', 'foe-turn', 'retry')
        write(os.path.join(out, name + '.mp3'), x, '80k' if small else '112k')
        print(f'{name:<11} {len(x) / SR:4.2f}s {os.path.getsize(os.path.join(out, name + ".mp3")) // 1024} KB', flush=True)

if __name__ == '__main__':
    main()
