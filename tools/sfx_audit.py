"""Measures sound effects so weak ones stand out (I can't listen, so numbers stand in for ears).
  python tools/sfx_audit.py public/sfx/*.mp3
Columns: length, loudness (RMS dBFS of the loudest 100 ms), crest (peak/RMS dB, higher = punchier
transient), attack (ms to 90% of peak), and the share of energy in five bands, A-weighted
(roughly how loud each band sounds to a person). 'phone' is the share above 300 Hz, the part a
phone speaker can actually play.
"""
import subprocess, sys
import numpy as np

SR = 44100
BANDS = [(20, 100, 'sub'), (100, 400, 'low'), (400, 2000, 'mid'), (2000, 6000, 'pres'), (6000, 20000, 'air')]

def load(path):
    raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', path, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32)

def measure(x):
    peak = np.max(np.abs(x)) + 1e-9
    win = int(0.1 * SR)
    rms_w = np.sqrt(np.convolve(x * x, np.ones(win) / win, mode='valid')) if len(x) > win else np.array([np.sqrt(np.mean(x * x))])
    loud = 20 * np.log10(rms_w.max() + 1e-9)
    crest = 20 * np.log10(peak) - loud
    attack = np.argmax(np.abs(x) >= 0.9 * peak) / SR * 1000
    spec = np.abs(np.fft.rfft(x * np.hanning(len(x)))) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    f2 = f * f   # A-weighting curve
    aw = (12194 ** 2 * f2 * f2) / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2) + 1e-12)
    spec = spec * aw ** 2
    tot = spec[(f >= 20)].sum() + 1e-12
    bands = [spec[(f >= a) & (f < b)].sum() / tot for a, b, _ in BANDS]
    phone = spec[f >= 300].sum() / tot
    return len(x) / SR, loud, crest, attack, bands + [phone]

if __name__ == '__main__':
    print(f"{'file':<28}{'len':>6}{'loud':>7}{'crest':>7}{'atk':>6}  " + ' '.join(f'{n:>5}' for *_, n in BANDS) + ' phone')
    for p in sys.argv[1:]:
        d, l, c, a, b = measure(load(p))
        print(f"{p.split('/')[-1][:27]:<28}{d:6.2f}{l:7.1f}{c:7.1f}{a:6.0f}  " + ' '.join(f'{v*100:5.0f}' for v in b))
