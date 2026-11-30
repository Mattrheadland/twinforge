# Title: the name in gold on a ribbon under slow sun rays, the toys lined up either
# side of one big PLAY button, and the grown-up gear (hold it for 1.5 s) for settings.
extends Node

var gear_ring: Control
var _gear_tick: Callable
var _gear_p := 0.0

# one Shader each for the whole session: a new one every visit recompiled both
static var _rays_sh: Shader
static var _logo_sh: Shader

const RAYS := """
shader_type canvas_item;
// slow sunburst behind the logo: soft-edged rays fading out from a point
uniform vec2 center = vec2(0.5, 0.3);
uniform float aspect = 1.78;
uniform float rays = 16.0;
uniform vec4 tint : source_color = vec4(1.0, 0.82, 0.35, 0.09);
void fragment() {
	vec2 p = (UV - center) * vec2(aspect, 1.0);
	float a = atan(p.y, p.x) / 6.28318 * rays + TIME * 0.04;
	float f = fract(a);
	float w = fwidth(a) * 1.5;
	float band = smoothstep(0.25 - w, 0.25 + w, f) - smoothstep(0.75 - w, 0.75 + w, f);
	float fall = 1.0 - smoothstep(0.05, 1.05, length(p));
	COLOR = vec4(tint.rgb, tint.a * band * fall);
}
"""

const LOGO := """
shader_type canvas_item;
// gold that runs light at the top of the letters to deep amber at the bottom
varying float y;
void vertex() { y = VERTEX.y; }
void fragment() {
	float t = clamp((y - 70.0) / 90.0, 0.0, 1.0);
	COLOR.rgb *= mix(vec3(1.25, 1.18, 0.95), vec3(1.0, 0.62, 0.22), t);
}
"""

# the line-up either side of PLAY: [id, feet x, feet y, height]; the outer ones
# only show on wide (phone) screens
const LINEUP := [
	["rex", 515, 1050, 560], ["arthur", 300, 1062, 400], ["roo", 120, 1072, 250], ["crookhook", -120, 1060, 420], ["tree", -330, 1060, 500],
	["nightwing", 1420, 1050, 640], ["witch", 1640, 1062, 430], ["bass", 1820, 1078, 240], ["wolfgang", 2050, 1060, 440], ["rockfish", 2260, 1060, 460],
]

## Draw the rays and logo shaders once, small, under the start-up name, so the
## title's first open doesn't compile them. Frees itself after a few frames.
static func warm(parent: Node) -> void:
	if _rays_sh == null:
		_rays_sh = Shader.new()
		_rays_sh.code = RAYS
	if _logo_sh == null:
		_logo_sh = Shader.new()
		_logo_sh.code = LOGO
	var cl := CanvasLayer.new()
	cl.layer = 0
	parent.add_child(cl)
	for sh in [_rays_sh, _logo_sh]:
		var r := ColorRect.new()
		r.size = Vector2(8, 8)
		var m := ShaderMaterial.new()
		m.shader = sh
		r.material = m
		cl.add_child(r)
	# the menu backdrop and frosted glass shaders too, so the first menu opens without a hitch
	var bg := ColorRect.new()
	bg.size = Vector2(8, 8)
	var bm := ShaderMaterial.new()
	bm.shader = Backdrop.SHADER
	bm.set_shader_parameter("bg", Backdrop.BG_TEX)
	bg.material = bm
	cl.add_child(bg)
	cl.add_child(Glass.frost(Vector2(8, 8)))
	parent.get_tree().create_timer(0.3).timeout.connect(cl.queue_free)

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	var rays := ColorRect.new()
	rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _rays_sh == null:
		_rays_sh = Shader.new()
		_rays_sh.code = RAYS
	var mat := ShaderMaterial.new()
	mat.shader = _rays_sh
	rays.material = mat
	back.add_child(rays)
	var fit := func():
		var vs := rays.get_viewport_rect().size
		mat.set_shader_parameter("aspect", vs.x / maxf(vs.y, 1.0))
	rays.resized.connect(fit)
	fit.call_deferred()
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	# the toys, back to front, each bobbing on its own beat
	var order := LINEUP.duplicate()
	order.sort_custom(func(a, b): return a[3] > b[3])
	for i in order.size():
		var e: Array = order[i]
		var tex := Tile.toy_tex_full(e[0])
		if tex == null:
			continue
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var h: float = e[3]
		var w: float = h * tex.get_width() / maxf(1.0, tex.get_height())
		r.size = Vector2(w, h)
		r.position = Vector2(float(e[1]) - w * 0.5, float(e[2]) - h)
		r.flip_h = float(e[1]) > 960.0
		r.pivot_offset = Vector2(w * 0.5, h)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(r)
		var tw := r.create_tween().set_loops()
		tw.tween_interval(0.13 * i)
		tw.tween_property(r, "scale", Vector2(1.0, 1.035), 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(r, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)
	# floor glow under PLAY
	var pool := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.8, 0.3, 0.5))
	g.set_color(1, Color(1.0, 0.8, 0.3, 0.0))
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	pool.texture = gt
	pool.position = Vector2(960 - 520, 560)
	pool.size = Vector2(1040, 420)
	pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(pool)
	# a frosted glass plaque behind the logo and ribbon
	var plaque := Glass.frost(Vector2(1060, 270), Color(0.4, 0.25, 0.85, 0.28), 60.0)
	plaque.position = Vector2(430, 34)
	ui.add_child(plaque)
	# logo: a drop in deep purple, the gold name over it, and a ribbon under it
	var drop := Glass.label("TWINFORGE", 168, Color("#3A1670"), 40)
	drop.position = Vector2(0, 66)
	drop.size = Vector2(1920, 210)
	ui.add_child(drop)
	var logo := Glass.label("TWINFORGE", 168, Glass.GOLD, 36)
	logo.position = Vector2(0, 50)
	logo.size = Vector2(1920, 210)
	logo.pivot_offset = Vector2(960, 105)
	ui.add_child(logo)
	if _logo_sh == null:
		_logo_sh = Shader.new()
		_logo_sh.code = LOGO
	var lmat := ShaderMaterial.new()
	lmat.shader = _logo_sh
	logo.material = lmat
	var tl := logo.create_tween().set_loops()
	tl.tween_property(logo, "scale", Vector2(1.02, 1.02), 1.4).set_trans(Tween.TRANS_SINE)
	tl.tween_property(logo, "scale", Vector2.ONE, 1.4).set_trans(Tween.TRANS_SINE)
	var ribbon := Panel.new()
	var rb := StyleBoxFlat.new()
	rb.bg_color = Color("#D2337A")
	rb.border_color = Glass.INK
	rb.set_border_width_all(7)
	rb.set_corner_radius_all(18)
	rb.skew = Vector2(0.18, 0)
	rb.shadow_color = Color(0.03, 0.02, 0.09, 0.5)
	rb.shadow_offset = Vector2(0, 8)
	ribbon.add_theme_stylebox_override("panel", rb)
	ribbon.position = Vector2(960 - 300, 262)
	ribbon.size = Vector2(600, 84)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(ribbon)
	var sub := Glass.label("TOY BOX BATTLES", 50, Color.WHITE, 12)
	sub.position = ribbon.position
	sub.size = ribbon.size
	ui.add_child(sub)
	var play := Glass.pill("PLAY", Color("#2E9E44"), Vector2(480, 160), 86)
	play.position = Vector2(960 - 240, 640)
	play.pressed.connect(_play)
	ui.add_child(play)
	play.grab_focus.call_deferred()
	_tween_bob(play)
	# grown-up gear, top right
	var gear := TextureButton.new()
	gear.texture_normal = _icon("gear")
	gear.ignore_texture_size = true
	gear.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	gear.custom_minimum_size = Vector2(110, 110)
	gear.size = Vector2(110, 110)
	gear.position = Vector2(1920 - 150, 40)
	gear.focus_mode = Control.FOCUS_NONE
	ui.add_child(gear)
	gear_ring = Control.new()
	gear_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear_ring.size = gear.size
	gear_ring.draw.connect(func():
		if _gear_p > 0.0:
			gear_ring.draw_arc(gear_ring.size * 0.5, 62, -PI / 2, -PI / 2 + TAU * _gear_p, 48, Glass.GOLD, 10, true))
	gear.add_child(gear_ring)
	Glass.hold_gate(gear, 1.5, func(): Game.goto("settings"), func(p): _gear_p = p; gear_ring.queue_redraw())
	_gear_tick = gear.get_meta("hold_tick")
	var hint := Glass.label("Grown-ups: hold", 26, Color(1, 1, 1, 0.55), 6, false)
	hint.position = Vector2(1920 - 330, 158)
	hint.size = Vector2(300, 40)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui.add_child(hint)
	Sound.music("title")

func _process(dt: float) -> void:
	if _gear_tick.is_valid():
		_gear_tick.call(dt)

func _play() -> void:
	Sound.sfx("select")
	Game.goto("profiles" if Save.profile_count() > 1 else "modes")

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept"):
		_play()

func _tween_bob(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "scale", Vector2(1.05, 1.05), 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

static func _icon(name: String) -> Texture2D:
	var p := "res://ui/icons/%s.svg" % name
	return load(p) if ResourceLoader.exists(p) else PlaceholderTexture2D.new()
