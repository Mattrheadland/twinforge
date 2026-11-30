# The carved glass look Matt locked in (Nov 28: "Love the attack icons/buttons...
# and the new glassy format look"): gem-cut discs in each move's colour, a thick
# ink rim, a white highlight, a drop below, and a name pill. Matches
# src/styles.css .smove / .smove-stone. Drawn in code so it stays sharp at any size.
class_name Glass
extends RefCounted

const INK := Color("#14111A")
const CARVE_LIGHT := Color("#FFF6E3")
const GOLD := Color("#FFC914")
static var _font: FontVariation
static var _font_heavy: FontVariation

static func font(heavy := false) -> Font:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = ThemeDB.fallback_font
		_font.variation_embolden = 0.6
		_font_heavy = FontVariation.new()
		_font_heavy.base_font = ThemeDB.fallback_font
		_font_heavy.variation_embolden = 1.0
	return _font_heavy if heavy else _font

static func label(text: String, size := 48, col := Color.WHITE, outline := 12, heavy := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(heavy))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

# A small gold gem (the energy dots that fly to the Special button). Drawn, not a
# font glyph: the game font has no "◆", so the label showed a missing-glyph box on
# the web and every dot paid for a system-font search (a 1-8 ms stall per gem).
class GemDot extends Control:
	var col := Color("#FFE36A")
	func _draw() -> void:
		var c := size * 0.5
		var hw := size.x * 0.30
		var hh := size.y * 0.36
		var o := 6.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -hh - o), c + Vector2(hw + o * 0.85, 0), c + Vector2(0, hh + o), c + Vector2(-hw - o * 0.85, 0)]), INK)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -hh), c + Vector2(hw, 0), c + Vector2(0, hh), c + Vector2(-hw, 0)]), col)
		# a lighter upper-left facet so it reads as a cut gem
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -hh), c + Vector2(0, 0), c + Vector2(-hw, 0)]), col.lightened(0.35))

static func gem_dot(col := Color("#FFE36A"), sz := 80.0) -> Control:
	var g := GemDot.new()
	g.col = col
	g.size = Vector2(sz, sz)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g

# A big rounded pill button (menus): coloured face, ink rim, drop shadow, press squash.
static func pill(text: String, col: Color, size := Vector2(420, 130), font_size := 56) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", font(true))
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", INK)
	b.add_theme_constant_override("outline_size", 14)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		var c := col
		if st == "hover" or st == "focus": c = col.lightened(0.08)
		if st == "pressed": c = col.darkened(0.12)
		if st == "disabled": c = col.lerp(Color(0.4, 0.4, 0.45), 0.7)
		sb.bg_color = c
		sb.border_color = INK
		sb.set_border_width_all(7)
		sb.set_corner_radius_all(int(size.y * 0.5))
		sb.shadow_color = Color(0.03, 0.02, 0.09, 0.55)
		sb.shadow_size = 0
		sb.shadow_offset = Vector2(0, 10 if st != "pressed" else 3)
		sb.expand_margin_bottom = 0
		if st == "focus":
			sb.draw_center = false
			sb.border_color = Color.WHITE
			sb.set_border_width_all(5)
			sb.expand_margin_left = 6; sb.expand_margin_right = 6; sb.expand_margin_top = 6; sb.expand_margin_bottom = 6
		b.add_theme_stylebox_override(st, sb)
	return b

## A big ON / OFF switch for grown-up screens (the stock CheckButton is too small
## to hit on a phone). Calls on_change(new_value) after each tap.
static func switch(on: bool, on_change: Callable, size := Vector2(170, 76)) -> Button:
	var b := pill("", Color.WHITE, size, int(size.y * 0.42))
	b.set_meta("on", on)
	var paint := func():
		var v: bool = b.get_meta("on")
		b.text = "ON" if v else "OFF"
		var col := Color("#2E9E44") if v else Color("#5A5F74")
		for st in ["normal", "hover", "pressed"]:
			var sb := b.get_theme_stylebox(st).duplicate() as StyleBoxFlat
			sb.bg_color = col if st == "normal" else (col.lightened(0.08) if st == "hover" else col.darkened(0.12))
			b.add_theme_stylebox_override(st, sb)
	paint.call()
	b.pressed.connect(func():
		b.set_meta("on", not b.get_meta("on"))
		paint.call()
		on_change.call(b.get_meta("on")))
	return b

static func panel(col := Color(0.08, 0.06, 0.13, 0.88), radius := 36, border := GOLD) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = border
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 14
	sb.content_margin_left = 40; sb.content_margin_right = 40; sb.content_margin_top = 30; sb.content_margin_bottom = 30
	return sb

# Frosted glass panel over the menu backdrop: shows a blurred copy of the room
# behind it, tinted (tint.a = how much colour), with a bright top edge.
const FROST_SHADER := preload("res://ui/menu_bg/glass.gdshader")
const FROST_TEX := preload("res://ui/menu_bg/bedroom_frost.jpg")
static func frost(size: Vector2, tint := Color(1, 1, 1, 0.12), radius := 26.0, edge := 0.65, lift := 0.08) -> ColorRect:
	var r := ColorRect.new()
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = FROST_SHADER
	m.set_shader_parameter("frost", FROST_TEX)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("rect_size", size)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("edge", edge)
	m.set_shader_parameter("lift", lift)
	r.material = m
	return r

# Press-and-hold helper for grown-up gates (1.5 s, like the three.js gear).
static func hold_gate(ctrl: Control, seconds: float, on_done: Callable, on_progress := Callable()) -> void:
	var state := {"t": -1.0}
	ctrl.gui_input.connect(func(e):
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
			state.t = 0.0
		elif (e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed:
			state.t = -1.0
			if on_progress.is_valid(): on_progress.call(0.0))
	var tick := func(dt):
		if state.t < 0.0:
			return
		state.t += dt
		if on_progress.is_valid(): on_progress.call(clamp(state.t / seconds, 0.0, 1.0))
		if state.t >= seconds:
			state.t = -1.0
			on_done.call()
	ctrl.set_meta("hold_tick", tick)

## Menus are laid out on a 1920x1080 page. On wider (phone) or taller (iPad)
## screens the page is kept centred in what is visible.
static func center_layer(layer: CanvasLayer) -> void:
	var fit := func():
		if not is_instance_valid(layer) or not layer.is_inside_tree():
			return
		var vis := layer.get_viewport().get_visible_rect()
		layer.offset = Vector2(vis.position.x + (vis.size.x - 1920.0) * 0.5, vis.position.y + (vis.size.y - 1080.0) * 0.5)
	var hook := func():
		fit.call()
		if not layer.get_tree().root.size_changed.is_connected(fit):
			layer.get_tree().root.size_changed.connect(fit)
	layer.tree_entered.connect(hook)
	if layer.is_inside_tree():
		hook.call()
	# let go of the resize hook when the screen leaves (a kept board cover hooks up again when it comes back)
	layer.tree_exiting.connect(func():
		var t := layer.get_tree()
		if t and t.root.size_changed.is_connected(fit):
			t.root.size_changed.disconnect(fit))
