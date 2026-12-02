## The board's glassy HUD: hero chip with rank pips, star counter and items, the Forge
## Star meter under them (forge_star_chip.gd), the big ROLL button, book / map / toy buttons, captions, banners, fork buttons, the star shop.
class_name BoardHUD
extends CanvasLayer

signal roll_pressed
signal book_pressed
signal map_pressed
signal hero_pressed
signal home_pressed

var root: Control
var roll_btn: Button
var map_btn: Button
var star_label: Label
var forge: ForgeStarChip
var hero_label: Label
var rank_label: Label
var pips: HBoxContainer
var items_box: HBoxContainer
var caption_label: Label
var caption_panel: PanelContainer
var banner_label: Label
var count_label: Label
var _caption_tw: Tween

func _ready() -> void:
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_top_left()
	_top_right()
	_forge_meter()
	_bottom()
	_caption()
	_banner()

func _top_left() -> void:
	var p := UIStyle.panel(Color("#1B2440"), 0.35)
	p.position = Vector2(18, 14)
	root.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	hero_label = UIStyle.label("Battle Rex", 30)
	hero_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(hero_label)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	rank_label = UIStyle.label("Base", 22, UIStyle.GOLD)
	h.add_child(rank_label)
	pips = HBoxContainer.new()
	pips.add_theme_constant_override("separation", 6)
	h.add_child(pips)

func _top_right() -> void:
	var p := UIStyle.panel(Color("#1B2440"), 0.35)
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.offset_left = -330
	p.offset_right = -18
	p.offset_top = 14
	root.add_child(p)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	items_box = HBoxContainer.new()
	items_box.add_theme_constant_override("separation", 8)
	h.add_child(items_box)
	var star := StarIcon.new()
	star.custom_minimum_size = Vector2(54, 54)
	h.add_child(star)
	star_label = UIStyle.label("0", 46)
	star_label.custom_minimum_size = Vector2(70, 0)
	h.add_child(star_label)

## The Forge Star meter: its own small chip right under the star counter (Star Shards fill
## it and are never spent; the counter is the stars you spend).
func _forge_meter() -> void:
	forge = ForgeStarChip.new()
	forge.anchor_left = 1.0
	forge.anchor_right = 1.0
	forge.offset_right = -18
	forge.offset_left = -18
	forge.offset_top = 112
	forge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(forge)

func set_forge(v: float) -> void:
	forge.set_value(v)

func _bottom() -> void:
	roll_btn = UIStyle.button("ROLL", UIStyle.ORANGE, Vector2(250, 150), 64)
	roll_btn.anchor_left = 1.0
	roll_btn.anchor_right = 1.0
	roll_btn.anchor_top = 1.0
	roll_btn.anchor_bottom = 1.0
	roll_btn.offset_left = -278
	roll_btn.offset_right = -28
	roll_btn.offset_top = -178
	roll_btn.offset_bottom = -28
	roll_btn.pressed.connect(func(): roll_pressed.emit())
	root.add_child(roll_btn)
	var row := HBoxContainer.new()
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = 22
	row.offset_top = -132
	row.offset_bottom = -22
	row.add_theme_constant_override("separation", 14)
	root.add_child(row)
	var book := UIStyle.button("Book", UIStyle.PURPLE, Vector2(150, 110), 34)
	book.pressed.connect(func(): book_pressed.emit())
	row.add_child(book)
	map_btn = UIStyle.button("Map", UIStyle.BLUE, Vector2(150, 110), 34)
	map_btn.pressed.connect(func(): map_pressed.emit())
	row.add_child(map_btn)
	var toy := UIStyle.button("Toys", UIStyle.GREEN, Vector2(150, 110), 34)
	toy.pressed.connect(func(): hero_pressed.emit())
	row.add_child(toy)
	# back to the game's title, only when the board is played inside the game
	if Engine.get_main_loop().root.has_node("Game"):
		var home := UIStyle.button("Home", UIStyle.ORANGE.darkened(0.25), Vector2(150, 110), 34)
		home.pressed.connect(func(): home_pressed.emit())
		row.add_child(home)

func _caption() -> void:
	caption_panel = UIStyle.panel(Color("#1B2440"), 0.45)
	caption_panel.anchor_left = 0.5
	caption_panel.anchor_right = 0.5
	caption_panel.offset_left = -330
	caption_panel.offset_right = 330
	caption_panel.offset_top = 104
	caption_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_panel.modulate.a = 0.0
	root.add_child(caption_panel)
	caption_label = UIStyle.label("", 36)
	caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption_panel.add_child(caption_label)

func _banner() -> void:
	banner_label = UIStyle.label("", 92, UIStyle.WHITE, 16)
	banner_label.set_anchors_preset(Control.PRESET_CENTER)
	banner_label.offset_left = -640
	banner_label.offset_right = 640
	banner_label.offset_top = -120
	banner_label.offset_bottom = 0
	banner_label.modulate.a = 0.0
	banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner_label)

# ------------------------------------------------------------------ updates

func show_roll(on: bool, golden: bool = false, label: String = "ROLL") -> void:
	roll_btn.disabled = not on
	roll_btn.text = label
	var tint := UIStyle.GOLD if golden else UIStyle.ORANGE
	roll_btn.add_theme_stylebox_override("normal", UIStyle.glass(tint, 0.7))
	if on:
		roll_btn.visible = true
		UIStyle.pop_in(roll_btn)
		var tw := roll_btn.create_tween().set_loops(3)
		tw.tween_property(roll_btn, "rotation", 0.05, 0.12)
		tw.tween_property(roll_btn, "rotation", -0.05, 0.12)
		tw.tween_property(roll_btn, "rotation", 0.0, 0.12)
	else:
		roll_btn.visible = false

## The Map button opens the free look; while it's open the button reads Back.
func set_roam(on: bool) -> void:
	map_btn.text = "Back" if on else "Map"
	map_btn.add_theme_stylebox_override("normal", UIStyle.glass(UIStyle.GOLD if on else UIStyle.BLUE, 0.7))
	UIStyle.pop_in(map_btn)

## Is a screen point on one of the HUD's buttons (so a drag there doesn't move the view)?
func over_button(p: Vector2) -> bool:
	return _over(root, p)

func _over(n: Node, p: Vector2) -> bool:
	for c in n.get_children():
		if c is Control and (c as Control).is_visible_in_tree():
			if c is BaseButton and (c as Control).get_global_rect().has_point(p):
				return true
			if _over(c, p):
				return true
	return false

func set_stars(n: int) -> void:
	if star_label.text != str(n):
		star_label.text = str(n)
		star_label.pivot_offset = star_label.size * 0.5
		var tw := star_label.create_tween()
		tw.tween_property(star_label, "scale", Vector2(1.4, 1.4), 0.1)
		tw.tween_property(star_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)

func set_hero(name: String, tier: int, wins: int) -> void:
	hero_label.text = name
	rank_label.text = ["Base", "Spark", "Gold", "Crown"][clampi(tier, 0, 3)]
	for c in pips.get_children():
		c.queue_free()
	# pips to the next rank: filled = wins so far in this rank
	if tier >= 3:
		return
	var lo: int = Progress.EVOLUTIONS[tier].wins
	var hi: int = Progress.EVOLUTIONS[tier + 1].wins
	for i in hi - lo:
		var d := DotPip.new()
		d.filled = i < wins - lo
		d.custom_minimum_size = Vector2(22, 22)
		pips.add_child(d)

func set_items(items: Dictionary) -> void:
	for c in items_box.get_children():
		c.queue_free()
	for id in ["golden_die", "key", "clover"]:
		var n := int(items.get(id, 0))
		if n <= 0:
			continue
		var chip := ItemIcon.new()
		chip.kind = id
		chip.count = n
		chip.custom_minimum_size = Vector2(48, 48)
		items_box.add_child(chip)

func caption(text: String, hold: float = 2.6) -> void:
	caption_label.text = text
	if _caption_tw:
		_caption_tw.kill()
	_caption_tw = create_tween()
	caption_panel.modulate.a = 0.0
	_caption_tw.tween_property(caption_panel, "modulate:a", 1.0, 0.15)
	_caption_tw.tween_interval(hold)
	_caption_tw.tween_property(caption_panel, "modulate:a", 0.0, 0.4)

func banner(text: String, color: Color = UIStyle.WHITE, hold: float = 1.2) -> void:
	banner_label.text = text
	banner_label.add_theme_color_override("font_color", color)
	# a long name (a Shadow Twin's) steps down a size so it stays on one line
	banner_label.add_theme_font_size_override("font_size", 92 if text.length() <= 16 else (72 if text.length() <= 21 else 58))
	banner_label.pivot_offset = Vector2(640, 60)
	banner_label.scale = Vector2(0.3, 0.3)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(banner_label, "modulate:a", 1.0, 0.15)
	tw.tween_property(banner_label, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(hold)
	tw.chain().tween_property(banner_label, "modulate:a", 0.0, 0.35)

## Fork choice as big buttons (also tappable as 3D arrows on the board).
## dirs: Array of {id, label, screen: Vector2}. Returns the chosen id.
func ask_fork(dirs: Array) -> int:
	var made: Array = []
	var chosen := [-1]
	for d in dirs:
		var b := UIStyle.button(d.label, UIStyle.GREEN, Vector2(210, 120), 40)
		var sp: Vector2 = d.screen
		b.position = sp - Vector2(105, 60)
		b.position.x = clampf(b.position.x, 10, root.size.x - 220)
		b.position.y = clampf(b.position.y, 120, root.size.y - 300)
		b.position = _clear_of_forge(b.position, Vector2(210, 120), made)
		root.add_child(b)
		UIStyle.pop_in(b)
		var id: int = d.id
		b.pressed.connect(func(): chosen[0] = id)
		made.append(b)
	while chosen[0] < 0:
		await get_tree().process_frame
	for b in made:
		b.queue_free()
	return chosen[0]

## Keeps a fork button off the Forge Star chip (top right): if it would cover the chip,
## it drops just below it, so the meter stays readable while the child picks a path.
## Every fork button also steps past the buttons already placed (others), whichever order
## they come in, so a button pushed off the chip never lands on its neighbour.
func _clear_of_forge(pos: Vector2, sz: Vector2, others: Array = []) -> Vector2:
	if forge == null or not is_instance_valid(forge):
		return pos
	var chip := Rect2(forge.position, forge.size).grow(12)
	if Rect2(pos, sz).intersects(chip):
		pos.y = chip.end.y
	var moved := true
	while moved:
		moved = false
		for o in others:
			var r := Rect2(o.position, o.size).grow(12)
			if Rect2(pos, sz).intersects(r):
				pos.y = r.end.y
				moved = true
	pos.y = minf(pos.y, root.size.y - 300)
	return pos

func pick_fork_externally(id: int) -> void:
	# a tap on a 3D arrow presses the matching button
	for c in root.get_children():
		if c is Button and c.has_meta("fork_id") and c.get_meta("fork_id") == id:
			c.pressed.emit()

## The star shop. Returns the bought item id or "" when they leave.
## speak (optional): called with an item when its picture or name is tapped, to read it out.
func shop(items: Array, stars: int, can: Callable, speak: Callable = Callable()) -> String:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.15, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var p := UIStyle.panel(Color("#8E54D8"), 0.55)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -560
	p.offset_right = 560
	p.offset_top = -320
	p.offset_bottom = 320
	root.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var title := UIStyle.label("Star Shop", 60, UIStyle.GOLD)
	v.add_child(title)
	var how := UIStyle.label("Spend your stars on helpers for the board", 28, Color(1, 1, 1, 0.85))
	v.add_child(how)
	var grid := HBoxContainer.new()
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("separation", 18)
	v.add_child(grid)
	var result := [""]
	var done := [false]
	for it in items:
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 6)
		var icon := ItemIcon.new()
		icon.kind = it.id
		icon.custom_minimum_size = Vector2(170, 140)
		card.add_child(icon)
		var nm := UIStyle.label(it.name, 28, UIStyle.GOLD)
		nm.custom_minimum_size = Vector2(230, 0)
		card.add_child(nm)
		if speak.is_valid():
			# tap the picture or the name to hear what it is and does
			var heard: Dictionary = it
			for c in [icon, nm]:
				c.mouse_filter = Control.MOUSE_FILTER_STOP
				c.gui_input.connect(func(e: InputEvent):
					if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) \
							or (e is InputEventScreenTouch and e.pressed):
						speak.call(heard))
		var says := UIStyle.label(str(it.get("says", "")), 21, Color.WHITE, 4)
		says.custom_minimum_size = Vector2(230, 64)
		says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		says.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		card.add_child(says)
		var ok: bool = can.call(it)
		var b := UIStyle.button("" if ok else "%d" % it.cost, UIStyle.GOLD if ok else Color(0.5, 0.5, 0.6), Vector2(230, 96), 40)
		if ok:
			b.add_child(_cost_row(it.cost)) # number plus a drawn star (the game font has no star symbol)
			b.set_meta("buy", true)
		b.disabled = not ok
		var iid: String = it.id
		b.pressed.connect(func():
			result[0] = iid
			done[0] = true)
		card.add_child(b)
		grid.add_child(card)
	var leave := UIStyle.button("Bye!", UIStyle.BLUE, Vector2(260, 100), 42)
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leave.pressed.connect(func(): done[0] = true)
	v.add_child(leave)
	UIStyle.pop_in(p)
	while not done[0]:
		await get_tree().process_frame
	dim.queue_free()
	p.queue_free()
	return result[0]

## A full-screen "tap to go on" moment with a big title.
func tap_card(title: String, sub: String, tint: Color) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.12, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.offset_left = -500
	v.offset_right = 500
	v.offset_top = -200
	v.offset_bottom = 200
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	root.add_child(v)
	v.add_child(UIStyle.label(title, 84, tint, 14))
	if sub != "":
		v.add_child(UIStyle.label(sub, 38))
	var b := UIStyle.button("OK!", tint, Vector2(260, 110), 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	UIStyle.pop_in(v)
	await b.pressed
	dim.queue_free()
	v.queue_free()

## "5 [star]" as a row that sits inside a button without catching taps.
static func _cost_row(cost: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := UIStyle.label(str(cost), 40)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(n)
	var st := StarIcon.new()
	st.custom_minimum_size = Vector2(40, 40)
	st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(st)
	return row

# ------------------------------------------------------------------ small drawn icons

class StarIcon extends Control:
	var col := UIStyle.GOLD
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		var pts := PackedVector2Array()
		for i in 10:
			var a := -PI / 2 + TAU * i / 10.0
			var rr := r if i % 2 == 0 else r * 0.45
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(pts, col)
		pts.append(pts[0])
		draw_polyline(pts, UIStyle.INK, 3.0, true)

## A gold tick, drawn (the game font has no check mark symbol).
class CheckIcon extends Control:
	func _draw() -> void:
		var w := minf(size.x, size.y)
		var o := (size - Vector2(w, w)) * 0.5
		var pts := PackedVector2Array([o + Vector2(0.12, 0.55) * w, o + Vector2(0.40, 0.82) * w, o + Vector2(0.88, 0.20) * w])
		draw_polyline(pts, UIStyle.INK, w * 0.30, true)
		draw_polyline(pts, UIStyle.GOLD, w * 0.16, true)

class DotPip extends Control:
	var filled := false
	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, size.x * 0.5, UIStyle.INK)
		draw_circle(c, size.x * 0.5 - 3, UIStyle.GOLD if filled else Color(1, 1, 1, 0.25))

class ItemIcon extends Control:
	var kind := ""
	var count := 0
	var _t := 0.0
	func _process(dt: float) -> void:
		_t += dt
		if kind == "trail" or kind == "golden_die":
			queue_redraw()
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		# soft glow disc behind every item so it reads as a prize, not a shape
		for k in 4:
			draw_circle(c, r * (1.25 - k * 0.1), Color(1.0, 0.9, 0.5, 0.05 + k * 0.03))
		match kind:
			"golden_die": _die(c, r)
			"key": _key(c, r)
			"clover": _clover(c, r)
			"trail": _trail(c, r)
		if count > 1:
			draw_string(UIStyle.font(), Vector2(size.x - 16, size.y - 4), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UIStyle.WHITE)

	func _poly(pts: Array, col: Color) -> void:
		draw_colored_polygon(PackedVector2Array(pts), col)
	func _outline(pts: Array, w: float = 3.0) -> void:
		var a := PackedVector2Array(pts)
		a.append(pts[0])
		draw_polyline(a, UIStyle.INK, w, true)
	## a gold die seen from above a corner: three shaded faces with their pips, and a glint
	func _die(c: Vector2, r: float) -> void:
		var top := [c + Vector2(0, -r), c + Vector2(r * 0.87, -r * 0.5), c + Vector2(0, 0), c + Vector2(-r * 0.87, -r * 0.5)]
		var left := [c + Vector2(-r * 0.87, -r * 0.5), c, c + Vector2(0, r), c + Vector2(-r * 0.87, r * 0.5)]
		var right := [c, c + Vector2(r * 0.87, -r * 0.5), c + Vector2(r * 0.87, r * 0.5), c + Vector2(0, r)]
		_poly(left, Color("#E0A00E"))
		_poly(right, Color("#B87A06"))
		_poly(top, Color("#FFD94A"))
		for f in [top, left, right]:
			_outline(f, 3.0)
		var pip := func(face: Array, u: float, v: float) -> void:
			var p: Vector2 = face[0].lerp(face[1], u).lerp(face[3].lerp(face[2], u), v)
			draw_circle(p, r * 0.085, Color("#5A2E0A"))
		pip.call(top, 0.5, 0.5)
		for uv in [Vector2(0.28, 0.28), Vector2(0.72, 0.72)]:
			pip.call(left, uv.x, uv.y)
		for uv in [Vector2(0.25, 0.25), Vector2(0.5, 0.5), Vector2(0.75, 0.75)]:
			pip.call(right, uv.x, uv.y)
		var g := 0.5 + 0.5 * sin(_t * 3.0)
		var gp := c + Vector2(-r * 0.25, -r * 0.62)
		draw_line(gp - Vector2(r * 0.16, 0), gp + Vector2(r * 0.16, 0), Color(1, 1, 1, 0.5 + 0.5 * g), 3.0)
		draw_line(gp - Vector2(0, r * 0.16), gp + Vector2(0, r * 0.16), Color(1, 1, 1, 0.5 + 0.5 * g), 3.0)
	## a chunky old gold key, tilted, with a shine down its shaft
	func _key(c: Vector2, r: float) -> void:
		draw_set_transform(c, -0.5, Vector2.ONE)
		var bow := Vector2(-r * 0.5, 0)
		draw_circle(bow, r * 0.46, UIStyle.INK)
		draw_circle(bow, r * 0.4, Color("#F2B518"))
		draw_circle(bow + Vector2(-r * 0.08, -r * 0.1), r * 0.3, Color("#FFD94A"))
		draw_circle(bow, r * 0.17, UIStyle.INK)
		draw_circle(bow, r * 0.12, Color(0.12, 0.08, 0.2))
		var shaft := Rect2(Vector2(-r * 0.12, -r * 0.13), Vector2(r * 1.15, r * 0.26))
		draw_rect(shaft.grow(3), UIStyle.INK)
		draw_rect(shaft, Color("#F2B518"))
		draw_rect(Rect2(shaft.position, Vector2(shaft.size.x, r * 0.08)), Color("#FFE27A"))
		for tooth in [Rect2(Vector2(r * 0.62, r * 0.1), Vector2(r * 0.18, r * 0.36)), Rect2(Vector2(r * 0.86, r * 0.1), Vector2(r * 0.16, r * 0.26))]:
			draw_rect(tooth.grow(3), UIStyle.INK)
			draw_rect(tooth, Color("#E0A00E"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	## four heart-shaped leaves with a light side and a vein, on a curved stem
	func _clover(c: Vector2, r: float) -> void:
		var stem := PackedVector2Array()
		for k in 9:
			var t := k / 8.0
			stem.append(c + Vector2(r * 0.15 * t + r * 0.25 * t * t, r * 1.05 * t))
		draw_polyline(stem, UIStyle.INK, 9.0, true)
		draw_polyline(stem, Color("#2E8B3E"), 5.0, true)
		for k in 4:
			var ang := TAU * k / 4.0 - PI / 4
			var dir := Vector2(cos(ang), sin(ang))
			var side := dir.orthogonal()
			var base := c + dir * r * 0.08
			var tip := c + dir * r * 0.95
			var leaf := []
			for i in 25:   # a heart: two lobes meeting at the centre
				var t := TAU * i / 24.0
				var hx := 16 * pow(sin(t), 3)
				var hy := 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)
				leaf.append(base + (side * hx + dir * hy) * (r * 0.021) + dir * r * 0.5)
			_poly(leaf, Color("#3FB54F"))
			_outline(leaf, 3.0)
			draw_line(base, tip.lerp(base, 0.25), Color("#2A8A38"), 2.5, true)
			draw_circle(base + dir * r * 0.52 + side * r * 0.12, r * 0.07, Color(1, 1, 1, 0.4))
		draw_circle(c, r * 0.1, Color("#2A8A38"))
	## a swoosh of rainbow sparkles trailing behind a bright star
	func _trail(c: Vector2, r: float) -> void:
		for k in 7:
			var t := k / 6.0
			var p := c + Vector2(-r + t * r * 1.6, r * 0.45 - sin(t * PI * 0.9) * r * 0.75)
			var tw := 0.6 + 0.4 * sin(_t * 5.0 + k)
			var col := Color.from_hsv(fmod(0.5 + t * 0.6, 1.0), 0.45, 1.0, 0.75 + 0.25 * t)
			_spark(p, r * (0.14 + 0.16 * t) * tw, col, t > 0.6)
		_spark(c + Vector2(r * 0.68, -r * 0.3), r * 0.38, Color("#FFD94A"), true)
	func _spark(p: Vector2, s: float, col: Color, ink := false) -> void:
		var pts := []
		for k in 8:
			var rad := s if k % 2 == 0 else s * 0.36
			var a := -PI * 0.5 + k * PI / 4.0
			pts.append(p + Vector2(cos(a), sin(a)) * rad)
		_poly(pts, col)
		if ink:
			_outline(pts, 3.0)
