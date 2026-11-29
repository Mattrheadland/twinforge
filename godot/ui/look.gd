# Per-toy paint settings for the toy shader (rim colour, glow, metal), shared by
# the menus and the battle. Values for Rex and the Tree come from the fight sample.
class_name TFLook
extends RefCounted

const LOOKS := {
	"rex": {"metal_k": 1.0, "rim_k": 0.5, "sat": 1.22},
	"tree": {"emit_energy": 3.0, "rim_k": 0.55, "sat": 1.15, "rim_color": Color(0.75, 0.55, 1.0)},
	"rockfish": {"rim_k": 0.5, "sat": 1.2, "rim_color": Color(0.5, 0.85, 1.0)},
	"arthur": {"metal_k": 0.6, "rim_k": 0.45, "sat": 1.15},
	"witch": {"emit_energy": 1.5, "rim_k": 0.55, "sat": 1.2, "rim_color": Color(0.8, 0.55, 1.0), "emit_color": Color(0.6, 1.0, 0.4)},
	"nightwing": {"emit_energy": 2.0, "rim_k": 0.6, "sat": 1.1, "rim_color": Color(1.0, 0.4, 0.35)},
	"roo": {"rim_k": 0.45, "sat": 1.2},
	"bass": {"metal_k": 0.3, "rim_k": 0.5, "sat": 1.2, "rim_color": Color(0.6, 0.9, 1.0)},
}

static func opts(id: String) -> Dictionary:
	return LOOKS.get(id, {"rim_k": 0.45, "sat": 1.18})

static func color(id: String) -> Color:
	return Color(Data.char_def(id).get("color", "#FFC914"))
