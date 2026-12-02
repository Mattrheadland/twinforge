"""Scene data for an arrival film (godot/cine/data/<scene>.json), copied from the locked script.
    python tools/arrival_data.py ch2 [ch3 ...]
Takes the scene from cutscenes-locked-2026-12-01.json (shots with camera, action, line and pace)
and every as-variants.json line or picture that touches it. Each playing-as line gets its own
voice key "<scene>/NN_<hero>" (the clip tools/cine_voice.py records for it). Never edits a line:
line changes go to the script writer, then this runs again.
"""
import json, os, sys
LOCKED = '/mnt/project-files/twinforge/story/scripts/locked/'
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'cine', 'data')
TITLES = {'ch2': 'Chapter 2 arrival: The Castle', 'ch3': 'Chapter 3 arrival: The Fishing Pier',
          'ch4': 'Chapter 4 arrival', 'ch5': 'Chapter 5 arrival'}

def build(sid):
    L = json.load(open(LOCKED + 'cutscenes-locked-2026-12-01.json'))
    V = json.load(open(LOCKED + 'as-variants.json'))
    src = next(s for s in L['scenes'] if s['id'] == sid)
    out = {
        'source': 'story/scripts/locked/cutscenes-locked-2026-12-01.json (scene %s) and as-variants.json, '
                  'copied by tools/arrival_data.py' % sid,
        'id': sid,
        'title': TITLES.get(sid, src.get('title', sid)),
        'style': 'arrival (Style A film look; the script calls it storybook)',
        'est_seconds': src.get('est_seconds'),
        'plays_at_card': sid,
        'when': src.get('when'),
        'as_variants': {},
        'shots': [],
    }
    for hero, v in V.items():
        lines = []
        for l in v.get('lines', []):
            if l.get('scene') == sid:
                lines.append({'scene': sid, 'shot': int(l['shot']), 'who': l['who'], 'text': l['text'],
                              'voice': '%s/%02d_%s' % (sid, int(l['shot']), hero), 'say_as': l.get('say_as', l['text'])})
        acts = [dict(a) for a in v.get('action', []) if a.get('scene') == sid]
        sk = v.get('skip', {})
        skip = [int(n) for n in (sk.get(sid, []) if isinstance(sk, dict) else [])]
        if lines or acts or skip:
            e = {'name': v.get('name', hero), 'lines': lines}
            if acts:
                e['action'] = acts
            if skip:
                e['skip'] = skip
            out['as_variants'][hero] = e
    for sh in src['shots']:
        ln = sh.get('line')
        out['shots'].append({
            'n': int(sh['n']), 'camera': sh.get('camera'), 'action': sh.get('action'),
            'line': ({'who': ln['who'], 'voice': ln['voice'], 'text': ln['text'], 'say_as': ln.get('say_as', ln['text']),
                      'delivery': ln.get('delivery')} if ln else None),
            'sound': sh.get('sound'), 'pace': sh.get('pace')})
    path = os.path.join(OUT, sid + '.json')
    with open(path, 'w') as f:
        json.dump(out, f, indent=1, ensure_ascii=False)
        f.write('\n')
    print(path, len(out['shots']), 'shots,', sum(len(v['lines']) for v in out['as_variants'].values()), 'playing-as lines')

if __name__ == '__main__':
    for sid in sys.argv[1:]:
        build(sid)
