# A select-grid tile (toy pick, Quick Fight): a rounded glass card in the toy's
# colour with its portrait clipped inside, a name strip along the bottom, the
# thick ink rim of the glassy buttons, and a gold ring when picked.
class_name Tile
extends RefCounted

const RADIUS := 26
# Pictures and glows stay loaded between visits: reloading the 21 portraits and
# rebuilding 21 glow textures every time the grid opened cost a hitch each visit.
static var _tex := {}
static var _glows := {}

static func _box(col: Color, border: Color, bw: int, center := true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.draw_center = center
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(RADIUS)
	sb.anti_aliasing = true
	return sb

## tex: the picture; name: shown in the strip ("" for none); cover: fill the
## tile (arenas) instead of standing the portrait on the strip (toys).
static func make(tex: Texture2D, name: String, col: Color, size: Vector2, cover := false, font_size := 26) -> Button:
	var b := Button.new()
	b.custom_minimum_size = size
	b.size = size
	b.focus_mode = Control.FOCUS_ALL
	b.pivot_offset = size * 0.5
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, empty)
	var foc := _box(Color.TRANSPARENT, Color.WHITE, 5, false)
	foc.set_expand_margin_all(7)
	b.add_theme_stylebox_override("focus", foc)
	# drop under the card
	var drop := Panel.new()
	drop.add_theme_stylebox_override("panel", _box(Color(0.03, 0.02, 0.09, 0.55), Color.TRANSPARENT, 0))
	drop.position = Vector2(0, 9)
	drop.size = size
	drop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(drop)
	# the face clips everything inside it to the rounded card
	var face := Panel.new()
	face.name = "face"
	# opaque shape used only as the clip mask (CLIP_CHILDREN_ONLY never draws it)
	face.add_theme_stylebox_override("panel", _box(Color.WHITE, Color.TRANSPARENT, 0))
	face.size = size
	face.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(face)
	# frosted glass tinted in the toy's colour: the room shows through, blurred
	face.add_child(Glass.frost(size, Color(col.r, col.g, col.b, 0.5), RADIUS, 0.0, 0.04))
	# a glow of the toy's colour behind the portrait, light from the top
	var glow := TextureRect.new()
	var gk := col.to_html()
	var gt: GradientTexture2D = _glows.get(gk)
	if gt == null:
		gt = GradientTexture2D.new()
		var g := Gradient.new()
		g.set_color(0, col.lightened(0.25))
		g.set_color(1, col.darkened(0.45))
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.3)
		gt.fill_to = Vector2(1.1, 1.0)
		gt.width = 64; gt.height = 64
		_glows[gk] = gt
	glow.texture = gt
	glow.size = size
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.modulate = Color(1, 1, 1, 0.38)
	face.add_child(glow)
	var strip_h := 0.0 if name == "" else float(font_size) * 1.55
	var pic := TextureRect.new()
	pic.name = "pic"
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cover:
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.size = size
	else:
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = Vector2(-size.x * 0.04, 2)
		pic.size = Vector2(size.x * 1.08, size.y - strip_h + 6)
	face.add_child(pic)
	if tex == null:   # SURPRISE!: a big question mark
		var q := Glass.label("?", int(minf(size.x, size.y - strip_h) * 0.7), Glass.GOLD, 22)
		q.size = Vector2(size.x, size.y - strip_h)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(q)
	# glassy highlight across the top
	var shine := Panel.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color(1, 1, 1, 0.16)
	ss.set_corner_radius_all(RADIUS)
	ss.corner_radius_bottom_left = int(size.x)
	ss.corner_radius_bottom_right = int(size.x)
	shine.add_theme_stylebox_override("panel", ss)
	shine.position = Vector2(8, 6)
	shine.size = Vector2(size.x - 16, size.y * 0.32)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(shine)
	if name != "":
		var strip := Glass.frost(Vector2(size.x, strip_h), Color(0.05, 0.03, 0.12, 0.72), 0.0, 0.0, 0.0)
		strip.position = Vector2(0, size.y - strip_h)
		face.add_child(strip)
		# Shrink long names until they fit the strip, so nothing gets cut to "...".
		# The outline adds width on both sides, and phone browsers can draw text a
		# little wider than measured, so keep a margin.
		var fs := font_size
		var f := Glass.font(true)
		var room := size.x - 24.0
		while fs > 13 and (f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 1.08 + float(maxi(4, int(8.0 * fs / font_size))) * 2.0) > room:
			fs -= 1
		var l := Glass.label(name, fs, Color.WHITE, maxi(4, int(8.0 * fs / font_size)))
		l.position = Vector2(4, size.y - strip_h)
		l.size = Vector2(size.x - 8, strip_h)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(l)
	# the glass edge: a thin bright line just inside the ink rim
	var hi := Panel.new()
	var hsb := _box(Color.TRANSPARENT, Color(1, 1, 1, 0.5), 2, false)
	hsb.set_corner_radius_all(RADIUS - 5)
	hi.add_theme_stylebox_override("panel", hsb)
	hi.position = Vector2(5, 5)
	hi.size = size - Vector2(10, 10)
	hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hi)
	var rim := Panel.new()
	rim.add_theme_stylebox_override("panel", _box(Color.TRANSPARENT, Glass.INK, 6, false))
	rim.size = size
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(rim)
	var sel := Panel.new()
	sel.name = "sel"
	var sel_sb := _box(Color.TRANSPARENT, Glass.GOLD, 9, false)
	sel_sb.set_expand_margin_all(5)
	sel.add_theme_stylebox_override("panel", sel_sb)
	sel.size = size
	sel.visible = false
	sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(sel)
	b.button_down.connect(func(): b.scale = Vector2.ONE * 0.94)
	b.button_up.connect(func(): b.scale = Vector2.ONE * (1.08 if sel.visible else 1.0))
	return b

## Picked: gold ring, a size up, full colour; the rest dim a little.
static func mark(b: Button, on: bool) -> void:
	var sel := b.get_node_or_null("sel")
	if sel:
		sel.visible = on
	b.pivot_offset = b.size * 0.5
	b.z_index = 1 if on else 0
	var tw := b.create_tween().set_parallel(true)
	tw.tween_property(b, "scale", Vector2.ONE * (1.08 if on else 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "modulate", Color.WHITE if on else Color(0.78, 0.78, 0.86), 0.16)

static func _load(p: String) -> Texture2D:
	if not _tex.has(p):
		_tex[p] = load(p)
	return _tex[p]

## A toy's tile picture (ui/icons_toys/<id>.png), falling back to its VS portrait.
static func toy_tex(id: String) -> Texture2D:
	for p in ["res://ui/icons_toys/%s.png" % id, "res://ui/vs/%s.png" % id]:
		if ResourceLoader.exists(p):
			return _load(p)
	return PlaceholderTexture2D.new()

static func arena_tex(id: String) -> Texture2D:
	var p := "res://ui/arenas/%s.png" % id
	return _load(p) if ResourceLoader.exists(p) else PlaceholderTexture2D.new()

## A toy's full-body VS portrait (ui/vs/<id>.png), or null.
static func toy_tex_full(id: String) -> Texture2D:
	var p := "res://ui/vs/%s.png" % id
	return _load(p) if ResourceLoader.exists(p) else null

## Load every grid picture once (boot does this behind the start-up name).
static func warm(toy_ids: Array, arena_ids: Array) -> void:
	for id in toy_ids:
		toy_tex(String(id))
	for id in arena_ids:
		arena_tex(String(id))
