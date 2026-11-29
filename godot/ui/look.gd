# Per-toy paint settings for the toy shader (rim colour, glow, metal), shared by
# the menus and the battle. Values for Rex and the Tree come from the fight sample.
class_name TFLook
extends RefCounted

const LOOKS := {
	"rex": {"gloss_k": 1.0, "fill_k": 0.42, "rim_pow": 2.0, "contrast": 1.12, "metal_k": 1.0, "rim_k": 1.15, "sat": 1.22, "emit_energy": 2.2, "emit_color": Color(1.0, 0.7, 0.15), "emit_pulse": 0.15},
	"tree": {"gloss_k": 1.0, "fill_k": 0.5, "rim_pow": 2.8, "contrast": 1.14, "emit_energy": 3.0, "rim_k": 0.8, "sat": 1.12, "rim_color": Color(0.5, 0.95, 0.65), "emit_pulse": 0.3},
	"rockfish": {"gloss_k": 1.0, "fill_k": 0.38, "rim_pow": 2.2, "contrast": 1.12, "rim_k": 1.05, "sat": 1.2, "rim_color": Color(1.0, 0.62, 0.32)},
	"arthur": {"gloss_k": 1.0, "fill_k": 0.45, "rim_pow": 2.0, "contrast": 1.12, "metal_k": 0.6, "rim_k": 1.04, "sat": 1.15},
	"witch": {"gloss_k": 1.0, "fill_k": 0.55, "rim_pow": 2.2, "contrast": 1.12, "emit_energy": 2.6, "rim_k": 1.1, "sat": 1.2, "rim_color": Color(1.0, 0.8, 0.45), "emit_color": Color(1.0, 0.9, 0.55), "emit_pulse": 0.55},
	"nightwing": {"gloss_k": 1.0, "fill_k": 0.18, "rim_pow": 2.6, "contrast": 1.15, "emit_energy": 2.4, "rim_k": 1.05, "sat": 0.95, "emit_color": Color(1.0, 0.16, 0.1), "emit_pulse": 0.12, "rim_color": Color(0.8, 0.28, 0.5)},
	"roo": {"gloss_k": 1.0, "fill_k": 0.55, "rim_pow": 2.0, "contrast": 1.12, "rim_k": 1.04, "sat": 1.2},
	# the code-built four (scenes/battle/proc_fighter.gd, shaders/proc_toy.gdshader)
	"crookhook": {"gloss_k": 1.0, "fill_k": 0.5, "rim_pow": 2.2, "contrast": 1.12, "metal_k": 0.4, "rim_k": 1.08, "sat": 1.18, "rim_color": Color(0.6, 0.95, 1.0)},
	"jackknife": {"gloss_k": 1.0, "fill_k": 0.5, "rim_pow": 2.4, "contrast": 1.12, "rim_k": 1.1, "sat": 1.18, "rim_color": Color(0.8, 0.6, 1.0), "emit_energy": 3.8, "emit_color": Color(1.0, 0.72, 0.18), "emit_pulse": 0.35},
	"wolfgang": {"gloss_k": 1.0, "fill_k": 0.5, "rim_pow": 2.2, "contrast": 1.12, "metal_k": 0.3, "rim_k": 1.1, "sat": 1.15, "rim_color": Color(0.75, 0.85, 1.0)},
	"payne": {"gloss_k": 1.0, "fill_k": 0.55, "rim_pow": 2.0, "contrast": 1.14, "metal_k": 0.6, "rim_k": 1.35, "sat": 1.18, "rim_color": Color(0.55, 0.9, 1.0), "emit_energy": 3.8, "emit_color": Color(0.3, 0.95, 1.0), "emit_pulse": 0.3},
	"bass": {"gloss_k": 1.0, "fill_k": 0.55, "rim_pow": 2.0, "contrast": 1.12, "metal_k": 0.3, "rim_k": 1.15, "sat": 1.2, "rim_color": Color(0.6, 0.9, 1.0)},
}

# How big each toy stands in a fight, against the 1.9 m standard (Matt, Nov 29:
# Czernobog gigantic, Remy a real 40-50 lb dog, William Bassford a bit smaller;
# Wanda up a touch so she reads at fight distance, from the art review).
# Jack-Knife up a touch too: a lanky skeleton reads thin at fight distance (art review, newer four).
const SIZE := {"nightwing": 1.75, "roo": 0.6, "bass": 0.85, "witch": 1.12, "jackknife": 1.1}

static func size(id: String) -> float:
	return float(SIZE.get(id, 1.0))

## How big a toy stands on the one-toy menu stages (title, toy pick, gear, gallery):
## the same sizes as the fight, so Remy is dog-sized and William Bassford smaller,
## with a big toy capped at what the menu cameras can frame (Czernobog stands a head taller).
static func stage_size(id: String) -> float:
	var s := size(id)
	return s if s <= 1.0 else minf(s, 1.25)

static func opts(id: String) -> Dictionary:
	return LOOKS.get(id, {"rim_k": 1.04, "sat": 1.18})

static func color(id: String) -> Color:
	return Color(Data.char_def(id).get("color", "#FFC914"))
