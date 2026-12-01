"""Stands in for the few scipy functions tools/sfx_design.py uses, written with numpy only.

Lets the sound designer run on a machine without scipy. Same maths: Butterworth filters by the
bilinear transform (as scipy.signal.butter), second-order sections run in direct form II
transposed (as sosfilt), FFT convolution, and a running maximum. Import it before sfx_design:

  import sfx_numpy_shim; sfx_numpy_shim.install()
"""
import sys, types
import numpy as np


def _buttap(n):
    k = np.arange(-n + 1, n, 2)
    return np.array([]), -np.exp(1j * np.pi * k / (2 * n)), 1.0


def _bilinear(z, p, k, fs):
    fs2 = 2.0 * fs
    deg = len(p) - len(z)
    zz = (fs2 + z) / (fs2 - z)
    pz = (fs2 + p) / (fs2 - p)
    zz = np.append(zz, -np.ones(deg))
    kz = k * np.real(np.prod(fs2 - z) / np.prod(fs2 - p))
    return zz, pz, kz


def _zpk2sos(z, p, k):
    """Pair each pole with its conjugate (and real poles together) into biquads."""
    p = list(p); z = list(z)
    secs = []
    poles = sorted(p, key=lambda c: (abs(c.imag) < 1e-12, -abs(c)))
    used = [False] * len(poles)
    pairs = []
    for i, a in enumerate(poles):
        if used[i]:
            continue
        used[i] = True
        if abs(a.imag) > 1e-12:
            j = min((j for j in range(len(poles)) if not used[j]), key=lambda j: abs(poles[j] - np.conj(a)))
            used[j] = True
            pairs.append([a, poles[j]])
        else:
            j = next((j for j in range(len(poles)) if not used[j] and abs(poles[j].imag) < 1e-12), None)
            if j is not None:
                used[j] = True
                pairs.append([a, poles[j]])
            else:
                pairs.append([a])
    zs = sorted(z, key=lambda c: c.real)
    for n, pp in enumerate(pairs):
        zz = [zs.pop() for _ in range(len(pp)) if zs]
        b = np.real(np.poly(zz)) if zz else np.array([1.0])
        a = np.real(np.poly(pp))
        b = np.pad(b, (0, 3 - len(b))); a = np.pad(a, (0, 3 - len(a)))
        secs.append(np.concatenate([b, a]))
    sos = np.array(secs)
    sos[0, :3] *= k
    return sos


def butter(N, Wn, btype='low', fs=2.0, output='sos'):
    assert output == 'sos'
    z, p, k = _buttap(N)
    warp = lambda f: 2 * fs * np.tan(np.pi * f / fs)
    if btype in ('low', 'lowpass'):
        wo = warp(Wn); p = p * wo; k = k * wo ** N
    elif btype in ('high', 'highpass'):
        wo = warp(Wn)
        k = k * np.real(1 / np.prod(-p))
        p = wo / p
        z = np.zeros(N, complex)
    elif btype in ('band', 'bandpass'):
        w1, w2 = warp(Wn[0]), warp(Wn[1])
        bw = w2 - w1; wo = np.sqrt(w1 * w2)
        pl = p * bw / 2
        root = np.sqrt(pl ** 2 - wo ** 2 + 0j)
        p = np.concatenate([pl + root, pl - root])
        z = np.zeros(N, complex)
        k = k * bw ** N
    else:
        raise ValueError(btype)
    return _zpk2sos(*_bilinear(z, p, k, fs))


def sosfilt(sos, x):
    y = np.asarray(x, float).copy()
    for b0, b1, b2, a0, a1, a2 in sos:
        b0, b1, b2, a1, a2 = b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0
        out = np.empty_like(y); s1 = s2 = 0.0
        for i, v in enumerate(y.tolist()):
            o = b0 * v + s1
            s1 = b1 * v - a1 * o + s2
            s2 = b2 * v - a2 * o
            out[i] = o
        y = out
    return y


def fftconvolve(a, b):
    n = len(a) + len(b) - 1
    m = 1 << (n - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(a, m) * np.fft.rfft(b, m), m)[:n]


def maximum_filter1d(x, size):
    h = size // 2
    xp = np.pad(x, (h, size - 1 - h), mode='reflect')
    return np.lib.stride_tricks.sliding_window_view(xp, size).max(1)


def install():
    try:
        import scipy.signal  # noqa: F401  the real thing wins when it is there
        return
    except ImportError:
        pass
    sp = types.ModuleType('scipy'); sig = types.ModuleType('scipy.signal'); nd = types.ModuleType('scipy.ndimage')
    sig.butter, sig.sosfilt, sig.fftconvolve = butter, sosfilt, fftconvolve
    nd.maximum_filter1d = maximum_filter1d
    sp.signal, sp.ndimage = sig, nd
    sys.modules.update({'scipy': sp, 'scipy.signal': sig, 'scipy.ndimage': nd})
