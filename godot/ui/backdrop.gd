# Menu background. Kids' menus: a soft-focus toy's-eye view of the bedroom at night
# with drifting glowy motes (one picture and one cheap shader, so it stays smooth).
# Screens that set glow_col before adding it (grown-up screens, results) keep the
# plain glow gradient, so text-heavy pages stay easy to read.
class_name Backdrop
extends Control

const DEFAULT_GLOW := Color(0.45, 0.25, 0.85)
const BG_TEX := preload("res://ui/menu_bg/bedroom.jpg")
const SHADER := preload("res://ui/menu_bg/backdrop.gdshader")
var glow_col := DEFAULT_GLOW

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if glow_col == DEFAULT_GLOW:
		var r := ColorRect.new()
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("bg", BG_TEX)
		r.material = m
		add_child(r)
	else:
		add_child(_gradient())
	add_child(_Motes.new())

func _gradient() -> TextureRect:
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
	return tr

# Soft glowing dots drifting up, like dust in a night light. One texture, batched.
class _Motes extends Control:
	const COLS := [Color(1.0, 0.9, 0.55), Color(0.7, 0.85, 1.0), Color(1.0, 0.7, 0.9), Color(0.75, 1.0, 0.8)]
	var _m: Array = []
	var _t := 0.0
	var _dot: Texture2D

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.25, Color(1, 1, 1, 0.75))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		_dot = tex
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 40:
			_m.append([rng.randf(), rng.randf(), rng.randf_range(8.0, 30.0), rng.randf_range(0.1, 0.4), rng.randf() * TAU, COLS[i % COLS.size()]])

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var s := size
		for p in _m:
			var y: float = fposmod(p[1] - _t * p[3] * 0.05, 1.0)
			var x: float = p[0] + sin(_t * 0.4 + p[4]) * 0.006
			var a: float = 0.3 + 0.3 * sin(_t * 1.7 + p[4])
			var c: Color = p[5]
			c.a = a
			var r: float = p[2]
			draw_texture_rect(_dot, Rect2(Vector2(x * s.x, y * s.y) - Vector2(r, r), Vector2(r, r) * 2.0), false, c)
