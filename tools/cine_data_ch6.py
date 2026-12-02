"""Scene data for the Mountaintop films from the locked script (never edits a line):
    godot/cine/data/ch6.json         the locked 'mountaintop' scene (card ch6), 16 shots
    godot/cine/data/ch6_hiding.json  the same scene for a Czernobog run (card ch6_hiding)
The as_variants that touch the scene come from as-variants.json (the Hunter's run: skips and
three lines; Wanda's run: skip shot 14; Czernobog's run: the ch6_hiding line). ch6_hiding is
"the same scene, but in shot 4 only a giant shadow with glowing eyes rises... Shots 5 to 14
stay. Shot 15 becomes the Gloom Forge sending one last giant shadow" with Pip's line, which the
locked beats list numbers as its shot 2 (its pace is taken from there).
    python tools/cine_data_ch6.py"""
import json, os, copy
L = '/mnt/project-files/twinforge/story/scripts/locked/'
G = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'godot')
C = json.load(open(L + 'cutscenes-locked-2026-12-01.json'))
V = json.load(open(L + 'as-variants.json'))
src = [s for s in C['scenes'] if s['id'] == 'mountaintop'][0]
beat = [b for b in C['beats'] if b['id'] == 'ch6_hiding'][0]
HIDE_SHOT = 15

def variants(scene_key, voice_dir, shot_map=None):
    out = {}
    for hero, v in V.items():
        e = {}
        sk = v.get('skip', {}).get(scene_key)
        if isinstance(sk, list):
            e['skip'] = sk
        act = [a for a in v.get('action', []) if a.get('scene') == scene_key]
        if act:
            e['action'] = [{'shot': a['shot'], 'text': a['text']} for a in act]
        lines = []
        for l in v.get('lines', []):
            if l.get('scene') == scene_key:
                n = shot_map(l['shot']) if shot_map else l['shot']
                lines.append({'scene': scene_key, 'shot': n, 'who': l['who'], 'text': l['text'],
                              'voice': '%s/%02d_%s' % (voice_dir, n, hero), 'say_as': l.get('say_as', l['text'])})
        if lines:
            e['lines'] = lines
        if e:
            e = {'name': v.get('name', hero), **e}
            out[hero] = e
    return out

ch6 = {
    'source': 'story/scripts/locked/cutscenes-locked-2026-12-01.json (scene mountaintop) and as-variants.json, copied Dec 2 2026 (v5, 14:32 update)',
    'id': 'ch6', 'title': 'The Mountaintop (the turn)', 'style': 'arrival (Style A film look, full 3D)',
    'est_seconds': src['est_seconds'], 'plays_at_card': 'ch6', 'when': src['when'],
    'as_variants': variants('mountaintop', 'ch6'),
    'shots': copy.deepcopy(src['shots']),
}
ch6['as_variants'].setdefault('arthur', {'name': V['arthur']['name']})['notes'] = V['arthur']['notes']
pl0 = beat['shots'][1]
nw_line = [l for l in V['nightwing'].get('lines', []) if l.get('scene') == 'ch6_hiding'][0]
# The board plays card ch6 whenever the final foe is Czernobog (always), so on a Czernobog run the
# ch6 film plays the ch6_hiding version: shot 15 takes the hiding line and shot 16 is left out.
ch6['as_variants']['nightwing'] = {'name': V['nightwing']['name'], 'skip': [16],
    'notes': 'On a Czernobog run the ch6 film is the ch6_hiding version (see ch6_hiding.json): only a giant shadow rises in shot 4, shot 15 is the Gloom Forge sending one last giant shadow.',
    'lines': [{'scene': 'ch6_hiding', 'shot': HIDE_SHOT, 'who': nw_line['who'], 'text': nw_line['text'],
               'voice': 'ch6_hiding/%02d_nightwing' % HIDE_SHOT, 'say_as': nw_line.get('say_as', nw_line['text'])}]}
json.dump(ch6, open(G + '/cine/data/ch6.json', 'w'), indent=1, ensure_ascii=False)

hid = copy.deepcopy(ch6)
hid.update({'id': 'ch6_hiding', 'title': 'The Mountaintop, when you play as Czernobog', 'plays_at_card': 'ch6_hiding',
            'source': ch6['source'] + '; the ch6_hiding paragraph and beats list (ch6_hiding)',
            'when': 'reaching the final boss space as Czernobog (card ch6_hiding): ' + beat['shots'][0]['action']})
shots = [s for s in hid['shots'] if s['n'] <= HIDE_SHOT]
shots[3]['action'] = 'Only a giant shadow with glowing eyes rises out of the Gloom behind the Hunter (Czernobog hides, because you are him). Music drops to a low drone.'
pl = beat['shots'][1]
shots[HIDE_SHOT - 1] = {'n': HIDE_SHOT, 'camera': 'The Gloom Forge sends one last giant shadow',
                        'action': 'Shot 15 becomes the Gloom Forge sending one last giant shadow.',
                        'line': pl['line'], 'sound': None, 'pace': pl['pace']}
hid['shots'] = shots
hid['est_seconds'] = round(sum(s['pace']['shot_total_est_s'] for s in shots))
av = variants('ch6_hiding', 'ch6_hiding', lambda n: HIDE_SHOT)
hid['as_variants'] = {k: v for k, v in hid['as_variants'].items() if k in ('payne', 'witch', 'arthur')}
hid['as_variants'].update(av)
json.dump(hid, open(G + '/cine/data/ch6_hiding.json', 'w'), indent=1, ensure_ascii=False)
print('ch6', len(ch6['shots']), 'shots, variants', list(ch6['as_variants']), '| ch6_hiding', len(hid['shots']), 'shots, variants', list(hid['as_variants']))
