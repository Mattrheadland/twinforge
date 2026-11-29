"""Designs the character move sounds: every toy's special move, the toy move sounds that were still
synthesized beeps, and the minions' specials. Built the same way as tools/sfx_design.py (and with its
building blocks): a transient so it reads at once, a body that carries on a phone speaker, a sub or
sparkle layer, a short room and a limiter. Creature voices (roar, howl, bark, squawk, baa, croak,
giggle) come from a voice model made here: a buzzing source shaped by vowel formants, with breath,
vibrato and growl. No outside recordings are used, so the game owns every one of these outright.
No real song or film sound is copied: the fish's toy tune is an original melody, and Commander
Payne has no breathing and no beam-sword hum (docs/lore/commander-payne.md).

  python tools/sfx_moves.py public/sfx [name ...]

Writes one mp3 per sound. Which game event plays which file: src/audio/recorded.js (MOVE_SAMPLES).
Sources and licences: docs/ASSET_RIGHTS.md (SFX-moves).
"""
import os, subprocess, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfx_design as D
from sfx_design import (SR, T, dec, sweep, osc, noise, filt, svf, sat, fit, over, norm, st, wide, mix,
                        master, bell, mallet, tailfade, click, thump, harmonics, sparkle, unison, whoosh_core,
                        write)

rng = np.random.default_rng(20261129)
D.rng = rng  # the shared building blocks draw from this run's seed too

# ---------------------------------------------------------------- helpers for this set

def N(d):
    return int(d * SR)

def env_pts(d, pts):
    """Breakpoint envelope: pts = [(time, level), ...]."""
    t = T(d)
    xs, ys = zip(*pts)
    return np.interp(t, xs, ys)

def curve(d, pts):
    """Breakpoint curve for a pitch or a filter cutoff, glided in log space so it bends like a voice."""
    t = T(d)
    xs, ys = zip(*pts)
    return np.exp(np.interp(t, xs, np.log(ys)))

def smooth_noise(d, rate=8.0, amt=1.0):
    n = N(d)
    k = max(2, int(d * rate) + 2)
    return np.interp(np.arange(n), np.linspace(0, n, k), rng.uniform(-1, 1, k)) * amt

def vowel(name):
    """Formant centres for a few vowels (cartoon-voice values, a little brighter than speech)."""
    return {
        'aa': (780, 1180, 2600), 'ah': (700, 1220, 2600), 'oo': (360, 820, 2300), 'oh': (520, 900, 2450),
        'ee': (330, 2250, 3000), 'ih': (430, 1950, 2700), 'eh': (600, 1800, 2650), 'uh': (620, 1180, 2500),
    }[name]

def morph(d, a, b, at0=0.0, at1=1.0):
    """Formant tracks gliding from vowel a to vowel b between fractions at0 and at1 of the sound."""
    va, vb = vowel(a), vowel(b)
    t = np.clip((T(d) / d - at0) / max(1e-6, at1 - at0), 0, 1)
    t = t * t * (3 - 2 * t)
    return [fa * (fb / fa) ** t for fa, fb in zip(va, vb)]

def voice(f0, d, F, Q=(5, 7, 9), G=(1.0, 0.7, 0.35), breath=0.12, growl=0.0, growl_hz=38, sub=0.0,
          vib=(5.5, 0.012), jitter=0.006, rough=0.0):
    """A creature or cartoon voice: buzzing source (band-limited saw at f0) plus breath, through formants."""
    d = float(d)
    n = N(d)
    f0 = np.broadcast_to(np.asarray(f0, float), (n,)).copy()
    t = T(d)
    f = f0 * (1 + vib[1] * np.sin(2 * np.pi * vib[0] * t + rng.uniform(0, 6)) + smooth_noise(d, 14, jitter))
    src = osc(f, 'saw')
    if sub:
        src = src + sub * osc(f / 2, 'saw')
    if rough:  # irregular vocal-fold buzz for squawks and growls
        src = src * (1 + rough * smooth_noise(d, 90, 1.0))
    if growl:
        src = src * (1 + growl * np.sin(2 * np.pi * np.cumsum(growl_hz + 9 * smooth_noise(d, 6)) / SR))
    x = src + noise(d) * breath
    if not isinstance(F, (list, tuple)):
        F = [F]
    out = np.zeros(n)
    for fc, q, g in zip(F, Q, G):
        out += g * norm(svf(x, fc, q=q, mode='bp'))
    return norm(out)

def creak(d, rate_pts, res=(520, 1150), q=(14, 11)):
    """Wood creak: stick-slip pulses at a wandering rate, rung through two wooden body resonances."""
    n = N(d)
    rate = np.interp(np.arange(n), np.linspace(0, n, len(rate_pts)), rate_pts)
    ph = np.cumsum(rate) / SR
    pulses = np.zeros(n)
    idx = np.nonzero(np.diff(np.floor(ph)) > 0)[0]
    pulses[idx] = rng.uniform(0.5, 1.0, len(idx))
    pulses = pulses + noise(d) * 0.02
    body = sum(norm(svf(pulses, f, q=qq, mode='bp')) * (1 / (i + 1)) for i, (f, qq) in enumerate(zip(res, q)))
    return norm(body)

def grains(d, density, lo, hi, gd=0.004, decay=None, start=0.0):
    """Scattered tiny clicks (gravel, straw, crackle). decay: seconds for the density to fall away."""
    out = np.zeros(N(d))
    for _ in range(int(density * d)):
        at = rng.uniform(start, d)
        if decay and rng.random() > np.exp(-(at - start) / decay):
            continue
        g = filt(noise(gd), 'band', (lo, hi)) * dec(gd, gd / 4) * rng.uniform(0.2, 1)
        i = N(at); e = min(len(out), i + len(g)); out[i:e] += g[: e - i]
    return out

def bubbles(d, count, lo=250, hi=900, ratio=2.6, blen=(0.025, 0.06), start=0.0):
    """Bubble blips: short sine chirps that rise fast, like gas popping up through liquid."""
    out = np.zeros(N(d))
    for _ in range(count):
        at = rng.uniform(start, d - 0.07)
        bl = rng.uniform(*blen)
        f0 = rng.uniform(lo, hi)
        b = osc(sweep(f0, f0 * ratio, bl, curve=2.5), d=bl) * dec(bl, bl * 0.45, 0.002) * rng.uniform(0.3, 1)
        i = N(at); e = min(len(out), i + len(b)); out[i:e] += b[: e - i]
    return out

def metal(f, d, parts=((1, 0.7, 1.0), (2.76, 0.45, 0.6), (5.4, 0.25, 0.4), (8.93, 0.12, 0.25)), tau=1.0):
    """Ringing metal bar or blade: inharmonic partials, the high ones dying first."""
    return tailfade(sum(np.sin(2 * np.pi * f * r * T(d) + rng.uniform(0, 6)) * dec(d, tt * tau) * a for r, tt, a in parts))

def scrape(d, f0, f1, q=8):
    """Metal scrape: noise through a narrow band that slides."""
    return svf(noise(d), sweep(f0, f1, d), q=q, mode='bp')

def gust_wind(d, lo=400, hi=1200, q=4, rate=1.5):
    fc = lo + (hi - lo) * (0.5 + 0.5 * smooth_noise(d, rate))
    return svf(noise(d, 'pink'), fc, q=q, mode='bp')

def squeak(d, pts, q=9):
    """Squeaky rubber toy: a breathy whistle through a narrow resonance that bends with the squeeze."""
    f = curve(d, pts)
    tone = osc(f, d=d) + 0.25 * osc(f * 2, d=d)
    air = svf(noise(d), f, q=q, mode='bp')
    return norm(tone * 0.7 + norm(air) * 0.5) * env_pts(d, [(0, 0), (0.01, 1), (d * 0.7, 0.8), (d, 0)])

def toy_note(f, d, bright=1.0):
    """A note from a cheap toy speaker: buzzy square-ish wave, thin low end, a little rattle."""
    x = osc(f, 'saw', d=d) * 0.6 + np.sign(osc(f, d=d)) * 0.35
    x = filt(filt(x, 'high', 450), 'low', 3200 * bright)
    return x * env_pts(d, [(0, 0), (0.006, 1), (d * 0.5, 0.7), (d, 0)])

def splash_body(d, big=1.0):
    burst = svf(noise(d), sweep(6000, 900, d, curve=1.6), q=0.7, mode='lp') * dec(d, 0.07 * big, 0.002)
    plop = osc(sweep(260, 900, 0.07, curve=3), d=0.07) * dec(0.07, 0.03, 0.002)
    drops = bubbles(d, int(10 * big), lo=1200, hi=2800, ratio=1.8, blen=(0.012, 0.03), start=0.03)
    return burst, plop, drops

# ---------------------------------------------------------------- the toys' specials

def snd_rex_roar():
    """Battle Rex: a big toy-dinosaur roar as the back cannon clunks into place."""
    d = 1.15
    f0 = curve(d, [(0, 80), (0.12, 128), (0.55, 118), (0.85, 104), (1.15, 66)])
    F = [f * 0.82 for f in morph(d, 'aa', 'ah')]
    v = voice(f0, d, F, Q=(4, 5, 7), breath=0.5, growl=0.55, growl_hz=34, sub=0.6, rough=0.35, vib=(4.5, 0.02))
    v = sat(v * env_pts(d, [(0, 0), (0.06, 1), (0.8, 0.85), (1.15, 0)]) * 2.2, 2.5)
    roarair = svf(noise(d, 'pink'), curve(d, [(0, 900), (0.2, 1600), (1.15, 700)]), q=1.2) * env_pts(d, [(0, 0), (0.08, 1), (0.9, 0.6), (1.15, 0)])
    chest = thump(95, 45, 0.5, 0.12, drive=3)
    clank = metal(310, 0.5, tau=0.35) * dec(0.5, 0.2, 0.001)
    whirr = osc(sweep(170, 430, 0.32), 'saw', d=0.32) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 60 * T(0.32))))
    whirr = filt(whirr, 'band', (600, 2400)) * env_pts(0.32, [(0, 0), (0.05, 1), (0.28, 1), (0.32, 0)])
    x = mix(d + 0.3, (v, 0, 0.9), (roarair, 0, 0.35), (chest, 0, 0.7), (harmonics(chest), 0, 0.6),
            (whirr, 0.04, 0.22, 0.3), (click(0.004, 2500), 0.36, 0.5, 0.3), (clank, 0.36, 0.35, 0.3))
    return master(x, tail=0.2, verb=dict(decay=1.1, mix=0.2, damp=4000))

def snd_rex_cannon():
    """Rex Cannon firing: a crack, a deep THOOM, a beam zapping out and electric crackle."""
    d = 1.7
    crack = over(filt(noise(0.04), 'high', 2200) * dec(0.04, 0.008), click(0.004, 1800))
    thoom = thump(150, 38, d, 0.28, drive=4.5, glide=0.14)
    zap = unison(sweep(2600, 260, 0.45, curve=1.6), 0.45, voices=5, cents=22)
    zap = svf(zap, sweep(8000, 900, 0.45), q=1.4, mode='lp') * dec(0.45, 0.16, 0.002)
    beam = unison(np.full(N(0.9), 220.0), 0.9, voices=7, cents=30) * env_pts(0.9, [(0, 0), (0.05, 1), (0.6, 0.6), (0.9, 0)])
    beam = filt(beam, 'band', (300, 3000)) * (0.75 + 0.25 * np.sin(2 * np.pi * 31 * T(0.9)))
    crackle = grains(1.0, 160, 2000, 8000, decay=0.4)
    blast = sat(svf(noise(1.0, 'pink'), sweep(7000, 300, 1.0, curve=2), q=0.6, mode='lp') * dec(1.0, 0.3, 0.003) * 1.6, 2)
    x = mix(d + 0.3, (crack, 0, 0.6), (thoom, 0, 0.85), (harmonics(thoom, 110, 800), 0, 0.9), (zap, 0.005, 0.55),
            (wide(beam, 0.01, 0.5), 0.02, 0.28), (wide(crackle, 0.007, 0.8), 0.02, 0.5), (wide(blast, 0.012, 0.5), 0, 0.6))
    return master(x, tail=0.3, verb=dict(decay=1.4, mix=0.2, damp=4000), drive=5)

def snd_haunted_forest():
    """Spooky Tree: old trees creak awake, a cold wind rises and a ghostly 'oooo' drifts through."""
    d = 2.0
    c1 = creak(0.75, [18, 40, 70, 34, 16], res=(480, 1050))
    c2 = creak(0.6, [22, 55, 30, 12], res=(620, 1320))
    wind = gust_wind(d, 380, 1000, q=5, rate=2.2) * env_pts(d, [(0, 0), (0.5, 0.8), (1.4, 1), (2.0, 0)])
    gf = curve(1.5, [(0, 470), (0.4, 690), (0.9, 600), (1.5, 430)])
    ghost = osc(gf * (1 + 0.035 * np.sin(2 * np.pi * 6 * T(1.5))), d=1.5) + 0.2 * osc(gf * 2, d=1.5)
    ghost = filt(ghost, 'low', 1800) * env_pts(1.5, [(0, 0), (0.35, 1), (1.1, 0.8), (1.5, 0)])
    drone = osc(65.4, 'tri', d=d) * env_pts(d, [(0, 0), (0.6, 1), (1.6, 0.7), (2.0, 0)])
    snap = over(filt(noise(0.05), 'band', (1800, 5000)) * dec(0.05, 0.008), thump(220, 140, 0.15, 0.03, 2) * 0.6)
    x = mix(d + 0.3, (c1, 0, 0.6, -0.5), (c2, 0.62, 0.55, 0.5), (wide(wind, 0.013, 0.7), 0, 0.5),
            (ghost, 0.3, 0.45, 0.15), (drone, 0, 0.35), (harmonics(drone, 120, 500), 0, 0.25), (snap, 0.66, 0.5, -0.2))
    return master(x, tail=0.4, verb=dict(decay=1.8, mix=0.3, damp=3500))

def snd_tidal_rage():
    """Rockfish: a wave swells up behind him, crashes down and fizzes away in foam."""
    d = 2.5
    sw = 0.62
    swell = svf(noise(sw, 'pink'), curve(sw, [(0, 220), (sw, 2600)]), q=0.7, mode='lp') * (T(sw) / sw) ** 2
    rumble = filt(noise(d, 'brown'), 'low', 200) * env_pts(d, [(0, 0), (0.6, 1), (1.4, 0.4), (2.5, 0)])
    crash = svf(noise(1.0), sweep(10000, 1200, 1.0, curve=1.8), q=0.6, mode='lp') * dec(1.0, 0.32, 0.003)
    body = thump(95, 40, 0.8, 0.2, drive=3.5, glide=0.1)
    foam_d = 1.7
    foam = filt(noise(foam_d), 'high', 2500) * dec(foam_d, 0.6, 0.05) * (0.6 + 0.4 * np.abs(smooth_noise(foam_d, 40)))
    fizz = bubbles(foam_d, 45, lo=500, hi=1600, ratio=2.2, blen=(0.015, 0.04))
    x = mix(d + 0.3, (wide(swell, 0.012, 0.6), 0, 0.7), (rumble, 0, 0.45), (wide(crash, 0.014, 0.7), sw, 1.0),
            (body, sw, 0.7), (harmonics(body), sw, 0.7), (wide(foam, 0.01, 0.8), sw + 0.1, 0.35),
            (wide(fizz, 0.008, 0.8), sw + 0.15, 0.25))
    return master(x, tail=0.4, verb=dict(decay=1.5, mix=0.22, damp=4500))

def snd_splash():
    """A splash: a burst of water, a plop and droplets (fish landing, cannonballs in the sea)."""
    burst, plop, drops = splash_body(0.7, 1.0)
    x = mix(0.9, (wide(burst, 0.01, 0.6), 0, 0.9), (plop, 0, 0.5), (wide(drops, 0.008, 0.8), 0.02, 0.4),
            (thump(140, 70, 0.2, 0.04, 2), 0, 0.35))
    return master(x, tail=0.15, verb=dict(decay=0.6, mix=0.15, damp=6000), drive=7)

def snd_stone_rumble():
    """The stone rises: a deep grinding rumble, gravel and a glimmer of magic waking up."""
    d = 1.3
    rumble = filt(noise(d, 'brown'), 'low', 180) * env_pts(d, [(0, 0), (0.08, 1), (0.9, 0.7), (1.3, 0)])
    grind = sat(filt(noise(d), 'band', (250, 1400)) * (0.5 + 0.5 * np.abs(smooth_noise(d, 25))), 2) * env_pts(d, [(0, 0), (0.05, 1), (0.8, 0.5), (1.3, 0)])
    gravel = grains(d, 260, 900, 4000, gd=0.005, decay=0.7)
    set_down = thump(110, 42, 0.6, 0.15, drive=4)
    glimmer = sparkle(0.9, density=50, lo=3000, hi=7000, grow=2.0)
    x = mix(d + 0.3, (rumble, 0, 0.6), (wide(grind, 0.012, 0.6), 0, 0.35), (wide(gravel, 0.008, 0.8), 0, 0.4),
            (set_down, 0, 0.8), (harmonics(set_down), 0, 0.7), (wide(glimmer, 0.008, 0.9), 0.4, 0.18))
    return master(x, tail=0.3, verb=dict(decay=1.2, mix=0.2, damp=3500))

def snd_sword_draw():
    """Young Arthur pulls the sword free: a scrape of steel, a ring, and a bright heroic chord.
    Starts as he grips the hilt; the ring lands at 0.47 s, on the game's golden flash."""
    d = 2.15
    o = 0.47
    scr = scrape(o, 1300, 6500, q=7) * env_pts(o, [(0, 0), (0.1, 0.4), (o - 0.04, 1), (o, 0)])
    ring = metal(1240, 1.6, tau=1.0) * dec(1.6, 0.7, 0.001)
    chord = [523.25, 659.25, 783.99, 1046.5]
    bells = [(bell(f, 1.5, ratio=2.0, index=2.2, tau=0.5, itau=0.06), o + i * 0.03, 0.32, (i - 1.5) * 0.3) for i, f in enumerate(chord)]
    choir = sum(voice(f, 1.5, vowel('ah'), Q=(6, 8, 10), breath=0.05, vib=(5.0, 0.008)) for f in (261.6, 329.6, 392.0))
    choir = norm(choir) * env_pts(1.5, [(0, 0), (0.25, 1), (0.8, 0.8), (1.5, 0)])
    sp = sparkle(1.2, density=90, lo=5000, hi=12000)
    x = mix(d + 0.3, (scr, 0, 0.6, 0.2), (click(0.004, 3000), o, 0.4), (ring, o, 0.35, 0.2), *bells,
            (wide(choir, 0.012, 0.6), o + 0.02, 0.4), (wide(sp, 0.008, 0.9), o + 0.05, 0.28))
    return master(x, tail=0.4, verb=dict(decay=1.8, mix=0.3, damp=7000))

def snd_potion_storm():
    """Wicked Wanda: a cauldron bubbles over and the magic swirls up around the foe."""
    d = 1.8
    bub = bubbles(1.4, 55, lo=180, hi=520, ratio=2.8, blen=(0.03, 0.07))
    glug = filt(noise(1.4, 'brown'), 'low', 300) * (0.5 + 0.5 * np.abs(smooth_noise(1.4, 9)))
    swirl = whoosh_core(1.4, 300, 2600, 1800, 0.75, q_tone=4)
    shimmer = unison(curve(1.4, [(0, 659), (1.4, 988)]), 1.4, voices=5, cents=25, kind='tri') * env_pts(1.4, [(0, 0), (0.5, 0.6), (1.2, 1), (1.4, 0)])
    sp = sparkle(1.4, density=80, lo=4500, hi=11000, grow=1.5)
    x = mix(d + 0.3, (wide(bub, 0.008, 0.7), 0, 0.6), (glug, 0, 0.3), (swirl, 0.25, 0.5), (filt(shimmer, 'low', 5000), 0.2, 0.18),
            (wide(sp, 0.008, 0.9), 0.3, 0.25))
    return master(x, tail=0.3, verb=dict(decay=1.3, mix=0.25, damp=6000))

def snd_glass_pop():
    """A potion bottle breaks: a crack, a spray of glassy pings and a magic fizz."""
    d = 0.75
    crack = filt(noise(0.03), 'high', 3000) * dec(0.03, 0.006)
    pings = np.zeros(N(d))
    for _ in range(9):
        at = rng.uniform(0, 0.12)
        g = bell(rng.uniform(2600, 6200), 0.35, ratio=1.41, index=1.4, tau=0.07, itau=0.02) * rng.uniform(0.3, 1)
        i = N(at); pings[i:i + len(g)] += g[: len(pings) - i]
    fizz = filt(noise(d), 'high', 4000) * dec(d, 0.18, 0.01) * (0.6 + 0.4 * np.abs(smooth_noise(d, 30)))
    puff = filt(noise(0.25), 'low', 1200) * dec(0.25, 0.06, 0.004)
    x = mix(d + 0.2, (crack, 0, 0.5), (wide(pings, 0.008, 0.8), 0.003, 0.5), (wide(fizz, 0.008, 0.9), 0.01, 0.35), (puff, 0, 0.5))
    return master(x, tail=0.15, verb=dict(decay=0.7, mix=0.18, damp=7000))

def snd_midnight_storm():
    """Czernobog: great wings beat, a dark choir rises and ghosts wail as they circle in."""
    d = 2.4
    def flap():
        f = svf(noise(0.24, 'pink'), sweep(1500, 280, 0.24), q=0.8, mode='lp') * dec(0.24, 0.07, 0.01)
        return over(f, thump(90, 50, 0.24, 0.05, 2) * 0.5)
    drone = sum(voice(f, 2.0, vowel('oo'), Q=(5, 7, 9), breath=0.08, vib=(4.0, 0.01)) for f in (110.0, 130.8, 164.8))
    drone = filt(norm(drone), 'low', 1600) * env_pts(2.0, [(0, 0), (0.6, 0.7), (1.6, 1), (2.0, 0)]) * (0.8 + 0.2 * np.sin(2 * np.pi * 3 * T(2.0)))
    def wail(pts, dd):
        f = curve(dd, pts)
        w = osc(f * (1 + 0.03 * np.sin(2 * np.pi * 6.5 * T(dd))), d=dd) + 0.15 * osc(f * 2, d=dd)
        return filt(w, 'low', 2400) * env_pts(dd, [(0, 0), (dd * 0.3, 1), (dd * 0.75, 0.7), (dd, 0)])
    rise = whoosh_core(1.3, 200, 1600, 1200, 0.85, q_tone=3)
    x = mix(d + 0.3, (flap(), 0, 0.7, -0.2), (flap(), 0.3, 0.7, 0.2), (wide(drone, 0.013, 0.6), 0.1, 0.45),
            (harmonics(drone, 150, 600), 0.1, 0.2), (wail([(0, 650), (0.35, 1050), (0.9, 600)], 0.9), 0.5, 0.3, -0.6),
            (wail([(0, 900), (0.4, 620), (0.8, 820)], 0.8), 0.8, 0.26, 0.6), (wail([(0, 760), (0.45, 1240), (1.0, 700)], 1.0), 1.1, 0.26, 0.0),
            (rise, 0.9, 0.35))
    return master(x, tail=0.4, verb=dict(decay=2.0, mix=0.32, damp=3500))

def bark(f0=520, d=0.16, drop=0.72):
    f = curve(d, [(0, f0), (0.03, f0 * 1.08), (d, f0 * drop)])
    v = voice(f, d, vowel('ah'), Q=(4, 5, 7), breath=0.45, rough=0.4, vib=(0, 0))
    v = sat(v * env_pts(d, [(0, 0), (0.004, 1), (0.05, 0.75), (d, 0)]) * 2.5, 3)
    return v + filt(noise(d), 'band', (1200, 4000)) * dec(d, 0.02, 0.001) * 0.3

def snd_power_paws():
    """Remy Roo: two excited barks, then his paws power up with a sparkly rising zing."""
    d = 1.3
    rise = unison(sweep(330, 990, 0.6), 0.6, voices=5, cents=14)
    rise = svf(rise, sweep(600, 6000, 0.6), q=1.2, mode='lp') * (T(0.6) / 0.6) ** 1.5
    sp = sparkle(0.8, density=80, lo=4500, hi=11000, grow=1.0)
    x = mix(d + 0.3, (bark(560), 0, 0.85, -0.1), (bark(500, 0.2, 0.68), 0.22, 0.85, 0.1), (rise, 0.45, 0.35),
            (bell(1318.5, 0.6, ratio=2.0, index=2.0, tau=0.2), 1.0, 0.3), (wide(sp, 0.008, 0.9), 0.55, 0.28))
    return master(x, tail=0.25, verb=dict(decay=0.9, mix=0.18, damp=6000))

def snd_paw_stamp():
    """A glowing paw lands: a soft rubbery thump, a squeak and a glint."""
    d = 0.4
    body = thump(170, 85, 0.25, 0.05, drive=2.5)
    pad = filt(noise(0.06), 'band', (300, 1200)) * dec(0.06, 0.015, 0.001)
    sq = squeak(0.13, [(0, 1250), (0.05, 1700), (0.13, 1300)])
    x = mix(d + 0.1, (body, 0, 0.7), (harmonics(body), 0, 0.5), (pad, 0, 0.6), (sq, 0.02, 0.3),
            (bell(2637, 0.25, ratio=1.0, index=0.6, tau=0.06), 0.03, 0.15))
    return master(x, tail=0.08, verb=dict(decay=0.4, mix=0.12, damp=6000))

def snd_fresh_batteries():
    """William Bassford: new batteries click in, his motor whirs up and he plays his own little toy tune."""
    d = 2.3
    def snap():
        r = norm(svf(fit(click(0.003, 1500) * 6, N(0.08)), 1900, q=10, mode='bp')) * dec(0.08, 0.015)
        return over(r, filt(noise(0.02), 'band', (2000, 6000)) * dec(0.02, 0.004) * 0.6)
    md = 0.45
    motor_f = curve(md, [(0, 70), (md, 210)])
    motor = osc(motor_f, 'saw', d=md) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * np.cumsum(motor_f * 7) / SR)))
    motor = filt(motor, 'band', (400, 2400)) * env_pts(md, [(0, 0), (0.05, 0.7), (md, 1)])
    # an original eight-note tune with a bounce on the end (not any existing song)
    G4, C5, D5, E5, F5, G5, A5, C6 = 392.0, 523.25, 587.33, 659.25, 698.46, 783.99, 880.0, 1046.5
    tune = [(C5, 0.12), (E5, 0.12), (G5, 0.12), (A5, 0.18), (G5, 0.12), (E5, 0.12), (F5, 0.12), (D5, 0.12), (C6, 0.38)]
    lay, t = [], 0.62
    for f, nd in tune:
        lay.append((toy_note(f, nd * 0.95), t, 0.42, 0.1))
        lay.append((toy_note(f / 2, nd * 0.95, 0.6), t, 0.18, -0.1))
        t += nd
    ticks = [(norm(svf(fit(click(0.003, 1200) * 4, N(0.05)), 1400, q=8, mode='bp')) * dec(0.05, 0.01), 0.62 + k * 0.24, 0.18, 0.3 * (-1) ** k) for k in range(7)]
    hum = filt(osc(120, 'saw', d=1.5), 'band', (300, 1200)) * env_pts(1.5, [(0, 0), (0.1, 1), (1.4, 1), (1.5, 0)])
    ding = bell(1568, 0.6, ratio=2.0, index=1.6, tau=0.18)
    x = mix(d + 0.3, (snap(), 0, 0.6, -0.2), (snap(), 0.13, 0.6, 0.2), (motor, 0.2, 0.35), (ding, 0.56, 0.25),
            *lay, *ticks, (hum, 0.62, 0.05))
    return master(x, tail=0.3, verb=dict(decay=1.0, mix=0.18, damp=5000))

def snd_cannon_shot():
    """One ship's cannon: a sharp crack, a deep boom, smoke rolling out and a long rumble."""
    d = 1.4
    crack = over(filt(noise(0.035), 'high', 1600) * dec(0.035, 0.007), click(0.004, 1200))
    boom = thump(115, 36, d, 0.24, drive=4.5, glide=0.12)
    blast = sat(svf(noise(0.9, 'pink'), sweep(5500, 280, 0.9, curve=2), q=0.6, mode='lp') * dec(0.9, 0.24, 0.003) * 1.7, 2.2)
    rumble = filt(noise(d, 'brown'), 'low', 200) * dec(d, 0.6, 0.03)
    x = mix(d + 0.3, (crack, 0, 0.6), (boom, 0, 0.85), (harmonics(boom, 100, 700), 0, 0.9), (wide(blast, 0.012, 0.6), 0, 0.8),
            (rumble, 0.02, 0.4))
    return master(x, tail=0.3, verb=dict(decay=1.6, mix=0.24, damp=3500), drive=5)

def snd_giggle():
    """Jack-Knife: a quick, squeaky, mischievous 'hee-hee-hee-hee'."""
    d = 0.75
    sy = 0.1
    pitches = [700, 660, 620, 590, 640]
    out = np.zeros(N(d))
    for i, p in enumerate(pitches):
        f = curve(sy, [(0, p * 1.12), (sy, p * 0.95)])
        v = voice(f, sy, morph(sy, 'ih', 'ee'), Q=(5, 7, 9), breath=0.35, vib=(0, 0), jitter=0.01)
        v = v * env_pts(sy, [(0, 0), (0.012, 1), (0.06, 0.8), (sy, 0)])
        h = filt(noise(0.02), 'band', (1800, 5000)) * dec(0.02, 0.006) * 0.4
        at = i * 0.115
        seg = over(h, np.concatenate([np.zeros(N(0.012)), v]))
        k = N(at); e = min(len(out), k + len(seg)); out[k:e] += seg[: e - k]
    x = mix(d + 0.2, (out, 0, 0.9))
    return master(x, tail=0.1, verb=dict(decay=0.6, mix=0.16, damp=6000))

def snd_snikt():
    """Jack-Knife folding: a latch click, a quick steel shing and a short ring."""
    d = 0.5
    sh = scrape(0.08, 3000, 7500, q=9) * env_pts(0.08, [(0, 0), (0.01, 1), (0.08, 0)])
    ring = metal(2600, 0.45, parts=((1, 0.5, 1.0), (2.31, 0.3, 0.6), (3.93, 0.15, 0.4)), tau=0.5)
    x = mix(d + 0.1, (click(0.004, 3000), 0, 0.5), (click(0.004, 3500), 0.032, 0.6), (sh, 0.035, 0.7), (ring, 0.05, 0.3))
    return master(x, tail=0.08, verb=dict(decay=0.4, mix=0.14, damp=7000), comp=False)

def snd_slide_whistle():
    """A spooky slide whistle, up and back down, as the pumpkin bombs fly."""
    d = 1.25
    f = curve(d, [(0, 520), (0.45, 1750), (0.52, 1700), (1.1, 480), (1.25, 470)])
    f = f * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * T(d)))
    tone = osc(f, d=d) + 0.12 * osc(f * 2, d=d) + 0.05 * osc(f * 3, d=d)
    air = svf(noise(d), f, q=6, mode='bp')
    x = (norm(tone) * 0.8 + norm(air) * 0.3) * env_pts(d, [(0, 0), (0.04, 1), (1.15, 0.9), (1.25, 0)]) * (0.85 + 0.15 * np.sin(2 * np.pi * 7 * T(d)))
    x = mix(d + 0.2, (x, 0, 0.8))
    return master(x, tail=0.15, verb=dict(decay=1.0, mix=0.22, damp=6000), comp=False)

def snd_pumpkin_thonk():
    """A pumpkin bomb lands: a hollow gourd thonk with a juicy splat."""
    d = 0.55
    body = thump(260, 150, 0.3, 0.05, drive=3)
    hollow = over(norm(svf(fit(noise(0.01) * dec(0.01, 0.003), N(0.4)), 330, q=12, mode='bp')) * dec(0.4, 0.09),
                  0.6 * norm(svf(fit(noise(0.01) * dec(0.01, 0.003), N(0.3)), 690, q=9, mode='bp')) * dec(0.3, 0.05))
    splat = filt(noise(0.2), 'band', (500, 3000)) * dec(0.2, 0.045, 0.002) * (0.6 + 0.4 * np.abs(smooth_noise(0.2, 60)))
    x = mix(d + 0.1, (click(0.004, 1500), 0, 0.5), (body, 0, 0.35), (harmonics(body), 0, 0.6), (fit(hollow, N(0.4)), 0, 1.0),
            (wide(splat, 0.008, 0.6), 0.01, 0.9))
    return master(x, tail=0.1, verb=dict(decay=0.5, mix=0.14, damp=5000), drive=9)

def snd_huff_puff():
    """Big Bad Wolfgang: a long, swelling inhale, then a howling gale full of straw and sticks."""
    d = 2.7
    inh = 1.1
    breath = svf(noise(inh), curve(inh, [(0, 500), (inh, 2300)]), q=1.4, mode='bp') * (T(inh) / inh) ** 1.6
    swell = osc(curve(inh, [(0, 160), (inh, 320)]), 'tri', d=inh) * (T(inh) / inh) ** 2 * 0.15
    gd = 1.6
    gale = svf(noise(gd, 'pink'), curve(gd, [(0, 3000), (0.3, 1800), (gd, 600)]), q=0.7, mode='lp')
    gale = gale * env_pts(gd, [(0, 0), (0.04, 1), (0.9, 0.75), (gd, 0)]) * (0.7 + 0.3 * smooth_noise(gd, 6))
    howl = gust_wind(gd, 500, 1300, q=6, rate=3) * env_pts(gd, [(0, 0), (0.1, 1), (gd, 0)])
    straw = grains(gd, 900, 2500, 8000, gd=0.003, decay=0.9)
    sticks = [(mallet(rng.uniform(600, 1200), 0.2, tau=0.05, hard=1.0), inh + rng.uniform(0.2, 0.9), 0.25, rng.uniform(-0.7, 0.7)) for _ in range(6)]
    x = mix(d + 0.3, (wide(breath, 0.01, 0.4), 0, 0.6), (swell, 0, 1.0), (wide(gale, 0.014, 0.7), inh, 1.0),
            (wide(howl, 0.012, 0.7), inh, 0.35), (wide(straw, 0.008, 0.9), inh + 0.05, 0.4), *sticks,
            (thump(100, 50, 0.3, 0.08, 2), inh, 0.5))
    return master(x, tail=0.4, verb=dict(decay=1.2, mix=0.2, damp=5000))

def snd_orbital_strike():
    """Commander Payne: three lock-on beeps, a lock tone, then the beam drops from orbit and slams down."""
    d = 2.2
    def beep(f):
        return tailfade(bell(f, 0.16, ratio=1.5, index=0.6, tau=0.06, itau=0.02) + 0.4 * osc(f * 2, d=0.16) * dec(0.16, 0.04))
    lock = over(beep(2349) * 0.8, np.concatenate([np.zeros(N(0.08)), beep(3136)]))
    whine = osc(sweep(500, 3200, 0.2, curve=0.7), 'saw', d=0.2) * (T(0.2) / 0.2)
    whine = filt(whine, 'band', (500, 5000))
    beam = unison(sweep(1400, 180, 0.5, curve=1.4), 0.5, voices=7, cents=24)
    beam = svf(beam, sweep(9000, 700, 0.5), q=1.3, mode='lp') * env_pts(0.5, [(0, 0), (0.02, 1), (0.5, 0.3)])
    crackle = grains(0.9, 220, 2500, 9000, decay=0.4)
    slam = thump(140, 36, 1.0, 0.26, drive=4.5, glide=0.1)
    blast = sat(svf(noise(0.9, 'pink'), sweep(8000, 300, 0.9, curve=2), q=0.6, mode='lp') * dec(0.9, 0.25, 0.003) * 1.6, 2)
    x = mix(d + 0.3, (beep(1568), 0, 0.45, -0.2), (beep(1760), 0.25, 0.45, 0.0), (beep(2093), 0.5, 0.45, 0.2), (lock, 0.72, 0.4),
            (filt(whine, 'high', 400), 0.75, 0.25), (wide(beam, 0.01, 0.5), 0.95, 0.6), (wide(crackle, 0.007, 0.8), 0.97, 0.45),
            (slam, 1.05, 0.85), (harmonics(slam, 110, 800), 1.05, 0.9), (wide(blast, 0.012, 0.6), 1.05, 0.6))
    return master(x, tail=0.3, verb=dict(decay=1.4, mix=0.2, damp=5000))

# ---------------------------------------------------------------- the toys' other move sounds

def snd_servo_step():
    """A heavy armoured step: a short servo whine, then a metal thunk."""
    d = 0.5
    wh = filt(osc(sweep(300, 520, 0.11), 'saw', d=0.11), 'band', (800, 2600)) * env_pts(0.11, [(0, 0), (0.02, 1), (0.11, 0.6)])
    thk = thump(95, 45, 0.35, 0.07, drive=3.5)
    clank = metal(180, 0.35, parts=((1, 0.4, 1.0), (2.4, 0.25, 0.6), (4.1, 0.12, 0.5), (6.3, 0.06, 0.3)), tau=0.35)
    x = mix(d + 0.1, (wh, 0, 0.5), (thk, 0.1, 0.6), (harmonics(thk), 0.1, 0.8), (clank, 0.1, 0.7), (click(0.004, 1500), 0.1, 0.5))
    return master(x, tail=0.08, verb=dict(decay=0.5, mix=0.14, damp=4000), drive=5.5)

def snd_hook_shing():
    """Capt'n Crookhook's hook: a bright steel shing."""
    d = 0.7
    sh = scrape(0.14, 2200, 7000, q=8) * env_pts(0.14, [(0, 0), (0.02, 1), (0.14, 0)])
    ring = metal(1900, 0.6, tau=0.6)
    x = mix(d + 0.1, (sh, 0, 0.7, 0.2), (ring, 0.06, 0.35, 0.2), (whoosh_core(0.25, 600, 3000, 2000, 0.6), 0, 0.25))
    return master(x, tail=0.12, verb=dict(decay=0.6, mix=0.18, damp=7000), comp=False)

def snd_squawk():
    """Squawks the parrot: a raspy two-note squawk and a flurry of wings."""
    d = 0.8
    def sq(pts, dd):
        f = curve(dd, pts)
        v = voice(f, dd, (1300, 2500, 3600), Q=(3, 4, 5), breath=0.5, rough=0.8, vib=(0, 0))
        return sat(v * env_pts(dd, [(0, 0), (0.008, 1), (dd * 0.7, 0.8), (dd, 0)]) * 2.5, 3)
    fl = noise(0.4) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 13 * T(0.4))))
    fl = filt(fl, 'band', (500, 3000)) * env_pts(0.4, [(0, 0), (0.05, 1), (0.4, 0)])
    x = mix(d + 0.1, (sq([(0, 900), (0.05, 1450), (0.14, 1250)], 0.14), 0, 0.7, -0.1),
            (sq([(0, 1150), (0.06, 1500), (0.2, 820)], 0.2), 0.17, 0.7, 0.1), (wide(fl, 0.008, 0.8), 0.25, 0.4))
    return master(x, tail=0.1, verb=dict(decay=0.5, mix=0.14, damp=6000))

def snd_barrel_clonk():
    """Barrel roll: a wooden clonk and a rolling rumble."""
    d = 0.95
    clonk = norm(svf(fit(noise(0.01) * dec(0.01, 0.003), N(0.3)), 410, q=12, mode='bp')) * dec(0.3, 0.06) \
        + 0.7 * norm(svf(fit(noise(0.01) * dec(0.01, 0.003), N(0.3)), 930, q=10, mode='bp')) * dec(0.3, 0.04)
    body = thump(200, 120, 0.25, 0.05, drive=2.5)
    roll = filt(noise(0.75, 'brown'), 'band', (140, 700)) * (0.55 + 0.45 * np.sin(2 * np.pi * 9 * T(0.75))) * env_pts(0.75, [(0, 0), (0.1, 1), (0.75, 0)])
    x = mix(d + 0.1, (click(0.004, 1500), 0, 0.5), (clonk, 0, 1.0), (body, 0, 0.3), (harmonics(body), 0, 0.6), (roll, 0.12, 0.6))
    return master(x, tail=0.12, verb=dict(decay=0.6, mix=0.14, damp=4000), drive=6)

def snd_bone_rattle():
    """Bone clatter: a quick run of dry wooden knocks, like a xylophone falling over."""
    d = 0.55
    notes = [1760, 2093, 1568, 2349, 1976, 1760]
    lay = [(mallet(f, 0.25, tau=0.06, hard=1.2), i * 0.052 + rng.uniform(0, 0.01), 0.45, rng.uniform(-0.5, 0.5)) for i, f in enumerate(notes)]
    knocks = [(filt(noise(0.012), 'band', (900, 3000)) * dec(0.012, 0.003), i * 0.052, 0.3) for i in range(6)]
    x = mix(d + 0.1, *lay, *knocks)
    return master(x, tail=0.08, verb=dict(decay=0.5, mix=0.16, damp=6000), comp=False)

def snd_sniff():
    """Wolfgang sniffs the air: sniff-sniff."""
    def one():
        return svf(noise(0.1), sweep(1300, 2700, 0.1), q=1.4, mode='bp') * env_pts(0.1, [(0, 0), (0.02, 1), (0.1, 0)])
    x = mix(0.45, (one(), 0, 0.7, -0.1), (one(), 0.15, 0.8, 0.1))
    return master(x, tail=0.05, verb=dict(decay=0.3, mix=0.1, damp=6000), comp=False)

def snd_howl():
    """A cartoon wolf howl, 'ah-woooo', with the moonlit echo."""
    d = 1.6
    f0 = curve(d, [(0, 300), (0.32, 540), (1.05, 520), (1.45, 380), (1.6, 360)])
    v = voice(f0, d, morph(d, 'ah', 'oo', 0.1, 0.4), Q=(5, 7, 9), breath=0.18, vib=(5.0, 0.018))
    v = v * env_pts(d, [(0, 0), (0.08, 0.8), (0.35, 1), (1.2, 0.85), (1.6, 0)])
    x = mix(d + 0.3, (v, 0, 0.85), (harmonics(v, 200, 800, 2), 0, 0.1))
    return master(x, tail=0.4, verb=dict(decay=2.0, mix=0.32, damp=4500))

def snd_baa():
    """A soft sheep 'baa' for the disguise."""
    d = 0.65
    f0 = curve(d, [(0, 250), (0.1, 290), (0.65, 240)])
    v = voice(f0, d, morph(d, 'eh', 'ah'), Q=(5, 7, 9), breath=0.2, vib=(7.0, 0.05), rough=0.1)
    v = v * env_pts(d, [(0, 0), (0.04, 1), (0.45, 0.8), (0.65, 0)]) * (0.75 + 0.25 * np.sin(2 * np.pi * 7 * T(d)))
    x = mix(d + 0.2, (filt(v, 'low', 4500), 0, 0.85))
    return master(x, tail=0.12, verb=dict(decay=0.6, mix=0.14, damp=5000))

def snd_plasma_sweep():
    """Commander Payne's halberd sweep: a crackling plasma arc tearing through the air (not a hum)."""
    d = 0.7
    sw = whoosh_core(0.5, 500, 3400, 1400, 0.5, q_tone=4)
    arc = grains(0.5, 500, 2500, 9000, gd=0.003)
    zap = svf(noise(0.5), sweep(1800, 6000, 0.5), q=6, mode='bp') * env_pts(0.5, [(0, 0), (0.25, 1), (0.5, 0)])
    buzz = filt(osc(55, 'saw', d=0.5), 'band', (400, 2500)) * env_pts(0.5, [(0, 0), (0.25, 1), (0.5, 0)]) * 0.5
    x = mix(d + 0.1, (sw, 0, 0.7), (wide(arc, 0.007, 0.9), 0.02, 0.5), (wide(zap, 0.01, 0.6), 0.02, 0.35), (buzz, 0.02, 0.3))
    return master(x, tail=0.12, verb=dict(decay=0.6, mix=0.16, damp=7000))

def snd_gravity_vwoom():
    """Gravity Grip: everything sinks heavy, then gets yanked up hard. Vwoom-VWOOP."""
    d = 1.0
    f = curve(0.8, [(0, 380), (0.35, 70), (0.42, 70), (0.8, 640)])
    tone = unison(f, 0.8, voices=5, cents=20)
    tone = svf(tone, f * 3, q=1.5, mode='lp') * env_pts(0.8, [(0, 0), (0.05, 1), (0.4, 0.9), (0.7, 1), (0.8, 0)])
    sub = osc(f / 2, d=0.8) * env_pts(0.8, [(0, 0), (0.1, 1), (0.6, 0.6), (0.8, 0)])
    wh = whoosh_core(0.45, 300, 2600, 2000, 0.8, q_tone=3)
    x = mix(d + 0.2, (wide(tone, 0.012, 0.6), 0, 0.6), (sub, 0, 0.5), (harmonics(sub, 120, 600), 0, 0.4), (wh, 0.38, 0.35))
    return master(x, tail=0.15, verb=dict(decay=0.9, mix=0.2, damp=6000))

def snd_shield_zap():
    """Deflector Shield: a bright shield chime with an electric zap across it."""
    d = 0.8
    chime = over(bell(1318.5, 0.7, ratio=2.0, index=2.0, tau=0.22), bell(1975.5, 0.6, ratio=2.0, index=1.6, tau=0.18) * 0.6)
    zap = svf(noise(0.2), sweep(5000, 1500, 0.2), q=5, mode='bp') * dec(0.2, 0.06, 0.002)
    buzz = filt(osc(110, 'saw', d=0.15), 'band', (500, 3000)) * dec(0.15, 0.05)
    crack = grains(0.25, 300, 3000, 9000, gd=0.003)
    x = mix(d + 0.1, (chime, 0, 0.45), (zap, 0.01, 0.5), (buzz, 0.01, 0.35), (wide(crack, 0.007, 0.9), 0.01, 0.4))
    return master(x, tail=0.15, verb=dict(decay=0.7, mix=0.2, damp=7000))

def snd_plaque_swing():
    """Wall Mount: the wooden plaque swings round on its hook and knocks into place."""
    d = 0.7
    cr = creak(0.3, [30, 60, 25], res=(700, 1500))
    knock = norm(svf(fit(noise(0.01) * dec(0.01, 0.003), N(0.25)), 520, q=10, mode='bp')) * dec(0.25, 0.05)
    body = thump(180, 110, 0.2, 0.04, drive=2)
    x = mix(d + 0.1, (cr, 0, 0.6), (whoosh_core(0.3, 400, 1800, 900, 0.6), 0.02, 0.4), (knock, 0.3, 1.0), (body, 0.3, 0.4), (click(0.004, 1500), 0.3, 0.4))
    return master(x, tail=0.1, verb=dict(decay=0.5, mix=0.14, damp=4500), drive=6)

def snd_shield_up():
    """A toy raises its guard: a quick rising shimmer that settles into a soft chime."""
    d = 0.6
    up = unison(sweep(392, 784, 0.18), 0.18, voices=5, cents=14)
    up = svf(up, sweep(800, 5000, 0.18), q=1.2, mode='lp') * (T(0.18) / 0.18)
    x = mix(d + 0.1, (up, 0, 0.35), (bell(1046.5, 0.45, ratio=2.0, index=1.5, tau=0.14), 0.16, 0.4), (wide(sparkle(0.3, 50), 0.008, 0.9), 0.15, 0.18))
    return master(x, tail=0.12, verb=dict(decay=0.6, mix=0.18, damp=7000), comp=False)

def snd_dizzy():
    """Seeing stars: little bird chirps and twinkles circling the head."""
    d = 1.1
    lay = []
    for i in range(6):
        at = i * 0.16
        f = [2200, 2600, 2400, 2800, 2300, 2700][i]
        chirp = osc(curve(0.07, [(0, f * 0.8), (0.07, f * 1.2)]), d=0.07) * env_pts(0.07, [(0, 0), (0.01, 1), (0.07, 0)])
        pan = np.sin(i * 1.3)
        lay.append((chirp, at, 0.3, pan))
        lay.append((bell(f * 0.6, 0.3, ratio=2.0, index=1.0, tau=0.08), at + 0.05, 0.15, -pan))
    x = mix(d + 0.2, *lay)
    return master(x, tail=0.12, verb=dict(decay=0.7, mix=0.2, damp=8000), comp=False)

# ---------------------------------------------------------------- the minions' specials

def snd_leaf_swirl():
    """Spooky Sprout's Leaf Storm: a gust full of rustling leaves."""
    d = 1.2
    wh = whoosh_core(1.0, 300, 2000, 900, 0.5, q_tone=3)
    rustle = grains(1.0, 1100, 1500, 7000, gd=0.004)
    rustle = rustle * env_pts(1.0, [(0, 0), (0.4, 1), (1.0, 0)])
    x = mix(d + 0.1, (wh, 0, 0.6), (wide(rustle, 0.008, 0.9), 0, 0.6))
    return master(x, tail=0.15, verb=dict(decay=0.8, mix=0.18, damp=6000))

def snd_toy_trumpet():
    """Tin Squire's Toy Trumpet: a brave, slightly squeaky four-note toot."""
    d = 1.3
    notes = [(392.0, 0.12), (523.25, 0.12), (659.25, 0.12), (783.99, 0.55)]
    lay, t = [], 0
    for f, nd in notes:
        v = voice(f, nd, (900, 1600, 2800), Q=(3, 4, 5), breath=0.1, vib=(5.5, 0.01 if nd > 0.3 else 0.0))
        v = sat(v * env_pts(nd, [(0, 0), (0.015, 1), (nd * 0.8, 0.9), (nd, 0)]) * 1.8, 2)
        lay.append((v, t, 0.6)); t += nd + 0.015
    x = mix(d + 0.2, *lay)
    return master(x, tail=0.2, verb=dict(decay=0.9, mix=0.2, damp=5000))

def snd_ribbit():
    """Bog Frog's Big Ribbit: a deep, bubbly 'rib-bit'."""
    d = 0.6
    def croak(f, dd, pulse=28):
        v = voice(f, dd, (450, 1100, 2400), Q=(5, 6, 7), breath=0.1, vib=(0, 0))
        am = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * pulse * T(dd)))
        return v * am * env_pts(dd, [(0, 0), (0.01, 1), (dd * 0.8, 0.9), (dd, 0)])
    x = mix(d + 0.2, (croak(170, 0.16), 0, 0.8), (croak(210, 0.2, 34), 0.21, 0.8), (thump(120, 70, 0.2, 0.05, 2), 0.21, 0.3))
    return master(x, tail=0.12, verb=dict(decay=0.6, mix=0.18, damp=4500))

def snd_imp_jig():
    """Shadow Imp's jig: a quick plucked run and a jingle."""
    d = 1.2
    run = [523.25, 659.25, 587.33, 698.46, 659.25, 783.99, 698.46, 880.0, 1046.5]
    lay = [(mallet(f, 0.25, tau=0.08, hard=0.6), i * 0.09, 0.45, (i % 3 - 1) * 0.3) for i, f in enumerate(run)]
    jings = [(filt(noise(0.12), 'band', (5000, 11000)) * dec(0.12, 0.035), k * 0.18, 0.25) for k in range(5)]
    x = mix(d + 0.1, *lay, *jings)
    return master(x, tail=0.15, verb=dict(decay=0.7, mix=0.18, damp=7000), comp=False)

def snd_nut_stash():
    """Sneaky Squirrel's Nut Stash: a quick chitter and a clatter of acorns."""
    d = 1.0
    chit = []
    for i in range(6):
        f = rng.uniform(2600, 3400)
        c = osc(curve(0.035, [(0, f), (0.035, f * 1.3)]), d=0.035) * env_pts(0.035, [(0, 0), (0.004, 1), (0.035, 0)])
        chit.append((c, i * 0.05, 0.35, 0.2))
    nuts = [(mallet(rng.uniform(900, 1500), 0.12, tau=0.03, hard=1.5), 0.35 + rng.uniform(0, 0.45), 0.35, rng.uniform(-0.6, 0.6)) for _ in range(10)]
    x = mix(d + 0.1, *chit, *nuts)
    return master(x, tail=0.1, verb=dict(decay=0.5, mix=0.14, damp=6000), comp=False)

def snd_crab_clack():
    """Bubble Crab's dance: claws clacking a castanet rhythm, with a bubble pop."""
    d = 1.0
    def clack():
        return norm(svf(fit(click(0.003, 1000) * 6, N(0.06)), rng.uniform(2200, 2800), q=9, mode='bp')) * dec(0.06, 0.02)
    pattern = [0, 0.12, 0.18, 0.36, 0.48, 0.54, 0.72]
    lay = [(clack(), t, 0.6, 0.4 * (-1) ** i) for i, t in enumerate(pattern)]
    pop = osc(sweep(420, 1400, 0.09, curve=4), d=0.09) * dec(0.09, 0.025, 0.002)
    x = mix(d + 0.1, *lay, (pop, 0.82, 0.5))
    return master(x, tail=0.1, verb=dict(decay=0.45, mix=0.14, damp=6000), comp=False, drive=7)

SOUNDS = {
    # specials
    'rex-roar': snd_rex_roar, 'rex-cannon': snd_rex_cannon, 'haunted-forest': snd_haunted_forest,
    'tidal-rage': snd_tidal_rage, 'splash': snd_splash, 'stone-rumble': snd_stone_rumble, 'sword-draw': snd_sword_draw,
    'potion-storm': snd_potion_storm, 'glass-pop': snd_glass_pop, 'midnight-storm': snd_midnight_storm,
    'power-paws': snd_power_paws, 'paw-stamp': snd_paw_stamp, 'fresh-batteries': snd_fresh_batteries,
    'cannon-shot': snd_cannon_shot, 'giggle': snd_giggle, 'snikt': snd_snikt, 'slide-whistle': snd_slide_whistle,
    'pumpkin-thonk': snd_pumpkin_thonk, 'huff-puff': snd_huff_puff, 'orbital-strike': snd_orbital_strike,
    # other move sounds
    'servo-step': snd_servo_step, 'hook-shing': snd_hook_shing, 'squawk': snd_squawk, 'barrel-clonk': snd_barrel_clonk,
    'bone-rattle': snd_bone_rattle, 'sniff': snd_sniff, 'howl': snd_howl, 'baa': snd_baa, 'plasma-sweep': snd_plasma_sweep,
    'gravity-vwoom': snd_gravity_vwoom, 'shield-zap': snd_shield_zap, 'plaque-swing': snd_plaque_swing,
    'shield-up': snd_shield_up, 'dizzy': snd_dizzy,
    # minions
    'leaf-swirl': snd_leaf_swirl, 'toy-trumpet': snd_toy_trumpet, 'ribbit': snd_ribbit, 'imp-jig': snd_imp_jig,
    'nut-stash': snd_nut_stash, 'crab-clack': snd_crab_clack,
}

# Loudness ceilings (LUFS). Pure tones read far louder than noisy hits at the same peak, so each file is
# measured after rendering and turned down to its ceiling if it's over. The PR 27 set sits between -8 and -18.
CAP = {'slide-whistle': -12, 'howl': -11, 'toy-trumpet': -11, 'dizzy': -12, 'giggle': -12, 'squawk': -10.5,
       'gravity-vwoom': -11, 'baa': -12, 'sniff': -13}
CAP_DEFAULT = -9.5

def lufs(path):
    r = subprocess.run(['ffmpeg', '-hide_banner', '-i', path, '-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr
    for line in r.splitlines()[::-1]:
        if line.strip().startswith('I:'):
            return float(line.split()[1])
    return -70.0

SMALL = {'snikt', 'sniff', 'paw-stamp', 'pumpkin-thonk', 'glass-pop', 'bone-rattle', 'servo-step', 'shield-up', 'baa', 'ribbit', 'crab-clack', 'nut-stash'}

def main():
    out = sys.argv[1]
    only = set(sys.argv[2:])
    os.makedirs(out, exist_ok=True)
    for name, fn in SOUNDS.items():
        if only and name not in only:
            continue
        x = fn()
        path = os.path.join(out, name + '.mp3')
        kbps = '80k' if name in SMALL else '96k'
        write(path, x, kbps)
        loud, cap = lufs(path), CAP.get(name, CAP_DEFAULT)
        if loud > cap:
            write(path, x * 10 ** ((cap - loud) / 20), kbps)
        print(f'{name:<16} {len(x) / SR:4.2f}s {os.path.getsize(path) // 1024} KB', flush=True)

if __name__ == '__main__':
    main()
