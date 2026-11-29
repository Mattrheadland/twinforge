"""Designs the character move sounds, second pass (Matt, Nov 29: "sooo much better but I want another
improvement pass. This time aim higher, need a big leap").

How these are built (tools/sfx_kit.py has the building blocks):
- Every special is layered the way console-game moves are: a wind-up (whoosh, riser or breath), the
  impact (crack, body, sub drop) and a tail (debris, room, a musical sweetener), timed to the
  animation in src/game/director.js.
- Every toy has its own sound signature: a key, a small band of real orchestral instruments and a
  space. Rex is brass and taiko in a hall, Arthur trumpets and bells in a castle, Rockfish harp and
  horns by the sea, Wanda celesta and clarinet, Czernobog low brass and choir under a storm sky,
  Remy xylophone and a boxing bell, Bassford his own tune on a toy synth, Crookhook accordion and
  tuba, Jack-Knife music box and bassoon, Wolfgang tuba and horn in the woods, Commander Payne
  synth brass on a starship. Each toy also gets a finishing hit (`<toy>-finish`) that lands with
  the KA-BOOM word instead of the shared boom.
- The instruments come from the GeneralUser GS SoundFont (the same bank the game's music uses,
  docs/ASSET_RIGHTS.md), played by tools/sf2synth.py. Only its musical instruments and drums are
  used, never its sound-effect presets. Everything else is synthesized here. Every tune and figure
  is original.
- Sounds that repeat inside one move (fish splashes, potion pops, paw stamps, cannon shots, pumpkin
  bombs) get three takes each (`-b`, `-c`), and the game picks a different one each time.
- Each file is mastered to a loudness target by measurement and true-peak limited at -1 dBTP.

  python tools/sfx_moves.py <GeneralUser.sf2> <out dir> [name ...]

Kids 3 to 10: exciting, never harsh or scary. Commander Payne has no breathing and no beam-sword
hum (docs/lore/commander-payne.md). Bassford's tune is the original melody from the first pass.
"""
import os, re, sys, json
import numpy as np
from scipy.signal import lfilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfx_kit as K
from sfx_kit import (SR, N, T, env, glide, dec, sine, saw, square, noise, norm, fit, over, stereo, mono,
                     bq, vf, exciter, bass_harm, mixdown, sub_drop, kick, crack, body_hit, whoosh, riser, debris,
                     modal, METAL_BAR, BLADE, GLASS, WOOD, STONE, PUMPKIN, scrape, grit, bubbles, sparkle, water_body,
                     splash, voice, vowels)
from sf2synth import Bank

BANK = None
GM = dict(celesta=8, glock=9, musicbox=10, vibes=11, marimba=12, xylo=13, tubular=14, accordion=21,
          trem=44, pizz=45, harp=46, timpani=47, strings=48, choir=52, oohs=53,
          trumpet=56, trombone=57, tuba=58, horn=60, brass=61, synbrass=62,
          bassoon=70, clarinet=71, flute=73, choirpad=91, crystal=98, kalimba=108, steel=114, revcym=119)
KIT_STD, KIT_ORCH, KIT_POWER = 0, 48, 16
NOTE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def nm(s):
    if isinstance(s, (int, np.integer)):
        return int(s)
    m = re.fullmatch(r'([A-G])(#|b)?(-?\d)', s)
    return 12 * (int(m.group(3)) + 1) + NOTE[m.group(1)] + {'#': 1, 'b': -1, None: 0}[m.group(2)]


def play(inst, seq, rel=0.3, drums=False, pan=0.0, spread=0.0, tune=0.0, bend=None, hp=None, lp=None):
    """seq: [(time, note, dur[, vel]), ...] on one instrument (GM name or program, or a drum kit)."""
    prog = inst if drums else GM.get(inst, inst)
    parts = []
    for i, ev in enumerate(seq):
        t, note, d = ev[:3]; v = int(np.clip(ev[3] if len(ev) > 3 else 100, 1, 127))
        x = BANK.note(prog, nm(note), d, vel=v, drums=drums, release=rel, tune=tune, bend=bend)
        if spread:
            x = stereo(mono(x), spread * (((i * 0.618) % 1) * 2 - 1))
        parts.append((x, t))
    n = max(N(t) + len(x) for x, t in parts)
    out = np.zeros((n, 2))
    for x, t in parts:
        i = N(t); out[i:i + len(x)] += x
    if hp:
        out = bq(out, 'high', hp)
    if lp:
        out = bq(out, 'low', lp)
    return stereo(out, pan) if pan else out


def drum(kit, key, vel=110, rel=0.6, tune=0.0):
    return play(kit, [(0, key, 0.05, vel)], rel=rel, drums=True, tune=tune)


def chord(inst, notes, at, d, vel=100, rel=0.4, spread=0.5, **kw):
    return play(inst, [(at, n, d, vel) for n in notes], rel=rel, spread=spread, **kw)


def shape(x, pts):
    """Level curve over a whole sound; the last level holds to the end, so nothing gets cut off."""
    xs, ys = zip(*pts)
    e = np.interp(np.arange(len(x)) / SR, xs, ys)
    return x * (e[:, None] if x.ndim == 2 else e)


def L(x, at=0.0, g=1.0, pan=0.0, send=0.2):
    return (x, at, g, pan, send)


def shift(layers, dt):
    return [(x, at + dt, g, p, s) for x, at, g, p, s in layers]


def impact_core(size=1.0, low=1.0, bright=1.0, debris_amt=1.0, sub=(85, 32)):
    """The shared heart of a big hit: crack, body, sub drop, a burst of air and settling debris."""
    return [
        L(crack(0.07, 2400, tau=0.01) * bright, 0, 0.55, 0, 0.1),
        L(kick(150 * size, 44 * size, 0.6, 0.11, 0.5, 2.6), 0, 0.9 * low, 0, 0.05),
        L(sub_drop(sub[0], sub[1], 1.2, 0.38), 0, 0.8 * low, 0, 0),
        L(bq(noise(0.5, 'pink'), 'low', 2500) * dec(0.5, 0.09, 0.001), 0, 0.55, 0, 0.35),
        L(debris(1.6, 35 * debris_amt, 1600, 7000, 0.35, start=0.04), 0.03, 0.35 * debris_amt, 0, 0.4),
    ]


def wind(d, lo=300, hi=1100, q=2.5, rate=1.2, gust=0.5):
    """Wind with gusts: pink noise through a wandering band, its level breathing."""
    k = max(3, int(d * rate * 2))
    wob = np.interp(np.arange(N(d)), np.linspace(0, N(d), k), K.rng.uniform(0, 1, k))
    fc = lo + (hi - lo) * wob
    n = noise(d, 'pink')
    x = vf(n, fc, q=q, mode='bp') + vf(n, fc * 1.9, q=q * 1.3, mode='bp') * 0.5
    return norm(x * (1 - gust + gust * wob))


def creak(d, rate_pts, res=(480, 1100, 1900), q=(12, 10, 8)):
    """Wood creak: stick-slip pulses at a wandering rate, rung through wooden body resonances."""
    n = N(d)
    rate = np.interp(np.arange(n), np.linspace(0, n, len(rate_pts)), rate_pts)
    ph = np.cumsum(rate) / SR
    pulses = np.zeros(n)
    idx = np.nonzero(np.diff(np.floor(ph)) > 0)[0]
    pulses[idx] = K.rng.uniform(0.5, 1.0, len(idx))
    out = np.zeros(n)
    for i, (f, qq) in enumerate(zip(res, q)):
        sec = K._rbj('bp', f, qq, 0)
        out += lfilter(sec[:3], sec[3:], pulses) / (i + 1)
    return norm(out)


def servo(d, f0, f1, buzz=0.4):
    """A toy motor or servo: a whine with gear buzz."""
    f = glide(d, [(0, f0), (d, f1)])
    teeth = 1 + buzz * np.sign(np.sin(2 * np.pi * np.cumsum(f * 6) / SR))
    return bq(saw(f, top=6000) * teeth, 'band', (300, 4000))


def clunk(f=220, d=0.35, metal=0.5):
    """A heavy mechanism locking into place: a wood-and-metal body with a click on top."""
    m = modal(f, d, *METAL_BAR) * metal + modal(f * 0.6, d, *WOOD) * (1 - metal)
    return m * 0.7 + body_hit(f * 0.5, d, 0.05) * 0.6 + fit(crack(0.02, 3000, tau=0.003), N(d)) * 0.4


# ================================================================ Battle Rex (D major, brass and taiko, hall)

def snd_rex_roar():
    """The roar: a big friendly dino roar with real low brass under it, the cannon whirring up and
    clunking into place at 0.36 s, then charge energy building to the shot at 0.84 s."""
    d = 1.5
    f0 = glide(d, [(0, 95), (0.12, 150), (0.45, 165), (0.9, 120), (1.3, 85)])
    form = vowels(d, [(0, 'or'), (0.15, 'aa'), (0.6, 'ah'), (1.1, 'aw'), (1.4, 'or')], scale=0.62)
    roar = voice(f0, d, form, q=(5, 6, 8), g=(1, 0.8, 0.4), breath=0.25, growl=0.5, growl_hz=31, sub=0.6, rough=0.25)
    roar = roar * env(d, [(0, 0), (0.06, 1), (0.6, 0.95), (1.2, 0.6), (d, 0)])
    roar = exciter(bass_harm(roar, amt=0.4), 2500, 0.25)
    # trombones and tuba falling under the roar make it huge but musical
    fall = np.concatenate([np.zeros(60), np.linspace(0, -3, 40)])
    brass = play('trombone', [(0.05, 'D3', 0.7, 118), (0.05, 'A2', 0.7, 110)], rel=0.35, bend=fall)
    tuba = play('tuba', [(0.05, 'D2', 0.75, 115)], rel=0.3, bend=fall * 1.3)
    whirr = servo(0.32, 90, 420, 0.5) * env(0.32, [(0, 0), (0.05, 0.8), (0.32, 1)])
    return mixdown(d + 0.2, [
        L(roar, 0.0, 1.0, 0, 0.3), L(brass, 0, 0.55, -0.2, 0.3), L(tuba, 0, 0.45, 0.2, 0.25),
        L(whirr, 0.04, 0.35, 0.3, 0.1), L(clunk(180, 0.4, 0.7), 0.36, 0.7, 0.25, 0.15), L(drum(KIT_ORCH, 36, vel=100), 0.36, 0.4, 0, 0.2),
        L(riser(0.5, 300, 2200, 0.5, 0.6, 1.5), 0.34, 0.35, 0, 0.2), L(sparkle(0.5, 30, 3000, 8000, grow=2), 0.34, 0.25, 0, 0.3),
    ], 'hall')


def snd_rex_cannon():
    """REX CANNON: a muzzle blast with a brass stab (D major), taiko and a sub drop, then the
    beam crackles for 0.76 s while the two hits land."""
    stab = chord('brass', ['D3', 'A3', 'D4', 'F#4', 'A4'], 0, 0.22, 122, rel=0.5)
    stab2 = chord('trumpet', ['D5', 'F#5', 'A5'], 0, 0.18, 115, rel=0.4)
    beam = (saw(glide(0.8, [(0, 180), (0.8, 140)]), top=7000) * 0.4
            + bq(noise(0.8), 'band', (1500, 6000)) * 0.6 * (1 + 0.5 * np.sin(2 * np.pi * 31 * T(0.8))))
    beam = beam * env(0.8, [(0, 0), (0.02, 1), (0.6, 0.8), (0.8, 0)])
    return mixdown(1.8, impact_core(1.0, 1.0, 1.0, 0.8) + [
        L(stab, 0, 0.75, 0, 0.35), L(stab2, 0.0, 0.4, 0, 0.35), L(drum(KIT_ORCH, 36, vel=127), 0, 0.7, 0, 0.3),
        L(drum(KIT_ORCH, 57, vel=110), 0.0, 0.35, 0.3, 0.3),
        L(beam, 0.03, 0.4, 0, 0.2), L(sparkle(0.8, 30, 2500, 7000), 0.05, 0.25, 0, 0.3),
        L(body_hit(200, 0.3, 0.06), 0.16, 0.45, -0.2, 0.15), L(body_hit(220, 0.3, 0.06), 0.31, 0.45, 0.2, 0.15),
    ], 'hall')


def snd_rex_finish():
    """KA-BOOM for Rex: the resolve of his brass, D major, with a taiko and cymbal."""
    return mixdown(2.0, impact_core(1.0) + [
        L(chord('brass', ['D3', 'A3', 'D4', 'F#4', 'A4', 'D5'], 0, 0.5, 120, rel=0.6), 0, 0.6, 0, 0.4),
        L(chord('horn', ['D4', 'F#4', 'A4'], 0, 0.6, 110, rel=0.6), 0, 0.35, 0, 0.45),
        L(drum(KIT_ORCH, 36, vel=127), 0, 0.6, 0, 0.3), L(drum(KIT_ORCH, 59, vel=115), 0, 0.4, 0.2, 0.3),
        L(play(KIT_ORCH, [(0, 45, 0.1, 120), (0.09, 50, 0.1, 127)], drums=True, rel=1.2), 0, 0.5, 0, 0.3),
    ], 'hall')


# ================================================================ Spooky Tree (E minor, celesta, pizzicato, bassoon, forest)

def snd_haunted_forest():
    """HAUNTED FOREST: a breeze through the branches, trees groaning up out of the ground, a
    spooky-silly celesta and pizzicato figure, and a branch swat at each tree (0.6, 0.92, 1.24, 1.57 s)."""
    d = 2.4
    breeze = wind(d, 250, 900, 2.0, 1.0, 0.6) * env(d, [(0, 0), (0.3, 0.8), (1.8, 1), (d, 0)])
    cel = play('celesta', [(0.0, 'E5', 0.14, 95), (0.16, 'G5', 0.14, 92), (0.32, 'B5', 0.14, 95), (0.48, 'A#5', 0.3, 100),
                            (1.0, 'E6', 0.12, 90), (1.12, 'D#6', 0.12, 88), (1.24, 'E6', 0.4, 95)], rel=0.6, spread=0.4)
    pizz = play('pizz', [(0.0, 'E3', 0.2, 110), (0.32, 'B2', 0.2, 105), (0.64, 'E3', 0.2, 110), (0.96, 'G3', 0.2, 105), (1.28, 'F#3', 0.2, 108)], rel=0.3)
    bsn = play('bassoon', [(0.6, 'E3', 0.25, 100), (0.92, 'G3', 0.25, 98), (1.24, 'B3', 0.25, 100), (1.56, 'A#3', 0.5, 104)], rel=0.3)
    oohs = chord('oohs', ['E4', 'G4', 'B4'], 0.2, 1.6, 70, rel=0.8, spread=0.7)
    layers = [L(breeze, 0, 0.45, 0, 0.3), L(oohs, 0, 0.22, 0, 0.5), L(cel, 0, 0.35, 0, 0.45), L(pizz, 0, 0.4, -0.2, 0.3), L(bsn, 0, 0.35, 0.2, 0.3)]
    for i, h in enumerate([0.6, 0.92, 1.24, 1.57]):
        side = (-1) ** i
        groan = creak(0.7, [8, 22, 14, 30, 10], (300 + 60 * i, 700 + 90 * i, 1400)) * env(0.7, [(0, 0), (0.1, 1), (0.6, 0.7), (0.7, 0)])
        layers += [L(groan, max(0, h - 0.45), 0.4, side * 0.6, 0.35),
                   L(whoosh(0.32, 400, 2200, 900, 0.7, 1.6, (0.8 * side, -0.8 * side), 0.2), h - 0.22, 0.6, 0, 0.25),
                   L(modal(260 + 30 * i, 0.3, *WOOD), h, 0.55, side * 0.4, 0.2),
                   L(grit(0.25, 900, 2500, 8000, 0.08), h, 0.25, side * 0.5, 0.3)]
    return mixdown(d, layers, 'forest')


def snd_tree_finish():
    """BOO-OOM for the Spooky Tree: a wooden crash, a low pizzicato and celesta on E minor resolving up."""
    trunk = over(modal(110, 0.8, *WOOD) * 0.6, body_hit(120, 0.5, 0.1))
    return mixdown(2.0, impact_core(0.9, 0.9, 0.8) + [
        L(trunk, 0, 0.6, 0, 0.2), L(grit(0.6, 1500, 2000, 7000, 0.2), 0.02, 0.35, 0, 0.35),
        L(chord('pizz', ['E2', 'B2', 'E3'], 0, 0.3, 120, rel=0.4), 0, 0.5, 0, 0.3),
        L(play('celesta', [(0.0, 'B5', 0.1, 95), (0.08, 'E6', 0.1, 95), (0.16, 'G6', 0.4, 100)], rel=0.7), 0.04, 0.4, 0, 0.5),
        L(chord('oohs', ['E4', 'B4', 'G5'], 0, 0.6, 80, rel=0.8), 0, 0.2, 0, 0.6),
    ], 'forest')


# ================================================================ Rockfish (A major, harp, horns, sea)

def snd_tidal_rage():
    """TIDAL RAGE: the sea draws back, the wave rises with a harp glissando and horns swelling,
    and crashes at 0.62 s with a timpani hit, then foam and spray wash out."""
    draw = water_body(0.7, 0.9, 200, 1400) * env(0.7, [(0, 0), (0.6, 1), (0.7, 0.9)])
    gliss = play('harp', [(0.05 + i * 0.045, n, 0.3, 95 + i) for i, n in enumerate(['A3', 'C#4', 'E4', 'A4', 'C#5', 'E5', 'A5', 'C#6', 'E6', 'A6', 'C#7'])], rel=0.8, spread=0.6)
    horns = shape(chord('horn', ['A3', 'E4', 'A4', 'C#5'], 0.05, 0.6, 105, rel=0.6), [(0, 0.2), (0.55, 1)])
    roll = play(KIT_ORCH, [(i * 0.045, 45 + (i % 2) * 7, 0.05, 60 + i * 5) for i in range(12)], drums=True, rel=0.5)
    return mixdown(2.8, [
        L(draw, 0, 0.55, 0, 0.25), L(roll, 0.05, 0.35, 0, 0.3), L(gliss, 0, 0.5, 0, 0.45), L(horns, 0, 0.5, 0, 0.45),
        L(water_body(2.0, 0.08, 400, 4500), 0.6, 0.85, 0, 0.35), L(sub_drop(80, 30, 1.2, 0.4), 0.62, 0.7, 0, 0),
        L(play(KIT_ORCH, [(0, 45, 0.1, 127), (0.0, 52, 0.1, 115)], drums=True, rel=1.4), 0.62, 0.7, 0, 0.35),
        L(chord('horn', ['A3', 'E4', 'A4', 'C#5', 'E5'], 0, 0.5, 120, rel=0.8), 0.62, 0.5, 0, 0.45),
        L(splash(1.2, 1.4), 0.66, 0.6, 0, 0.3), L(bubbles(1.8, 30, 250, 900, start=0.2), 0.9, 0.35, 0, 0.3),
        L(drum(KIT_ORCH, 59, vel=100), 0.62, 0.3, -0.3, 0.4),
    ], 'sea')


def snd_splash():
    """The big splash at the end of Tidal Rage, and Rock Minnow's Splashdown."""
    return mixdown(1.6, [
        L(splash(1.3, 1.6), 0, 0.9, 0, 0.3), L(kick(120, 40, 0.5, 0.12, 0.3, 2.0), 0, 0.5, 0, 0.1),
        L(sub_drop(70, 30, 0.8, 0.25), 0, 0.4, 0, 0),
        L(play('harp', [(0.02, 'A5', 0.2, 90), (0.06, 'E6', 0.2, 88), (0.1, 'A6', 0.3, 92)], rel=0.6), 0, 0.25, 0, 0.5),
    ], 'sea')


def snd_splash_small(take=0):
    """One fish landing: a quick, bright plop with spray. Three takes."""
    K.seed(500 + take)
    p = [0.0, 0.08, -0.06][take]
    plop = sine(glide(0.08, [(0, 900 * (1 + p)), (0.08, 350)])) * dec(0.08, 0.02)
    return mixdown(0.8, [L(splash(0.6, 0.6), 0, 0.8, 0, 0.25), L(plop, 0, 0.5, 0, 0.1),
                         L(play('harp', [(0, ['C#6', 'E6', 'A6'][take], 0.15, 80)], rel=0.4), 0.01, 0.12, 0, 0.5)], 'sea')


def snd_rockfish_finish():
    """SPLASH! for Rockfish: a crash of water, timpani and the horns landing on A major."""
    return mixdown(2.0, impact_core(1.0, 0.9, 0.7, 0.5) + [
        L(water_body(1.4, 0.05, 600, 5000), 0, 0.6, 0, 0.35), L(bubbles(1.4, 18, 300, 1000, start=0.1), 0, 0.3, 0, 0.3),
        L(chord('horn', ['A3', 'E4', 'A4', 'C#5'], 0, 0.5, 118, rel=0.7), 0, 0.5, 0, 0.45),
        L(play(KIT_ORCH, [(0, 45, 0.1, 127), (0.0, 52, 0.1, 110)], drums=True, rel=1.2), 0, 0.55, 0, 0.35),
        L(play('harp', [(0.03 + i * 0.03, n, 0.2, 95) for i, n in enumerate(['E5', 'A5', 'C#6', 'E6'])], rel=0.7), 0, 0.3, 0, 0.5),
    ], 'sea')


# ================================================================ Young Arthur (C major, trumpets, bells, choir, castle)

def snd_stone_rumble():
    """The stone rises: deep grinding stone, gravel trickling off, a low choir hum, building."""
    d = 2.2
    grind = scrape(d, 90, 140, 4, 0.8) * env(d, [(0, 0), (0.15, 0.8), (1.6, 1), (d, 0)])
    rumble = bq(noise(d, 'brown'), 'low', 160) * env(d, [(0, 0), (0.2, 1), (1.8, 0.8), (d, 0)])
    gravel = grit(d, 260, 900, 5000) * env(d, [(0, 0), (0.3, 0.6), (1.2, 1), (d, 0)])
    hum = shape(chord('choir', ['C3', 'G3', 'C4'], 0.1, 1.8, 70, rel=0.6, spread=0.6), [(0, 0), (1.0, 0.6), (2.0, 1)])
    timp = play(KIT_ORCH, [(i * 0.09, 41 + (i % 2) * 7, 0.05, 45 + i * 4) for i in range(16)], drums=True, rel=0.6)
    return mixdown(d + 0.3, [
        L(grind, 0, 0.35, 0, 0.3), L(bass_harm(rumble, amt=0.8), 0, 0.6, 0, 0.1), L(gravel, 0, 0.35, 0, 0.35),
        L(modal(90, 0.4, *STONE), 0.0, 0.5, -0.3, 0.3), L(modal(110, 0.4, *STONE), 0.45, 0.4, 0.3, 0.3), L(modal(130, 0.4, *STONE), 0.9, 0.35, 0, 0.3),
        L(hum, 0, 0.35, 0, 0.5), L(timp, 0.3, 0.35, 0, 0.35),
    ], 'castle')


def snd_sword_draw():
    """Pulling the sword free: steel scraping out of stone as he pulls (0 to 0.47 s), then on the
    golden flash the blade rings, the choir sings out, trumpets play a fanfare and a cymbal blooms."""
    o = 0.47
    pull = scrape(o + 0.05, 1800, 3600, 12, 0.6) * env(o + 0.05, [(0, 0), (0.05, 0.6), (o, 1), (o + 0.05, 0)])
    ring = over(modal(1046, 2.0, *BLADE), modal(1568, 1.6, *BLADE) * 0.5)
    fan = play('trumpet', [(0, 'G4', 0.12, 115), (0.13, 'C5', 0.12, 118), (0.26, 'E5', 0.12, 120), (0.39, 'G5', 0.55, 124)], rel=0.5)
    fan2 = play('trumpet', [(0, 'E4', 0.12, 105), (0.13, 'G4', 0.12, 108), (0.26, 'C5', 0.12, 110), (0.39, 'E5', 0.55, 114)], rel=0.5)
    return mixdown(2.6, [
        L(pull, 0, 0.45, 0.2, 0.25), L(grit(o, 500, 1200, 6000) * env(o, [(0, 1), (o, 0.6)]), 0, 0.25, 0.2, 0.3),
        L(whoosh(0.25, 2000, 7000, 4000, 0.4, 2.0, (0, 0.3), 0.6), o - 0.05, 0.4, 0, 0.3), L(ring, o, 0.35, 0, 0.45),
        L(chord('choir', ['C4', 'E4', 'G4', 'C5', 'E5'], 0, 1.2, 105, rel=1.0, spread=0.6), o, 0.45, 0, 0.55),
        L(play('tubular', [(0, 'C5', 0.8, 110)], rel=1.5), o, 0.35, 0, 0.5),
        L(drum(KIT_ORCH, 59, vel=115), o, 0.45, 0, 0.45),
        L(play('glock', [(0.05 + i * 0.05, n, 0.2, 100) for i, n in enumerate(['C6', 'E6', 'G6', 'C7'])], rel=0.8), o, 0.3, 0, 0.5),
        L(fan, o + 0.1, 0.45, -0.25, 0.4), L(fan2, o + 0.1, 0.35, 0.25, 0.4),
        L(chord('horn', ['C4', 'E4', 'G4', 'C5'], 0.39, 0.6, 108, rel=0.7), o + 0.1, 0.35, 0, 0.45),
        L(play(KIT_ORCH, [(0, 48, 0.1, 110), (0.13, 48, 0.1, 100), (0.26, 48, 0.1, 105), (0.39, 41, 0.1, 125)], drums=True, rel=1.0), o + 0.1, 0.45, 0, 0.35),
    ], 'castle')


def snd_arthur_finish():
    """EXCALI-BAM: a sword slash and impact with a C major chord from trumpets, horns and choir."""
    return mixdown(2.2, [L(whoosh(0.22, 1500, 6000, 3000, 0.5, 1.8, (-0.6, 0.6), 0.6), 0, 0.5, 0, 0.2)] + shift(impact_core(1.0, 0.9), 0.12) + [
        L(modal(1318, 1.2, *BLADE), 0.12, 0.25, 0.3, 0.4),
        L(chord('trumpet', ['C5', 'E5', 'G5'], 0, 0.5, 122, rel=0.6), 0.12, 0.45, 0, 0.45),
        L(chord('horn', ['C4', 'G4', 'C5', 'E5'], 0, 0.6, 115, rel=0.7), 0.12, 0.4, 0, 0.45),
        L(chord('choir', ['C4', 'G4', 'C5', 'E5'], 0, 0.7, 100, rel=0.9), 0.12, 0.3, 0, 0.6),
        L(drum(KIT_ORCH, 59, vel=120), 0.12, 0.4, 0, 0.4), L(play(KIT_ORCH, [(0, 41, 0.1, 127)], drums=True, rel=1.2), 0.12, 0.5, 0, 0.35),
    ], 'castle')


# ================================================================ Wicked Wanda (G minor, celesta, clarinet, glock, magic)

def snd_potion_storm():
    """POTION STORM: the cauldron bubbles up, a magic swirl spins (a whirl of celesta and harp
    climbing), with a sly clarinet. Room is left for the four potions popping at 0.48 to 1.02 s."""
    cel = play('celesta', [(i * 0.07, n, 0.12, 90 + i) for i, n in enumerate(['G4', 'Bb4', 'D5', 'F#5', 'G5', 'Bb5', 'D6', 'F#6', 'G6', 'Bb6'])], rel=0.5, spread=0.8)
    clar = play('clarinet', [(0.0, 'G4', 0.15, 100), (0.17, 'Bb4', 0.15, 98), (0.34, 'A4', 0.15, 100), (0.51, 'F#4', 0.3, 104)], rel=0.3)
    harp = play('harp', [(0.6 + i * 0.04, n, 0.2, 92) for i, n in enumerate(['D5', 'G5', 'Bb5', 'D6', 'G6', 'Bb6'])], rel=0.7, spread=0.6)
    return mixdown(2.0, [
        L(bubbles(1.6, 60, 180, 700, 2.0, (0.03, 0.09)), 0, 0.45, 0, 0.25),
        L(whoosh(1.4, 400, 2200, 900, 0.6, 1.2, (-0.9, 0.9), 0.5, tone=0.3), 0, 0.45, 0, 0.3),
        L(whoosh(1.2, 600, 3200, 1200, 0.5, 1.2, (0.9, -0.9), 0.5), 0.3, 0.3, 0, 0.3),
        L(cel, 0.0, 0.35, 0, 0.45), L(clar, 0.0, 0.35, -0.2, 0.3), L(harp, 0, 0.3, 0.2, 0.45),
        L(sparkle(1.8, 50, 3500, 9000, grow=0.5), 0, 0.3, 0, 0.45),
    ], 'playroom')


def snd_glass_pop(take=0):
    """A potion bottle bursting: a glass tink and shatter, a fizzy poof and a magic glint. Three takes."""
    K.seed(700 + take)
    f = [1900, 2150, 1750][take]
    tink = modal(f, 0.6, *GLASS) + modal(f * 1.33, 0.6, *GLASS) * 0.5
    poof = bq(noise(0.35, 'pink'), 'band', (400, 3000)) * dec(0.35, 0.07, 0.003)
    return mixdown(0.9, [L(tink, 0, 0.45, 0, 0.25), L(debris(0.6, 70, 3000, 9000, 0.12, (0.002, 0.008)), 0.005, 0.5, 0, 0.3),
                         L(poof, 0.01, 0.6, 0, 0.25), L(crack(0.03, 4000, tau=0.004), 0, 0.3, 0, 0.1),
                         L(play('glock', [(0.02, ['D6', 'G6', 'Bb6'][take], 0.2, 95)], rel=0.5), 0.0, 0.3, 0, 0.5),
                         L(body_hit(240, 0.15, 0.03), 0, 0.3, 0, 0.1)], 'playroom')


def snd_witch_finish():
    """KA-POOF for Wanda: a magic burst, a celesta sweep and a G minor chord that turns bright."""
    poof = bq(noise(0.8, 'pink'), 'band', (300, 4000)) * dec(0.8, 0.14, 0.004)
    return mixdown(2.0, impact_core(0.9, 0.8, 0.7, 0.4) + [
        L(poof, 0, 0.6, 0, 0.35), L(sparkle(1.2, 70, 3500, 9500), 0, 0.35, 0, 0.5),
        L(play('celesta', [(i * 0.03, n, 0.15, 100) for i, n in enumerate(['G5', 'Bb5', 'D6', 'G6', 'B6'])], rel=0.7), 0, 0.35, 0, 0.5),
        L(chord('clarinet', ['G3', 'D4', 'B4'], 0, 0.5, 105, rel=0.5), 0, 0.35, 0, 0.4),
        L(chord('harp', ['G3', 'D4', 'G4', 'B4', 'D5'], 0, 0.4, 110, rel=0.8), 0, 0.35, 0, 0.45),
    ], 'playroom')


# ================================================================ Czernobog (C minor, low brass, choir, storm sky)

def snd_midnight_storm():
    """MIDNIGHT STORM: he rises on a gust, the sky rumbles, low brass and a choir build under a
    swirling wind for two seconds, landing as his finishing hit arrives (about 2.1 s)."""
    d = 2.6
    storm = wind(d, 200, 1000, 2.2, 1.5, 0.7) * env(d, [(0, 0.2), (0.6, 0.7), (2.0, 1), (d, 0.3)])
    rumble = bq(noise(d, 'brown'), 'low', 120) * env(d, [(0, 0), (0.4, 1), (0.9, 0.5), (1.4, 0.9), (2.2, 1), (d, 0)])
    brass = play('trombone', [(0.3, 'C3', 0.5, 100), (0.8, 'Eb3', 0.5, 105), (1.3, 'G3', 0.7, 112)], rel=0.4)
    tuba = play('tuba', [(0.3, 'C2', 1.7, 108)], rel=0.4)
    choir = shape(play('choir', [(0.3, 'C4', 1.7, 85), (0.3, 'G4', 1.7, 80), (0.8, 'Eb4', 1.2, 85), (1.3, 'Bb4', 0.7, 90)], rel=0.8, spread=0.6), [(0, 0.3), (2.0, 1)])
    trem = shape(chord('trem', ['C3', 'G3', 'C4', 'Eb4'], 0.4, 1.6, 90, rel=0.5), [(0, 0.2), (1.8, 1)])
    timp = play(KIT_ORCH, [(0.9 + i * 0.06, 41 + (i % 2) * 7, 0.05, 50 + i * 5) for i in range(18)], drums=True, rel=0.6)
    layers = [L(whoosh(0.5, 300, 1800, 600, 0.6, 1.4, (0, 0), 0.4), 0, 0.5, 0, 0.3), L(storm, 0, 0.4, 0, 0.35),
              L(bass_harm(rumble, amt=0.7), 0, 0.55, 0, 0.2),
              L(brass, 0, 0.4, -0.2, 0.4), L(tuba, 0, 0.4, 0.2, 0.35), L(choir, 0, 0.35, 0, 0.55), L(trem, 0, 0.3, 0, 0.45),
              L(timp, 0, 0.35, 0, 0.35), L(play('revcym', [(0, 'C4', 1.0, 100)], rel=0.1), 1.1, 0.3, 0, 0.3)]
    for i, p in enumerate((-0.8, 0.6, -0.4, 0.9, -0.7, 0.3)):
        layers.append(L(whoosh(0.18, 800, 2600, 1200, 0.5, 2.5, (p, -p), 0.3), 0.5 + i * 0.22, 0.25, 0, 0.3))
    return mixdown(d, layers, 'sky')


def snd_nightwing_finish():
    """BOO-YAH for Czernobog: thunder-weight impact, a big low brass and choir chord on C minor that
    lifts to a major chord, so it lands dramatic but never scary."""
    thunder = bq(noise(1.6, 'brown'), 'low', 300) * env(1.6, [(0, 0), (0.01, 1), (0.3, 0.5), (0.6, 0.7), (1.6, 0)], 'exp')
    return mixdown(2.6, impact_core(1.1, 1.1, 0.8) + [
        L(bass_harm(thunder, amt=0.6), 0, 0.6, 0, 0.3),
        L(chord('brass', ['C3', 'G3', 'C4', 'E4', 'G4'], 0, 0.7, 120, rel=0.8), 0, 0.5, 0, 0.45),
        L(chord('tuba', ['C2'], 0, 0.8, 120, rel=0.6), 0, 0.4, 0, 0.3),
        L(chord('choir', ['C4', 'G4', 'C5', 'E5'], 0, 0.9, 105, rel=1.0), 0, 0.35, 0, 0.6),
        L(play(KIT_ORCH, [(0, 41, 0.1, 127), (0.0, 48, 0.1, 120)], drums=True, rel=1.4), 0, 0.55, 0, 0.35),
        L(drum(KIT_ORCH, 59, vel=120), 0, 0.4, 0, 0.45),
    ], 'sky')


# ================================================================ Remy Roo (F major, xylophone, brass stabs, boxing bell)

def snd_power_paws():
    """POWER PAWS: the boxing bell rings, his paws power up with a zap and a bouncy xylophone run,
    then a punchy brass hit. The stamps (0.46 to 1.02 s) bring their own thumps."""
    boing = sine(glide(0.3, [(0, 200), (0.05, 700), (0.3, 350)])) * dec(0.3, 0.1) * (1 + 0.5 * np.sin(2 * np.pi * 28 * T(0.3)))
    return mixdown(1.6, [
        L(play('tubular', [(0, 'F5', 0.25, 120), (0.13, 'F5', 0.25, 115)], rel=1.0), 0, 0.45, 0, 0.35),
        L(drum(KIT_STD, 81, vel=110), 0, 0.3, 0.3, 0.3), L(riser(0.35, 400, 3000, 0.6, 0.6, 1.3), 0.05, 0.3, 0, 0.2),
        L(play('xylo', [(0.05 + i * 0.045, n, 0.1, 100 + i) for i, n in enumerate(['F5', 'A5', 'C6', 'F6', 'A6', 'C7'])], rel=0.3, spread=0.5), 0.05, 0.4, 0, 0.35),
        L(boing, 0.36, 0.35, -0.2, 0.2), L(chord('brass', ['F3', 'C4', 'F4', 'A4'], 0, 0.14, 120, rel=0.3), 0.36, 0.45, 0, 0.35),
        L(drum(KIT_POWER, 38, vel=120), 0.36, 0.35, 0, 0.3), L(sparkle(1.0, 30, 3000, 8000), 0.4, 0.2, 0, 0.4),
    ], 'barn')


def snd_paw_stamp(take=0):
    """One glowing paw print landing: a padded punch with a little sparkle. Three takes."""
    K.seed(900 + take)
    f = [170, 190, 155][take]
    return mixdown(0.6, [
        L(body_hit(f, 0.3, 0.06, noise_amt=0.7), 0, 0.8, 0, 0.12), L(kick(130, 50, 0.25, 0.06, 0.3, 2.2), 0, 0.5, 0, 0.05),
        L(bq(noise(0.12, 'pink'), 'band', (500, 3000)) * dec(0.12, 0.025), 0, 0.5, 0, 0.15),
        L(play('xylo', [(0, ['F6', 'A6', 'C7'][take], 0.1, 100)], rel=0.3), 0.005, 0.25, 0, 0.35),
        L(sparkle(0.3, 25, 4000, 9000), 0, 0.15, 0, 0.4),
    ], 'barn')


def snd_roo_finish():
    """POUNCE for Remy Roo: a big boxing punch, a bell ding and an F major brass stab."""
    return mixdown(1.8, impact_core(1.0, 0.9, 0.9, 0.5) + [
        L(body_hit(160, 0.4, 0.08), 0, 0.6, 0, 0.15),
        L(chord('brass', ['F3', 'C4', 'F4', 'A4', 'C5'], 0, 0.3, 122, rel=0.4), 0, 0.5, 0, 0.35),
        L(play('tubular', [(0.02, 'F5', 0.3, 115)], rel=1.0), 0, 0.35, 0, 0.4),
        L(play('xylo', [(0.03 + i * 0.035, n, 0.1, 105) for i, n in enumerate(['C6', 'F6', 'A6', 'C7'])], rel=0.3), 0, 0.3, 0, 0.35),
        L(drum(KIT_POWER, 49, vel=110), 0, 0.3, 0.2, 0.35),
    ], 'barn')


# ================================================================ William Bassford (C major, his own tune, toy box)

def toy_lead(midi, d, vel=1.0):
    """His toy-speaker voice: a square wave through a small speaker resonance."""
    f = 440 * 2 ** ((midi - 69) / 12)
    x = square(f * (1 + 0.004 * np.sin(2 * np.pi * 6 * T(d))), d) * 0.6 + saw(f * 2, d) * 0.15
    x = bq(bq(x, 'band', (350, 5000)), 'peak', 1800, 2.0, 5)
    return x * env(d, [(0, 0), (0.005, 1), (d * 0.7, 0.8), (d, 0)]) * vel


def snd_fresh_batteries():
    """William Bassford: new batteries click in, his motor whirs up and he plays his own toy tune
    (the original melody), now with a kalimba and music-box band and a bouncy bass under it."""
    d = 2.5
    snap = lambda: over(modal(1900, 0.1, *METAL_BAR) * 0.5, crack(0.03, 3000, tau=0.004) * 0.6)
    motor = servo(0.42, 70, 240, 0.5) * env(0.42, [(0, 0), (0.05, 0.7), (0.42, 1)])
    tune = [('C5', 0.12), ('E5', 0.12), ('G5', 0.12), ('A5', 0.18), ('G5', 0.12), ('E5', 0.12), ('F5', 0.12), ('D5', 0.12), ('C6', 0.38)]
    t0 = 0.62
    lead = np.zeros(N(d) + N(0.5)); t = t0; seq = []
    for n, nd in tune:
        x = toy_lead(nm(n), nd * 0.92)
        i = N(t); lead[i:i + len(x)] += x
        seq.append((t, n, nd * 0.9, 95)); t += nd
    bass = play('pizz', [(t0, 'C3', 0.2, 110), (t0 + 0.36, 'G2', 0.2, 105), (t0 + 0.66, 'F2', 0.2, 108), (t0 + 0.9, 'G2', 0.2, 105), (t0 + 1.14, 'C3', 0.4, 112)], rel=0.3)
    return mixdown(d, [
        L(snap(), 0.0, 0.5, -0.3, 0.1), L(snap(), 0.13, 0.5, 0.3, 0.1), L(motor, 0.2, 0.35, 0, 0.1),
        L(play('glock', [(0.56, 'G6', 0.3, 100)], rel=0.6), 0, 0.3, 0, 0.4), L(lead, 0, 0.35, -0.1, 0.25),
        L(play('kalimba', seq, rel=0.4), 0, 0.35, 0.2, 0.3),
        L(play('musicbox', [(a, nm(n) + 12, dd, 80) for a, n, dd, _v in seq], rel=0.5), 0, 0.22, 0.3, 0.4),
        L(bass, 0, 0.4, 0, 0.2),
        L(play(KIT_STD, [(t0 + k * 0.24, 76 if k % 2 else 77, 0.05, 80) for k in range(7)], drums=True, rel=0.2), 0, 0.3, 0, 0.25),
        L(play('celesta', [(t0 + 1.14 + i * 0.04, n, 0.12, 95) for i, n in enumerate(['C6', 'E6', 'G6', 'C7'])], rel=0.6), 0, 0.3, 0, 0.45),
    ], 'toybox')


def snd_plaque_swing():
    """Wall Mount: the wooden plaque swings up with a creak and blocks with a solid wooden knock."""
    knock = over(modal(210, 0.4, *WOOD), modal(340, 0.3, *WOOD) * 0.5)
    return mixdown(0.9, [L(whoosh(0.28, 300, 1600, 700, 0.6, 1.3, (-0.4, 0.2), 0.2), 0, 0.5, 0, 0.2),
                         L(creak(0.3, [30, 60, 25], (500, 1200, 2100)), 0.02, 0.3, 0, 0.2), L(knock, 0.26, 0.8, 0, 0.2),
                         L(body_hit(180, 0.25, 0.05), 0.26, 0.5, 0, 0.1), L(drum(KIT_STD, 76), 0.26, 0.3, 0, 0.2)], 'toybox')


def snd_bass_finish():
    """TA-DAAA for Bassford: a toy-speaker fanfare on his tune's last notes, with a big wooden thump."""
    fan = np.zeros(N(1.0))
    for a, n, dd in [(0, 72, 0.1), (0.1, 76, 0.1), (0.2, 79, 0.1), (0.3, 84, 0.45)]:
        x = toy_lead(n, dd); fan[N(a):N(a) + len(x)] += x
    return mixdown(1.8, impact_core(0.9, 0.8, 0.8, 0.4) + [
        L(modal(200, 0.5, *WOOD), 0, 0.5, 0, 0.2), L(fan, 0.02, 0.4, 0, 0.3),
        L(play('kalimba', [(0.02, 'C5', 0.3, 110), (0.32, 'C6', 0.4, 110)], rel=0.5), 0, 0.3, 0.2, 0.3),
        L(play('glock', [(0.34, 'C7', 0.3, 100), (0.34, 'G6', 0.3, 95)], rel=0.6), 0, 0.3, 0, 0.45),
    ], 'toybox')


# ================================================================ Capt'n Crookhook (D minor, accordion, tuba, sea)

def snd_cannon_shot(take=0):
    """One ship's cannon: a sharp crack, a deep boom with timpani under it, smoke rolling out, the
    wooden deck shuddering. Three takes so a broadside never repeats."""
    K.seed(1100 + take)
    tune = [0, -1.5, 1.2][take]
    smoke = bq(noise(1.2, 'pink'), 'low', 1800) * env(1.2, [(0, 0), (0.005, 1), (0.15, 0.5), (1.2, 0)], 'exp')
    deck = creak(0.5, [40, 18, 9], (220, 520, 900)) * env(0.5, [(0, 1), (0.5, 0)])
    return mixdown(1.5, [
        L(crack(0.06, 1800, tau=0.009), 0, 0.6, 0, 0.1), L(kick(110 * 2 ** (tune / 12), 38, 0.7, 0.14, 0.6, 3.0), 0, 0.85, 0, 0.1),
        L(sub_drop(70, 28, 1.0, 0.3), 0, 0.55, 0, 0), L(smoke, 0, 0.6, 0, 0.35),
        L(play(KIT_ORCH, [(0, 43 + take, 0.1, 125)], drums=True, rel=1.0), 0, 0.5, 0, 0.3),
        L(deck, 0.05, 0.3, -0.3, 0.2), L(debris(1.2, 20, 1000, 5000, 0.3, start=0.05), 0.02, 0.2, 0, 0.3),
    ], 'sea')


def snd_hook_shing():
    """Hook Swipe: a bright steel shing as the hook flashes past."""
    return mixdown(1.2, [L(whoosh(0.25, 900, 5000, 2500, 0.55, 1.6, (-0.6, 0.6), 0.5), 0, 0.5, 0, 0.2),
                         L(scrape(0.12, 3000, 6000, 14, 0.3), 0.12, 0.3, 0.3, 0.2),
                         L(modal(2093, 1.0, *BLADE), 0.15, 0.3, 0.3, 0.45), L(play('glock', [(0, 'D7', 0.2, 90)], rel=0.6), 0.15, 0.2, 0, 0.5)], 'sea')


def snd_squawk():
    """Squawks the parrot: a cheeky two-part squawk and a flurry of wings."""
    d1, d2 = 0.22, 0.32
    s1 = voice(glide(d1, [(0, 900), (0.05, 1500), (d1, 1100)]), d1, vowels(d1, [(0, 'eh'), (d1, 'aa')], 1.6), q=(8, 10, 12), breath=0.15, rough=0.6, growl=0.3, growl_hz=80)
    s2 = voice(glide(d2, [(0, 1300), (0.08, 1700), (d2, 900)]), d2, vowels(d2, [(0, 'aa'), (d2, 'aw')], 1.6), q=(8, 10, 12), breath=0.15, rough=0.6, growl=0.3, growl_hz=80)
    layers = [L(s1 * env(d1, [(0, 0), (0.02, 1), (d1, 0)]), 0, 0.8, -0.2, 0.25), L(s2 * env(d2, [(0, 0), (0.02, 1), (d2, 0)]), 0.26, 0.9, 0.2, 0.25)]
    layers += [L(whoosh(0.08, 700, 2500, 900, 0.5, 2.0, (0.4, -0.4), 0.2), 0.05 + k * 0.09, 0.3, 0, 0.2) for k in range(5)]
    layers.append(L(play('accordion', [(0.6, 'D5', 0.1, 95), (0.7, 'F5', 0.15, 95)], rel=0.2), 0, 0.25, 0, 0.3))
    return mixdown(1.2, layers, 'sea')


def snd_barrel_clonk():
    """Barrel Roll: a wooden barrel tipping over with a clonk and rolling away, hoops rattling."""
    d = 1.0
    clonk = over(modal(150, 0.5, *WOOD), modal(240, 0.4, *WOOD) * 0.6)
    roll = bq(noise(d, 'brown'), 'band', (80, 600)) * (0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(glide(d, [(0, 9), (d, 4)])) / SR)) * env(d, [(0, 0), (0.1, 1), (d, 0)])
    return mixdown(d + 0.3, [L(clonk, 0, 0.9, 0, 0.2), L(body_hit(130, 0.3, 0.06), 0, 0.5, 0, 0.1), L(bass_harm(roll, amt=0.6), 0.05, 0.6, 0, 0.2),
                             L(debris(d, 30, 2000, 5000, 0.4), 0.05, 0.25, 0, 0.3),
                             L(play('tuba', [(0.0, 'D2', 0.2, 100), (0.25, 'A1', 0.25, 95)], rel=0.2), 0.05, 0.3, 0, 0.2)], 'sea')


def snd_crookhook_finish():
    """KA-BOOM for Crookhook: a cannonball strike with timpani, then an accordion and tuba sting in D minor."""
    return mixdown(2.0, impact_core(1.0) + [
        L(chord('accordion', ['D4', 'F4', 'A4', 'D5'], 0, 0.15, 115, rel=0.2), 0.0, 0.35, 0, 0.3),
        L(play('accordion', [(0.18, 'A4', 0.1, 110), (0.3, 'D5', 0.4, 118)], rel=0.3), 0, 0.35, 0, 0.3),
        L(play('tuba', [(0.0, 'D2', 0.15, 118), (0.3, 'D2', 0.4, 120)], rel=0.3), 0, 0.45, 0, 0.25),
        L(play(KIT_ORCH, [(0, 43, 0.1, 127), (0.3, 50, 0.1, 120)], drums=True, rel=1.0), 0, 0.5, 0, 0.3),
        L(splash(1.0, 1.0), 0.05, 0.3, 0, 0.3),
    ], 'sea')


# ================================================================ Jack-Knife (A minor, music box, bassoon, pizzicato)

def snd_giggle():
    """Jack-Knife's giggle: a cheeky, high little 'hee-hee-hee' with a music-box twinkle."""
    parts = []
    for k, (f, dd) in enumerate([(620, 0.09), (680, 0.09), (740, 0.09), (820, 0.16)]):
        v = voice(glide(dd, [(0, f), (dd, f * 1.15)]), dd, vowels(dd, [(0, 'ee'), (dd, 'ih')], 1.25), breath=0.25, jitter=0.02)
        parts.append(L(v * env(dd, [(0, 0), (0.01, 1), (dd, 0)]), 0.02 + k * 0.11, 0.8, (-1) ** k * 0.2, 0.25))
    parts.append(L(play('musicbox', [(0, 'A6', 0.1, 90), (0.11, 'C7', 0.1, 90), (0.22, 'E7', 0.1, 90), (0.33, 'A7', 0.2, 95)], rel=0.4), 0.02, 0.25, 0, 0.4))
    return mixdown(0.9, parts, 'playroom')


def snd_snikt():
    """Fold Up / spring open: a pocket-knife clack and a coiled spring boing."""
    clack = over(modal(1600, 0.2, *METAL_BAR) * 0.6, crack(0.02, 3500, tau=0.003))
    spring = sine(glide(0.45, [(0, 180), (0.03, 520), (0.45, 300)])) * dec(0.45, 0.15) * (1 + 0.6 * np.sin(2 * np.pi * 24 * T(0.45)))
    return mixdown(0.8, [L(clack, 0, 0.7, 0, 0.15), L(drum(KIT_STD, 76, vel=115), 0, 0.3, 0, 0.2),
                         L(spring, 0.03, 0.5, 0, 0.2), L(play('bassoon', [(0.04, 'A2', 0.15, 105), (0.18, 'E3', 0.2, 100)], rel=0.2), 0, 0.3, 0, 0.25)], 'playroom')


def snd_slide_whistle():
    """The lob for Pumpkin Bomb Barrage: a slide whistle swooping up and over, with a playful
    bassoon and pizzicato figure as the bombs fly."""
    d = 1.1
    f = glide(d, [(0, 600), (0.35, 1800), (0.5, 1700), (d, 700)])
    wh = (sine(f) * 0.8 + bq(noise(d), 'band', (1000, 4000)) * 0.1) * env(d, [(0, 0), (0.04, 1), (d - 0.1, 0.9), (d, 0)])
    bsn = play('bassoon', [(0.0, 'A2', 0.12, 105), (0.17, 'E3', 0.12, 100), (0.34, 'A3', 0.12, 105), (0.51, 'G3', 0.12, 100), (0.68, 'E3', 0.25, 104)], rel=0.2)
    pz = play('pizz', [(i * 0.17, n, 0.15, 105) for i, n in enumerate(['A3', 'C4', 'E4', 'D4', 'C4'])], rel=0.25)
    return mixdown(d + 0.3, [L(wh, 0, 0.45, 0, 0.3), L(bsn, 0, 0.4, -0.2, 0.25), L(pz, 0, 0.35, 0.2, 0.3)], 'playroom')


def snd_pumpkin_thonk(take=0):
    """A pumpkin bomb landing: a hollow gourd thonk, a squishy splat and a pop of magic. Three takes."""
    K.seed(1300 + take)
    f = [210, 235, 190][take]
    th = over(modal(f, 0.45, *PUMPKIN), body_hit(f * 0.6, 0.3, 0.06))
    splat = bq(noise(0.3, 'pink'), 'band', (300, 2500)) * dec(0.3, 0.05, 0.002)
    squish = vf(noise(0.25), glide(0.25, [(0, 1800), (0.25, 400)]), q=3, mode='bp') * dec(0.25, 0.08)
    return mixdown(0.9, [L(th, 0, 0.8, 0, 0.2), L(kick(140, 55, 0.3, 0.07, 0.3, 2.4), 0, 0.5, 0, 0.05), L(splat, 0.005, 0.5, 0, 0.2),
                         L(squish, 0.02, 0.35, 0, 0.2), L(play('celesta', [(0.02, ['A5', 'C6', 'E6'][take], 0.15, 95)], rel=0.4), 0, 0.25, 0, 0.45),
                         L(debris(0.6, 30, 1200, 4000, 0.15), 0.02, 0.25, 0, 0.3)], 'playroom')


def snd_bone_rattle():
    """Rattle Kick / Bone Dance: a clattery xylophone skeleton dance with woodblock clacks."""
    seq = [(0, 'A5', 0.06), (0.05, 'C6', 0.06), (0.1, 'B5', 0.06), (0.16, 'E6', 0.06), (0.21, 'D6', 0.06), (0.27, 'A6', 0.12)]
    xy = play('xylo', [(a, n, dd, 110) for a, n, dd in seq], rel=0.2, spread=0.5)
    clacks = play(KIT_STD, [(a, 76 if k % 2 else 77, 0.04, 100) for k, (a, n, dd) in enumerate(seq)], drums=True, rel=0.2, tune=3)
    return mixdown(0.8, [L(xy, 0, 0.6, 0, 0.3), L(clacks, 0.005, 0.4, 0, 0.25), L(debris(0.5, 40, 2000, 6000, 0.12), 0, 0.2, 0, 0.3)], 'playroom')


def snd_jackknife_finish():
    """SPLAT-BOOM for Jack-Knife: a big pumpkin burst, then a music-box and bassoon sting in A minor turning to A major."""
    return mixdown(2.0, impact_core(1.0, 0.9, 0.8, 0.6) + [
        L(modal(170, 0.5, *PUMPKIN), 0, 0.5, 0, 0.2), L(bq(noise(0.5, 'pink'), 'band', (300, 3000)) * dec(0.5, 0.08), 0, 0.5, 0, 0.3),
        L(play('musicbox', [(0.02 + i * 0.05, n, 0.15, 100) for i, n in enumerate(['A5', 'C#6', 'E6', 'A6'])], rel=0.6), 0, 0.35, 0, 0.45),
        L(play('bassoon', [(0.0, 'A2', 0.12, 110), (0.2, 'E3', 0.12, 105), (0.32, 'A3', 0.35, 112)], rel=0.3), 0, 0.4, 0, 0.25),
        L(chord('pizz', ['A2', 'E3', 'C#4'], 0.32, 0.2, 115, rel=0.3), 0, 0.35, 0, 0.3),
    ], 'playroom')


# ================================================================ Big Bad Wolfgang (Bb, tuba, bassoon, horn, woods)

def snd_huff_puff():
    """HUFF AND PUFF: a huge inhale for 1.05 s (air rushing in, rising), a cheeky tuba and bassoon
    creeping up, then the gale blasts out with straw and sticks flying."""
    ind = 1.05
    inhale = vf(noise(ind, 'pink'), glide(ind, [(0, 400), (ind, 2400)]), q=1.5, mode='bp') * env(ind, [(0, 0), (0.2, 0.4), (ind, 1)]) ** 1.2
    chest = voice(glide(ind, [(0, 90), (ind, 120)]), ind, vowels(ind, [(0, 'oo'), (ind, 'oh')], 0.7), breath=0.9) * env(ind, [(0, 0), (ind, 0.5)])
    creep = play('tuba', [(0.0, 'Bb1', 0.2, 100), (0.26, 'C2', 0.2, 102), (0.52, 'D2', 0.2, 104), (0.78, 'Eb2', 0.22, 108)], rel=0.2)
    bsn = play('bassoon', [(0.0, 'Bb2', 0.2, 95), (0.26, 'C3', 0.2, 97), (0.52, 'D3', 0.2, 100), (0.78, 'Eb3', 0.22, 104)], rel=0.2)
    gale2 = wind(1.4, 300, 1400, 1.6, 2.5, 0.4) * env(1.4, [(0, 1), (1.4, 0)])
    return mixdown(2.6, [
        L(inhale, 0, 0.55, 0, 0.2), L(chest, 0, 0.3, 0, 0.15), L(creep, 0, 0.35, -0.2, 0.25), L(bsn, 0, 0.3, 0.2, 0.25),
        L(whoosh(1.4, 300, 1500, 500, 0.15, 0.9, (-0.5, 0.8), 0.6), ind, 0.8, 0, 0.3), L(gale2, ind, 0.5, 0, 0.3),
        L(grit(1.2, 600, 2500, 8000, 0.5), ind + 0.05, 0.3, 0.3, 0.3), L(debris(1.2, 25, 600, 2500, 0.5, (0.01, 0.03)), ind + 0.05, 0.3, 0.3, 0.3),
        L(chord('horn', ['Bb3', 'F4', 'Bb4', 'D5'], 0, 0.4, 118, rel=0.5), ind, 0.4, 0, 0.4),
        L(drum(KIT_ORCH, 59, vel=100), ind, 0.25, 0, 0.4), L(kick(110, 40, 0.5, 0.12), ind, 0.5, 0, 0.1),
    ], 'forest')


def snd_howl():
    """Howl: a big storybook-wolf 'awooo' with a French horn swelling under it."""
    d = 1.9
    f0 = glide(d, [(0, 300), (0.25, 520), (1.2, 560), (1.7, 420), (d, 360)])
    form = vowels(d, [(0, 'oo'), (0.3, 'oo'), (0.9, 'oh'), (1.6, 'oo'), (d, 'oo')], 1.0)
    h = voice(f0, d, form, q=(7, 8, 10), breath=0.12, vib=(5.0, 0.02), jitter=0.004) * env(d, [(0, 0), (0.15, 0.8), (1.2, 1), (d, 0)])
    horn = shape(play('horn', [(0.2, 'Bb3', 1.4, 100), (0.2, 'F4', 1.4, 95)], rel=0.6), [(0, 0), (0.8, 1), (2.4, 0.7)])
    return mixdown(d + 0.4, [L(h, 0, 0.8, 0, 0.45), L(horn, 0, 0.35, 0, 0.5), L(wind(d, 250, 800, 2, 1, 0.5), 0, 0.15, 0, 0.3)], 'forest')


def snd_sniff():
    """Paw Swat wind-up: two quick, curious sniffs."""
    out = []
    for k in range(2):
        s = vf(noise(0.11), glide(0.11, [(0, 1200), (0.11, 2600)]), q=1.4, mode='bp') * env(0.11, [(0, 0), (0.03, 1), (0.11, 0)])
        out.append(L(s, k * 0.14, 0.9, 0, 0.15))
    return mixdown(0.5, out, 'forest')


def snd_paw_thud():
    """Paw Swat hit: a heavy, furry swat."""
    return mixdown(0.7, [L(whoosh(0.15, 400, 1500, 600, 0.7, 1.4, (0.3, -0.3), 0.2), 0, 0.4, 0, 0.15),
                         L(body_hit(120, 0.35, 0.08, noise_amt=0.8), 0.12, 0.9, 0, 0.12), L(kick(110, 42, 0.35, 0.09), 0.12, 0.6, 0, 0.05),
                         L(play('tuba', [(0, 'Bb1', 0.12, 105)], rel=0.15), 0.12, 0.3, 0, 0.15)], 'forest')


def snd_baa():
    """Sheep's Disguise: a wobbly, unconvincing 'baa' from a wolf in a fleece, with a bassoon."""
    d = 0.55
    b = voice(glide(d, [(0, 380), (0.1, 420), (d, 340)]), d, vowels(d, [(0, 'eh'), (0.1, 'aa'), (d, 'ah')], 1.1), breath=0.1, vib=(9, 0.05), jitter=0.01)
    return mixdown(0.9, [L(b * env(d, [(0, 0), (0.03, 1), (d, 0)]), 0, 0.9, 0, 0.3),
                         L(play('bassoon', [(0.0, 'Bb3', 0.12, 95), (0.14, 'F3', 0.3, 95)], rel=0.2), 0, 0.3, 0, 0.3)], 'barn')


def snd_wolfgang_finish():
    """WHOOOSH for Wolfgang: the gale slams in with a horn and tuba chord in Bb."""
    return mixdown(2.0, impact_core(1.0, 0.9, 0.7, 1.0) + [
        L(whoosh(0.8, 400, 1600, 400, 0.1, 1.0, (-0.6, 0.6), 0.6), 0, 0.5, 0, 0.3),
        L(chord('horn', ['Bb3', 'F4', 'Bb4', 'D5'], 0, 0.5, 120, rel=0.6), 0, 0.45, 0, 0.45),
        L(chord('tuba', ['Bb1'], 0, 0.5, 120, rel=0.5), 0, 0.4, 0, 0.3),
        L(grit(0.8, 500, 2500, 8000, 0.3), 0.02, 0.25, 0, 0.35), L(drum(KIT_ORCH, 59, vel=110), 0, 0.3, 0, 0.4),
    ], 'forest')


# ================================================================ Commander Payne (F# minor, synth brass, starship)

def beep(f, d=0.12):
    return (sine(f, d) * 0.7 + square(f, d) * 0.15) * env(d, [(0, 0), (0.004, 1), (d * 0.7, 0.8), (d, 0)])


def snd_orbital_strike():
    """ORBITAL STRIKE: a reticle locks on with three rising beeps (0, 0.25, 0.5 s) over a building
    charge, a held breath, then the beam drops from orbit at 0.95 s with a synth-brass hit."""
    beam = saw(glide(1.0, [(0, 110), (1.0, 92)]), top=9000) * 0.3 + bq(noise(1.0), 'band', (800, 5000)) * 0.5 * (1 + 0.6 * np.sin(2 * np.pi * 47 * T(1.0)))
    beam = beam * env(1.0, [(0, 0), (0.02, 1), (0.7, 0.8), (1.0, 0)])
    return mixdown(2.6, [L(beep(f), at, 0.35, 0, 0.3) for f, at in ((1480, 0), (1661, 0.25), (1976, 0.5))] + [
        L(beep(2960, 0.25), 0.72, 0.25, 0, 0.3), L(riser(0.9, 120, 1800, 0.6, 0.6, 2.2), 0.05, 0.4, 0, 0.25),
        L(whoosh(0.4, 3000, 8000, 300, 0.7, 2.0, (0, 0), 0.3), 0.65, 0.35, 0, 0.3), L(beam, 0.95, 0.45, 0, 0.3),
        L(chord('synbrass', ['F#2', 'C#3', 'F#3', 'A3', 'C#4'], 0, 0.4, 122, rel=0.6), 0.95, 0.45, 0, 0.4),
        L(chord('choirpad', ['F#3', 'C#4', 'F#4', 'A4'], 0, 1.0, 90, rel=1.0), 0.95, 0.25, 0, 0.5),
    ] + shift(impact_core(1.0, 1.0, 1.0, 0.6, (70, 28)), 0.95), 'starship')


def snd_plasma_sweep():
    """Halberd Sweep: a crackling plasma swish (never a beam-sword hum)."""
    d = 0.6
    zap = bq(noise(d), 'band', (1200, 6000)) * (np.abs(np.sin(2 * np.pi * 61 * T(d))) ** 4) * env(d, [(0, 0), (0.25, 1), (d, 0)])
    return mixdown(d + 0.4, [L(whoosh(d, 600, 3500, 1200, 0.5, 1.4, (-0.7, 0.7), 0.6), 0, 0.7, 0, 0.25),
                             L(debris(d, 120, 2500, 9000, 0.3, (0.002, 0.006)), 0.1, 0.4, 0, 0.3), L(zap, 0, 0.3, 0, 0.25),
                             L(chord('synbrass', ['F#3', 'C#4'], 0.28, 0.12, 110, rel=0.3), 0, 0.25, 0, 0.35)], 'starship')


def snd_gravity_vwoom():
    """Gravity Grip: space bends downward, then yanks up hard."""
    d = 1.0
    f = glide(d, [(0, 400), (0.45, 60), (0.55, 60), (d, 900)])
    body = sine(f, ph=0) * 0.6 + saw(f * 0.5, top=5000) * 0.3
    body = vf(body, glide(d, [(0, 2000), (0.5, 300), (d, 4000)]), q=2.0, mode='lp') * env(d, [(0, 0), (0.05, 1), (0.5, 0.8), (0.9, 1), (d, 0)])
    wob = 1 + 0.4 * np.sin(2 * np.pi * glide(d, [(0, 6), (0.5, 14), (d, 22)]).cumsum() / SR)
    return mixdown(d + 0.4, [L(body * wob, 0, 0.8, 0, 0.3), L(sub_drop(60, 30, 0.6, 0.25), 0.0, 0.4, 0, 0),
                             L(riser(0.45, 300, 3000, 0.6, 0.3, 1.5), 0.55, 0.35, 0, 0.3), L(crack(0.04, 3000), 0.98, 0.3, 0, 0.2)], 'starship')


def snd_shield_zap():
    """Deflector Shield: an energy dome snapping up with a crystal shimmer and an electric zap."""
    d = 0.9
    zap = bq(noise(0.2), 'band', (2000, 8000)) * (np.abs(np.sin(2 * np.pi * 90 * T(0.2))) ** 3) * dec(0.2, 0.06)
    hum = (sine(185, d) + sine(277, d) * 0.5) * env(d, [(0, 0), (0.1, 0.6), (d, 0)])
    return mixdown(d + 0.4, [L(riser(0.15, 600, 4000, 0.6, 0.6, 1.0), 0, 0.4, 0, 0.2),
                             L(chord('crystal', ['F#5', 'C#6', 'F#6'], 0, 0.3, 100, rel=0.6), 0.12, 0.45, 0, 0.45),
                             L(zap, 0.14, 0.5, 0, 0.2), L(hum, 0.12, 0.15, 0, 0.3), L(crack(0.03, 4000, tau=0.004), 0.14, 0.3, 0, 0.1)], 'starship')


def snd_servo_step():
    """Commander Payne's armoured step: a servo whine and a heavy metal footfall."""
    return mixdown(0.7, [L(servo(0.12, 300, 700, 0.4), 0, 0.3, 0, 0.1), L(clunk(140, 0.4, 0.8), 0.1, 0.8, 0, 0.15),
                         L(kick(120, 45, 0.3, 0.07), 0.1, 0.5, 0, 0.05)], 'starship')


def snd_payne_finish():
    """KRA-KOOM for Commander Payne: a heavy sci-fi impact and a synth-brass chord in F# minor
    lifting to its major."""
    return mixdown(2.2, impact_core(1.1, 1.0, 1.0, 0.6, (70, 28)) + [
        L(chord('synbrass', ['F#2', 'C#3', 'F#3', 'A#3', 'C#4'], 0, 0.6, 122, rel=0.7), 0, 0.45, 0, 0.45),
        L(chord('choirpad', ['F#3', 'C#4', 'F#4', 'A#4'], 0, 0.8, 95, rel=1.0), 0, 0.3, 0, 0.55),
        L(sparkle(1.0, 40, 3000, 8000), 0, 0.25, 0, 0.45), L(drum(KIT_POWER, 49, vel=115), 0, 0.3, 0, 0.4),
    ], 'starship')


# ================================================================ shared by every toy

def snd_shield_up():
    """Raising a guard: a quick whoosh into a solid, bright shield clang with a small chord."""
    return mixdown(1.0, [L(whoosh(0.2, 500, 2500, 1200, 0.7, 1.4, (0, 0), 0.3), 0, 0.4, 0, 0.2),
                         L(modal(620, 0.6, *METAL_BAR), 0.17, 0.4, 0, 0.3), L(body_hit(200, 0.2, 0.04), 0.17, 0.5, 0, 0.1),
                         L(chord('vibes', ['C5', 'G5', 'C6'], 0.17, 0.3, 100, rel=0.5), 0, 0.3, 0, 0.45)], 'playroom')


def snd_dizzy():
    """Dizzy stars: little bells circling the head (panning round) with a slide-whistle droop."""
    layers = []
    for i, n in enumerate(['E6', 'G6', 'C7', 'G6', 'E6', 'G6', 'C7', 'G6']):
        x = play('glock', [(0, n, 0.12, 95)], rel=0.4)
        layers.append(L(stereo(mono(x), np.sin(i * 0.9) * 0.8), i * 0.12, 0.4, 0, 0.45))
    droop = sine(glide(0.6, [(0, 1400), (0.6, 600)])) * env(0.6, [(0, 0), (0.05, 1), (0.6, 0)])
    layers += [L(droop, 0.0, 0.3, 0, 0.3), L(play('celesta', [(0.1 + i * 0.24, n, 0.2, 85) for i, n in enumerate(['C6', 'E6', 'G6', 'E6'])], rel=0.5), 0, 0.2, 0, 0.45)]
    return mixdown(1.4, layers, 'playroom')


# ================================================================ the minions

def snd_baby_roar():
    """Rexlet's Baby Roar: a small, proud 'rawr' with a little trombone."""
    d = 0.7
    v = voice(glide(d, [(0, 220), (0.1, 330), (d, 240)]), d, vowels(d, [(0, 'aa'), (0.2, 'ah'), (d, 'or')], 1.0), breath=0.2, growl=0.35, growl_hz=45, rough=0.2)
    return mixdown(d + 0.3, [L(v * env(d, [(0, 0), (0.04, 1), (d, 0)]), 0, 0.9, 0, 0.3),
                             L(play('trombone', [(0.03, 'D3', 0.35, 105)], rel=0.2, bend=np.concatenate([np.zeros(50), np.linspace(0, -2, 50)])), 0, 0.3, 0, 0.3),
                             L(play('xylo', [(0.5, 'D6', 0.1, 95), (0.58, 'A6', 0.15, 95)], rel=0.3), 0, 0.2, 0, 0.4)], 'playroom')


def snd_leaf_swirl():
    """Spooky Sprout's Leaf Storm: a gust whirling leaves round, with a celesta twirl."""
    d = 1.2
    return mixdown(d + 0.3, [L(whoosh(d, 300, 1600, 600, 0.5, 1.2, (-0.8, 0.8), 0.4), 0, 0.6, 0, 0.3),
                             L(grit(d, 500, 2500, 8000), 0, 0.3, 0, 0.3), L(whoosh(0.8, 500, 2000, 800, 0.4, 1.4, (0.8, -0.8), 0.4), 0.3, 0.35, 0, 0.3),
                             L(play('celesta', [(i * 0.08, n, 0.1, 90) for i, n in enumerate(['E5', 'G5', 'B5', 'E6', 'B5', 'G5'])], rel=0.5, spread=0.7), 0.1, 0.35, 0, 0.45)], 'forest')


def snd_toy_trumpet():
    """Tin Squire's Toy Trumpet: a proud little fanfare on a real trumpet, a tin rattle under it."""
    fan = play('trumpet', [(0, 'G4', 0.1, 110), (0.11, 'C5', 0.1, 112), (0.22, 'E5', 0.1, 114), (0.33, 'G5', 0.35, 118)], rel=0.3, hp=400)
    return mixdown(1.1, [L(fan, 0, 0.7, 0, 0.35), L(debris(0.8, 40, 2500, 6000, 0.3), 0, 0.2, 0, 0.3), L(drum(KIT_STD, 81, vel=100), 0.33, 0.2, 0, 0.4)], 'castle')


def snd_ribbit():
    """Bog Frog's Big Ribbit: a deep, bouncy croak with a bassoon burp."""
    out = []
    for k, (f, dd) in enumerate([(110, 0.18), (95, 0.28)]):
        c = voice(glide(dd, [(0, f), (dd, f * 0.8)]), dd, vowels(dd, [(0, 'ih'), (dd, 'uh')], 0.8), breath=0.05, rough=0.8, growl=0.6, growl_hz=28)
        out.append(L(c * env(dd, [(0, 0), (0.01, 1), (dd, 0)]), k * 0.22, 0.8, 0, 0.25))
    out += [L(play('bassoon', [(0.22, 'F2', 0.25, 105)], rel=0.2), 0, 0.35, 0, 0.25), L(bubbles(0.6, 6, 200, 500), 0.2, 0.25, 0, 0.3)]
    return mixdown(0.9, out, 'forest')


def snd_imp_jig():
    """Shadow Imp's Imp Jig: a quick, mischievous original jig on clarinet and pizzicato."""
    notes = ['E5', 'G5', 'B5', 'A5', 'G5', 'F#5', 'G5', 'E5']
    return mixdown(1.1, [L(play('clarinet', [(i * 0.09, n, 0.08, 105) for i, n in enumerate(notes)], rel=0.15), 0, 0.6, -0.1, 0.3),
                         L(play('pizz', [(i * 0.18, n, 0.12, 105) for i, n in enumerate(['E3', 'B3', 'E3', 'B3'])], rel=0.2), 0, 0.45, 0.2, 0.3),
                         L(play(KIT_STD, [(i * 0.18, 54, 0.05, 80) for i in range(4)], drums=True), 0, 0.2, 0, 0.3)], 'playroom')


def snd_nut_stash():
    """Sneaky Squirrel's Nut Stash: a chittering squirrel and acorns clicking into a hollow."""
    out = []
    for k in range(5):
        dd = 0.05
        c = voice(glide(dd, [(0, 1600), (dd, 2100)]), dd, vowels(dd, [(0, 'ee'), (dd, 'ih')], 1.6), breath=0.3, rough=0.4)
        out.append(L(c * env(dd, [(0, 0), (0.005, 1), (dd, 0)]), k * 0.06, 0.6, 0.2, 0.2))
    for k in range(4):
        out.append(L(modal(1200 + 150 * k, 0.15, *WOOD), 0.35 + k * 0.08, 0.5, -0.2 + 0.15 * k, 0.25))
    out.append(L(play('marimba', [(0.35 + k * 0.08, n, 0.1, 100) for k, n in enumerate(['C5', 'E5', 'G5', 'C6'])], rel=0.3), 0, 0.3, 0, 0.35))
    return mixdown(1.0, out, 'forest')


def snd_crab_clack():
    """Bubble Crab's Crab Dance: snappy claw clacks in a dance rhythm, with bubbles."""
    out = []
    for k, a in enumerate([0, 0.12, 0.24, 0.42, 0.54]):
        out.append(L(drum(KIT_STD, 75 if k % 2 else 85, vel=115, rel=0.2), a, 0.6, (-1) ** k * 0.4, 0.2))
        out.append(L(modal(1800, 0.08, *WOOD), a, 0.3, (-1) ** k * 0.4, 0.15))
    out += [L(bubbles(0.8, 16, 300, 1100), 0.05, 0.35, 0, 0.3), L(play('steel', [(0.54, 'C6', 0.15, 95), (0.62, 'G6', 0.2, 95)], rel=0.4), 0, 0.3, 0, 0.35)]
    return mixdown(1.0, out, 'sea')


# ================================================================ table and output

# Loudness targets (integrated LUFS): specials and finishers loudest, hits next, voices and small cues under them.
BIG, FIN, HIT, MOVE, VOX, SMALL = -11.0, -10.5, -12.5, -12.0, -13.0, -13.5


def takes(name, fn, target, kbps):
    return {name: (lambda: fn(0), target, kbps), name + '-b': (lambda: fn(1), target, kbps), name + '-c': (lambda: fn(2), target, kbps)}


SOUNDS = {
    'rex-roar': (snd_rex_roar, BIG, '128k'), 'rex-cannon': (snd_rex_cannon, BIG, '128k'), 'rex-finish': (snd_rex_finish, FIN, '128k'),
    'haunted-forest': (snd_haunted_forest, BIG, '128k'), 'tree-finish': (snd_tree_finish, FIN, '128k'),
    'tidal-rage': (snd_tidal_rage, BIG, '128k'), 'splash': (snd_splash, HIT, '112k'), 'rockfish-finish': (snd_rockfish_finish, FIN, '128k'),
    **takes('splash-small', snd_splash_small, HIT, '96k'),
    'stone-rumble': (snd_stone_rumble, BIG, '128k'), 'sword-draw': (snd_sword_draw, BIG, '128k'), 'arthur-finish': (snd_arthur_finish, FIN, '128k'),
    'potion-storm': (snd_potion_storm, BIG, '128k'), 'witch-finish': (snd_witch_finish, FIN, '128k'),
    **takes('glass-pop', snd_glass_pop, HIT, '96k'),
    'midnight-storm': (snd_midnight_storm, BIG, '128k'), 'nightwing-finish': (snd_nightwing_finish, FIN, '128k'),
    'power-paws': (snd_power_paws, BIG, '128k'), 'roo-finish': (snd_roo_finish, FIN, '128k'),
    **takes('paw-stamp', snd_paw_stamp, HIT, '96k'),
    'fresh-batteries': (snd_fresh_batteries, BIG, '128k'), 'plaque-swing': (snd_plaque_swing, MOVE, '112k'), 'bass-finish': (snd_bass_finish, FIN, '128k'),
    **takes('cannon-shot', snd_cannon_shot, HIT, '112k'),
    'hook-shing': (snd_hook_shing, MOVE, '112k'), 'squawk': (snd_squawk, VOX, '112k'), 'barrel-clonk': (snd_barrel_clonk, MOVE, '112k'),
    'crookhook-finish': (snd_crookhook_finish, FIN, '128k'),
    'giggle': (snd_giggle, VOX, '96k'), 'snikt': (snd_snikt, MOVE, '96k'), 'slide-whistle': (snd_slide_whistle, MOVE, '112k'),
    **takes('pumpkin-thonk', snd_pumpkin_thonk, HIT, '96k'),
    'bone-rattle': (snd_bone_rattle, MOVE, '96k'), 'jackknife-finish': (snd_jackknife_finish, FIN, '128k'),
    'huff-puff': (snd_huff_puff, BIG, '128k'), 'howl': (snd_howl, VOX, '112k'), 'sniff': (snd_sniff, SMALL, '96k'), 'paw-thud': (snd_paw_thud, HIT, '96k'),
    'baa': (snd_baa, VOX, '96k'), 'wolfgang-finish': (snd_wolfgang_finish, FIN, '128k'),
    'orbital-strike': (snd_orbital_strike, BIG, '128k'), 'plasma-sweep': (snd_plasma_sweep, MOVE, '112k'), 'gravity-vwoom': (snd_gravity_vwoom, MOVE, '112k'),
    'shield-zap': (snd_shield_zap, MOVE, '112k'), 'servo-step': (snd_servo_step, HIT, '96k'), 'payne-finish': (snd_payne_finish, FIN, '128k'),
    'shield-up': (snd_shield_up, SMALL, '96k'), 'dizzy': (snd_dizzy, SMALL, '96k'),
    'baby-roar': (snd_baby_roar, VOX, '96k'), 'leaf-swirl': (snd_leaf_swirl, MOVE, '96k'), 'toy-trumpet': (snd_toy_trumpet, MOVE, '96k'),
    'ribbit': (snd_ribbit, VOX, '96k'), 'imp-jig': (snd_imp_jig, MOVE, '96k'), 'nut-stash': (snd_nut_stash, MOVE, '96k'),
    'crab-clack': (snd_crab_clack, MOVE, '96k'),
}


def main():
    global BANK
    sf2, out = sys.argv[1:3]
    only = set(sys.argv[3:])
    BANK = Bank(sf2, SR)
    os.makedirs(out, exist_ok=True)
    rep_path = os.path.join(out, '_moves-report.json')
    report = json.load(open(rep_path)) if os.path.exists(rep_path) and only else {}
    for name, (fn, target, kbps) in SOUNDS.items():
        if only and name not in only:
            continue
        K.seed(sum(map(ord, name)) * 7919)
        y = K.master(fn(), target=target)
        path = os.path.join(out, name + '.mp3')
        K.write_mp3(path, y, kbps)
        li, tp = K.lufs(path)
        for _ in range(5):  # MP3 encoding can push peaks up a little: pull back until the file itself is under -1 dBTP
            if tp is None or tp <= -1.0:
                break
            y = y * 10 ** (-(tp + 1.15) / 20)
            K.write_mp3(path, y, kbps)
            li, tp = K.lufs(path)
        report[name] = dict(seconds=round(len(y) / SR, 2), lufs=li, true_peak=tp, kb=os.path.getsize(path) // 1024)
        print(f'{name:<18} {len(y) / SR:4.2f}s {li:6.1f} LUFS tp {tp:5.1f}  {os.path.getsize(path) // 1024} KB', flush=True)
    with open(rep_path, 'w') as f:
        json.dump(report, f, indent=1)


if __name__ == '__main__':
    main()
