# HUD for the answer-is-the-attack fight (src/ui/strike-hud.js): health panels
# with carved names, the foe's charge meter, the combo chip, and the round glass
# move buttons. Early (3-5): Attack, Guard, Special with big icons and no words.
# Growing and Older add Jab and show the words.
class_name StrikeHud
extends CanvasLayer

signal action(slot: String)
signal pause_pressed

const WORD := {"power": "Attack", "quick": "Jab", "guard": "Guard", "special": "Special"}
const BAR_W := 700.0

var btn := {}
var bars := {}
var pathway := "early"
var meter_row: HBoxContainer
var meter_max := 3
var combo_chip: Label
var status_rows := {}
var banner: Label
var hand: Label
var actions_root: Control
var _hand_target := ""
var _t := 0.0
var fps_label: Label
var _left: Control        # hero side
var right_root: Control   # foe side, kept at the screen's right edge
var mid_root: Control     # banner and pause, kept centred

func build(hero_def: Dictionary, foe_def: Dictionary, slots: Array, p_pathway: String) -> void:
	pathway = p_pathway
	layer = 5
	_left = _root()
	right_root = _root()
	mid_root = _root()
	for side in ["hero", "foe"]:
		_panel(side, hero_def if side == "hero" else foe_def)
	# combo chip under the hero's bar
	combo_chip = Glass.label("", 40, Color("#FFE36A"), 12)
	combo_chip.position = Vector2(48, 168)
	combo_chip.size = Vector2(300, 56)
	combo_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	combo_chip.visible = false
	combo_chip.pivot_offset = Vector2(80, 28)
	_left.add_child(combo_chip)
	# foe charge meter under the foe's bar: flames light as wrong taps add up
	meter_row = HBoxContainer.new()
	meter_row.alignment = BoxContainer.ALIGNMENT_END
	meter_row.add_theme_constant_override("separation", 10)
	meter_row.position = Vector2(1920 - 48 - 400, 168)
	meter_row.size = Vector2(400, 60)
	right_root.add_child(meter_row)
	# buttons
	actions_root = Control.new()
	actions_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	actions_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(actions_root)
	var early := pathway == "early"
	var moves := {}
	for m in hero_def.get("moves", []):
		moves[m.get("slot", "")] = m
	var radius := {"power": 150.0 if early else 128.0, "special": 128.0 if early else 112.0, "guard": 128.0 if early else 112.0, "quick": 96.0}
	for s in ["power", "quick", "guard", "special"]:
		var b := StrikeButton.new()
		b.setup(s, moves.get(s, {"icon": "fist", "color": "#FFC914"}), radius[s] * 0.9, WORD[s], not early)
		b.pressed.connect(func(): action.emit(s))
		b.visible = s in slots
		actions_root.add_child(b)
		btn[s] = b
	_place_buttons()
	get_viewport().size_changed.connect(_place_buttons)
	actions_root.visible = false
	# pointing hand for the guided first fight
	hand = Glass.label("👆", 110, Color.WHITE, 0)
	var hp := "res://ui/icons/hand.svg"
	if ResourceLoader.exists(hp):
		hand.queue_free()
		var tr := TextureRect.new()
		tr.texture = load(hp)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.size = Vector2(130, 130)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		hand = null
		set_meta("hand_rect", tr)
		tr.visible = false
	# banner
	banner = Glass.label("", 120, Color.WHITE, 30)
	banner.position = Vector2(0, 300)
	banner.size = Vector2(1920, 160)
	banner.pivot_offset = Vector2(960, 80)
	banner.modulate.a = 0.0
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_root.add_child(banner)
	# pause
	var pause := TextureButton.new()
	var pp := "res://ui/icons/pause.svg"
	if ResourceLoader.exists(pp):
		pause.texture_normal = load(pp)
	pause.ignore_texture_size = true
	pause.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	pause.size = Vector2(96, 96)
	pause.position = Vector2(960 - 48, 30)
	pause.pressed.connect(func(): pause_pressed.emit())
	mid_root.add_child(pause)

func _root() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(1920, 1080)
	add_child(c)
	return c

func _place_buttons() -> void:
	# keep the buttons at the screen's bottom corners on wide phones too
	var vis := get_viewport().get_visible_rect()
	_left.position = vis.position
	right_root.position = Vector2(vis.end.x - 1920.0, vis.position.y)
	mid_root.position = Vector2(vis.position.x + (vis.size.x - 1920.0) * 0.5, vis.position.y)
	var L := vis.position.x + 40.0
	var R := vis.end.x - 40.0
	var B := vis.end.y - 30.0
	var p: StrikeButton = btn.power
	var sp: StrikeButton = btn.special
	var g: StrikeButton = btn.guard
	var q: StrikeButton = btn.quick
	p.position = Vector2(R - p.size.x, B - p.size.y)
	sp.position = Vector2(p.position.x - sp.size.x - 10.0, B - sp.size.y - p.size.y * 0.42)
	g.position = Vector2(L, B - g.size.y)
	q.position = Vector2(g.position.x + g.size.x + 10.0, B - q.size.y - g.size.y * 0.32)
	for b in btn.values():
		b.set_meta("base_y", b.position.y)

func _panel(side: String, def: Dictionary) -> void:
	var host: Control = right_root if side == "foe" else _left
	var x := 40.0 if side == "hero" else 1920.0 - 40.0 - BAR_W - 20.0
	var frame := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.12, 0.88)
	sb.border_color = Glass.GOLD
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(16)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 8
	frame.add_theme_stylebox_override("panel", sb)
	frame.position = Vector2(x, 36)
	frame.size = Vector2(BAR_W + 20, 56)
	host.add_child(frame)
	var lag := Panel.new()  # the white chunk that drains after a hit
	var ls := StyleBoxFlat.new()
	ls.bg_color = Color(1, 1, 1, 0.85)
	ls.set_corner_radius_all(10)
	lag.add_theme_stylebox_override("panel", ls)
	lag.position = Vector2(x + 10, 46)
	lag.size = Vector2(BAR_W, 36)
	host.add_child(lag)
	var fill := Panel.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.36, 0.9, 0.4)
	fs.set_corner_radius_all(10)
	fs.border_color = Color(1, 1, 1, 0.55)
	fs.border_width_top = 7
	fill.add_theme_stylebox_override("panel", fs)
	fill.position = Vector2(x + 10, 46)
	fill.size = Vector2(BAR_W, 36)
	host.add_child(fill)
	var name := Glass.label(String(def.get("name", "")).to_upper(), 46, Glass.GOLD, 16)
	name.position = Vector2(x + (0.0 if side == "hero" else BAR_W + 20 - 600), 98)
	name.size = Vector2(600, 64)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side == "hero" else HORIZONTAL_ALIGNMENT_RIGHT
	host.add_child(name)
	var st := HBoxContainer.new()
	st.add_theme_constant_override("separation", 8)
	st.position = Vector2(x + (360.0 if side == "hero" else 0.0), 100)
	st.size = Vector2(360, 60)
	st.alignment = BoxContainer.ALIGNMENT_BEGIN if side == "hero" else BoxContainer.ALIGNMENT_END
	host.add_child(st)
	status_rows[side] = st
	bars[side] = {"fill": fill, "lag": lag, "style": fs, "x": x + 10, "side": side}

func set_hp(side: String, hp: float, maxhp: float, instant := false) -> void:
	var b: Dictionary = bars[side]
	var k: float = clamp(hp / max(1.0, maxhp), 0.0, 1.0)
	var w := BAR_W * k
	var right := side == "foe"
	var col := Color(0.36, 0.9, 0.4) if k > 0.5 else (Color(1.0, 0.82, 0.15) if k > 0.25 else Color(0.95, 0.25, 0.2))
	var fill: Panel = b.fill
	var lag: Panel = b.lag
	if instant:
		fill.size.x = w
		lag.size.x = w
		if right:
			fill.position.x = b.x + BAR_W - w
			lag.position.x = fill.position.x
		(b.style as StyleBoxFlat).bg_color = col
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(fill, "size:x", w, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if right:
		tw.tween_property(fill, "position:x", b.x + BAR_W - w, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(lag, "size:x", w, 0.6).set_delay(0.35).set_trans(Tween.TRANS_CUBIC)
	if right:
		tw2.tween_property(lag, "position:x", b.x + BAR_W - w, 0.6).set_delay(0.35).set_trans(Tween.TRANS_CUBIC)
	(b.style as StyleBoxFlat).bg_color = Color.WHITE
	create_tween().tween_property(b.style, "bg_color", col, 0.3)

func set_energy(e: int, cost: int) -> void:
	var sp: StrikeButton = btn.special
	sp.pips_max = cost
	sp.pips = min(e, cost)
	sp.queue_redraw()

func set_meter(m: Dictionary) -> void:
	var mx := int(m.get("max", 3))
	var n := int(m.get("meter", 0))
	if meter_row.get_child_count() != mx:
		for c in meter_row.get_children():
			c.queue_free()
		for i in mx:
			var f := TextureRect.new()
			var fp := "res://ui/icons/fire.svg"
			if ResourceLoader.exists(fp):
				f.texture = load(fp)
			f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			f.custom_minimum_size = Vector2(56, 56)
			f.pivot_offset = Vector2(28, 28)
			meter_row.add_child(f)
	for i in meter_row.get_child_count():
		var f: TextureRect = meter_row.get_child(i)
		var lit := i < n
		var was: bool = f.get_meta("lit", false)
		f.modulate = Color.WHITE if lit else Color(0.25, 0.22, 0.32, 0.8)
		if lit and not was:
			f.scale = Vector2.ONE * 1.6
			create_tween().tween_property(f, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		f.set_meta("lit", lit)
	meter_row.set_meta("windup", bool(m.get("windup", false)))

func set_status(side: String, st: Dictionary) -> void:
	var row: HBoxContainer = status_rows[side]
	for c in row.get_children():
		c.queue_free()
	for k in ["shield", "dizzy", "charged", "braced"]:
		if st.get(k, false):
			var icon: String = {"shield": "shield", "dizzy": "dizzy", "charged": "fire", "braced": "ward"}[k]
			var p := "res://ui/icons/%s.svg" % icon
			var tr := TextureRect.new()
			if ResourceLoader.exists(p):
				tr.texture = load(p)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.custom_minimum_size = Vector2(54, 54)
			row.add_child(tr)

func set_combo(streak: int, pulse := false) -> void:
	combo_chip.visible = streak >= 2
	if streak < 2:
		return
	combo_chip.text = "Combo x%d" % streak
	if pulse:
		combo_chip.scale = Vector2.ONE * 1.5
		create_tween().tween_property(combo_chip, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func set_next_attack(move: Dictionary) -> void:
	var b: StrikeButton = btn.power
	if b.get_meta("move", "") == move.get("name", ""):
		return
	var first: bool = not b.has_meta("move")
	b.set_meta("move", move.get("name", ""))
	b.set_move(move, not first)

func show_actions(on: bool, opts := {}) -> void:
	actions_root.visible = on
	for s in btn:
		var b: StrikeButton = btn[s]
		b.locked = on and opts.get("locked", {}).get(s, false)
		b.suggest = on and ((s == "guard" and opts.get("suggest_guard", false)) or (s == "special" and opts.get("break_it", false)))
		b.ready_ring = on and s == "special" and opts.get("special_ready", false)
		b.break_it = on and s == "special" and opts.get("break_it", false)
		b.disabled = not on
		b.queue_redraw()
	if on:
		for b in btn.values():
			b.scale = Vector2.ONE * 0.6
			create_tween().tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func nudge(slot: String) -> void:
	var b: StrikeButton = btn[slot]
	var x := b.position.x
	var tw := create_tween()
	for i in 3:
		tw.tween_property(b, "position:x", x + 14.0, 0.04)
		tw.tween_property(b, "position:x", x - 14.0, 0.04)
	tw.tween_property(b, "position:x", x, 0.04)

func point_at(slot: String) -> void:
	_hand_target = slot
	if has_meta("hand_rect"):
		(get_meta("hand_rect") as TextureRect).visible = slot != ""

func show_banner(text: String, col := Color.WHITE, hold := 1.2) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", col)
	banner.scale = Vector2(0.3, 0.3)
	banner.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(banner, "scale", Vector2(1.12, 1.12), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.1)
	if hold > 0.0:
		tw.tween_interval(hold)
		tw.tween_property(banner, "modulate:a", 0.0, 0.3)

func _process(dt: float) -> void:
	_t += dt
	if _hand_target != "" and has_meta("hand_rect") and btn.has(_hand_target):
		var tr: TextureRect = get_meta("hand_rect")
		var b: StrikeButton = btn[_hand_target]
		var c := b.position + Vector2(b.size.x * 0.5, b.radius + 8.0)
		tr.position = c + Vector2(-20, 30 + sin(_t * 6.0) * 18.0)
	if meter_row.get_meta("windup", false):
		meter_row.modulate = Color(1, 1, 1).lerp(Color(1.6, 0.6, 0.4), 0.5 + 0.5 * sin(_t * 10.0))
	else:
		meter_row.modulate = Color.WHITE

func button_center(slot: String) -> Vector2:
	var b: StrikeButton = btn[slot]
	return b.position + Vector2(b.size.x * 0.5, b.radius + 8.0)
