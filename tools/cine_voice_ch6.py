"""Voices for the Mountaintop films (cards ch6 and ch6_hiding), through tools/cine_voice.py's locked
voices (Pip A, Hunter B, Czernobog B, Emma for Arthur). The locked voice jobs name the scene
'mountaintop' (not 'ch6') and number ch6_hiding's one new line as shot 2, while the locked script
puts it in shot 15 ("Shot 15 becomes the Gloom Forge sending one last giant shadow"), so this maps
them onto the films' own shot numbers:
    mountaintop shot N               -> godot/cine/voice/ch6/NN.mp3
    variant_player_is_<h>:mountaintop -> godot/cine/voice/ch6/NN_<h>.mp3
    ch6_hiding (Pip's line)          -> godot/cine/voice/ch6_hiding/15.mp3
    variant_player_is_<h>:ch6_hiding -> godot/cine/voice/ch6_hiding/15_<h>.mp3
ch6_hiding's other lines (shots 1 to 14, "the same scene") play ch6's clips (arrival_ch6.gd).
    python tools/cine_voice_ch6.py [ch6|ch6_hiding] [voice ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cine_voice as cv

HIDING_SHOT = 15
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
want = [a for a in sys.argv[1:] if a in ('ch6', 'ch6_hiding')] or ['ch6', 'ch6_hiding']
only = set(a for a in sys.argv[1:] if a in ('emma', 'pip', 'hunter', 'czernobog'))
if 'ch6' in want:
    cv.record(cv.jobs_for('mountaintop'), os.path.join(here, 'godot', 'cine', 'voice', 'ch6'), cv.scene_name, only)
if 'ch6_hiding' in want:
    def hiding_name(j):
        h = cv.hero_of(j)
        return '%02d%s.mp3' % (HIDING_SHOT, '_' + h if h else '')
    cv.record(cv.jobs_for('ch6_hiding'), os.path.join(here, 'godot', 'cine', 'voice', 'ch6_hiding'), hiding_name, only)
