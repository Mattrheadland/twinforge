# One carved glass move button (src/styles.css .smove): a round gem-cut stone in
# the move's colour with a thick ink rim, a conic sweep of light and shade, an
# inner glass rim, a white highlight up and left, a drop shadow below, the move
# icon on top and a small black name pill underneath. Drawn in code so it stays
# crisp at any screen size. States: locked (dim), suggest (bobs and glows),
# ready (gold ring that pulses: the Special is charged), pips (energy diamonds).
class_name StrikeButton
extends BaseButton

const INK := Color("#14111A")
var slot := "power"
var color := Color("#FFC914")
var word := "Attack"
var icon: Texture2D
var radius := 110.0
var locked := false
var suggest := false
var ready_ring := false
var break_it := false
var pips := -1          # energy shown on the Special (-1 = none)
var pips_max := 3
var show_word := true
var _t := 0.0
var _press := 0.0
var _pop := 0.0
var _last_tap := -10000
var _word_label: Label
var _icon_rect: TextureRect
var _break_label: Label
var _glow: Control      # the suggest/ready glow, drawn once behind the stone and pulsed by its alpha
var _sig := []          # last drawn state; the stone only redraws when this changes or it is pressed

func setup(p_slot: String, move: Dictionary, r: float, p_word: String, p_show_word: bool) -> void:
	slot = p_slot
	radius = r
	word = p_word
	show_word = p_show_word
	custom_minimum_size = Vector2(r * 2.0 + 16.0, r * 2.0 + 44.0)
	size = custom_minimum_size
	pivot_offset = Vector2(size.x * 0.5, r + 8.0)
	focus_mode = Control.FOCUS_NONE
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_glow = Control.new()
	_glow.show_behind_parent = true
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.size = size
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_icon_rect = TextureRect.new()
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon_rect)
	_word_label = Glass.label("", int(clamp(r * 0.24, 22.0, 34.0)), Color.WHITE, 0)
	_word_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_word_label)
	_break_label = Glass.label("Break it!", int(r * 0.3), Color("#FFE36A"), 10)
	_break_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_break_label.visible = false
	add_child(_break_label)
	set_move(move, false)

func set_move(move: Dictionary, pop := true) -> void:
	color = Color(move.get("color", "#FFC914"))
	var ic: String = move.get("icon", "fist")
	var p := "res://ui/icons/%s.svg" % ic
	if not ResourceLoader.exists(p):
		p = "res://ui/icons/fist.svg"
	icon = load(p) if ResourceLoader.exists(p) else null
	_icon_rect.texture = icon
	# every button carries its move's own name (Matt, Nov 29: the move names
	# should show); the plain word is only the fallback for a move with no name
	var w := word
	if show_word and String(move.get("name", "")) != "":
		w = String(move.name)
	_word_label.text = w
	_fit_word()
	_layout()
	if pop:
		_pop = 1.0
	queue_redraw()

# a long name gets a smaller font so the pill never runs far past the stone
func _fit_word() -> void:
	var fs := int(clamp(radius * 0.24, 22.0, 34.0))
	_word_label.add_theme_font_size_override("font_size", fs)
	while fs > 16 and _word_label.get_minimum_size().x > radius * 2.3:
		fs -= 2
		_word_label.add_theme_font_size_override("font_size", fs)

func _layout() -> void:
	var c := Vector2(size.x * 0.5, radius + 8.0)
	var isz := radius * (1.25 if not show_word else 1.1)
	_icon_rect.size = Vector2(isz, isz)
	_icon_rect.position = c - _icon_rect.size * 0.5 + Vector2(0, -radius * 0.04)
	_word_label.visible = show_word
	var ms := _word_label.get_minimum_size()
	_word_label.size = Vector2(max(ms.x + 34.0, radius * 1.1), ms.y + 8.0)
	_word_label.position = Vector2(c.x - _word_label.size.x * 0.5, c.y + radius - _word_label.size.y * 0.35)
	_break_label.size = Vector2(radius * 3.0, radius * 0.5)
	_break_label.position = Vector2(c.x - radius * 1.5, c.y - radius - radius * 0.62)

func _gui_input(e: InputEvent) -> void:
	# 400 ms tap guard like the web onTap: a bouncy double tap never fires twice.
	# Only the mouse event: a phone tap arrives as a touch AND a copied mouse
	# press, and guarding both made the second one swallow the real press.
	if e is InputEventMouseButton and e.pressed:
		var now := Time.get_ticks_msec()
		if now - _last_tap < 400:
			accept_event()
			return
		_last_tap = now
		_press = 1.0

func _process(dt: float) -> void:
	_t += dt
	_press = move_toward(_press, 0.0, dt * 6.0)
	_pop = move_toward(_pop, 0.0, dt * 4.0)
	var bob := sin(_t * TAU / 0.8) * 7.0 if suggest and not locked else 0.0
	var pulse := 1.0 + (sin(_t * TAU / 0.9) * 0.5 + 0.5) * 0.08 if ready_ring and not locked else 1.0
	scale = Vector2.ONE * (pulse * (1.0 - _press * 0.06) * (1.0 + sin(_pop * PI) * 0.18))
	position.y = get_meta("base_y", position.y) + bob + _press * 5.0
	_break_label.visible = break_it and not locked
	_icon_rect.modulate = Color(0.55, 0.55, 0.6) if locked else Color.WHITE
	# the glow pulses through its alpha (same maths as drawing it each frame);
	# the stone itself only redraws when its look changes or while pressed
	var glowing := (suggest or ready_ring) and not locked
	_glow.visible = glowing
	if glowing:
		_glow.modulate.a = 0.25 + 0.2 * sin(_t * 6.0)
	var sig := [color, locked, suggest, ready_ring, pips, pips_max, show_word, radius, _press]
	if sig != _sig:
		_sig = sig
		queue_redraw()
		_glow.queue_redraw()

func _mix(a: Color, b: Color, k: float) -> Color:
	return a.lerp(b, k)

func _draw() -> void:
	var c := Vector2(size.x * 0.5, radius + 8.0)
	var r := radius
	var mc := color
	if locked:
		var l := mc.get_luminance()
		mc = Color(l, l, l).lerp(mc, 0.2) * Color(0.65, 0.65, 0.65, 1.0)
	# drop shadow
	_fan(c + Vector2(0, 7.0 - _press * 5.0), r, Color(0.03, 0.016, 0.094, 0.55))
	# ink rim
	_fan(c, r, INK)
	# conic face from 210 deg: light, colour, shade, colour, soft light, deep shade
	var inner := r - 9.0
	var stops := [_mix(mc, Color.WHITE, 0.45), mc, _mix(mc, INK, 0.28), mc, _mix(mc, Color.WHITE, 0.22), _mix(mc, INK, 0.4), _mix(mc, Color.WHITE, 0.45)]
	# the same 48 wedges as before, sent as one triangle list (one draw call
	# instead of 48: three buttons were most of a fight frame's draws)
	var seg := 48
	var a0 := deg_to_rad(210.0) - PI / 2.0
	var o := _bp.size()
	var tp := PackedVector2Array(); tp.resize(seg * 3)
	var tc := PackedColorArray(); tc.resize(seg * 3)
	var ti := PackedInt32Array(); ti.resize(seg * 3)
	for i in seg:
		var u0 := float(i) / seg
		var u1 := float(i + 1) / seg
		var c0: Color = _stop(stops, u0)
		var c1: Color = _stop(stops, u1)
		var k := i * 3
		tp[k] = c
		tp[k + 1] = c + Vector2(cos(a0 + u0 * TAU), sin(a0 + u0 * TAU)) * inner
		tp[k + 2] = c + Vector2(cos(a0 + u1 * TAU), sin(a0 + u1 * TAU)) * inner
		tc[k] = c0.lerp(c1, 0.5)
		tc[k + 1] = c0
		tc[k + 2] = c1
		ti[k] = o + k; ti[k + 1] = o + k + 1; ti[k + 2] = o + k + 2
	_bp.append_array(tp); _bc.append_array(tc); _bi.append_array(ti)
	_flush()
	# inner glass rim and bottom inset shade
	draw_arc(c, inner - 2.0, 0, TAU, 64, Color(1, 1, 1, 0.25), 4.0, true)
	draw_arc(c, inner - 8.0, deg_to_rad(20), deg_to_rad(160), 32, Color(0, 0, 0, 0.18), 12.0, true)
	# highlight at 34%, 28%
	var hp := c + Vector2((0.34 - 0.5) * 2.0 * inner, (0.28 - 0.5) * 2.0 * inner)
	_fan(hp, inner * 0.3, Color(1, 1, 1, 0.18))
	_fan(hp, inner * 0.2, Color(1, 1, 1, 0.55))
	_fan(hp, inner * 0.13, Color(1, 1, 1, 0.75))
	_flush()
	# ready ring
	if ready_ring and not locked:
		draw_arc(c, r + 5.0, 0, TAU, 64, Color("#FFE36A"), 8.0, true)
	# energy diamonds along the bottom of the Special
	if pips >= 0:
		var n := pips_max
		for i in n:
			var x := c.x + (i - (n - 1) * 0.5) * r * 0.36
			var y := c.y - r - r * 0.12
			var s := r * 0.13
			var poly := PackedVector2Array([Vector2(x, y - s), Vector2(x + s * 0.8, y), Vector2(x, y + s), Vector2(x - s * 0.8, y)])
			draw_colored_polygon(poly, Color("#FFE36A") if i < pips else Color(0.15, 0.12, 0.2))
			poly.append(poly[0])
			draw_polyline(poly, INK, 4.0, true)
	# name pill
	if show_word:
		var wr := Rect2(_word_label.position, _word_label.size)
		var sb := StyleBoxFlat.new()
		sb.bg_color = INK
		sb.set_corner_radius_all(int(wr.size.y * 0.5))
		draw_style_box(sb, wr)

# filled circles go into the same triangle list as the face, as a 64-point
# fan like draw_circle builds, so a run of shapes is one draw call
var _bp := PackedVector2Array()
var _bc := PackedColorArray()
var _bi := PackedInt32Array()

func _fan(c: Vector2, r: float, col: Color) -> void:
	var n := 64
	var b := _bp.size()
	_bp.append(c); _bc.append(col)
	for i in n:
		var a := TAU * i / n
		_bp.append(c + Vector2(cos(a), sin(a)) * r); _bc.append(col)
	for i in n:
		_bi.append(b); _bi.append(b + 1 + i); _bi.append(b + 1 + (i + 1) % n)

func _flush(ci := RID()) -> void:
	if _bi.size() > 0:
		RenderingServer.canvas_item_add_triangle_array(ci if ci.is_valid() else get_canvas_item(), _bi, _bp, _bc)
	_bp = PackedVector2Array(); _bc = PackedColorArray(); _bi = PackedInt32Array()

func _draw_glow() -> void:
	if not ((suggest or ready_ring) and not locked):
		return
	var c := Vector2(size.x * 0.5, radius + 8.0)
	var gc := Color("#FFE36A") if ready_ring else Color(1, 1, 1)
	for i in 4:
		_fan(c, radius + 10.0 + i * 7.0, Color(gc.r, gc.g, gc.b, 0.35 - i * 0.08))
	_flush(_glow.get_canvas_item())

func _stop(stops: Array, u: float) -> Color:
	var f := u * (stops.size() - 1)
	var i := int(floor(f))
	if i >= stops.size() - 1:
		return stops[stops.size() - 1]
	return (stops[i] as Color).lerp(stops[i + 1], f - i)
