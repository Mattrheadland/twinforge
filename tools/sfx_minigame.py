"""Sound effects for the board's mini games (star catch, balloon count, cup shuffle).

Built the same way as tools/sfx_design.py (and with its building blocks): a clear transient, a body
that carries on a phone speaker, sparkle or air on top, then a short room and the same mastering.
Everything is synthesised here, so the game owns it outright. Runs with or without scipy.

  python tools/sfx_minigame.py <out dir> [names...]

Writes twinkle, squeak, slide, tock and whistle (mp3). Sources and licences: docs/ASSET_RIGHTS.md.
"""
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfx_numpy_shim
sfx_numpy_shim.install()
import sfx_design as D
from sfx_design import SR, T, dec, sweep, osc, noise, filt, svf, sat, over, wide, mix, bell, mallet, click, sparkle, master, write

D.rng = np.random.default_rng(20261201)


def snd_twinkle():
    """A star appears: a soft, high glass 'ting-ting' with a few glints. Quiet by design (it repeats)."""
    a = bell(2093.0, 0.5, ratio=2.76, index=1.2, tau=0.14, itau=0.03)
    b = bell(3135.96, 0.6, ratio=2.0, index=0.8, tau=0.18, itau=0.03)
    sp = sparkle(0.35, density=30, lo=6500, hi=11500)
    x = mix(0.75, (a, 0, 0.55, -0.2), (b, 0.06, 0.5, 0.2), (wide(sp, 0.008, 0.9), 0.04, 0.22))
    return master(x, tail=0.15, verb=dict(decay=0.9, mix=0.28, damp=9000), comp=False)


def snd_squeak():
    """A balloon bobs into place: a short rubbery squeak that bends up, with a little wobble."""
    d = 0.24
    t = T(d)
    f = sweep(520, 980, d, curve=1.6) * (1 + 0.035 * np.sin(2 * np.pi * 28 * t))
    tone = osc(f, 'saw', d=d)
    tone = svf(tone, f * 2.2, q=2.2, mode='bp') * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 0.7
    rub = filt(noise(d), 'band', (1500, 4500)) * np.sin(np.pi * t / d) ** 2 * 0.12
    body = osc(f * 0.5, d=d) * np.sin(np.pi * t / d) * 0.35
    x = filt(mix(0.3, (tone, 0, 0.8), (rub, 0, 0.6), (body, 0, 0.5)), 'low', 4500)
    return master(x, tail=0.04, verb=dict(decay=0.3, mix=0.08, damp=6000), comp=False)


def snd_slide():
    """A cup slides across the table: a soft plastic-on-wood rub that swells and settles, with air."""
    d = 0.5
    t = np.linspace(0, 1, int(d * SR))
    env = np.sin(np.pi * np.clip(t * 1.05, 0, 1)) ** 1.5
    rub = svf(noise(d, 'pink'), 700 + 900 * env, q=1.4, mode='bp') * env
    grain = filt(noise(d), 'band', (2500, 6000)) * env ** 2 * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 37 * t * d)))
    hum = osc(sweep(180, 230, d), 'tri', d=d) * env * 0.25
    m = D.norm(rub) + D.norm(grain) * 0.25 + hum
    pan = t * 1.2 - 0.6
    a = (pan + 1) * np.pi / 4
    x = np.stack([m * np.cos(a), m * np.sin(a)], 1) * np.sqrt(2)
    return master(x, tail=0.06, verb=dict(decay=0.35, mix=0.1, damp=5000), comp=False)


def snd_tock():
    """A cup sets down: a hollow plastic 'tock' with a light table knock under it."""
    d = 0.3
    shell = D.norm(svf(D.fit(click(0.003, 400) * 8, int(d * SR)), 820, q=9, mode='bp')) * dec(d, 0.05)
    ring = osc(sweep(1240, 1180, d), d=d) * dec(d, 0.03, 0.0005) * 0.35
    knock = D.thump(180, 120, 0.18, 0.03, drive=2.0, glide=0.03)
    x = mix(0.35, (shell, 0, 0.8), (ring, 0, 0.5), (knock, 0, 0.55), (click(0.003, 3000), 0, 0.15))
    return master(x, tail=0.05, verb=dict(decay=0.3, mix=0.1, damp=6000), comp=False)


def snd_whistle():
    """Time's up: a friendly toy whistle 'tweet-tweeet' with a pea trill, never a harsh referee blast."""
    def tweet(dd, f0, f1):
        t = T(dd)
        f = sweep(f0, f1, dd, curve=2.0)
        trill = 1 + 0.5 * (0.5 + 0.5 * np.sin(2 * np.pi * 31 * t))
        env = np.minimum(1, t / 0.015) * np.minimum(1, (dd - t) / 0.04)
        tone = (osc(f, d=dd) + 0.25 * osc(f * 2, d=dd) + 0.08 * osc(f * 3, d=dd)) * env * trill / 1.8
        breath = filt(noise(dd), 'band', (3000, 9000)) * env * 0.08
        return tone + breath
    x = mix(0.9, (tweet(0.14, 2200, 2500), 0, 0.6, -0.15), (tweet(0.42, 2300, 2650), 0.2, 0.65, 0.15))
    x = filt(x, 'low', 9000)
    return master(x, tail=0.15, verb=dict(decay=0.5, mix=0.14, damp=7000), comp=False)


# levels set against the shipped effects (gem, pop, whoosh) so none jumps out of the mix
LEVEL = {'twinkle': 0.42, 'squeak': 0.6, 'slide': 0.6, 'tock': 1.0, 'whistle': 0.36}

SOUNDS = {'twinkle': snd_twinkle, 'squeak': snd_squeak, 'slide': snd_slide, 'tock': snd_tock, 'whistle': snd_whistle}


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    only = set(sys.argv[2:])
    for name, fn in SOUNDS.items():
        if only and name not in only:
            continue
        x = fn() * LEVEL[name]
        path = os.path.join(out, name + '.mp3')
        write(path, x, '80k')
        print(f'{name:<8} {len(x) / SR:4.2f}s {os.path.getsize(path) // 1024} KB', flush=True)


if __name__ == '__main__':
    main()
