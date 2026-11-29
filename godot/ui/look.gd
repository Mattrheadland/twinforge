# Per-toy paint settings for the toy shader (rim colour, glow, metal), shared by
# the menus and the battle. Values for Rex and the Tree come from the fight sample.
class_name TFLook
extends RefCounted

const LOOKS := {
	"rex": {"gloss_k": 1.0, "fill_k": 0.42, "rim_pow": 2.0, "contrast": 1.12, "metal_k": 1.0, "rim_k": 1.15, "sat": 1.22, "emit_energy": 2.2, "emit_color": Color(1.0, 0.7, 0.15), "emit_pulse": 0.15},
	"tree": {"gloss_k": 1.0, "fill_k": 0.55, "rim_pow": 2.0, "contrast": 1.12, "emit_energy": 3.0, "rim_k": 1.27, "sat": 1.15, "rim_color": Color(0.75, 0.55, 1.0)},
	"rockfish": {"gloss_k": 1.0, "fill_k": 0.38, "rim_pow": 2.0, "contrast": 1.12, "rim_k": 1.15, "sat": 1.2, "rim_color": Color(0.5, 0.85, 1.0)},
	"arthur": {"gloss_k": 1.0, "fill_k": 0.45, "rim_pow": 2.0, "contrast": 1.12, "metal_k": 0.6, "rim_k": 1.04, "sat": 1.15},
	"witch": {"gloss_k": 1.0, "fill_k": 0.55, "rim_pow": 2.0, "contrast": 1.12, "emit_energy": 1.5, "rim_k": 1.27, "sat": 1.2, "rim_color": Color(0.8, 0.55, 1.0), "emit_color": Color(0.6, 1.0, 0.4)},
	"nightwing": {"gloss_k": 1.0, "fill_k": 0.18, "rim_pow": 2.6, "contrast": 1.15, "emit_energy": 2.4, "rim_k": 0.95, "sat": 0.95, "emit_color": Color(1.0, 0.16, 0.1), "emit_pulse": 0.12, "rim_color": Color(0.85, 0.3, 0.32)},
	"roo": {"gloss_k": 1.0, "fill_k": 0.55, "rim_pow": 2.0, "contrast": 1.12, "rim_k": 1.04, "sat": 1.2},
	"bass": {"gloss_k": 1.0, "fill_k": 0.55, "rim_pow": 2.0, "contrast": 1.12, "metal_k": 0.3, "rim_k": 1.15, "sat": 1.2, "rim_color": Color(0.6, 0.9, 1.0)},
}

# How big each toy stands in a fight, against the 1.9 m standard (Matt, Nov 29:
# Czernobog gigantic, Remy a real 40-50 lb dog, William Bassford a bit smaller).
const SIZE := {"nightwing": 1.75, "roo": 0.6, "bass": 0.85}

static func size(id: String) -> float:
	return float(SIZE.get(id, 1.0))

static func opts(id: String) -> Dictionary:
	return LOOKS.get(id, {"rim_k": 1.04, "sat": 1.18})

static func color(id: String) -> Color:
	return Color(Data.char_def(id).get("color", "#FFC914"))
