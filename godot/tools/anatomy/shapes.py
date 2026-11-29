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
        t = t * _w(Wd, names, a['bone'])
    s = np.array(a['scale'], float)
    c = np.array(a['centre'], float)
    P = P + ((c + (P - c) * s) - P) * t[:, None]
    return P
