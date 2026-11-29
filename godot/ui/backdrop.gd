# Menu background: a deep toy-box purple with a soft glow behind the middle and
# slow drifting sparkles. Drawn once into a texture; only the sparkles move.
class_name Backdrop
extends Control

var _sparks: Array = []
var _t := 0.0
var glow_col := Color(0.45, 0.25, 0.85)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, glow_col)
	g.set_color(1, Color(0.06, 0.04, 0.13))
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.42)
	tex.fill_to = Vector2(1.15, 1.05)
	tex.width = 256
	tex.height = 256
	var tr := TextureRect.new()
	tr.texture = tex
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 46:
		_sparks.append([rng.randf(), rng.randf(), rng.randf_range(2.0, 6.0), rng.randf_range(0.1, 0.4), rng.randf() * TAU])

func _process(dt: float) -> void:
	_t += dt
	queue_redraw()

func _draw() -> void:
	var s := size
	for p in _sparks:
		var y: float = fposmod(p[1] - _t * p[3] * 0.05, 1.0)
		var a: float = 0.35 + 0.35 * sin(_t * 2.0 + p[4])
		draw_circle(Vector2(p[0] * s.x, y * s.y), p[2], Color(1.0, 0.92, 0.6, a))
