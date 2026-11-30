"""Renders TwinForge's six sample lines with Chatterbox (Resemble AI, MIT licence) for a listening test.

Runs on a normal PC with no graphics card (CPU). First run downloads the free model files (~4 GB)
from Hugging Face into the usual cache. Usage, from the repo root:

    py -3.11 -m venv %USERPROFILE%\\cbvenv
    %USERPROFILE%\\cbvenv\\Scripts\\python -m pip install chatterbox-tts==0.1.7
    %USERPROFILE%\\cbvenv\\Scripts\\python tools/voice_bakeoff/chatterbox_samples.py

Writes tools/voice_bakeoff/out/<style>/<line>.wav plus timing.json (seconds of work per second of
speech, used to plan re-recording all ~9,400 game lines).
"""
import gc, json, os, platform, sys, time
from pathlib import Path

import torch
import torchaudio as ta

HERE = Path(__file__).resolve().parent
OUT = HERE / "out"
LINES = json.load(open(HERE / "lines.json", encoding="utf-8"))
torch.set_num_threads(max(1, os.cpu_count() or 4))

# Three styles. Original Chatterbox has an emotion dial (exaggeration) and a pacing dial (cfg_weight:
# lower = more relaxed, natural pacing). Turbo is the newer, much faster model (no dials).
STYLES = [
    ("chatterbox-warm",   "orig",  dict(exaggeration=0.6, cfg_weight=0.4, temperature=0.8)),
    ("chatterbox-lively", "orig",  dict(exaggeration=0.85, cfg_weight=0.3, temperature=0.8)),
    ("chatterbox-turbo",  "turbo", dict(temperature=0.8)),
]

timing = {"machine": platform.processor() or platform.machine(), "threads": torch.get_num_threads(), "styles": {}}


def load(kind):
    if kind == "orig":
        from chatterbox.tts import ChatterboxTTS
        return ChatterboxTTS.from_pretrained(device="cpu")
    from chatterbox.tts_turbo import ChatterboxTurboTTS
    return ChatterboxTurboTTS.from_pretrained(device="cpu")


for kind in ("orig", "turbo"):
    t0 = time.time()
    model = load(kind)
    print(f"{kind} model loaded in {time.time() - t0:.0f} s", flush=True)
    for name, k, kw in STYLES:
        if k != kind:
            continue
        (OUT / name).mkdir(parents=True, exist_ok=True)
        work = speech = 0.0
        for line in LINES:
            torch.manual_seed(7)
            t = time.time()
            wav = model.generate(line["text"], **kw)
            dt = time.time() - t
            secs = wav.shape[-1] / model.sr
            work += dt; speech += secs
            ta.save(str(OUT / name / f"{line['id']}.wav"), wav.cpu(), model.sr)
            print(f"{name} {line['id']}: {secs:.1f} s of speech in {dt:.1f} s", flush=True)
        timing["styles"][name] = {"work_s": round(work, 1), "speech_s": round(speech, 1),
                                  "work_per_speech_s": round(work / max(speech, 0.01), 2)}
    del model
    gc.collect()

json.dump(timing, open(OUT / "timing.json", "w"), indent=2)
print(json.dumps(timing, indent=2))
print("DONE")
