"""Re-records every Emma clip with the same voice, fixed pronunciation and gentler edges.

    python tools/voice_rerecord.py MANIFEST.json OUT_DIR --model kokoro-q8.onnx --voices voices.npz [--texts lines.json] [--jobs 4]

Same model (Kokoro-82M q8), voice (bf_emma), speed (0.92) and loudness as tools/voice_build.py.
What changes:
  * pronunciation: the FIXES table in tools/voice_fix.py (Ragin', Bassford, Remy, ...)
  * edges: voice_build.py trimmed at a fixed level (0.012) on the raw output, which cut the soft
    start and the tail of most words (the "n" of "ten", the "z" of "balls"). Here the cut is made
    50 dB under each clip's own peak, with room after it, so words end naturally. A short click the
    model sometimes leaves after the speech (after 120 ms or more of quiet) is dropped.
  * encoding: 64 kbps (was 48) for cleaner s, f and th sounds.
Clips get new names, sha1(key + "#p2"), so phones that cached the old clip fetch the new one.
Pieces that the game joins together (no room before them in the old set) keep tighter room.
"""
import argparse, hashlib, json, os, re, subprocess, sys, tempfile
from multiprocessing import Pool
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
SR = 24000
TARGET_RMS = 0.085


def init(model, voices, voice, spd):
    global K, STYLE, SPEED, FIXES
    import onnxruntime as ort
    from kokoro_onnx import Kokoro
    so = ort.SessionOptions(); so.intra_op_num_threads = 1; so.inter_op_num_threads = 1
    sess = ort.InferenceSession(model, so, providers=['CPUExecutionProvider'])
    K = Kokoro.from_session(sess, voices)
    STYLE = K.get_voice_style(voice); SPEED = spd
    src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'voice_fix.py')).read()
    FIXES = eval(re.search(r'FIXES = (\{.*?\n\})', src, re.S).group(1))


def phonemes(key, text=None):
    words, end = key.rsplit('|', 1)
    # a line with its on-screen text (story lines) is read from that text, so commas give pauses
    ph = K.tokenizer.phonemize(text if text else words[0].upper() + words[1:] + end, 'en-gb')
    for w in set(words.split()) & set(FIXES):
        bad, good = FIXES[w]
        if bad not in ph:
            raise ValueError(f'{key!r}: {bad!r} not in {ph!r}')
        ph = ph.replace(bad, good)
    return ph


def synth(ph):
    parts = []
    for batch in K._split_phonemes(ph):
        t = K.tokenizer.tokenize(batch)
        out = K.sess.run(None, {'input_ids': [[0, *t, 0]], 'style': np.array(STYLE[len(t)], np.float32),
                                'speed': np.array([SPEED], np.float32)})[0]
        parts.append(np.asarray(out, np.float32).reshape(-1))
    return np.concatenate(parts)


def edges(x, piece):
    hop = 120  # 5 ms
    n = len(x) // hop
    db = 20 * np.log10(np.sqrt((x[: n * hop].reshape(n, hop) ** 2).mean(1)) + 1e-7)
    on = db > db.max() - 50
    idx = np.where(on)[0]
    segs = []  # [start, end] in frames, merged across gaps under 60 ms
    for i in idx:
        if segs and i - segs[-1][1] <= 12:
            segs[-1][1] = i
        else:
            segs.append([i, i])
    # drop a short click the model leaves after the speech (120 ms+ of quiet, 120 ms or shorter)
    while len(segs) > 1 and segs[-1][1] - segs[-1][0] <= 24 and segs[-1][0] - segs[-2][1] >= 24:
        segs.pop()
    while len(segs) > 1 and segs[0][1] - segs[0][0] <= 24 and segs[1][0] - segs[0][1] >= 24:
        segs.pop(0)
    a, b = segs[0][0] * hop, (segs[-1][1] + 1) * hop
    pre, post = (0.015, 0.03) if piece else (0.04, 0.06)
    return x[max(0, a - int(pre * SR)): min(len(x), b + int(post * SR))]


def tail_click(x):
    """Cut a lone click the model sometimes leaves just after a short word ends ("cup", "help")."""
    fr = 240  # 10 ms
    n = len(x) // fr
    if n < 12:
        return x
    db = 20 * np.log10(np.sqrt((x[: n * fr].reshape(n, fr) ** 2).mean(1)) + 1e-6)
    db -= db.max()
    i = n - 1
    while i > 0 and db[i] < -58:
        i -= 1
    end = i
    while i > 0 and end - i < 3 and db[i] >= db[end] - 6:
        i -= 1
    b0 = i + 1
    pre = db[max(0, b0 - 5): b0]
    if db[b0: end + 1].max() < -45 or end - b0 > 2 or len(pre) < 5 or pre.max() > -38 \
            or np.median(pre) > db[b0: end + 1].max() - 10:
        return x
    return x[: b0 * fr]


def level(x):
    frames = x[: len(x) // 480 * 480].reshape(-1, 480)
    rms = np.sqrt((frames ** 2).mean(1))
    voiced = rms[rms > 0.02]
    g = TARGET_RMS / (np.sqrt((voiced ** 2).mean()) if len(voiced) else max(1e-4, rms.max()))
    y = x * g
    peak = np.abs(y).max()
    return y * (0.95 / peak) if peak > 0.95 else y


def job(args):
    key, piece, outdir, kbps, text = args
    import soundfile as sf
    y = edges(synth(phonemes(key, text)), piece)
    for _ in range(3):  # a click can sit on a faint rising ramp; cut until the tail is clean
        z = tail_click(y)
        if len(z) == len(y):
            break
        y = z
    y = level(y)
    fi, fo = int(0.008 * SR), int(0.015 * SR)
    y[:fi] *= np.linspace(0, 1, fi); y[-fo:] *= np.linspace(1, 0, fo)
    name = hashlib.sha1((key + '#p2').encode()).hexdigest()[:10]
    with tempfile.NamedTemporaryFile(suffix='.wav') as t:
        sf.write(t.name, y, SR)
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', t.name, '-ac', '1', '-ar', str(SR),
                        '-b:a', kbps, os.path.join(outdir, 'c', name + '.mp3')], check=True)
    return key, name, len(y) / SR


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('manifest'); ap.add_argument('out')
    ap.add_argument('--model', required=True); ap.add_argument('--voices', required=True)
    ap.add_argument('--pieces', help='json list of keys the game joins together (tighter room)')
    ap.add_argument('--texts', help='json list of {key, text}: extra lines to record from their text')
    ap.add_argument('--jobs', type=int, default=4); ap.add_argument('--kbps', default='64k')
    a = ap.parse_args()
    man = json.load(open(a.manifest))
    pieces = set(json.load(open(a.pieces))) if a.pieces else set()
    os.makedirs(os.path.join(a.out, 'c'), exist_ok=True)
    texts = {e['key']: e['text'] for e in json.load(open(a.texts))} if a.texts else {}
    fixsrc = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'voice_fix.py')).read()
    line_fixes = eval(re.search(r'LINE_FIXES = (\{.*?\n\})', fixsrc, re.S).group(1))
    texts.update(line_fixes)  # always re-record these lines from their respelled text
    keys = sorted(set(man['clips']) | set(texts))
    todo = [(k, k in pieces, a.out, a.kbps, texts.get(k)) for k in keys]
    new = {}
    with Pool(a.jobs, init, (a.model, a.voices, man['voice'], man['speed'])) as p:
        for i, (key, name, d) in enumerate(p.imap_unordered(job, todo, chunksize=20), 1):
            new[key] = name
            if i % 500 == 0:
                print(f'{i}/{len(todo)}', flush=True)
    man['clips'] = new
    json.dump(man, open(os.path.join(a.out, 'manifest.json'), 'w'), separators=(',', ':'), sort_keys=True)
    print(f'done: {len(new)} clips')
