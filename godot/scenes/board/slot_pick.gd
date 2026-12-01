## The board's three save slots: shown each time the board opens from the menu. Each slot
## shows its toy, the world it stands in, its stars and when it was last played; an empty
## slot starts a new board. Board progress saves to the chosen slot by itself after every
## turn (board_core/progress.gd, save slots). A filled slot has a small round erase button
## in its corner: it asks "Erase this save?" with NO first (tapping outside, BACK or Escape
## also mean no) and only YES clears the slot, which then shows NEW GAME. The erase button
## never picks the slot.
##   var i: int = await SlotPick.choose(host)   # 0..2, or -1 for BACK
extends CanvasLayer

signal chosen(i: int)

const W := 1920.0
const H := 1080.0
const CARD := Vector2(520, 640)
const TINTS := [Color("#4F86E8"), Color("#2E9E44"), Color("#B45AE0")]

var _root: Control
var _done := false
var _cards: Array = []       # the three slot cards, by slot
var _ask: Control = null     # the "Erase this save?" box while it's up
var _ask_slot := -1
var _ask_at := 0.0           # when the box opened (YES waits a moment, so a double tap can't erase)
const YES_DELAY := 0.45

static func choose(host: Node) -> int:
	var p = load("res://scenes/board/slot_pick.gd").new()
	host.add_child(p)
	var i: int = await p.chosen
	return i

func _init() -> void:
	layer = 45

func _ready() -> void:
	_root = Control.new()
	_root.size = Vector2(W, H)
	add_child(_root)
	_fit()
	get_tree().root.size_changed.connect(_fit)
	_build()

func _exit_tree() -> void:
	if get_tree() and get_tree().root.size_changed.is_connected(_fit):
		get_tree().root.size_changed.disconnect(_fit)

# laid out on a 1920 x 1080 page, scaled to fit the board's 1280 x 720 canvas (or any screen)
func _fit() -> void:
	if not is_inside_tree():
		return
	var vis := get_viewport().get_visible_rect()
	var s := minf(vis.size.x / W, vis.size.y / H)
	scale = Vector2(s, s)
	offset = vis.position + (vis.size - Vector2(W, H) * s) * 0.5

func _build() -> void:
	# the menus' night-light bedroom behind the cards, filling the whole screen (its own
	# unscaled layer, so it reaches past the page's edges on any phone shape)
	var back_layer := CanvasLayer.new()
	back_layer.layer = layer - 1
	add_child(back_layer)
	back_layer.add_child(Backdrop.new())
	var t := Glass.label("Pick a save", 104, Glass.GOLD, 22)
	t.position = Vector2(0, 70)
	t.size = Vector2(W, 150)
	_root.add_child(t)
	var info: Array = Progress.slot_info(Progress.state)
	var now := _local(int(Time.get_unix_time_from_system()))
	var gap := (W - CARD.x * 3) / 4.0
	for i in info.size():
		var c := _card(i, info[i], now)
		c.position = Vector2(gap + i * (CARD.x + gap), 250)
		_root.add_child(c)
		_cards.append(c)
		_pop(c, 0.06 * i)
	var back := Glass.pill("BACK", Color("#6A6F86"), Vector2(250, 104), 44)
	back.position = Vector2(60, H - 104 - 46)
	back.pressed.connect(func(): _close_ask() if _ask else _pick(-1))
	_root.add_child(back)
	Sound.sfx("whoosh")

## the device's own clock day, so "Today" turns over at the kid's midnight
func _local(t: int) -> int:
	return t + int(Time.get_time_zone_from_system().get("bias", 0)) * 60

func _card(i: int, s: Dictionary, now: int) -> Control:
	var tint: Color = TINTS[i]
	var b := Button.new()
	b.size = CARD
	b.custom_minimum_size = CARD
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.pressed.connect(func(): _pick(i))
	b.button_down.connect(func(): b.scale = Vector2.ONE * 0.96)
	b.button_up.connect(func(): b.scale = Vector2.ONE)
	b.pivot_offset = CARD * 0.5
	var frost := Glass.frost(CARD, Color(tint.r, tint.g, tint.b, 0.22), 44.0)
	b.add_child(frost)
	var rim := Panel.new()
	rim.size = CARD
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = tint.lightened(0.25)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(44)
	rim.add_theme_stylebox_override("panel", sb)
	b.add_child(rim)
	var k := Glass.label("SLOT %d" % (i + 1), 46, Glass.GOLD, 12)
	k.position = Vector2(0, 26)
	k.size = Vector2(CARD.x, 64)
	_ignore(k)
	b.add_child(k)
	if bool(s.empty):
		var plus := Plus.new()
		plus.col = tint.lightened(0.3)
		plus.position = Vector2((CARD.x - 220) * 0.5, 150)
		plus.size = Vector2(220, 220)
		b.add_child(plus)
		var n := Glass.label("NEW GAME", 60, Color.WHITE, 14)
		n.position = Vector2(20, 420)
		n.size = Vector2(CARD.x - 40, 90)
		_ignore(n)
		b.add_child(n)
		return b
	var hero := str(s.hero)
	var pic := TextureRect.new()
	pic.texture = Tile.toy_tex(hero) if hero != "" else null
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = Vector2((CARD.x - 300) * 0.5, 96)
	pic.size = Vector2(300, 300)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var nm := Glass.label(Roster.display_name(hero).to_upper() if hero != "" else "", 46, Color.WHITE, 12)
	nm.position = Vector2(16, 400)
	nm.size = Vector2(CARD.x - 32, 64)
	nm.autowrap_mode = TextServer.AUTOWRAP_OFF
	nm.clip_text = true
	_ignore(nm)
	b.add_child(nm)
	var w := clampi(int(s.world), 0, Roster.WORLDS.size() - 1)
	var wl := Glass.label(str(Roster.WORLDS[w].name), 44, tint.lightened(0.45), 10)
	wl.position = Vector2(16, 462)
	wl.size = Vector2(CARD.x - 32, 58)
	_ignore(wl)
	b.add_child(wl)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.position = Vector2(0, 524)
	row.size = Vector2(CARD.x, 56)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var star := Star.new()
	star.custom_minimum_size = Vector2(46, 46)
	row.add_child(star)
	var sl := Glass.label(str(int(s.stars)), 44, Glass.GOLD, 10)
	_ignore(sl)
	row.add_child(sl)
	var when := Progress.played_words(_local(int(s.played)) if int(s.played) > 0 else 0, now)
	if when != "":
		var dl := Glass.label("  " + when, 36, Color(1, 1, 1, 0.8), 8, false)
		_ignore(dl)
		row.add_child(dl)
	b.add_child(row)
	b.add_child(_erase_button(i))
	return b

## the small round erase button in a filled card's top corner. It's a child of the card,
## so it's drawn on top and takes the tap itself: the card under it never gets pressed.
func _erase_button(i: int) -> Button:
	var d := Vector2(104, 104)
	var e := Button.new()
	e.name = "Erase"
	e.size = d
	e.custom_minimum_size = d
	e.position = Vector2(CARD.x - d.x - 18, 16)
	e.focus_mode = Control.FOCUS_NONE
	e.mouse_filter = Control.MOUSE_FILTER_STOP
	e.tooltip_text = "Erase this save"
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#C9384A") if st != "pressed" else Color("#A02A3A")
		if st == "hover": sb.bg_color = Color("#D94A5C")
		sb.border_color = Glass.INK
		sb.set_border_width_all(6)
		sb.set_corner_radius_all(int(d.x * 0.5))
		e.add_theme_stylebox_override(st, sb)
	var icon := TrashIcon.new()
	icon.size = d
	e.add_child(icon)
	e.pivot_offset = d * 0.5
	e.button_down.connect(func(): e.scale = Vector2.ONE * 0.9)
	e.button_up.connect(func(): e.scale = Vector2.ONE)
	e.pressed.connect(func(): _open_ask(i))
	return e

## "Erase this save?" over everything: NO is the big safe answer and has the focus.
func _open_ask(i: int) -> void:
	if _done or _ask:
		return
	Sound.sfx("warn")
	_ask_slot = i
	_ask_at = Time.get_ticks_msec() / 1000.0
	var info: Dictionary = Progress.slot_info(Progress.state)[i]
	var a := Control.new()
	a.name = "EraseAsk"
	a.size = Vector2(W, H)
	a.mouse_filter = Control.MOUSE_FILTER_STOP
	# a dim over the whole screen (past the page's edges); a tap on it means no
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.72)
	dim.position = Vector2(-W, -H)
	dim.size = Vector2(W * 3, H * 3)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_close_ask())
	a.add_child(dim)
	var box_size := Vector2(980, 560)
	var box := Control.new()
	box.size = box_size
	box.position = (Vector2(W, H) - box_size) * 0.5
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	var tint: Color = TINTS[i]
	box.add_child(Glass.frost(box_size, Color(tint.r, tint.g, tint.b, 0.30), 48.0))
	var rim := Panel.new()
	rim.size = box_size
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = tint.lightened(0.3)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(48)
	rim.add_theme_stylebox_override("panel", sb)
	box.add_child(rim)
	var q := Glass.label("Erase this save?", 84, Glass.GOLD, 18)
	q.position = Vector2(0, 50)
	q.size = Vector2(box_size.x, 110)
	_ignore(q)
	box.add_child(q)
	var hero := str(info.get("hero", ""))
	var who := "SLOT %d" % (i + 1)
	if hero != "":
		who += "  " + Roster.display_name(hero).to_upper()
	var w := Glass.label(who, 48, Color.WHITE, 12)
	w.position = Vector2(30, 170)
	w.size = Vector2(box_size.x - 60, 70)
	w.clip_text = true
	_ignore(w)
	box.add_child(w)
	var warn := Glass.label("Its board and stars will be gone.", 38, Color(1, 1, 1, 0.85), 8, false)
	warn.position = Vector2(30, 248)
	warn.size = Vector2(box_size.x - 60, 60)
	_ignore(warn)
	box.add_child(warn)
	var no := Glass.pill("NO", Color("#2E9E44"), Vector2(380, 132), 60)
	no.name = "No"
	no.position = Vector2(box_size.x * 0.5 + 30, 360)
	no.pressed.connect(_close_ask)
	box.add_child(no)
	var yes := Glass.pill("YES, ERASE", Color("#C9384A"), Vector2(380, 132), 46)
	yes.name = "Yes"
	yes.position = Vector2(box_size.x * 0.5 - 30 - 380, 360)
	yes.pressed.connect(_erase_yes)
	box.add_child(yes)
	a.add_child(box)
	_root.add_child(a)
	_ask = a
	box.pivot_offset = box_size * 0.5
	box.scale = Vector2.ONE * 0.85
	a.modulate.a = 0.0
	var tw := a.create_tween().set_parallel(true)
	tw.tween_property(a, "modulate:a", 1.0, 0.15)
	tw.tween_property(box, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	no.grab_focus.call_deferred()

## No (or a tap outside, BACK, Escape): the box goes, nothing changes.
func _close_ask() -> void:
	if _ask == null:
		return
	Sound.sfx("tap")
	_ask.queue_free()
	_ask = null
	_ask_slot = -1

## Yes: clear the slot, save, and show it as NEW GAME. Waits out a double tap.
func _erase_yes() -> void:
	if _ask == null or _ask_slot < 0:
		return
	if Time.get_ticks_msec() / 1000.0 - _ask_at < YES_DELAY:
		return
	var i := _ask_slot
	Progress.clear_slot(Progress.state, i)
	Progress.save_game()
	Sound.sfx("pop")
	_ask.queue_free()
	_ask = null
	_ask_slot = -1
	var old: Control = _cards[i]
	var c := _card(i, Progress.slot_info(Progress.state)[i], _local(int(Time.get_unix_time_from_system())))
	c.position = old.position
	_root.add_child(c)
	_root.move_child(c, old.get_index())
	_cards[i] = c
	old.queue_free()
	_pop(c, 0.0)

func _unhandled_input(ev: InputEvent) -> void:
	if _ask and ev.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_ask()

func _ignore(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _pop(c: Control, delay: float) -> void:
	c.pivot_offset = CARD * 0.5
	c.scale = Vector2.ONE * 0.6
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.2)

func _pick(i: int) -> void:
	if _done or _ask:
		return
	_done = true
	Sound.sfx("select" if i >= 0 else "tap")
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.2)
	await tw.finished
	chosen.emit(i)
	queue_free()

## a big drawn "+" for an empty slot
class Plus extends Control:
	var col := Color.WHITE
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		draw_circle(c, r, Color(0.06, 0.04, 0.12, 0.55))
		draw_arc(c, r - 4, 0, TAU, 64, col, 8.0, true)
		var a := r * 0.5
		draw_line(c - Vector2(a, 0), c + Vector2(a, 0), Glass.INK, 34.0)
		draw_line(c - Vector2(0, a), c + Vector2(0, a), Glass.INK, 34.0)
		draw_line(c - Vector2(a - 4, 0), c + Vector2(a - 4, 0), col, 22.0)
		draw_line(c - Vector2(0, a - 4), c + Vector2(0, a - 4), col, 22.0)

## a drawn trash can for the erase button
class TrashIcon extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var u := minf(size.x, size.y) / 100.0
		var c := size * 0.5
		var white := Color.WHITE
		# lid and handle
		draw_rect(Rect2(c + Vector2(-26, -26) * u, Vector2(52, 8) * u), white)
		draw_rect(Rect2(c + Vector2(-9, -33) * u, Vector2(18, 8) * u), white)
		# can, slightly narrower at the bottom
		var can := PackedVector2Array([c + Vector2(-21, -14) * u, c + Vector2(21, -14) * u,
			c + Vector2(17, 30) * u, c + Vector2(-17, 30) * u])
		draw_colored_polygon(can, white)
		for x in [-9.0, 0.0, 9.0]:
			draw_line(c + Vector2(x, -7) * u, c + Vector2(x * 0.85, 23) * u, Color("#C9384A"), 4.0 * u)

## a small drawn star (the game font has no star glyph)
class Star extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var pts := PackedVector2Array()
		for k in 10:
			var r := (minf(size.x, size.y) * 0.5) * (1.0 if k % 2 == 0 else 0.45)
			var a := -PI * 0.5 + k * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, Color("#FFC914"))
		pts.append(pts[0])
		draw_polyline(pts, Glass.INK, 4.0, true)
