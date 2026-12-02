"""Prologue voice: the opening film's lines, recorded by tools/cine_voice.py (Emma for the narrator and
Wanda, the locked Hunter B, Pip A and Czernobog B). Its files keep their first names: pNN.mp3, and the
grown-up "playing as" swaps (scene 'variant_player_is_<hero>:prologue') as pNN<first letter of the hero>.mp3,
e.g. p17w.mp3 for a Wanda run.
    python tools/cine_prologue_voice.py godot/cine/voice [voice ...]   (needs kokoro-q8.onnx, voices.npz
    and ~/vs2/round2.py; name voices, e.g. "pip", to record only those)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cine_voice as cv

def name(j):
    return 'p%02d%s.mp3' % (int(j['shot']), cv.hero_of(j)[:1])

cv.record(cv.jobs_for('prologue'), sys.argv[1], name, set(sys.argv[2:]))
