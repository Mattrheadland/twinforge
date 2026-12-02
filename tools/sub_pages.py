"""Subtitle pages for long cutscene lines (Matt, Dec 2: subtitles thorough and present; tap SKIP
to move on a box at a time). A line over MAX characters is split at sentence ends into boxes of
at most MAX characters; each box starts at the pause before its first sentence in the line's
own recording (ffmpeg silencedetect), so the words on screen follow the voice.
    python tools/sub_pages.py      -> godot/cine/data/sub_pages.json"""
import json, os, re, subprocess
G = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'godot')
MAX = 100
def sentences(t):
    # split after . ! ? when a capital letter follows ("A star... where" stays whole)
    return [s for s in re.split(r'(?<=[.!?])\s+(?=[A-Z"\'])', t.strip()) if s]
def pauses(path):
    r = subprocess.run(['ffmpeg', '-hide_banner', '-i', path, '-af', 'silencedetect=noise=-38dB:d=0.12', '-f', 'null', '-'],
                       capture_output=True, text=True).stderr
    st = [float(x) for x in re.findall(r'silence_start: ([\d.]+)', r)]
    en = [float(x) for x in re.findall(r'silence_end: ([\d.]+)', r)]
    dur = float(re.findall(r'Duration: (\d+):(\d+):([\d.]+)', r)[0][2]) + 60 * float(re.findall(r'Duration: (\d+):(\d+):([\d.]+)', r)[0][1])
    return [(a, b) for a, b in zip(st, en) if b < dur - 0.05], dur
def lines():
    out = []
    for scene, pat in (('prologue_v5', 'v5/p%02d'), ('ch1', 'ch1/%02d')):
        d = json.load(open(f'{G}/cine/data/{scene}.json'))
        for s in d['shots']:
            if s.get('line'):
                out.append((f'res://cine/voice/{pat % s["n"]}.mp3', s['line']['text']))
        for h, v in d.get('as_variants', {}).items():
            for l in v.get('lines', []):
                if l.get('voice'):
                    out.append((f'res://cine/voice/{l["voice"]}.mp3', l['text']))
    return out
res = {}
for clip, text in lines():
    if len(text) <= MAX:
        continue
    ss = sentences(text)
    groups = [[]]
    for s in ss:
        if groups[-1] and len(' '.join(groups[-1] + [s])) > MAX:
            groups.append([])
        groups[-1].append(s)
    ps, dur = pauses(clip.replace('res://', G + '/'))
    long_ps = [p for p in ps if p[1] - p[0] >= 0.25]
    if len(long_ps) != len(ss) - 1:
        raise SystemExit(f'{clip}: {len(ss)} sentences but {len(long_ps)} pauses; check by hand')
    pages, k = [], 0
    for g in groups:
        at = 0.0 if k == 0 else round((long_ps[k - 1][0] + long_ps[k - 1][1]) / 2, 2)
        pages.append({'text': ' '.join(g), 'at': at})
        k += len(g)
    assert ' '.join(p['text'] for p in pages) == text
    res[clip] = {'text': text, 'pages': pages, 'clip_s': round(dur, 2)}
    print(clip, pages)
json.dump(res, open(f'{G}/cine/data/sub_pages.json', 'w'), indent=1)
