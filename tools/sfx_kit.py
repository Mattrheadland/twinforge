"""Second-generation building blocks for the move sounds (tools/sfx_moves.py), on top of
tools/sfx_design.py. What is new here:

- every layer is stereo and has its own reverb send, so transients stay dry and close while tails
  bloom in a real space (a convolution room with frequency-dependent decay and early reflections);
- named spaces per toy (toy box, castle hall, forest, sea, storm sky, starship);
- fast moving filters (block biquads) for sweeps, whooshes with a Doppler pan, risers, sub drops,
  cracks, debris and modal metal/wood/stone/glass bodies;
- a mastering chain: band-split glue, transient punch, 4x oversampled true-peak limiting, and
  loudness set by measurement (ffmpeg ebur128) so every move sits at the same level.
"""
import os, subprocess, json, re
import numpy as np
from scipy.signal import butter, sosfilt, sosfilt_zi, fftconvolve, resample_poly, lfilter

SR = 44100
rng = np.random.default_rng(20261129)


def seed(s):
    global rng
    rng = np.random.default_rng(s)


# ---------------------------------------------------------------- basics

def N(d):
    return int(round(d * SR))


def T(d):
    return np.arange(N(d)) / SR


def env(d, pts, shape='lin'):
    """Breakpoint envelope over d seconds; pts = [(t, level), ...]. shape 'exp' glides in dB."""
    t = T(d); xs, ys = zip(*pts)
    if shape == 'exp':
        return 10 ** (np.interp(t, xs, 20 * np.log10(np.maximum(ys, 1e-5))) / 20)
    return np.interp(t, xs, ys)


def glide(d, pts):
    """Frequency curve gliding in log space: pts = [(t, hz), ...]."""
    t = T(d); xs, ys = zip(*pts)
    return np.exp(np.interp(t, xs, np.log(ys)))


def dec(d, tau, attack=0.0005):
    t = T(d)
    return np.exp(-t / tau) * np.minimum(1, t / max(attack, 1e-6))


def sine(f, d=None, ph=None):
    f = np.broadcast_to(np.asarray(f, float), (N(d),)) if d is not None else np.asarray(f, float)
    return np.sin(2 * np.pi * np.cumsum(f) / SR + (rng.uniform(0, 6.28) if ph is None else ph))


def saw(f, d=None, top=15000):
    f = np.broadcast_to(np.asarray(f, float), (N(d),)) if d is not None else np.asarray(f, float)
    ph = 2 * np.pi * np.cumsum(f) / SR + rng.uniform(0, 6.28)
    out = np.zeros_like(ph)
    for k in range(1, max(2, int(top / max(1, f.max()))) + 1):
        out += np.sin(k * ph) / k * (1 if k * f.mean() < top else 0)
    return out * 0.6


def square(f, d=None, top=12000):
    f = np.broadcast_to(np.asarray(f, float), (N(d),)) if d is not None else np.asarray(f, float)
    ph = 2 * np.pi * np.cumsum(f) / SR + rng.uniform(0, 6.28)
    out = np.zeros_like(ph)
    for k in range(1, max(2, int(top / max(1, f.max()))) + 1, 2):
        out += np.sin(k * ph) / k
    return out * 0.8


def noise(d, color='white'):
    n = rng.standard_normal(N(d))
    if color == 'pink':  # Paul Kellet's filter
        b = [0.049922035, -0.095993537, 0.050612699, -0.004408786]
        a = [1, -2.494956002, 2.017265875, -0.522189400]
        n = lfilter(b, a, n) * 8
    elif color == 'brown':
        n = lfilter([1], [1, -0.995], n) * 0.1
    return n


def norm(x, peak=1.0):
    m = np.max(np.abs(x))
    return x * (peak / m) if m > 0 else x


def fit(x, n):
    out = np.zeros((n,) + x.shape[1:])
    m = min(n, len(x)); out[:m] = x[:m]
    return out


def over(*xs):
    n = max(len(x) for x in xs)
    return sum(fit(stereo(x) if any(y.ndim == 2 for y in xs) else x, n) for x in xs)


def stereo(x, pan=0.0):
    if x.ndim == 2:
        if pan:
            a = (pan + 1) * np.pi / 4
            return np.stack([x[:, 0] * np.cos(a) * np.sqrt(2), x[:, 1] * np.sin(a) * np.sqrt(2)], 1)
        return x
    pan = np.broadcast_to(np.asarray(pan, float), x.shape)
    a = (np.clip(pan, -1, 1) + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1) * np.sqrt(2)


def mono(x):
    return x.mean(1) if x.ndim == 2 else x


def fade(x, a=0.002, r=0.01):
    x = x.copy(); na, nr = min(len(x), N(a)), min(len(x), N(r))
    if na:
        x[:na] *= np.linspace(0, 1, na)[:, None] if x.ndim == 2 else np.linspace(0, 1, na)
    if nr:
        x[len(x) - nr:] *= np.linspace(1, 0, nr)[:, None] if x.ndim == 2 else np.linspace(1, 0, nr)
    return x


def tailfade(x, frac=0.3):
    n = int(len(x) * frac); x = x.copy()
    w = 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, n))
    x[len(x) - n:] *= w[:, None] if x.ndim == 2 else w
    return x


# ---------------------------------------------------------------- filters

def bq(x, kind, f, q=0.707, gain_db=0.0, order=2):
    """Static filter on mono or stereo. kind: low, high, band (f=(lo,hi)), peak, lowshelf, highshelf."""
    if kind in ('low', 'high', 'band'):
        sos = butter(order, f, {'low': 'lowpass', 'high': 'highpass', 'band': 'bandpass'}[kind], fs=SR, output='sos')
    else:
        sos = np.array([_rbj(kind, f, q, gain_db)])
    if x.ndim == 2:
        return np.stack([sosfilt(sos, x[:, c]) for c in range(2)], 1)
    return sosfilt(sos, x)


def _rbj(kind, f, q, g):
    A = 10 ** (g / 40); w = 2 * np.pi * min(f, SR * 0.45) / SR; c, s = np.cos(w), np.sin(w); al = s / (2 * q)
    if kind == 'peak':
        b = [1 + al * A, -2 * c, 1 - al * A]; a = [1 + al / A, -2 * c, 1 - al / A]
    elif kind == 'lowshelf':
        sq = 2 * np.sqrt(A) * al
        b = [A * ((A + 1) - (A - 1) * c + sq), 2 * A * ((A - 1) - (A + 1) * c), A * ((A + 1) - (A - 1) * c - sq)]
        a = [(A + 1) + (A - 1) * c + sq, -2 * ((A - 1) + (A + 1) * c), (A + 1) + (A - 1) * c - sq]
    elif kind == 'highshelf':
        sq = 2 * np.sqrt(A) * al
        b = [A * ((A + 1) + (A - 1) * c + sq), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - sq)]
        a = [(A + 1) - (A - 1) * c + sq, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - sq]
    elif kind in ('lp', 'hp', 'bp'):
        if kind == 'lp':
            b = [(1 - c) / 2, 1 - c, (1 - c) / 2]
        elif kind == 'hp':
            b = [(1 + c) / 2, -(1 + c), (1 + c) / 2]
        else:
            b = [al, 0, -al]
        a = [1 + al, -2 * c, 1 - al]
    b = np.array(b) / a[0]; a = np.array(a) / a[0]
    return np.concatenate([b, a])


def vf(x, fc, q=0.707, mode='lp', block=64):
    """Biquad whose cutoff follows a curve (updated every `block` samples). Mono input."""
    fc = np.broadcast_to(np.asarray(fc, float), x.shape)
    y = np.empty_like(x)
    z = np.zeros(2)
    for i in range(0, len(x), block):
        sec = _rbj(mode, float(np.clip(fc[i], 20, SR * 0.45)), q, 0)
        b, a = sec[:3], sec[3:]
        y[i:i + block], z = lfilter(b, a, x[i:i + block], zi=z)
    return y


def sat(x, drive=2.0, bias=0.0):
    """Soft saturation (a little bias adds even harmonics, like a warm amp)."""
    y = np.tanh(drive * (x + bias)) - np.tanh(drive * bias)
    return y / (np.tanh(drive) or 1)


def exciter(x, f=3000, amt=0.3):
    """Adds harmonics above f so a body reads brighter and closer on small speakers."""
    h = bq(x, 'high', f)
    return x + bq(sat(h * 3, 2), 'high', f) * amt


def bass_harm(x, cutoff=140, lo=160, hi=900, amt=0.6):
    """Phone-speaker bass: harmonics of the low end, so the sub is felt where it can't be heard."""
    lowp = bq(x, 'low', cutoff)
    return x + bq(sat(lowp * 4, 3), 'band', (lo, hi)) * amt


# ---------------------------------------------------------------- dynamics

def follow(lvl, att, rel):
    aa, ar = np.exp(-1 / (att * SR)), np.exp(-1 / (rel * SR))
    out = np.empty_like(lvl); s = 0.0
    up = lfilter([1 - aa], [1, -aa], lvl)
    for i in range(len(lvl)):  # branchy one-pole; fine at these lengths
        v = lvl[i]; c = aa if v > s else ar
        s = c * s + (1 - c) * v; out[i] = s
    return out


def comp(x, thresh_db=-18, ratio=3, att=0.004, rel=0.12, knee=6, makeup=0.0):
    xs = stereo(x); lvl = np.max(np.abs(xs), 1)
    e = follow(lvl, att, rel); db = 20 * np.log10(e + 1e-9)
    over_ = db - thresh_db
    gr = np.where(over_ < -knee / 2, 0, np.where(over_ > knee / 2, over_ * (1 - 1 / ratio), (over_ + knee / 2) ** 2 / (2 * knee) * (1 - 1 / ratio)))
    return xs * (10 ** ((makeup - gr) / 20))[:, None]


def transient(x, attack_db=4.0, sustain_db=0.0):
    """Transient shaper: boost (or cut) the first milliseconds of every hit, independent of level."""
    xs = stereo(x); lvl = np.max(np.abs(xs), 1)
    fast = follow(lvl, 0.0005, 0.03); slow = follow(lvl, 0.012, 0.03)
    d = np.clip((fast - slow) / (fast + 1e-6), 0, 1)
    g = 10 ** ((d * attack_db + (1 - d) * sustain_db) / 20)
    return xs * g[:, None]


def multiband(x, splits=(180, 2500), thresh=(-20, -18, -22), ratio=(3, 2.5, 2), makeup=(2, 1, 2)):
    """Three-band glue: tightens the low end, levels the body, tames hiss and fizz."""
    xs = stereo(x)
    lo = bq(xs, 'low', splits[0], order=4)
    hi = bq(xs, 'high', splits[1], order=4)
    mid = xs - lo - hi
    bands = [comp(b, t, r, 0.004, 0.12, makeup=m) for b, t, r, m in zip((lo, mid, hi), thresh, ratio, makeup)]
    return sum(bands)


def true_peak_limit(x, ceil_db=-1.0, release=0.05):
    """Look-ahead limiter on the 4x oversampled signal, so inter-sample peaks stay under the ceiling."""
    xs = stereo(x)
    up = np.stack([resample_poly(xs[:, c], 4, 1) for c in range(2)], 1)
    ceil = 10 ** (ceil_db / 20)
    from scipy.ndimage import maximum_filter1d, uniform_filter1d
    mag = np.max(np.abs(up), 1)
    look = int(0.0015 * SR * 4)
    pk = maximum_filter1d(mag, 2 * look + 1)
    g = np.minimum(1, ceil / np.maximum(pk, 1e-9))
    g = 1 - follow(1 - g, 0.0001, release)  # instant down, smooth recovery
    g = np.minimum(g, uniform_filter1d(g, look))
    y = up * g[:, None]
    y = np.stack([resample_poly(y[:, c], 1, 4) for c in range(2)], 1)[:len(xs)]
    return np.clip(y, -ceil, ceil)


# ---------------------------------------------------------------- spaces

_IR = {}


def make_ir(rt=1.2, pre=0.012, damp=6000, low_rt=1.25, width=1.0, er=8, er_spread=0.035, bright=1.0, size=1.0, sd=7):
    """Stereo room impulse: early reflections, then a diffuse tail whose highs die faster than its lows."""
    r = np.random.default_rng(sd)
    n = int((rt * 1.6 + pre + er_spread) * SR)
    t = np.arange(n) / SR
    ir = np.zeros((n, 2))
    for c in range(2):
        for k in range(er):
            at = pre + r.uniform(0.002, er_spread) * size
            amp = r.uniform(0.25, 0.7) * np.exp(-at / (rt * 0.5))
            i = int(at * SR)
            ir[i, c] += amp * (1 if r.random() > 0.35 else -1)
        tail = r.standard_normal(n)
        # three bands with their own decay times
        lo = sosfilt(butter(2, 300, 'low', fs=SR, output='sos'), tail)
        hi = sosfilt(butter(2, damp, 'high', fs=SR, output='sos'), tail)
        mid = tail - lo - hi
        rts = (rt * low_rt, rt, rt * 0.45)
        d = sum(b * np.exp(-6.9 * t / rr) for b, rr in zip((lo, mid, hi * bright), rts))
        onset = np.clip((t - pre) / 0.02, 0, 1)  # the tail fades in after the first reflections
        ir[:, c] += d * onset * 0.08
    if width < 1:
        m = ir.mean(1, keepdims=True); ir = m + (ir - m) * width
    return ir / np.sqrt(np.sum(ir ** 2) / 2)


SPACES = {
    'toybox': dict(rt=0.55, pre=0.006, damp=7000, low_rt=1.0, er_spread=0.02, size=0.6),
    'playroom': dict(rt=0.9, pre=0.01, damp=6500, low_rt=1.1, er_spread=0.03),
    'hall': dict(rt=1.8, pre=0.022, damp=5200, low_rt=1.3, er_spread=0.05, size=1.4),
    'castle': dict(rt=2.4, pre=0.03, damp=4200, low_rt=1.4, er_spread=0.07, size=1.8, er=12),
    'forest': dict(rt=1.3, pre=0.015, damp=3500, low_rt=0.9, er_spread=0.06, size=1.6, er=14, bright=0.6),
    'sea': dict(rt=0.8, pre=0.04, damp=5000, low_rt=0.8, er_spread=0.09, size=2.0, er=4),
    'sky': dict(rt=2.8, pre=0.035, damp=3800, low_rt=1.2, er_spread=0.08, size=2.0, er=6, bright=0.7),
    'starship': dict(rt=1.6, pre=0.012, damp=8000, low_rt=0.9, er_spread=0.025, size=0.9, bright=1.3),
    'barn': dict(rt=1.0, pre=0.012, damp=4500, low_rt=1.2, er_spread=0.04, size=1.0, er=10),
}


def verb(x, space='playroom'):
    if space not in _IR:
        _IR[space] = make_ir(**SPACES[space])
    ir = _IR[space]
    xs = stereo(x)
    wet = np.stack([fftconvolve(xs[:, c], ir[:, c]) for c in range(2)], 1)
    return wet


# ---------------------------------------------------------------- the layer mixer

def mixdown(length, layers, space='playroom', verb_gain=1.0, predelay_layers=True):
    """layers: dicts or tuples (signal, at, gain, pan, send). The dry sum plus one shared room
    fed by each layer's send, so hits stay close and the tails share one believable space."""
    n = N(length)
    dry = np.zeros((n, 2)); send = np.zeros((n, 2))
    for lay in layers:
        if isinstance(lay, dict):
            sig, at, g, pan, s = lay['x'], lay.get('at', 0), lay.get('g', 1), lay.get('pan', 0), lay.get('send', 0.2)
        else:
            sig, at, g = lay[:3]; pan = lay[3] if len(lay) > 3 else 0.0; s = lay[4] if len(lay) > 4 else 0.2
        x = fade(stereo(sig, pan) * g, 0.0005, 0.008)
        i = N(at); e = min(n, i + len(x))
        if e <= i:
            continue
        dry[i:e] += x[:e - i]
        if s:
            send[i:e] += x[:e - i] * s
    wet = verb(send, space) * verb_gain
    out = np.zeros((max(n, len(wet)), 2)); out[:n] += dry; out[:len(wet)] += wet
    return out


def trim_tail(x, floor_db=-60):
    mag = np.max(np.abs(stereo(x)), 1)
    above = np.nonzero(mag > 10 ** (floor_db / 20) * mag.max())[0]
    end = min(len(x), (above[-1] if len(above) else len(x)) + N(0.02))
    return x[:end]


# ---------------------------------------------------------------- sound elements

def sub_drop(f0=90, f1=34, d=0.9, tau=0.35, drive=1.6):
    """The cinematic sub hit under a big impact: a falling sine, gently driven."""
    f = glide(d, [(0, f0), (0.12 * d, (f0 * f1) ** 0.5), (d, f1)])
    return sat(sine(f, ph=0) * dec(d, tau, 0.002), drive)


def kick(f0=160, f1=48, d=0.45, tau=0.12, click_amt=0.4, drive=2.5):
    f = glide(d, [(0, f0), (0.04, f1 * 1.4), (d, f1)])
    body = sat(sine(f, ph=0) * dec(d, tau, 0.0006), drive) * dec(d, tau * 1.8)
    return body + fit(bq(noise(0.01), 'high', 2500) * dec(0.01, 0.0015), len(body)) * click_amt


def crack(d=0.06, f=2200, q=0.9, tau=0.008):
    """A sharp, bright snap at the very front of a hit."""
    x = noise(d) * dec(d, tau, 0.0002)
    return bq(x, 'high', f * 0.6) + bq(x, 'band', (f, min(16000, f * 3.5))) * 0.8


def body_hit(f=180, d=0.35, tau=0.08, q=4, noise_amt=1.0):
    """The meat of a punch: a pitched thump and a short band of noise."""
    x = noise(d) * dec(d, tau * 0.6, 0.0005)
    tone = sine(glide(d, [(0, f * 1.8), (0.03, f), (d, f * 0.8)])) * dec(d, tau, 0.0008)
    return sat(tone * 1.2 + bq(x, 'band', (f * 0.8, f * 6)) * noise_amt, 1.8)


def whoosh(d=0.6, f0=500, f1=2400, f2=700, peak=0.55, q=1.4, pan=(-0.7, 0.7), air=0.4, tone=0.0):
    """Air rushing past: noise through a moving band, loudest at `peak`, panning across (Doppler-ish)."""
    t = T(d) / d
    fc = np.where(t < peak, f0 * (f1 / f0) ** (t / peak), f1 * (f2 / f1) ** ((t - peak) / (1 - peak)))
    n = noise(d, 'pink')
    body = vf(n, fc, q=q, mode='bp') + vf(n, fc * 2.2, q=q * 1.4, mode='bp') * 0.4
    e = np.where(t < peak, (t / peak) ** 2.2, np.exp(-(t - peak) / (1 - peak) * 4))
    x = body * e + bq(noise(d), 'high', 6000) * e * air * 0.15
    if tone:
        x = x + sine(fc * 0.5) * e * tone * 0.3
    p = np.interp(t, [0, peak, 1], [pan[0], (pan[0] + pan[1]) / 2, pan[1]])
    return stereo(norm(x), p)


def riser(d=1.0, f0=200, f1=2400, noise_amt=0.6, tone_amt=0.5, curve=2.0):
    """A build-up: a rising filtered noise and a rising tone, swelling to the hit."""
    t = T(d) / d
    f = f0 * (f1 / f0) ** (t ** curve)
    n = vf(noise(d, 'pink'), f * 2, q=2.5, mode='bp')
    tn = saw(f, top=8000) * 0.5 + sine(f * 0.5) * 0.5
    e = t ** 1.6
    return norm(n * noise_amt + bq(tn, 'low', 5000) * tone_amt) * e


def debris(d=1.2, density=40, lo=1500, hi=7000, decay=0.4, size=(0.003, 0.02), start=0.0, pan_spread=0.8):
    """Bits flying and settling after an impact: scattered tiny resonant ticks thinning out."""
    out = np.zeros((N(d), 2))
    for _ in range(int(density * d)):
        at = start + rng.exponential(decay)
        if at >= d - 0.03:
            continue
        g = rng.uniform(*size)
        f = rng.uniform(lo, hi)
        x = bq(noise(g + 0.01), 'band', (f * 0.8, min(16000, f * 1.6))) * dec(g + 0.01, g * 0.3)
        x = stereo(x, rng.uniform(-pan_spread, pan_spread)) * rng.uniform(0.2, 1) * np.exp(-(at - start) / (decay * 2))
        i = N(at); e = min(len(out), i + len(x)); out[i:e] += x[:e - i]
    return out


def modal(f, d, ratios, taus, amps, strike=0.002, bright=1.0, jitter=0.002):
    """A struck object: a set of decaying resonant modes excited by a short strike."""
    t = T(d)
    x = np.zeros(len(t))
    for r, ta, a in zip(ratios, taus, amps):
        fr = f * r * (1 + rng.uniform(-jitter, jitter))
        if fr > SR * 0.45:
            continue
        x += np.sin(2 * np.pi * fr * t + rng.uniform(0, 6)) * np.exp(-t / ta) * a * (bright if r > 3 else 1)
    exc = bq(noise(strike * 4), 'high', 1500) * dec(strike * 4, strike)
    return tailfade(x * np.minimum(1, t / 0.0006)) + fit(exc, len(t)) * 0.4


# measured-ish mode sets (ratios to the lowest mode)
METAL_BAR = ((1, 2.76, 5.40, 8.93, 13.34), (1.2, 0.8, 0.5, 0.3, 0.18), (1, 0.6, 0.45, 0.3, 0.2))
BLADE = ((1, 2.32, 4.25, 6.63, 9.38, 12.6), (2.2, 1.6, 1.0, 0.7, 0.45, 0.3), (1, 0.7, 0.55, 0.4, 0.3, 0.2))
GLASS = ((1, 2.32, 4.1, 6.2), (0.25, 0.14, 0.08, 0.05), (1, 0.6, 0.4, 0.25))
WOOD = ((1, 2.57, 4.4, 6.9), (0.05, 0.025, 0.012, 0.008), (1, 0.5, 0.3, 0.2))
STONE = ((1, 1.71, 2.53, 3.62, 4.9), (0.06, 0.04, 0.03, 0.02, 0.015), (1, 0.8, 0.6, 0.4, 0.3))
PUMPKIN = ((1, 1.58, 2.24, 3.1), (0.07, 0.04, 0.025, 0.015), (1, 0.6, 0.35, 0.2))


def scrape(d, f0, f1, q=10, grit=0.5):
    """Metal on metal or stone: a narrow band sliding, with stick-slip grit."""
    f = glide(d, [(0, f0), (d, f1)])
    n = noise(d)
    s = vf(n, f, q=q, mode='bp') + vf(n, f * 2.13, q=q, mode='bp') * 0.5
    stick = 1 + grit * np.sign(np.sin(2 * np.pi * np.cumsum(70 + 40 * rng.random(N(d))) / SR))
    return norm(s * stick)


def grit(d, density=300, lo=800, hi=5000, decay=None):
    """Gravel or crumbling stone: dense random clicks through a wide band."""
    out = np.zeros(N(d))
    k = int(density * d)
    idx = rng.integers(0, N(d), k)
    if decay:
        keep = rng.random(k) < np.exp(-idx / SR / decay)
        idx = idx[keep]
    out[idx] = rng.uniform(-1, 1, len(idx))
    return bq(out, 'band', (lo, hi))


def bubbles(d, count, lo=300, hi=1200, rise=2.4, blen=(0.02, 0.06), start=0.0):
    """Gas popping up through liquid: short rising sine blips (Minnaert resonances)."""
    out = np.zeros((N(d), 2))
    for _ in range(count):
        at = rng.uniform(start, max(start + 0.01, d - 0.08))
        bl = rng.uniform(*blen)
        f0 = rng.uniform(lo, hi)
        b = sine(glide(bl, [(0, f0), (bl, f0 * rise)])) * dec(bl, bl * 0.35, 0.001)
        b = stereo(b, rng.uniform(-0.6, 0.6)) * rng.uniform(0.3, 1)
        i = N(at); e = min(len(out), i + len(b)); out[i:e] += b[:e - i]
    return out


def sparkle(d, density=40, lo=3500, hi=9500, grow=0.0, tau=0.06):
    """Glints of tiny bells scattered across the stereo field."""
    out = np.zeros((N(d), 2))
    for _ in range(int(density * d)):
        at = d * rng.uniform() ** (1 / (1 + grow))
        f = rng.uniform(lo, hi)
        g = modal(f, 0.25, (1, 2.76, 5.4), (tau, tau * 0.5, tau * 0.25), (1, 0.4, 0.2)) * rng.uniform(0.2, 1)
        g = stereo(g, rng.uniform(-0.9, 0.9))
        i = N(at); e = min(len(out), i + len(g)); out[i:e] += g[:e - i]
    return out


def water_body(d, peak=0.3, lo=300, hi=3000):
    """The roar of a breaking wave: pink noise shaped into a surge with gurgle and foam."""
    t = T(d) / d
    n = noise(d, 'pink')
    surge = np.where(t < peak, (t / peak) ** 1.5, np.exp(-(t - peak) / (1 - peak) * 3))
    fc = np.where(t < peak, lo + (hi - lo) * (t / peak), hi * np.exp(-(t - peak) * 1.6))
    roar = vf(n, fc, q=0.8, mode='lp')
    foam = bq(noise(d), 'high', 3500) * surge ** 1.5 * 0.3
    gurgle = vf(noise(d), 600 + 400 * np.sin(2 * np.pi * np.cumsum(3 + 5 * rng.random(N(d))) / SR), q=6, mode='bp') * surge * 0.5
    return tailfade(norm(roar * surge + foam + gurgle), 0.25)


def splash(d=0.9, size=1.0):
    """Something hitting water: a slap, a crown of spray, then droplets and bubbles."""
    slap = over(crack(0.05, 1200 / size, tau=0.01) * 0.7, body_hit(140 / size, 0.2, 0.05) * 0.6)
    spray = bq(noise(d), 'band', (1500, 9000)) * env(d, [(0, 0), (0.01, 1), (0.12, 0.6), (d, 0)], 'exp')
    drops = debris(d, 70 * size, 1800, 6000, 0.25, (0.004, 0.012), start=0.08)
    bub = bubbles(d, int(14 * size), 350, 1200, start=0.1)
    return over(stereo(slap), stereo(spray * 0.5), drops * 0.6, bub * 0.35)


def voice(f0, d, formants, q=(6, 8, 10), g=(1.0, 0.7, 0.35), breath=0.1, growl=0.0, growl_hz=35, vib=(5.5, 0.012),
          jitter=0.008, shimmer=0.05, sub=0.0, rough=0.0):
    """A creature or cartoon voice: a glottal pulse train with jitter and shimmer, breath noise,
    sub-harmonic growl, shaped by moving formants. formants: list of arrays or numbers (Hz)."""
    n = N(d)
    f0 = np.broadcast_to(np.asarray(f0, float), (n,)).copy()
    t = T(d)
    wob = 1 + vib[1] * np.sin(2 * np.pi * vib[0] * t + rng.uniform(0, 6))
    jit = 1 + jitter * np.interp(np.arange(n), np.linspace(0, n, max(3, int(d * 40))), rng.standard_normal(max(3, int(d * 40))))
    f = f0 * wob * jit
    ph = np.cumsum(f) / SR
    # Rosenberg-like glottal pulse: smooth opening, quick closing
    frac = np.mod(ph, 1.0)
    pulse = np.where(frac < 0.6, 0.5 * (1 - np.cos(np.pi * frac / 0.6)), np.cos(np.pi * (frac - 0.6) / 0.8))
    pulse = np.where(frac < 1.0, pulse, 0)
    src = np.diff(np.concatenate([[0], pulse]))  # glottal flow derivative
    src = src / (np.max(np.abs(src)) + 1e-9)
    src *= 1 + shimmer * np.interp(np.arange(n), np.linspace(0, n, max(3, int(d * 30))), rng.standard_normal(max(3, int(d * 30))))
    if sub:
        src = src + sub * np.sin(np.pi * ph) * np.abs(src)
    if growl:
        src = src * (1 + growl * np.sin(2 * np.pi * np.cumsum(growl_hz * (1 + 0.2 * rng.standard_normal(n).cumsum() / np.sqrt(n))) / SR))
    if rough:
        src = src * (1 + rough * bq(rng.standard_normal(n), 'low', 120) * 3)
    x = src + noise(d) * breath
    out = np.zeros(n)
    for fc, qq, gg in zip(formants, q, g):
        fc = np.broadcast_to(np.asarray(fc, float), (n,))
        out += gg * vf(x, fc, q=qq, mode='bp')
    return norm(out)


VOWELS = {
    'aa': (780, 1180, 2600), 'ah': (700, 1220, 2600), 'oo': (360, 820, 2300), 'oh': (520, 900, 2450),
    'ee': (330, 2250, 3000), 'ih': (430, 1950, 2700), 'eh': (600, 1800, 2650), 'uh': (620, 1180, 2500),
    'aw': (640, 980, 2500), 'or': (480, 760, 2400),
}


def vowels(d, seq, scale=1.0):
    """Formant tracks through a sequence of (time, vowel) points, scaled for creature size."""
    out = []
    for k in range(3):
        pts = [(t, VOWELS[v][k] * scale) for t, v in seq]
        out.append(glide(d, pts))
    return out


# ---------------------------------------------------------------- mastering and output

def lufs(path):
    r = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af', 'ebur128=peak=true', '-f', 'null', '-'],
                       capture_output=True, text=True).stderr
    i = re.findall(r'I:\s+(-?[\d.]+) LUFS', r)
    tp = re.findall(r'Peak:\s+(-?[\d.]+) dBFS', r)
    return float(i[-1]) if i else None, float(tp[-1]) if tp else None


def lufs_arr(x):
    tmp = '/tmp/_lufs_probe.wav'
    _wav(tmp, x)
    v = lufs(tmp); os.unlink(tmp)
    return v


def _wav(path, x):
    import wave
    xs = np.clip(stereo(x), -1, 1)
    with wave.open(path, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((xs * 32767).astype('<i2').tobytes())


def master(x, target=-12.0, ceil=-1.4, punch=3.0, bands=True, width=1.0, hp=30, tail=0.05):
    """HPF, multiband glue, transient punch, width check, loudness to target, true-peak limit."""
    xs = bq(stereo(x), 'high', hp, order=2)
    if bands:
        xs = multiband(xs)
    if punch:
        xs = transient(xs, attack_db=punch)
    if width != 1.0:
        m = xs.mean(1, keepdims=True); xs = m + (xs - m) * width
    xs = norm(xs, 0.9)
    for _ in range(6):  # loudness by measurement, limiting after each gain step
        L, _tp = lufs_arr(xs)
        if L is None or abs(L - target) < 0.3:
            break
        xs = true_peak_limit(xs * 10 ** ((target - L) / 20), ceil)
    xs = true_peak_limit(xs, ceil)
    xs = trim_tail(xs, -58)
    return fade(xs, 0.0003, tail)


def write_mp3(path, x, kbps='128k'):
    tmp = path + '.wav'
    xs = fit(stereo(x), max(len(x), N(0.25)))
    _wav(tmp, xs)
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', tmp, '-codec:a', 'libmp3lame', '-b:a', kbps, path], check=True)
    os.unlink(tmp)


def write_ogg(path, x, q=6):
    tmp = path + '.wav'
    _wav(tmp, fit(stereo(x), max(len(x), N(0.25))))
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', tmp, '-codec:a', 'libvorbis', '-q:a', str(q), path], check=True)
    os.unlink(tmp)
