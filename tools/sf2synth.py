"""A small SoundFont 2 player for sound design: renders single notes from a General MIDI bank
(presets, instrument zones, key and velocity splits, root keys, tuning, loops and the volume
envelope) straight into numpy. Used by tools/sfx_moves.py to add real orchestral and percussion
sweeteners (brass stabs, timpani, cymbals, harp, choir, glockenspiel) to the move sounds.

The bank used is GeneralUser GS 1.471 (npm `generaluser@1.47.1`, file GeneralUser.sf2); its licence
is quoted in docs/ASSET_RIGHTS.md section 4. Nothing from the bank's sound-effect presets
(thunder, explosion, seashore and the like) is used: only musical instruments and drums.

  from sf2synth import Bank
  bank = Bank('GeneralUser.sf2', sr=44100)
  x = bank.note(56, 72, 0.5, vel=110)          # trumpet, C5, half a second (stereo array)
  x = bank.note(48, 57, 1.5, drums=True)       # orchestral kit (preset 48), concert cymbal
"""
import struct
import numpy as np
from scipy.signal import resample_poly

GEN_NAMES = {0: 'startOff', 1: 'endOff', 2: 'loopStartOff', 3: 'loopEndOff', 4: 'startCoarse', 8: 'fc', 9: 'q',
             12: 'endCoarse', 17: 'pan', 33: 'volDelay', 34: 'volAttack', 35: 'volHold', 36: 'volDecay',
             37: 'volSustain', 38: 'volRelease', 41: 'instrument', 43: 'keyRange', 44: 'velRange',
             45: 'loopStartCoarse', 48: 'atten', 50: 'loopEndCoarse', 51: 'coarse', 52: 'fine', 53: 'sampleID',
             54: 'sampleModes', 56: 'scaleTuning', 58: 'rootKey'}
RANGE = (43, 44)
ADDITIVE_FROM_PRESET = (8, 17, 33, 34, 35, 36, 37, 38, 48, 51, 52)


def _chunks(b):
    assert b[:4] == b'RIFF' and b[8:12] == b'sfbk', 'not a SoundFont 2 file'
    pos, out = 12, {}
    while pos < len(b):
        cid = b[pos:pos + 4]; size = struct.unpack('<I', b[pos + 4:pos + 8])[0]
        if cid == b'LIST':
            p, end = pos + 12, pos + 8 + size
            while p < end:
                sid = b[p:p + 4]; ss = struct.unpack('<I', b[p + 4:p + 8])[0]
                out[sid] = (p + 8, ss); p += 8 + ss + (ss & 1)
        pos += 8 + size + (size & 1)
    return out


def _gens(raw, lo, hi):
    g = {}
    for i in range(lo, hi):
        op, amt = struct.unpack('<HH', raw[i * 4:i * 4 + 4])
        if op in RANGE:
            g[op] = (amt & 255, amt >> 8)
        else:
            g[op] = struct.unpack('<h', struct.pack('<H', amt))[0] if op != 53 and op != 41 else amt
    return g


def _tc(v, default):
    return 2 ** ((v if v is not None else default) / 1200)


class Bank:
    def __init__(self, path, sr=44100):
        self.sr = sr
        b = open(path, 'rb').read()
        c = _chunks(b)
        so, ss = c[b'smpl']
        self.smpl = np.frombuffer(b[so:so + ss], dtype='<i2').astype(np.float32) / 32768
        rd = lambda k: b[c[k][0]:c[k][0] + c[k][1]]
        shdr, phdr, pbag, pgen, inst, ibag, igen = (rd(k) for k in (b'shdr', b'phdr', b'pbag', b'pgen', b'inst', b'ibag', b'igen'))
        self.samples = []
        for i in range(len(shdr) // 46 - 1):
            r = shdr[i * 46:i * 46 + 46]
            name = r[:20].split(b'\0')[0].decode('latin1')
            start, end, ls, le, rate = struct.unpack('<5I', r[20:40])
            pitch, corr = r[40], struct.unpack('<b', r[41:42])[0]
            link, typ = struct.unpack('<HH', r[42:46])
            self.samples.append(dict(name=name, start=start, end=end, ls=ls, le=le, rate=rate, pitch=pitch, corr=corr, type=typ))
        bag = lambda raw, i: struct.unpack('<H', raw[i * 4:i * 4 + 2])[0]
        # instruments: list of zones (gens merged with the global zone)
        self.instruments = []
        n_inst = len(inst) // 22 - 1
        for i in range(n_inst):
            b0 = struct.unpack('<H', inst[i * 22 + 20:i * 22 + 22])[0]
            b1 = struct.unpack('<H', inst[(i + 1) * 22 + 20:(i + 1) * 22 + 22])[0]
            zones, glob = [], {}
            for z in range(b0, b1):
                g = _gens(igen, bag(ibag, z), bag(ibag, z + 1))
                if 53 not in g:
                    if z == b0:
                        glob = g
                    continue
                zones.append({**glob, **g})
            self.instruments.append(zones)
        self.presets = {}
        n_pre = len(phdr) // 38 - 1
        for i in range(n_pre):
            r = phdr[i * 38:i * 38 + 38]
            name = r[:20].split(b'\0')[0].decode('latin1')
            prog, bank_no, b0 = struct.unpack('<HHH', r[20:26])
            b1 = struct.unpack('<H', phdr[(i + 1) * 38 + 24:(i + 1) * 38 + 26])[0]
            zones, glob = [], {}
            for z in range(b0, b1):
                g = _gens(pgen, bag(pbag, z), bag(pbag, z + 1))
                if 41 not in g:
                    if z == b0:
                        glob = g
                    continue
                zones.append({**glob, **g})
            self.presets[(bank_no, prog)] = dict(name=name, zones=zones)

    def name(self, prog, drums=False):
        return self.presets.get((128 if drums else 0, prog), {}).get('name')

    def _zones(self, prog, key, vel, drums):
        p = self.presets.get((128 if drums else 0, prog)) or self.presets.get((128, 0) if drums else (0, 0))
        out = []
        for pz in p['zones']:
            klo, khi = pz.get(43, (0, 127)); vlo, vhi = pz.get(44, (0, 127))
            if not (klo <= key <= khi and vlo <= vel <= vhi):
                continue
            for iz in self.instruments[pz[41]]:
                klo, khi = iz.get(43, (0, 127)); vlo, vhi = iz.get(44, (0, 127))
                if klo <= key <= khi and vlo <= vel <= vhi:
                    z = dict(iz)
                    for op in ADDITIVE_FROM_PRESET:
                        if op in pz:
                            z[op] = z.get(op, 0) + pz[op]
                    out.append(z)
        return out

    def note(self, prog, key, dur, vel=100, drums=False, release=None, bend=None, stereo=True, tune=0.0):
        """One note as a stereo float array (dur seconds held, plus the release tail).
        bend: optional array of semitone offsets over the note (resampled to its length)."""
        sr = self.sr
        out = None
        for z in self._zones(prog, key, vel, drums):
            s = self.samples[z[53]]
            st_ = s['start'] + z.get(0, 0) + z.get(4, 0) * 32768
            en = s['end'] + z.get(1, 0) + z.get(12, 0) * 32768
            ls = s['ls'] + z.get(2, 0) + z.get(45, 0) * 32768 - st_
            le = s['le'] + z.get(3, 0) + z.get(50, 0) * 32768 - st_
            data = self.smpl[st_:en].astype(float)
            root = z.get(58, -1)
            root = s['pitch'] if root is None or root < 0 else root
            scale = z.get(56, 100) / 100
            semis = (key - root) * scale + z.get(51, 0) + (z.get(52, 0) + s['corr']) / 100 + tune
            mode = z.get(54, 0) & 3
            rel = release if release is not None else min(4.0, _tc(z.get(38), -12000))
            total = dur + rel
            n = int(total * sr)
            # phase (in source samples) for every output sample
            ratio = 2 ** (semis / 12) * s['rate'] / sr
            if bend is not None:
                bb = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(bend)), bend)
                inc = ratio * 2 ** (bb / 12)
            else:
                inc = np.full(n, ratio)
            ph = np.concatenate([[0.0], np.cumsum(inc)[:-1]])
            looping = mode in (1, 3) and 0 < ls < le <= len(data) and le - ls > 8
            if looping:
                L = le - ls
                past = ph >= le
                ph = np.where(past, ls + np.mod(ph - ls, L), ph)
            else:
                ph = np.minimum(ph, len(data) - 1.001)
            # 2x oversampled source keeps pitched-up notes clean with linear interpolation
            src2 = resample_poly(data, 2, 1)
            y = np.interp(ph * 2, np.arange(len(src2)), src2)
            if not looping:
                y[ph >= len(data) - 1.01] = 0
            # SoundFont volume envelope (delay, attack, hold, decay to sustain, release)
            a = _tc(z.get(34), -12000); h = _tc(z.get(35), -12000); dcy = _tc(z.get(36), -12000)
            sus_db = -min(144, max(0, z.get(37, 0)) / 10)
            t = np.arange(n) / sr
            env = np.ones(n)
            env = np.where(t < a, t / max(a, 1e-4), env)
            after = t - a - h
            dec_db = np.where(after > 0, np.maximum(sus_db, sus_db * np.minimum(1, after / max(dcy, 1e-3))), 0)
            env = env * 10 ** (dec_db / 20)
            tr = t - dur
            env = env * 10 ** (np.minimum(0, -96 * np.maximum(tr, 0) / max(rel, 1e-3)) / 20)
            y = y * env * 10 ** (-z.get(48, 0) / 200) * (vel / 127) ** 1.6
            # very short zones can end before the note: fade the last few ms so nothing clicks
            k = min(len(y), int(0.004 * sr)); y[-k:] *= np.linspace(1, 0, k)
            pan = z.get(17, 0) / 500
            if s['type'] == 2:
                pan = 1.0
            elif s['type'] == 4:
                pan = -1.0
            a_ = (np.clip(pan, -1, 1) + 1) * np.pi / 4
            yy = np.stack([y * np.cos(a_), y * np.sin(a_)], 1) * np.sqrt(2) if stereo else y
            out = yy if out is None else _add(out, yy)
        if out is None:
            raise KeyError(f'no zone for program {prog} key {key} (drums={drums})')
        return out


def _add(a, b):
    n = max(len(a), len(b))
    o = np.zeros((n,) + a.shape[1:]); o[:len(a)] += a; o[:len(b)] += b
    return o
