# How each toy moves: tempo, weight and personality for the procedural rig in
# fighter.gd. Only motion lives here; nothing in this file changes how a toy looks.
# Keyed by model name (the rigged GLB), so menus, the board and fights agree.
class_name TFMotion
extends RefCounted

# tempo      idle speed (1 = the old 2.2 rad/s breathing)
# heavy      0 light .. 1 heavy: slower springs, bigger landings, smaller hops
# breathe    chest rise on each breath (bone scale)
# bounce     ready-stance bounce height (m) and bounce_hz
# float      hover bob (m), for toys that drift rather than stand
# share      how much of a lean bends at the chest (the rest tips the whole toy)
# twist      chest twist into an attack
# arm_k      arm swing scale; arm_out: how far arms may swing out to the sides
# hop        bob height per step when travelling; step: metres per step
# tail       sway | wag | fish | wings | ""
# swim       S-curve flex through the body (fish)
# cheer      hop | flex | wag | flop | sway
# glance     how far the head looks around between turns
# jaw_max    widest the mouth opens past its sculpted pose, radians (Rex: a roar
#            plus a hit kick could swing the jaw near straight down)
const PROFILES := {
	"battle-rex": {"tempo": 1.0, "heavy": 0.55, "breathe": 0.018, "bounce": 0.0, "bounce_hz": 1.0, "float": 0.0, "share": 0.7, "twist": 0.32,
		"arm_k": 1.0, "arm_out": 0.5, "hop": 0.07, "step": 0.75, "tail": "sway", "swim": 0.0, "cheer": "flex", "glance": 0.3, "jaw_max": 0.9},
	"spooky-tree": {"tempo": 0.65, "heavy": 0.75, "breathe": 0.01, "bounce": 0.0, "bounce_hz": 1.0, "float": 0.0, "share": 0.85, "twist": 0.22,
		"arm_k": 1.15, "arm_out": 0.35, "hop": 0.05, "step": 0.6, "tail": "", "swim": 0.0, "cheer": "sway", "glance": 0.0, "wind": 0.05},
	"billy-bass": {"tempo": 1.1, "heavy": 0.3, "breathe": 0.012, "bounce": 0.0, "bounce_hz": 1.0, "float": 0.0, "share": 0.6, "twist": 0.38,
		"arm_k": 1.0, "arm_out": 0.6, "hop": 0.12, "step": 0.55, "tail": "fish", "swim": 0.11, "cheer": "flop", "glance": 0.15, "gulp": 0.09},
	"czernobog": {"tempo": 0.72, "heavy": 0.9, "breathe": 0.03, "bounce": 0.0, "bounce_hz": 1.0, "float": 0.0, "share": 0.75, "twist": 0.28,
		"arm_k": 0.9, "arm_out": 0.55, "hop": 0.04, "step": 0.9, "tail": "wings", "swim": 0.0, "cheer": "flex", "glance": 0.2},
	"ragin-rockfish": {"tempo": 1.15, "heavy": 0.5, "breathe": 0.022, "bounce": 0.03, "bounce_hz": 1.7, "float": 0.0, "share": 0.65, "twist": 0.4,
		"arm_k": 1.05, "arm_out": 0.5, "hop": 0.08, "step": 0.7, "tail": "sway", "swim": 0.0, "cheer": "flex", "glance": 0.25, "jaw_max": 0.4},
	"remy-roo": {"tempo": 1.35, "heavy": 0.15, "breathe": 0.03, "bounce": 0.0, "bounce_hz": 1.0, "float": 0.0, "share": 0.55, "twist": 0.2,
		"arm_k": 0.8, "arm_out": 0.0, "hop": 0.1, "step": 0.45, "tail": "wag", "swim": 0.0, "cheer": "wag", "glance": 0.4, "pant": 0.025},
	"wanda-wickwhistle": {"tempo": 0.9, "heavy": 0.2, "breathe": 0.014, "bounce": 0.0, "bounce_hz": 1.0, "float": 0.035, "share": 0.55, "twist": 0.26,
		"arm_k": 0.55, "arm_out": 0.3, "hop": 0.06, "step": 0.6, "tail": "", "swim": 0.0, "cheer": "hop", "glance": 0.3},
	"young-arthur": {"tempo": 1.1, "heavy": 0.25, "breathe": 0.016, "bounce": 0.025, "bounce_hz": 1.6, "float": 0.0, "share": 0.6, "twist": 0.36,
		"arm_k": 1.0, "arm_out": 0.5, "hop": 0.1, "step": 0.55, "tail": "", "swim": 0.0, "cheer": "hop", "glance": 0.35},
}

const DEFAULT := {"tempo": 1.0, "heavy": 0.4, "breathe": 0.016, "bounce": 0.0, "bounce_hz": 1.0, "float": 0.0, "share": 0.6, "twist": 0.3,
	"arm_k": 1.0, "arm_out": 0.4, "hop": 0.08, "step": 0.6, "tail": "sway", "swim": 0.0, "cheer": "hop", "glance": 0.25}

static func for_model(model: String) -> Dictionary:
	var p: Dictionary = DEFAULT.duplicate()
	p.merge(PROFILES.get(model, {}), true)
	p["seed"] = float(abs(hash(model)) % 1000) * 0.01
	return p

# The model name inside a rigged GLB path: res://models/<model>.rigged.glb
static func model_of(path: String) -> String:
	return path.get_file().trim_suffix(".rigged.glb").trim_suffix(".glb")
