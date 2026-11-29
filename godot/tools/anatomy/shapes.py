# Per-toy shape changes for rebuild.py. Each fn(P, Wd, names, args) -> new P (metres, Y up,
# toy faces +X). Wd = per-vertex bone weights of the original. Smooth falloffs only.
import numpy as np

def _ss(x):
    x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)

def _w(Wd, names, bone):
    return Wd[:, names.index(bone)] if bone in names else np.zeros(len(Wd))

def flare(P, Wd, names, a):
    """Widen a skirt/dress: radial scale in XZ about (cx, cz), growing from y_top down to y_hem.
    Only body-weighted verts move (arms and anything they hold stay)."""
    P = P.copy()
    t = _ss((a['y_top'] - P[:, 1]) / (a['y_top'] - a['y_hem']))
    k = 1 + a['amt'] * t * _w(Wd, names, a.get('bone', 'body')) ** 4
    c = np.array([a.get('cx', 0.0), a.get('cz', 0.0)])
    if 'r_in' in a:  # legs and anything else well inside the skirt stay put
        r = np.linalg.norm(P[:, [0, 2]] - c, axis=1)
        k = 1 + (k - 1) * _ss((r - a['r_in']) / (a['r_full'] - a['r_in']))
    P[:, [0, 2]] = c + (P[:, [0, 2]] - c) * k[:, None]
    return P

def grow(P, Wd, names, a):
    """Scale a region about a centre point, faded in over y_from..y_full (above) by height,
    optionally limited to one bone's weight."""
    P = P.copy()
    if a['y_full'] >= a['y_from']:
        t = _ss((P[:, 1] - a['y_from']) / (a['y_full'] - a['y_from']))
    else:
        t = _ss((a['y_from'] - P[:, 1]) / (a['y_from'] - a['y_full']))
    if 'bone' in a:
        t = t * _w(Wd, names, a['bone']) ** a.get('bone_pow', 1)
    if 'side_z' in a:  # only one side of the body (legs): +1 or -1, faded over 4 cm at the middle
        t = t * _ss(P[:, 2] * a['side_z'] / 0.04)
    if 'y_stop' in a:  # fade back out above y_stop over y_stop_fall
        t = t * _ss((a['y_stop'] - P[:, 1]) / a.get('y_stop_fall', 0.08))
    s = np.array(a['scale'], float)
    c = np.array(a['centre'], float)
    P = P + ((c + (P - c) * s) - P) * t[:, None]
    return P

def twist(P, Wd, names, a):
    """Twist about a vertical axis (cx, cz): angle deg*(y_hold - y)/(y_hold - y_base) below y_hold,
    zero above (so the face stays put). Optional bone mask (default body+chest, arms follow theirs)."""
    P = P.copy()
    def tt(y):
        t = np.clip((a['y_hold'] - y) / (a['y_hold'] - a.get('y_base', 0.0)), 0, 1)
        return _ss(t) if a.get('ease', True) else t
    t = tt(P[:, 1])
    for b, py in a.get('rigid', {}).items():  # limbs turn as one piece, by the angle at their joint
        w = _w(Wd, names, b)
        t = t * (1 - w) + tt(np.array([py]))[0] * w
    ang = np.radians(a['deg']) * t
    c = np.array([a.get('cx', 0.0), a.get('cz', 0.0)])
    d = P[:, [0, 2]] - c
    ca, sa = np.cos(ang), np.sin(ang)
    P[:, 0] = c[0] + d[:, 0] * ca - d[:, 1] * sa
    P[:, 2] = c[1] + d[:, 0] * sa + d[:, 1] * ca
    return P

def taper(P, Wd, names, a):
    """Radial XZ scale that runs from s_low at y_low to s_high at y_high (smooth), about (cx, cz).
    Limited to verts whose weight on the listed bones is high (arms keep their shape)."""
    P = P.copy()
    t = _ss((P[:, 1] - a['y_low']) / (a['y_high'] - a['y_low']))
    s = a['s_low'] + (a['s_high'] - a['s_low']) * t
    m = sum(_w(Wd, names, b) for b in a.get('bones', ['body', 'chest']))
    m = np.clip(m, 0, 1) ** a.get('pow', 2)
    k = 1 + (s - 1) * m
    c = np.array([a.get('cx', 0.0), a.get('cz', 0.0)])
    P[:, [0, 2]] = c + (P[:, [0, 2]] - c) * k[:, None]
    return P

def lobes(P, Wd, names, a):
    """Split a flared base into separate roots: radial scale 1 + amt*cos(n*(theta - phase)) shaped
    so the gaps pull in and the roots push out, strongest at the floor, gone by y_top."""
    P = P.copy()
    c = np.array([a.get('cx', 0.0), a.get('cz', 0.0)])
    d = P[:, [0, 2]] - c
    th = np.arctan2(d[:, 1], d[:, 0])
    wave = np.cos(a['n'] * (th - np.radians(a.get('phase', 0.0))))
    wave = np.sign(wave) * np.abs(wave) ** a.get('sharp', 0.6)
    t = _ss((a['y_top'] - P[:, 1]) / (a['y_top'] - a.get('y_floor', 0.0)))
    r = np.linalg.norm(d, axis=1)
    rin = _ss((r - a.get('r_in', 0.0)) / max(1e-6, a.get('r_full', 0.01) - a.get('r_in', 0.0)))
    k = 1 + (a['out'] * np.clip(wave, 0, 1) - a['in'] * np.clip(-wave, 0, 1)) * t * rin
    P[:, [0, 2]] = c + d * k[:, None]
    if a.get('lift', 0) > 0:  # gaps between roots rise a little, roots stay on the floor
        P[:, 1] += a['lift'] * np.clip(-wave, 0, 1) * t * rin * (P[:, 1] < a['y_top'])
    return P

def knuckles(P, Wd, names, a):
    """Bulges along a limb: for verts on `bone`, distance s along the axis pivot->tip gives
    k = 1 + amt*bump(s) (bumps every `step` from s0), scaled radially about the axis."""
    P = P.copy()
    w = _w(Wd, names, a['bone']) ** 2
    p0 = np.array(a['p0'], float); p1 = np.array(a['p1'], float)
    ax = p1 - p0; L = np.linalg.norm(ax); ax /= L
    s = (P - p0) @ ax
    foot = p0 + s[:, None] * ax
    ph = (s - a.get('s0', 0.0)) / a['step']
    bump = np.cos(np.pi * 2 * ph) * 0.5 + 0.5
    bump = bump ** a.get('sharp', 4)
    inside = (s > a.get('s0', 0.0) - a['step'] * 0.25) & (s < L)
    k = 1 + a['amt'] * bump * w * inside
    P = foot + (P - foot) * k[:, None]
    return P
