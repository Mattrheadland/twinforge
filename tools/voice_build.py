"""Records the narrator's lines with Kokoro-82M (Apache 2.0), fully offline.

    node scripts/voice-lines.mjs > /tmp/voice-jobs.json
    python tools/voice_build.py /tmp/voice-jobs.json public/voice/emma \
        --model kokoro-q8.onnx --voices voices.npz --voice bf_emma

Model: model_quantized.onnx of onnx-community/Kokoro-82M-v1.0-ONNX (npm kokoro-q8-shards joins to
sha256 fbae9257e1e05ffc727e951ef9b9c98418e6d79f1c9b6b13bd59f5c9028a1478). Voices: voices/*.bin from
npm kokoro-js@1.2.1, packed into one .npz (name -> float32 [510,1,256]). Needs pip kokoro-onnx,
soundfile, and ffmpeg. Clips already in the folder are kept, so a rerun only records new lines.
"""
import argparse, hashlib, json, os, subprocess, sys, tempfile
import numpy as np, soundfile as sf
from kokoro_onnx import Kokoro

ap = argparse.ArgumentParser()
ap.add_argument('jobs'); ap.add_argument('out')
ap.add_argument('--model', required=True); ap.add_argument('--voices', required=True)
ap.add_argument('--voice', default='bf_emma'); ap.add_argument('--speed', type=float, default=0.92)
ap.add_argument('--lang', default='en-gb'); ap.add_argument('--kbps', default='48k')
a = ap.parse_args()

jobs = json.load(open(a.jobs))
os.makedirs(os.path.join(a.out, 'c'), exist_ok=True)
k = Kokoro(a.model, a.voices)
SR = 24000
TARGET_RMS = 0.085  # voiced-frame loudness every clip is matched to


def trim(x, keep):
    """Cut leading/trailing silence, keep `keep` seconds of room each side."""
    e = np.convolve(np.abs(x), np.ones(240) / 240, mode='same')
    on = np.where(e > 0.012)[0]
    if not len(on):
        return x
    pad = int(keep * SR)
    return x[max(0, on[0] - pad): min(len(x), on[-1] + pad)]


def level(x):
    frames = x[: len(x) // 480 * 480].reshape(-1, 480)
    rms = np.sqrt((frames ** 2).mean(1))
    voiced = rms[rms > 0.02]
    g = TARGET_RMS / (np.sqrt((voiced ** 2).mean()) if len(voiced) else max(1e-4, rms.max()))
    y = x * g
    peak = np.abs(y).max()
    return y * (0.95 / peak) if peak > 0.95 else y


manifest = {'voice': a.voice, 'speed': a.speed, 'clips': {}}
done = 0
for j in jobs:
    name = hashlib.sha1(j['key'].encode()).hexdigest()[:10]
    manifest['clips'][j['key']] = name
    path = os.path.join(a.out, 'c', name + '.mp3')
    if os.path.exists(path):
        continue
    audio, sr = k.create(j['text'], voice=a.voice, speed=a.speed, lang=a.lang)
    assert sr == SR
    keep = 0.05 if j['kind'] == 'line' else 0.012
    y = level(trim(audio.astype(np.float32), keep))
    fade = int(0.006 * SR)
    y[:fade] *= np.linspace(0, 1, fade); y[-fade:] *= np.linspace(1, 0, fade)
    with tempfile.NamedTemporaryFile(suffix='.wav') as t:
        sf.write(t.name, y, SR)
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', t.name, '-ac', '1', '-ar', str(SR),
                        '-b:a', a.kbps, path], check=True)
    done += 1
    if done % 50 == 0:
        print(f'{done} recorded', flush=True)

with open(os.path.join(a.out, 'manifest.json'), 'w') as f:
    json.dump(manifest, f, separators=(',', ':'), sort_keys=True)
print(f'done: {done} new, {len(jobs)} in manifest', flush=True)
