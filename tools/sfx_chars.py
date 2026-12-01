"""Each toy's own character sounds: the cry (intro, toy pick and win), the plain-attack sound and the
"ouch" when it takes a hit, so no two characters ever share a sound file. Built the same way, and with
the same building blocks, as tools/sfx_moves.py and tools/sfx_design.py: synthesis only (a formant voice
model for the barks, grunts and cackle; wood, metal and water models; filtered noise; a synthetic room).
No recordings, samples or outside packs, so the game owns every one of these outright.

Remy Roo is a small dog, so his sounds are barks, a playful growl and a yelp: short, bright, fast
onsets, a "w-ah" mouth shape and a high small-dog pitch, with none of the roar recipe (sub, slow
growl modulation, heavy drive, low pitch) that Battle Rex uses. Power Paws is rebuilt here with the
same barks for the same reason.

  python tools/sfx_chars.py godot/audio/moves [name ...]

Which character and event plays which file: godot/data/move_sounds.json ("cues").
Sources and licences: docs/ASSET_RIGHTS.md (SFX-moves).
"""
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfx_moves as M
import sfx_design as D
from sfx_design import (SR, T, dec, sweep, osc, noise, filt, svf, sat, norm, st, wide, mix, master, bell,
                        mallet, tailfade, thump, harmonics, sparkle, unison, whoosh_core, write)
from sfx_moves import (N, env_pts, curve, vowel, morph, voice, creak, grains, bubbles, metal, scrape, squeak,
                       toy_note, splash_body)

rng = np.random.default_rng(20261201)
D.rng = rng
M.rng = rng


def scaled(name, k):
    """A vowel's formants for a smaller (k > 1) or bigger (k < 1) mouth."""
    return tuple(f * k for f in vowel(name))


# ---------------------------------------------------------------- Remy Roo (a small dog)

def dog_bark(f0=760, d=0.13, rise=1.12, drop=0.78, k=1.35):
    """One small-dog bark: a "w" onset that opens to "ah" in 25 ms and shuts fast. Thin chest,
    no sub and no growl, a bright mouth (formants scaled up for a small head)."""
    f = curve(d, [(0, f0 * 0.9), (0.022, f0 * rise), (d, f0 * drop)])
    t = np.clip(T(d) / 0.028, 0, 1)
    oo, ah = scaled('oo', k), scaled('ah', k)
    F = [a * (b / a) ** t for a, b in zip(oo, ah)]
    v = voice(f, d, F, Q=(5, 6, 8), G=(1.0, 0.8, 0.45), breath=0.38, rough=0.22, vib=(0, 0), jitter=0.015)
    v = v * env_pts(d, [(0, 0), (0.006, 1), (0.04, 0.85), (d * 0.75, 0.4), (d, 0)])
    puff = filt(noise(0.05), 'band', (1800, 6000)) * dec(0.05, 0.012, 0.001)   # the little "f" at the end
    return D.over(sat(v * 1.6, 1.4), np.concatenate([np.zeros(N(d * 0.7)), puff * 0.25]))


def snd_remy_bark():
    """Remy's cry: two bright, playful barks, the second one higher ("arf-ARF!")."""
    d = 0.62
    x = mix(d, (dog_bark(720, 0.12), 0.0, 0.9, -0.05), (dog_bark(860, 0.14, rise=1.18), 0.2, 1.0, 0.05))
    return master(x, tail=0.08, verb=dict(decay=0.35, mix=0.1, damp=7000), drive=2.0)


def snd_remy_happy():
    """Remy wins: three quick happy yips climbing up, a wag of the tail and a little sparkle."""
    d = 0.95
    wag = D.over(*[np.concatenate([np.zeros(N(0.05 + 0.07 * i)), filt(noise(0.05), 'band', (900, 3000)) * dec(0.05, 0.015, 0.003)])
                   for i in range(4)])
    x = mix(d, (dog_bark(820, 0.1, rise=1.2, drop=0.9), 0.0, 0.85, -0.15), (dog_bark(920, 0.1, rise=1.2, drop=0.92), 0.14, 0.85, 0.0),
            (dog_bark(1040, 0.13, rise=1.25, drop=0.85), 0.28, 1.0, 0.15), (wag, 0.45, 0.25),
            (sparkle(0.4, density=40, lo=5000, hi=9000), 0.45, 0.12))
    return master(x, tail=0.1, verb=dict(decay=0.45, mix=0.12, damp=7000), drive=2.0)


def snd_remy_growl():
    """Remy's attack: a short puppy "grrr" (fast vocal-fry pulses, mouth nearly shut), then a "ruff!"."""
    d = 0.3
    f = curve(d, [(0, 230), (0.15, 260), (d, 240)])
    v = voice(f, d, scaled('uh', 1.3), Q=(6, 7, 9), G=(1.0, 0.55, 0.2), breath=0.3, rough=0.5, vib=(0, 0), jitter=0.02)
    fry = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * np.cumsum(np.full(N(d), 27.0)) / SR))   # 27 pulses a second: a purr-growl, not a roar
    v = filt(v * fry, 'low', 2200) * env_pts(d, [(0, 0), (0.04, 0.9), (0.22, 1), (d, 0.3)])
    x = mix(d + 0.2, (v, 0, 0.7), (dog_bark(700, 0.12, rise=1.1, drop=0.75), 0.26, 1.0))
    return master(x, tail=0.06, verb=dict(decay=0.3, mix=0.08, damp=7000), drive=2.0)


def snd_remy_yelp():
    """Remy gets bonked: one quick high "yipe!" that squeaks up and falls away."""
    d = 0.28
    f = curve(d, [(0, 900), (0.035, 1350), (0.12, 1200), (d, 650)])
    F = morph(d, 'ee', 'ih', 0.0, 1.0)
    F = [a * 1.25 for a in F]
    v = voice(f, d, F, Q=(6, 8, 9), G=(1.0, 0.7, 0.35), breath=0.15, rough=0.08, vib=(0, 0), jitter=0.01)
    v = v * env_pts(d, [(0, 0), (0.005, 1), (0.08, 0.8), (d, 0)])
    x = mix(d + 0.1, (v, 0, 1.0))
    return master(x, tail=0.05, verb=dict(decay=0.3, mix=0.1, damp=7000), drive=1.5)


def snd_power_paws():
    """Remy Roo's special: two excited dog barks, then his paws power up with a sparkly rising zing."""
    d = 1.3
    rise = unison(sweep(330, 990, 0.6), 0.6, voices=5, cents=14)
    rise = svf(rise, sweep(600, 6000, 0.6), q=1.2, mode='lp') * (T(0.6) / 0.6) ** 1.5
    sp = sparkle(0.8, density=80, lo=4500, hi=11000, grow=1.0)
    x = mix(d + 0.3, (dog_bark(740, 0.12), 0, 0.85, -0.1), (dog_bark(880, 0.14, rise=1.18), 0.2, 0.9, 0.1), (rise, 0.45, 0.35),
            (bell(1318.5, 0.6, ratio=2.0, index=2.0, tau=0.2), 1.0, 0.3), (wide(sp, 0.008, 0.9), 0.55, 0.28))
    return master(x, tail=0.25, verb=dict(decay=0.9, mix=0.18, damp=6000))


# ---------------------------------------------------------------- Battle Rex and Rexlet

def snd_rex_chomp():
    """Rex's plain attack: a short huff and a big toy-jaw CHOMP (plastic teeth clacking shut)."""
    d = 0.45
    huff = voice(curve(0.16, [(0, 110), (0.16, 90)]), 0.16, scaled('ah', 0.8), breath=0.7, sub=0.3, vib=(0, 0))
    huff = huff * env_pts(0.16, [(0, 0), (0.03, 1), (0.16, 0)])
    clack = filt(noise(0.03), 'band', (900, 5000)) * dec(0.03, 0.006, 0.0005)
    teeth = mallet(1180, 0.12, tau=0.05, hard=1.4)
    body = thump(140, 70, 0.2, 0.05, drive=2.5)
    x = mix(d, (huff, 0, 0.6), (clack, 0.16, 0.7), (teeth, 0.16, 0.5), (body, 0.16, 1.0), (harmonics(body), 0.16, 0.6))
    return master(x, tail=0.06, verb=dict(decay=0.35, mix=0.1, damp=6000), drive=8.0)


def snd_rex_grunt():
    """Rex takes a hit: a low, short "hrrmf!" (no roar: a closed mouth, quick and falling)."""
    d = 0.34
    f = curve(d, [(0, 120), (0.05, 135), (d, 80)])
    v = voice(f, d, scaled('uh', 0.75), Q=(5, 6, 8), G=(1.0, 0.5, 0.2), breath=0.3, sub=0.5, rough=0.2, vib=(0, 0))
    v = filt(v, 'low', 1400) * env_pts(d, [(0, 0), (0.015, 1), (0.12, 0.7), (d, 0)])
    x = mix(d + 0.1, (sat(v * 1.5, 1.8), 0, 1.0), (harmonics(v), 0, 0.4))
    return master(x, tail=0.05, verb=dict(decay=0.3, mix=0.08, damp=5000))


def snd_rexlet_rawr():
    """Rexlet, the baby dino: a tiny squeaky "rawr!" with a squeaky-toy wheeze, cute rather than big."""
    d = 0.5
    f = curve(d, [(0, 420), (0.06, 560), (0.3, 520), (d, 380)])
    v = voice(f, d, morph(d, 'ah', 'oh'), Q=(6, 7, 9), breath=0.25, rough=0.15, vib=(7, 0.03))
    v = v * env_pts(d, [(0, 0), (0.03, 1), (0.35, 0.8), (d, 0)])
    sq = squeak(0.2, [(0, 1600), (0.1, 2100), (0.2, 1500)])
    x = mix(d + 0.15, (v, 0, 0.9), (sq, 0.32, 0.25))
    return master(x, tail=0.06, verb=dict(decay=0.3, mix=0.1, damp=7000), drive=2.0)


# ---------------------------------------------------------------- Spooky Tree and Spooky Sprout

def snd_tree_groan():
    """Spooky Tree's cry: a slow woody creak-groan, like a big branch bending (silly, not scary)."""
    d = 0.9
    c = creak(d, [18, 34, 46, 30, 16], res=(380, 820), q=(12, 10))
    lowc = creak(d, [9, 14, 11, 8], res=(180, 420), q=(10, 9))
    rust = filt(noise(d, 'pink'), 'band', (2500, 7000)) * env_pts(d, [(0, 0), (0.4, 0.2), (0.7, 0.35), (d, 0)])
    x = mix(d + 0.2, (c * env_pts(d, [(0, 0), (0.1, 1), (0.8, 0.8), (d, 0)]), 0, 0.85), (lowc, 0, 0.6), (rust, 0, 0.18))
    return master(x, tail=0.15, verb=dict(decay=0.4, mix=0.14, damp=4000))


def snd_tree_swat():
    """Spooky Tree's attack: a leafy branch whoosh and a hollow wooden KNOCK."""
    d = 0.55
    sw = whoosh_core(0.3, 300, 1100, 400, 0.6)
    leaves = grains(0.3, 300, 2500, 7000, decay=0.25)
    knock = D.over(mallet(310, 0.25, tau=0.08, hard=0.8), mallet(470, 0.18, tau=0.05, hard=0.5) * 0.6)
    body = thump(160, 90, 0.18, 0.04, drive=2)
    x = mix(d, (sw, 0, 0.6), (leaves, 0.05, 0.3), (knock, 0.27, 0.9), (body, 0.27, 0.6))
    return master(x, tail=0.06, verb=dict(decay=0.4, mix=0.14, damp=5000))


def snd_tree_creak():
    """Spooky Tree takes a hit: a quick twig CRACK and a short creak, with a few leaves falling."""
    d = 0.45
    crack = filt(noise(0.02), 'band', (1500, 6000)) * dec(0.02, 0.004, 0.0003)
    c = creak(0.3, [40, 60, 25], res=(520, 1100), q=(14, 11)) * env_pts(0.3, [(0, 1), (0.3, 0)])
    leaves = grains(0.35, 120, 3000, 8000, decay=0.2)
    x = mix(d, (crack, 0, 0.9), (c, 0.02, 0.7), (leaves, 0.05, 0.22))
    return master(x, tail=0.06, verb=dict(decay=0.35, mix=0.12, damp=5000))


# ---------------------------------------------------------------- Ragin' Rockfish and Rock Minnow

def snd_rockfish_blub():
    """Ragin' Rockfish's cry: a gurgly "blub-blub-BLUB!" from deep in his belly, with bubbles."""
    d = 0.9
    def blub(f, dd):
        v = voice(curve(dd, [(0, f), (dd, f * 1.4)]), dd, morph(dd, 'oo', 'uh'), Q=(6, 7, 9), breath=0.2, rough=0.3, vib=(0, 0))
        return v * env_pts(dd, [(0, 0), (0.01, 1), (dd * 0.6, 0.6), (dd, 0)])
    bub = bubbles(d, 18, lo=300, hi=900, ratio=2.4)
    x = mix(d + 0.15, (blub(150, 0.12), 0, 0.8), (blub(170, 0.12), 0.16, 0.8), (blub(130, 0.22), 0.33, 1.0),
            (bub, 0.05, 0.45), (thump(120, 60, 0.2, 0.06), 0.33, 0.3))
    return master(x, tail=0.1, verb=dict(decay=0.5, mix=0.18, damp=4500))


def snd_rockfish_slap():
    """Rockfish's attack: a fast fin whoosh and a big wet tail SLAP."""
    d = 0.5
    sw = whoosh_core(0.22, 400, 1500, 500, 0.6)
    burst, plop, drops = splash_body(0.3, 0.6)
    slap = filt(noise(0.04), 'band', (600, 4000)) * dec(0.04, 0.01, 0.0005)
    x = mix(d, (sw, 0, 0.55), (slap, 0.2, 1.0), (burst, 0.2, 0.5), (drops, 0.22, 0.3), (thump(150, 80, 0.15, 0.04), 0.2, 0.5))
    return master(x, tail=0.06, verb=dict(decay=0.35, mix=0.12, damp=5000))


def snd_rockfish_gulp():
    """Rockfish takes a hit: a startled "gloop!" (a big bubble popping up) and a spray of small bubbles."""
    d = 0.42
    g = osc(sweep(180, 520, 0.12, curve=2.5), d=0.12) * dec(0.12, 0.05, 0.003)
    v = voice(curve(0.18, [(0, 260), (0.18, 160)]), 0.18, scaled('oh', 0.9), breath=0.25, rough=0.35, vib=(0, 0))
    v = v * env_pts(0.18, [(0, 0), (0.01, 1), (0.18, 0)])
    x = mix(d, (g, 0, 0.8), (v, 0.03, 0.7), (bubbles(0.35, 12, lo=700, hi=1600, ratio=2.0), 0.05, 0.4))
    return master(x, tail=0.05, verb=dict(decay=0.35, mix=0.14, damp=5000))


def snd_minnow_blip():
    """Rock Minnow: a little "bloop-bloop" with a tiny tail-flick splash (much smaller than Rockfish)."""
    d = 0.55
    b1 = osc(sweep(500, 1300, 0.07, curve=2.5), d=0.07) * dec(0.07, 0.03, 0.002)
    b2 = osc(sweep(650, 1600, 0.07, curve=2.5), d=0.07) * dec(0.07, 0.03, 0.002)
    burst, plop, drops = splash_body(0.25, 0.35)
    x = mix(d, (b1, 0, 0.8), (b2, 0.11, 0.8), (burst, 0.22, 0.35), (drops, 0.24, 0.35))
    return master(x, tail=0.06, verb=dict(decay=0.3, mix=0.12, damp=6000), drive=2.0)


# ---------------------------------------------------------------- Young Arthur

def boy_grunt(f0, d, vw='uh', k=1.1, fall=0.75):
    f = curve(d, [(0, f0), (0.03, f0 * 1.06), (d, f0 * fall)])
    v = voice(f, d, scaled(vw, k), Q=(5, 7, 9), G=(1.0, 0.6, 0.3), breath=0.35, rough=0.06, vib=(0, 0))
    return v * env_pts(d, [(0, 0), (0.008, 1), (d * 0.5, 0.7), (d, 0)])


def snd_arthur_hup():
    """Young Arthur's cry: a brave little "hup!" and his sword ringing as he lifts it."""
    d = 0.9
    ring = metal(1760, 0.8, tau=0.7)
    shing = scrape(0.18, 2500, 6500, q=6) * env_pts(0.18, [(0, 0), (0.05, 1), (0.18, 0)])
    x = mix(d, (boy_grunt(300, 0.16), 0, 0.8), (shing, 0.12, 0.35), (ring, 0.16, 0.35),
            (bell(2637, 0.5, ratio=1.0, index=0.8, tau=0.2), 0.18, 0.12))
    return master(x, tail=0.12, verb=dict(decay=0.6, mix=0.16, damp=6000))


def snd_arthur_clang():
    """Arthur's attack: a quick sword swish and a bright CLANG."""
    d = 0.55
    sw = whoosh_core(0.2, 700, 2800, 900, 0.65)
    clang = D.over(metal(1320, 0.45, tau=0.35), metal(1985, 0.35, tau=0.25) * 0.5)
    x = mix(d, (sw, 0, 0.55), (clang, 0.17, 0.6), (filt(noise(0.02), 'high', 3000) * dec(0.02, 0.004), 0.17, 0.5))
    return master(x, tail=0.08, verb=dict(decay=0.45, mix=0.14, damp=6500))


def snd_arthur_oof():
    """Arthur takes a hit: a short boyish "oof!" and a clank of his helmet."""
    d = 0.4
    x = mix(d, (boy_grunt(330, 0.15, 'oo', 1.05, 0.7), 0, 0.85), (metal(980, 0.2, tau=0.12) * 0.5, 0.0, 0.3))
    return master(x, tail=0.05, verb=dict(decay=0.3, mix=0.1, damp=6000))


# ---------------------------------------------------------------- Wicked Wanda and Bog Frog

def snd_wanda_cackle():
    """Wicked Wanda's cry: a wobbly, silly "hee-hee-hee!" cackle with a magic twinkle."""
    d = 1.0
    out = []
    for i, (at, f) in enumerate([(0.0, 620), (0.13, 680), (0.26, 740), (0.39, 800)]):
        dd = 0.11 if i < 3 else 0.2
        v = voice(curve(dd, [(0, f * 1.1), (dd, f * 0.85)]), dd, scaled('ee', 1.05), Q=(6, 8, 9), breath=0.3,
                  rough=0.25, vib=(11, 0.05))
        out.append((v * env_pts(dd, [(0, 0), (0.008, 1), (dd, 0)]), at, 0.8))
    tw = sparkle(0.5, density=50, lo=4000, hi=9000)
    x = mix(d, *out, (tw, 0.45, 0.25))
    return master(x, tail=0.12, verb=dict(decay=0.6, mix=0.18, damp=6000), drive=2.0)


def snd_wanda_zap():
    """Wanda's attack: a wand flick, a wobbly magic "zwoop" and a twinkle."""
    d = 0.55
    zw = unison(curve(0.3, [(0, 400), (0.12, 1400), (0.3, 900)]), 0.3, voices=3, cents=25, kind='tri')
    zw = zw * (1 + 0.4 * np.sin(2 * np.pi * 18 * T(0.3))) * env_pts(0.3, [(0, 0), (0.02, 1), (0.3, 0)])
    flick = filt(noise(0.05), 'band', (2000, 7000)) * dec(0.05, 0.01, 0.002)
    x = mix(d, (flick, 0, 0.5), (zw, 0.02, 0.5), (sparkle(0.35, density=70, lo=5000, hi=10000), 0.15, 0.3))
    return master(x, tail=0.08, verb=dict(decay=0.45, mix=0.16, damp=7000))


def snd_wanda_eek():
    """Wanda takes a hit: a quick, comic "eek!" and her hat brim flapping."""
    d = 0.35
    v = voice(curve(0.2, [(0, 900), (0.04, 1150), (0.2, 950)]), 0.2, scaled('ee', 1.1), Q=(6, 8, 9), breath=0.25, rough=0.15, vib=(9, 0.04))
    v = v * env_pts(0.2, [(0, 0), (0.006, 1), (0.2, 0)])
    flap = filt(noise(0.12), 'band', (500, 2000)) * env_pts(0.12, [(0, 0), (0.03, 1), (0.12, 0)])
    x = mix(d, (v, 0, 0.85), (flap, 0.08, 0.3))
    return master(x, tail=0.05, verb=dict(decay=0.35, mix=0.12, damp=6000), drive=2.0)


# ---------------------------------------------------------------- Czernobog (his spoken lines stay his own)

def snd_czernobog_wings():
    """Czernobog's cry: two big slow wing beats and a deep, soft "hmmm" rumble (big, not scary)."""
    d = 1.15
    def beat(dd=0.35):
        return whoosh_core(dd, 150, 500, 180, 0.45) + st(filt(noise(dd, 'brown'), 'low', 300) * env_pts(dd, [(0, 0), (0.15, 1), (dd, 0)]) * 0.4)
    hum = voice(curve(0.7, [(0, 70), (0.7, 62)]), 0.7, scaled('oh', 0.7), Q=(4, 5, 7), G=(1, 0.4, 0.1), breath=0.2, sub=0.4, vib=(4, 0.01))
    hum = filt(hum, 'low', 900) * env_pts(0.7, [(0, 0), (0.2, 1), (0.7, 0)])
    x = mix(d, (beat(), 0, 0.8, -0.3), (beat(), 0.38, 0.8, 0.3), (hum, 0.3, 0.55), (harmonics(hum), 0.3, 0.3))
    return master(x, tail=0.2, verb=dict(decay=1.0, mix=0.22, damp=3500))


def snd_czernobog_swoop():
    """Czernobog's attack: a deep wing swoop that rushes past, ending in a soft shadowy thump."""
    d = 0.6
    sw = whoosh_core(0.4, 200, 900, 250, 0.7)
    x = mix(d, (sw, 0, 0.8), (thump(100, 50, 0.25, 0.07, drive=2), 0.35, 0.6), (sparkle(0.2, density=30, lo=3000, hi=6000), 0.35, 0.1))
    return master(x, tail=0.08, verb=dict(decay=0.6, mix=0.18, damp=4000))


def snd_czernobog_huff():
    """Czernobog takes a hit: a deep, surprised "hoh!" with a ruffle of feathers."""
    d = 0.45
    v = voice(curve(0.22, [(0, 95), (0.04, 110), (0.22, 70)]), 0.22, scaled('oh', 0.75), Q=(4, 5, 7), breath=0.4, sub=0.3, vib=(0, 0))
    v = filt(v, 'low', 1200) * env_pts(0.22, [(0, 0), (0.01, 1), (0.22, 0)])
    ruffle = grains(0.25, 400, 800, 3000, decay=0.15)
    x = mix(d, (v, 0, 0.9), (ruffle, 0.03, 0.35), (harmonics(v), 0, 0.3))
    return master(x, tail=0.06, verb=dict(decay=0.45, mix=0.14, damp=4000))


# ---------------------------------------------------------------- William Bassford (a singing fish plaque)

def snd_bass_jingle():
    """Bassford's cry: his motor whirs, the plaque flaps and a toy speaker plays "doo-be-doo!"."""
    d = 1.0
    whir = osc(curve(0.25, [(0, 180), (0.25, 320)]), 'saw', d=0.25) * 0.3
    whir = filt(whir * (1 + 0.5 * np.sign(np.sin(2 * np.pi * 40 * T(0.25)))), 'band', (300, 2500)) * env_pts(0.25, [(0, 0), (0.05, 1), (0.25, 0)])
    flap = filt(noise(0.04), 'band', (400, 2000)) * dec(0.04, 0.01)
    notes = [(0.25, 392.0, 0.12), (0.4, 440.0, 0.12), (0.55, 523.3, 0.3)]
    x = mix(d, (whir, 0, 0.5), (flap, 0.22, 0.6), *[(toy_note(f, dd), at, 0.45) for at, f, dd in notes])
    return master(x, tail=0.1, verb=dict(decay=0.4, mix=0.12, damp=5000))


def snd_bass_squeak():
    """Bassford takes a hit: a rubbery fish squeak and a clunk of his gears."""
    d = 0.4
    sq = squeak(0.16, [(0, 900), (0.05, 1300), (0.16, 800)], q=7)
    gear = D.over(mallet(240, 0.15, tau=0.05, hard=1.2), filt(noise(0.03), 'band', (800, 3000)) * dec(0.03, 0.008))
    x = mix(d, (sq, 0, 0.7), (gear, 0.1, 0.6))
    return master(x, tail=0.05, verb=dict(decay=0.3, mix=0.1, damp=5000))


# ---------------------------------------------------------------- Capt'n Crookhook

def pirate_voice(f, d, vw='aa'):
    v = voice(curve(d, f), d, scaled(vw, 0.85), Q=(4, 6, 8), G=(1.0, 0.6, 0.3), breath=0.3, rough=0.35, vib=(5, 0.02))
    return filt(v, 'low', 2600)


def snd_crookhook_arr():
    """Capt'n Crookhook's cry: a hearty, rolling pirate "arrr!" (a low grunt with a rolled r-buzz)."""
    d = 0.75
    v = pirate_voice([(0, 140), (0.08, 165), (0.45, 150), (0.6, 120)], 0.6)
    roll = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 22 * T(0.6)))   # the rolled r
    v = v * np.where(T(0.6) > 0.18, roll, 1.0) * env_pts(0.6, [(0, 0), (0.03, 1), (0.45, 0.8), (0.6, 0)])
    x = mix(d, (v, 0, 0.9), (harmonics(v), 0, 0.2))
    return master(x, tail=0.08, verb=dict(decay=0.45, mix=0.14, damp=5000))


def snd_crookhook_oof():
    """Crookhook takes a hit: a short "argh!" and his hook clinking."""
    d = 0.4
    v = pirate_voice([(0, 170), (0.04, 185), (0.22, 120)], 0.22, 'ah') * env_pts(0.22, [(0, 0), (0.01, 1), (0.22, 0)])
    x = mix(d, (v, 0, 0.9), (metal(2400, 0.2, tau=0.1), 0.05, 0.12))
    return master(x, tail=0.05, verb=dict(decay=0.35, mix=0.1, damp=5000))


def snd_crookhook_splash():
    """The broadside's last cannonball: a heavy "ka-SPLOOSH" into the sea (deeper than Rockfish's splash)."""
    d = 1.0
    burst, plop, drops = splash_body(0.8, 1.4)
    x = mix(d, (thump(90, 45, 0.3, 0.08, drive=3), 0, 0.7), (burst, 0.02, 0.8), (plop, 0.02, 0.5), (drops, 0.05, 0.5),
            (filt(noise(0.7, 'pink'), 'low', 1200) * env_pts(0.7, [(0, 0), (0.05, 1), (0.7, 0)]), 0.05, 0.35))
    return master(x, tail=0.12, verb=dict(decay=0.7, mix=0.2, damp=4000))


def snd_crookhook_squeezebox():
    """Crookhook wins: a jaunty three-chord squeezebox flourish."""
    d = 1.0
    out = []
    for i, ch in enumerate([(392.0, 493.9), (523.3, 659.3), (659.3, 784.0)]):
        for f in ch:
            reed = unison(f * (1 + 0.004 * np.sin(2 * np.pi * 6 * T(0.26))), 0.26, voices=3, cents=9)
            reed = filt(reed, 'low', 2200) * env_pts(0.26, [(0, 0), (0.03, 1), (0.2, 0.8), (0.26, 0)])
            out.append((reed, i * 0.2, 0.3))
    x = mix(d, *out)
    return master(x, tail=0.12, verb=dict(decay=0.5, mix=0.14, damp=5000))


# ---------------------------------------------------------------- Jack-Knife, Wolfgang, Galactic Hunter, Jitterbones

def snd_jackknife_bonk():
    """Jack-Knife takes a hit: a hollow pumpkin "bonk" and a rustle of straw."""
    d = 0.42
    bonk = osc(sweep(320, 160, 0.15, curve=2), d=0.15) * dec(0.15, 0.05, 0.001)
    straw = grains(0.3, 350, 2500, 8000, decay=0.18)
    x = mix(d, (bonk, 0, 0.8), (harmonics(bonk, 300, 1200), 0, 0.3), (straw, 0.02, 0.35))
    return master(x, tail=0.05, verb=dict(decay=0.35, mix=0.12, damp=5000))


def snd_wolf_swipe():
    """Big Bad Wolfgang's plain attack: a furry paw swipe and a heavy thud (his own, not Remy's paw)."""
    d = 0.5
    sw = whoosh_core(0.22, 250, 900, 300, 0.6)
    fur = filt(noise(0.2), 'band', (1500, 5000)) * env_pts(0.2, [(0, 0), (0.12, 1), (0.2, 0)])
    body = thump(120, 60, 0.25, 0.06, drive=3)
    x = mix(d, (sw, 0, 0.55), (fur, 0.04, 0.25), (body, 0.2, 0.8), (harmonics(body), 0.2, 0.4))
    return master(x, tail=0.06, verb=dict(decay=0.4, mix=0.12, damp=5000))


def snd_wolf_yowl():
    """Wolfgang takes a hit: a short, cartoony "ow-oo!" (a mini howl that bends up and drops)."""
    d = 0.45
    f = curve(0.32, [(0, 300), (0.08, 420), (0.32, 250)])
    v = voice(f, 0.32, morph(0.32, 'ah', 'oo'), Q=(5, 7, 9), breath=0.2, rough=0.1, vib=(6, 0.02))
    v = v * env_pts(0.32, [(0, 0), (0.02, 1), (0.32, 0)])
    x = mix(d, (v, 0, 0.9))
    return master(x, tail=0.06, verb=dict(decay=0.5, mix=0.16, damp=5000), drive=2.0)


def snd_hunter_clank():
    """Galactic Hunter takes a hit: an armour CLANK and a servo whining down (no breathing, by design)."""
    d = 0.45
    clank = metal(620, 0.3, parts=((1, 0.5, 1.0), (2.3, 0.3, 0.6), (4.1, 0.15, 0.4)), tau=0.4)
    servo = osc(curve(0.3, [(0, 900), (0.3, 300)]), 'saw', d=0.3) * env_pts(0.3, [(0, 0), (0.03, 1), (0.3, 0)])
    servo = filt(servo, 'band', (400, 3000))
    x = mix(d, (clank, 0, 0.7), (filt(noise(0.02), 'high', 2000) * dec(0.02, 0.005), 0, 0.5), (servo, 0.05, 0.25))
    return master(x, tail=0.06, verb=dict(decay=0.35, mix=0.12, damp=6000))


def snd_jitterbones_clack():
    """Jitterbones: a bouncy bone-xylophone run going down and up (wood-like, unlike Jack-Knife's rattle)."""
    d = 0.75
    notes = [659.3, 587.3, 523.3, 587.3, 659.3, 784.0]
    x = mix(d, *[(D.over(mallet(f, 0.18, tau=0.06, hard=1.0), filt(noise(0.01), 'band', (2000, 6000)) * dec(0.01, 0.002) * 0.3),
                  i * 0.08, 0.5, (i % 2) * 0.4 - 0.2) for i, f in enumerate(notes)])
    return master(x, tail=0.08, verb=dict(decay=0.4, mix=0.14, damp=6000), drive=2.0)


def snd_wolf_awoo():
    """Wolfgang on the toy pick: a short, friendly "a-wooo" (his full howl is his fight cry)."""
    d = 0.9
    f = curve(0.7, [(0, 260), (0.18, 400), (0.5, 420), (0.7, 320)])
    v = voice(f, 0.7, morph(0.7, 'ah', 'oo', 0.0, 0.4), Q=(5, 7, 9), breath=0.15, rough=0.05, vib=(5, 0.015))
    v = v * env_pts(0.7, [(0, 0), (0.06, 1), (0.55, 0.85), (0.7, 0)])
    x = mix(d, (v, 0, 0.9))
    return master(x, tail=0.1, verb=dict(decay=0.6, mix=0.18, damp=5000), drive=2.0)


# ---------------------------------------------------------------- the board minions' attack and ouch

def tick(f, d=0.12, tau=0.03, hard=1.0):
    return mallet(f, d, tau=tau, hard=hard)


def small_whoosh(f0=500, f1=2000, d=0.16):
    return whoosh_core(d, f0, f1, f0 * 1.2, 0.6)


def minion(layers, d, verb_decay=0.3):
    return master(mix(d, *layers), tail=0.05, verb=dict(decay=verb_decay, mix=0.1, damp=6000), drive=2.0)


def snd_rexlet_nibble():
    """Rexlet bites: a tiny plastic-tooth "nom" clack."""
    return minion([(small_whoosh(600, 2200, 0.12), 0, 0.4), (filt(noise(0.02), 'band', (1500, 6000)) * dec(0.02, 0.004), 0.1, 0.8),
                   (tick(1700, 0.1, 0.02, 1.4), 0.1, 0.4), (thump(260, 140, 0.1, 0.03), 0.1, 0.5)], 0.35)


def snd_rexlet_eep():
    """Rexlet gets bonked: a squeaky little "eep!"."""
    v = voice(curve(0.16, [(0, 700), (0.03, 900), (0.16, 600)]), 0.16, morph(0.16, 'ee', 'ih'), breath=0.2, rough=0.1, vib=(0, 0))
    return minion([(v * env_pts(0.16, [(0, 0), (0.006, 1), (0.16, 0)]), 0, 0.9)], 0.3)


def snd_sprout_poke():
    """Spooky Sprout pokes: a twiggy swish and a small hollow wood tick."""
    return minion([(small_whoosh(400, 1600, 0.15), 0, 0.45), (tick(620, 0.1, 0.03, 0.6), 0.13, 0.7), (grains(0.12, 200, 3000, 7000), 0.13, 0.2)], 0.35)


def snd_sprout_crackle():
    """Spooky Sprout takes a hit: a crunch of dry leaves and a tiny creak."""
    c = creak(0.18, [50, 70, 35], res=(700, 1500), q=(12, 10)) * env_pts(0.18, [(0, 1), (0.18, 0)])
    return minion([(grains(0.25, 600, 2000, 8000, decay=0.12), 0, 0.5), (c, 0.02, 0.5)], 0.35)


def snd_minnow_flick():
    """Rock Minnow's fin slap: a little wet flick."""
    burst, plop, drops = splash_body(0.18, 0.25)
    return minion([(small_whoosh(800, 2600, 0.1), 0, 0.35), (filt(noise(0.025), 'band', (900, 5000)) * dec(0.025, 0.006), 0.09, 0.8),
                   (drops, 0.1, 0.4)], 0.3)


def snd_minnow_bloop():
    """Rock Minnow takes a hit: one bubble going "bloop" downwards."""
    b = osc(sweep(1100, 380, 0.12, curve=1.5), d=0.12) * dec(0.12, 0.05, 0.002)
    return minion([(b, 0, 0.9), (bubbles(0.2, 5, lo=900, hi=1800, ratio=1.8), 0.05, 0.3)], 0.3)


def snd_squire_tap():
    """Tin Squire's wooden sword: a wind-up click and a "tok" on the target."""
    clicks = D.over(*[np.concatenate([np.zeros(N(0.025 * i)), filt(noise(0.006), 'high', 3000) * dec(0.006, 0.0015)]) for i in range(4)])
    return minion([(clicks, 0, 0.4), (small_whoosh(500, 1800, 0.12), 0.08, 0.35), (tick(820, 0.12, 0.03, 0.9), 0.18, 0.8)], 0.32)


def snd_squire_clank():
    """Tin Squire takes a hit: a tin-can clank and a little spring "boing"."""
    boing = osc(440 * (1 + 0.25 * np.sin(2 * np.pi * 14 * T(0.3)) * dec(0.3, 0.12)), d=0.3) * dec(0.3, 0.1, 0.002)
    return minion([(metal(1450, 0.2, tau=0.12), 0, 0.5), (boing, 0.03, 0.45)], 0.42)


def snd_frog_thwip():
    """Bog Frog's tongue flick: a fast rubbery "thwip"."""
    th = osc(sweep(300, 2400, 0.07, curve=2), d=0.07) * dec(0.07, 0.025, 0.001)
    return minion([(th, 0, 0.8), (filt(noise(0.03), 'band', (2000, 6000)) * dec(0.03, 0.006), 0.05, 0.4)], 0.3)


def snd_frog_croak():
    """Bog Frog takes a hit: a startled little "rib!" croak, higher than his big ribbit."""
    v = voice(curve(0.12, [(0, 380), (0.12, 300)]), 0.12, scaled('ih', 1.1), breath=0.2, rough=0.6, vib=(0, 0))
    puls = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 45 * T(0.12)))
    return minion([(v * puls * env_pts(0.12, [(0, 0), (0.005, 1), (0.12, 0)]), 0, 0.9)], 0.3)


def snd_imp_scratch():
    """Shadow Imp's scratch: three quick "skritch" scrapes."""
    return minion([(scrape(0.06, 1800 + 400 * i, 3200 + 500 * i, q=5) * env_pts(0.06, [(0, 0), (0.01, 1), (0.06, 0)]), 0.07 * i, 0.5,
                    (i - 1) * 0.3) for i in range(3)], 0.3)


def snd_imp_poof():
    """Shadow Imp takes a hit: a soft smoky "poof" and a tiny squeak."""
    poof = filt(noise(0.2, 'pink'), 'low', 1500) * env_pts(0.2, [(0, 0), (0.02, 1), (0.2, 0)])
    sq = squeak(0.08, [(0, 1900), (0.04, 2300), (0.08, 1800)])
    return minion([(poof, 0, 0.7), (sq, 0.04, 0.3)], 0.4)


def snd_bones_bonk():
    """Jitterbones' bone bonk: a hollow, woody "tonk"."""
    return minion([(small_whoosh(450, 1700, 0.14), 0, 0.4), (tick(520, 0.15, 0.05, 1.2), 0.12, 0.8), (tick(1040, 0.08, 0.02), 0.12, 0.2)], 0.32)


def snd_bones_scatter():
    """Jitterbones takes a hit: his bones clatter apart and click back together."""
    notes = [1200, 900, 1500, 1000, 1300]
    return minion([(tick(f, 0.06, 0.015, 1.0), 0.035 * i, 0.4, (i % 2) * 0.5 - 0.25) for i, f in enumerate(notes)], 0.3)


def snd_squirrel_flick():
    """Sneaky Squirrel's tail flick: a bushy swish and a quick chitter."""
    chit = D.over(*[np.concatenate([np.zeros(N(0.035 * i)), osc(sweep(2400, 3200, 0.02), d=0.02) * dec(0.02, 0.006)]) for i in range(4)])
    return minion([(small_whoosh(600, 2400, 0.14), 0, 0.5), (chit, 0.1, 0.35)], 0.3)


def snd_squirrel_squeak():
    """Sneaky Squirrel takes a hit: a chirpy "eek-eek"."""
    a = squeak(0.06, [(0, 2600), (0.03, 3200), (0.06, 2500)])
    return minion([(a, 0, 0.6), (a, 0.09, 0.5)], 0.3)


def snd_crab_pinch():
    """Bubble Crab's pinch: a snippy claw "snip-snap"."""
    sn = lambda f: D.over(filt(noise(0.012), 'band', (2500, 8000)) * dec(0.012, 0.002), tick(f, 0.05, 0.012, 1.2) * 0.4)
    return minion([(sn(2100), 0, 0.7), (sn(2500), 0.07, 0.8)], 0.3)


def snd_crab_bloop():
    """Bubble Crab takes a hit: a burble of bubbles from under his shell."""
    return minion([(bubbles(0.3, 14, lo=400, hi=1100, ratio=2.2), 0, 0.8), (thump(200, 120, 0.1, 0.03), 0, 0.3)], 0.35)


SOUNDS = {
    'remy-bark': snd_remy_bark, 'remy-happy': snd_remy_happy, 'remy-growl': snd_remy_growl, 'remy-yelp': snd_remy_yelp,
    'power-paws': snd_power_paws,
    'rex-chomp': snd_rex_chomp, 'rex-grunt': snd_rex_grunt, 'rexlet-rawr': snd_rexlet_rawr,
    'tree-groan': snd_tree_groan, 'tree-swat': snd_tree_swat, 'tree-creak': snd_tree_creak,
    'rockfish-blub': snd_rockfish_blub, 'rockfish-slap': snd_rockfish_slap, 'rockfish-gulp': snd_rockfish_gulp,
    'minnow-blip': snd_minnow_blip,
    'arthur-hup': snd_arthur_hup, 'arthur-clang': snd_arthur_clang, 'arthur-oof': snd_arthur_oof,
    'wanda-cackle': snd_wanda_cackle, 'wanda-zap': snd_wanda_zap, 'wanda-eek': snd_wanda_eek,
    'czernobog-wings': snd_czernobog_wings, 'czernobog-swoop': snd_czernobog_swoop, 'czernobog-huff': snd_czernobog_huff,
    'bass-jingle': snd_bass_jingle, 'bass-squeak': snd_bass_squeak,
    'crookhook-arr': snd_crookhook_arr, 'crookhook-oof': snd_crookhook_oof, 'crookhook-splash': snd_crookhook_splash,
    'crookhook-squeezebox': snd_crookhook_squeezebox,
    'jackknife-bonk': snd_jackknife_bonk, 'wolf-swipe': snd_wolf_swipe, 'wolf-yowl': snd_wolf_yowl,
    'hunter-clank': snd_hunter_clank, 'jitterbones-clack': snd_jitterbones_clack, 'wolf-awoo': snd_wolf_awoo,
    # board minions: attack and ouch
    'rexlet-nibble': snd_rexlet_nibble, 'rexlet-eep': snd_rexlet_eep, 'sprout-poke': snd_sprout_poke,
    'sprout-crackle': snd_sprout_crackle, 'minnow-flick': snd_minnow_flick, 'minnow-bloop': snd_minnow_bloop,
    'squire-tap': snd_squire_tap, 'squire-clank': snd_squire_clank, 'frog-thwip': snd_frog_thwip, 'frog-croak': snd_frog_croak,
    'imp-scratch': snd_imp_scratch, 'imp-poof': snd_imp_poof, 'bones-bonk': snd_bones_bonk, 'bones-scatter': snd_bones_scatter,
    'squirrel-flick': snd_squirrel_flick, 'squirrel-squeak': snd_squirrel_squeak, 'crab-pinch': snd_crab_pinch,
    'crab-bloop': snd_crab_bloop,
}
MINION_FX = {'rexlet-nibble', 'rexlet-eep', 'sprout-poke', 'sprout-crackle', 'minnow-flick', 'minnow-bloop', 'squire-tap',
             'squire-clank', 'frog-thwip', 'frog-croak', 'imp-scratch', 'imp-poof', 'bones-bonk', 'bones-scatter',
             'squirrel-flick', 'squirrel-squeak', 'crab-pinch', 'crab-bloop'}

# Loudness ceilings (LUFS), as in tools/sfx_moves.py: tonal sounds read louder than noisy hits at the
# same peak, so each file is measured after rendering and turned down to its ceiling if it's over.
CAP = {'wanda-cackle': -13, 'crookhook-squeezebox': -13, 'bass-jingle': -13, 'jitterbones-clack': -13, 'remy-yelp': -13,
       'wanda-eek': -13, 'remy-happy': -12, 'remy-bark': -12, 'rexlet-rawr': -12, 'wolf-yowl': -13, 'minnow-blip': -12}
CAP_DEFAULT = -11.0
SMALL = MINION_FX | {'remy-yelp', 'remy-growl', 'rex-grunt', 'tree-creak', 'rockfish-gulp', 'arthur-oof', 'wanda-eek', 'czernobog-huff',
         'bass-squeak', 'crookhook-oof', 'jackknife-bonk', 'wolf-yowl', 'hunter-clank'}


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
        loud, cap = M.lufs(path), CAP.get(name, CAP_DEFAULT if name != 'power-paws' else M.CAP_DEFAULT)
        if loud > cap:
            write(path, x * 10 ** ((cap - loud) / 20), kbps)
        print(f'{name:<22} {len(x) / SR:4.2f}s {os.path.getsize(path) // 1024} KB {min(loud, cap):6.1f} LUFS', flush=True)


if __name__ == '__main__':
    main()
