# Gear up: Choose Armor -> Choose Moves -> Battle, like picking a kart and its
# parts. The toy turns on the plinth on the left; on the right its level, an armor
# row and one row per move slot. Locked things show a padlock and the toy level
# that opens them. A short grown-up caption says what the last pick does.
# Every pick saves at once. Matches src/ui/gear-ui.js showGear.
extends Node

const SLOT_COLOR := {"quick": Color("#F46036"), "power": Color("#FFC914"), "guard": Color("#4EA8DE"), "special": Color("#A8EE8C")}

var hero := "rex"
var mode := ""
var preview := false
var demo_level := 0   # test view only: pretend the toy is this level and save nothing
var rec := {}
var u := {}
var kit := {}
var stage: ToyStage
var ui: CanvasLayer
var armor_box: HBoxContainer
var move_box: VBoxContainer
var caption: Label
var form_box: HBoxContainer
const FORM_NAMES := ["BASE", "SPARK", "GOLD", "CROWN"]   # the Forge-Up stages (board_core/progress.gd)

func setup(args: Dictionary) -> void:
	hero = String(args.get("hero", "rex"))
	mode = String(args.get("mode", ""))
	preview = bool(args.get("preview", false))
	demo_level = int(args.get("demo_level", 0))

func _ready() -> void:
	var toys: Dictionary = Save.data.get("toys", {}) if Save.data.get("toys") is Dictionary else {}
	rec = toys.get(hero, {}) if toys.get(hero) is Dictionary else {}
	if demo_level > 0:
		rec = {"xp": TFGear.toy_xp_for_level(demo_level), "level": demo_level}
	u = TFGear.unlocks(rec)
	kit = TFGear.normalize_kit(rec.get("kit"), rec)
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	stage = ToyStage.mount(self)
	stage.cam.position = Vector3(1.9, 1.55, 6.6)
	stage.cam.look_at(Vector3(1.9, 1.0, 0), Vector3.UP)
	stage.show_toy(hero)
	ui = CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)

	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", Glass.panel())
	panel.position = Vector2(900, 40)
	panel.size = Vector2(980, 860)
	ui.add_child(panel)
	var def: Dictionary = Data.char_def(hero)
	var title := Glass.label(String(def.get("name", hero)).to_upper(), 58, Glass.GOLD, 16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.position = Vector2(950, 60)
	title.size = Vector2(560, 80)
	ui.add_child(title)
	_level_badge(Vector2(1530, 66))

	# unlocked looks (only once an evolution is open), beside the ARMOR heading
	form_box = HBoxContainer.new()
	form_box.add_theme_constant_override("separation", 8)
	form_box.position = Vector2(1440, 146)
	ui.add_child(form_box)
	_heading("ARMOR", "armor", Vector2(950, 160))
	armor_box = HBoxContainer.new()
	armor_box.add_theme_constant_override("separation", 16)
	armor_box.position = Vector2(950, 220)
	ui.add_child(armor_box)
	_heading("MOVES", "fist", Vector2(950, 382))
	move_box = VBoxContainer.new()
	move_box.add_theme_constant_override("separation", 10)
	move_box.position = Vector2(950, 436)
	ui.add_child(move_box)
	caption = Glass.label("", 30, Color.WHITE, 8, false)
	caption.position = Vector2(950, 808)
	caption.size = Vector2(880, 50)
	ui.add_child(caption)
	var nxt = TFGear.next_unlock(rec)
	if nxt != null:
		var t := Glass.label("Level %d: %s" % [int(nxt.level), String(nxt.name if nxt.name != null else "").capitalize()], 26, Color("#FFE7A0"), 6, false)
		t.position = Vector2(950, 856)
		t.size = Vector2(880, 40)
		ui.add_child(t)

	var backb := Glass.pill("BACK", Color("#6A6F86"), Vector2(220, 100), 40)
	backb.position = Vector2(40, 30)
	backb.pressed.connect(func(): Sound.sfx("tap"); _back())
	ui.add_child(backb)
	var go := Glass.pill("DONE" if preview else "FIGHT!", Color("#2E9E44"), Vector2(380, 120), 64)
	go.position = Vector2(960 - 190 - 330, 1080 - 150)
	go.pressed.connect(_go)
	ui.add_child(go)
	go.grab_focus.call_deferred()
	_redraw()
	Sound.music("title")
	Sound.say("Gear up!")

func _heading(t: String, icon: String, at: Vector2) -> void:
	var ic := TextureRect.new()
	ic.texture = _icon(icon)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = at
	ic.size = Vector2(50, 50)
	ui.add_child(ic)
	var l := Glass.label(t, 36, Glass.GOLD, 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.position = at + Vector2(64, -4)
	l.size = Vector2(400, 58)
	ui.add_child(l)

func _level_badge(at: Vector2) -> void:
	var prog: Dictionary = TFGear.toy_progress(rec.get("xp", 0))
	var lvl: int = max(int(prog.get("level", 1)), int(u.level))
	var coin := Panel.new()
	coin.add_theme_stylebox_override("panel", Glass.panel(Color("#2E7FD0"), 36, Glass.INK))
	coin.position = at
	coin.size = Vector2(72, 72)
	ui.add_child(coin)
	var n := Glass.label(str(lvl), 38, Color.WHITE, 10)
	n.size = coin.size
	coin.add_child(n)
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", Glass.panel(Color(0.08, 0.06, 0.13, 0.9), 14, Glass.INK))
	bar.position = at + Vector2(86, 20)
	bar.size = Vector2(220, 32)
	ui.add_child(bar)
	var need := float(prog.get("needed", 0))
	var frac := 1.0 if need <= 0.0 else clampf(float(prog.get("into", 0)) / need, 0.0, 1.0)
	var fill := ColorRect.new()
	fill.color = Color("#5FE3FF")
	fill.position = at + Vector2(92, 26)
	fill.size = Vector2(208 * frac, 20)
	ui.add_child(fill)

func _redraw() -> void:
	# the toy on the plinth wears its armor colour ring and evolution gems
	stage.set_look(TFGear.kit_chars(Data.characters, hero, kit, rec).get(hero, {}))
	for c in armor_box.get_children():
		c.queue_free()
	for c in move_box.get_children():
		c.queue_free()
	for c in form_box.get_children():
		c.queue_free()
	if u.forms.size() > 1:
		var cur: int = int(kit.form) if kit.get("form") != null else int(u.evolution.tier)
		for tier in u.forms:
			# big enough for a small finger on a phone (about 45 x 27 points)
			var f := Glass.pill(FORM_NAMES[int(tier)], Color("#7A4FD0") if int(tier) > 0 else Color("#6A6F86"), Vector2(120, 72), 26)
			if int(tier) == cur:
				_gold_border(f)
			f.pressed.connect(_pick_form.bind(int(tier)))
			form_box.add_child(f)
	# keep the look tabs right-aligned inside the panel, however many are open
	form_box.position.x = 1856 - (u.forms.size() * 120 + (u.forms.size() - 1) * 8) if u.forms.size() > 1 else 1440
	for id in TFGear.ARMOR_ORDER:
		var a: Dictionary = TFGear.ARMORS[id]
		var open: bool = u.armors.has(id)
		var on: bool = kit.armor == id
		var col := Color(a.color) if a.color != null else TFLook.color(hero)
		var b := _tile(a.name if open else "LV %d" % int(a.level), a.icon if open else "lock", col if open else Color(0.3, 0.28, 0.38), on, Vector2(170, 150))
		b.pressed.connect(_pick_armor.bind(id))
		armor_box.add_child(b)
	for slot in TFGear.SLOT_ORDER:
		var own := {}
		for m in Data.char_def(hero).get("moves", []):
			if m.get("slot") == slot:
				own = m
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		move_box.add_child(row)
		var ic := TextureRect.new()
		ic.texture = _icon(String(own.get("icon", "fist")))
		ic.custom_minimum_size = Vector2(70, 84)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		# the open styles, plus the next locked one as a teaser
		var shown_locked := false
		for sid in TFGear.STYLES[slot]:
			var st: Dictionary = TFGear.STYLES[slot][sid]
			var open: bool = u.styles[slot].has(sid)
			if not open:
				if shown_locked:
					continue
				shown_locked = true
			var label := String(own.get("name", slot)) if sid == "signature" else String(st.tag)
			var col: Color = Color(own.get("color")) if own.get("color") is String else SLOT_COLOR[slot]
			var chip := Glass.pill(label.to_upper() if open else "LV %d" % int(st.level), col.darkened(0.35) if open else Color(0.3, 0.28, 0.38), Vector2(250, 84), 26)
			chip.clip_text = true
			if kit.moves[slot] == sid:
				_gold_border(chip)
			chip.pressed.connect(_pick_move.bind(slot, sid))
			row.add_child(chip)

func _tile(text: String, icon: String, col: Color, on: bool, sz: Vector2) -> Button:
	var b := Glass.pill("", col.darkened(0.2), sz, 10)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb = b.get_theme_stylebox(st)
		if sb is StyleBoxFlat:
			(sb as StyleBoxFlat).set_corner_radius_all(28)
	if on:
		_gold_border(b)
	var ic := TextureRect.new()
	ic.texture = _icon(icon)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(sz.x * 0.25, 14)
	ic.size = Vector2(sz.x * 0.5, sz.y * 0.5)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	var l := Glass.label(text, 26, Color.WHITE, 8)
	l.position = Vector2(0, sz.y * 0.62)
	l.size = Vector2(sz.x, sz.y * 0.32)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	return b

func _gold_border(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := b.get_theme_stylebox(st).duplicate() as StyleBoxFlat
		sb.border_color = Glass.GOLD
		sb.set_border_width_all(9)
		b.add_theme_stylebox_override(st, sb)

func _pick_armor(id: String) -> void:
	var a: Dictionary = TFGear.ARMORS[id]
	if not u.armors.has(id):
		Sound.sfx("tap")
		caption.text = "%s armor opens at toy level %d" % [a.name, int(a.level)]
		return
	kit["armor"] = id
	Sound.sfx("select")
	caption.text = a.says
	_changed()

func _pick_move(slot: String, sid: String) -> void:
	var st: Dictionary = TFGear.STYLES[slot][sid]
	if not u.styles[slot].has(sid):
		Sound.sfx("tap")
		caption.text = "%s opens at toy level %d" % [String(st.tag), int(st.level)]
		return
	kit.moves[slot] = sid
	Sound.sfx("select")
	caption.text = st.says
	_changed()

func _pick_form(tier: int) -> void:
	var newest := tier == int(u.evolution.tier)
	kit["form"] = null if newest else tier
	Sound.sfx("select")
	var nm := String(FORM_NAMES[tier]).capitalize()
	caption.text = "Shows the %s look" % nm
	Sound.say(nm)
	if demo_level <= 0:
		# the board's token wears the same look as the fights
		Progress.toy_rec(Progress.state, hero)["form"] = -1 if newest else tier
		Progress.save_game()
	_changed()

func _changed() -> void:
	if demo_level > 0:
		rec["kit"] = kit.duplicate(true)
		_redraw()
		stage.hop()
		return
	var toys: Dictionary = Save.data.get("toys", {}) if Save.data.get("toys") is Dictionary else {}
	var r: Dictionary = toys.get(hero, {"xp": 0, "level": 1}).duplicate()
	r["kit"] = kit.duplicate(true)
	toys[hero] = r
	Save.data["toys"] = toys
	Save.write()
	rec = r
	_redraw()
	stage.hop()

# Back to where the gear-up was opened from: the toy box, or the toy pick.
func _back() -> void:
	if mode == "gallery":
		Game.goto("gallery", {"hero": hero})
	else:
		Game.goto("toy_pick", {"mode": mode})

func _go() -> void:
	Sound.sfx("powerUp")
	if preview:
		_back()
	else:
		Game.go_with_toy(hero, mode)

static func _icon(name: String) -> Texture2D:
	var p := "res://ui/icons/%s.svg" % name
	return load(p) if ResourceLoader.exists(p) else load("res://ui/icons/fist.svg")
