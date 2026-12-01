# Toy box: one toy at a time, centre stage on its plinth, in its armor colour
# ring and evolution gems. Drag on the stage to spin it, the big arrows switch
# toys, the four move buttons show off its moves, and the armor button opens its
# gear (to look and change, no fight). Matches src/ui/modes-ui.js showGallery and
# src/main.js goGallery / galleryMove.
extends Node

const SLOT_COLOR := {"quick": Color("#F46036"), "power": Color("#FFC914"), "guard": Color("#4EA8DE"), "special": Color("#A8EE8C")}

var roster: Array = []
var index := 0
var stage: ToyStage
var ui: CanvasLayer
var name_label: Label
var move_box: HBoxContainer
var busy := false
var _drag_x = null
var _def := {}

func setup(args: Dictionary) -> void:
	var start := String(args.get("hero", ""))
	roster = Data.roster.duplicate()
	if start == "":
		# toy pick saves the last toy as lastToy; older saves may still have lastHero
		var last = Save.data.get("progress", {}).get("lastHero")
		if not (last is String) or String(last) == "":
			last = Save.data.get("lastToy", "")
		start = String(last) if last is String else ""
	index = max(0, roster.find(start))

func _ready() -> void:
	if roster.is_empty():
		roster = Data.roster.duplicate()
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	stage = ToyStage.mount(self)
	# toy and plinth sit high enough that the move buttons don't cover its feet
	stage.cam.position = Vector3(0, 1.2, 6.3)
	stage.cam.look_at(Vector3(0, 0.62, 0), Vector3.UP)
	ui = CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)

	# drag anywhere on the open stage to spin the toy
	var spin := Control.new()
	spin.position = Vector2(300, 150)
	spin.size = Vector2(1320, 640)
	spin.mouse_filter = Control.MOUSE_FILTER_STOP
	spin.gui_input.connect(_on_spin_input)
	ui.add_child(spin)

	var head := Glass.label("TOY BOX", 44, Color.WHITE, 12)
	head.position = Vector2(0, 26)
	head.size = Vector2(1920, 60)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(head)
	name_label = Glass.label("", 72, Glass.GOLD, 18)
	name_label.position = Vector2(360, 80)
	name_label.size = Vector2(1200, 100)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(name_label)

	var prev := _arrow("arrowL", Vector2(70, 380))
	prev.pressed.connect(func(): _step(-1))
	ui.add_child(prev)
	var next := _arrow("arrowR", Vector2(1920 - 70 - 200, 380))
	next.pressed.connect(func(): _step(1))
	ui.add_child(next)

	move_box = HBoxContainer.new()
	move_box.add_theme_constant_override("separation", 26)
	move_box.alignment = BoxContainer.ALIGNMENT_CENTER
	move_box.position = Vector2(160, 850)
	move_box.size = Vector2(1600, 200)
	ui.add_child(move_box)

	var home := Glass.pill("BACK", Color("#6A6F86"), Vector2(220, 100), 40)
	home.position = Vector2(40, 30)
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("modes"))
	ui.add_child(home)
	var gear := Glass.pill("", Color("#7A4FD0"), Vector2(130, 120), 10)
	gear.position = Vector2(1920 - 40 - 130, 24)
	gear.tooltip_text = "Armor and moves"
	var gi := TextureRect.new()
	gi.texture = _icon("armor")
	gi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gi.position = Vector2(25, 20)
	gi.size = Vector2(80, 80)
	gi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear.add_child(gi)
	gear.pressed.connect(func():
		Sound.sfx("select")
		Game.goto("gear", {"hero": roster[index], "mode": "gallery", "preview": true}))
	ui.add_child(gear)
	next.grab_focus.call_deferred()
	Sound.music("title")
	_show()

func _toy_rec(id: String) -> Dictionary:
	var toys = Save.data.get("toys", {})
	if toys is Dictionary and toys.get(id) is Dictionary:
		return toys[id]
	return {}

func kitted(id: String) -> Dictionary:
	var rec := _toy_rec(id)
	return TFGear.kit_chars(Data.characters, id, TFGear.normalize_kit(rec.get("kit"), rec), rec).get(id, Data.char_def(id))

func _show() -> void:
	var id: String = roster[index]
	_def = kitted(id)
	name_label.text = String(_def.get("name", id)).to_upper()
	stage.spin = true
	stage.show_toy(id, _def)
	_reset_pose()
	busy = false
	for c in move_box.get_children():
		c.queue_free()
	for m in _def.get("moves", []):
		move_box.add_child(_move_button(m))
	Sound.sfx("select")
	Sound.say(String(_def.get("name", id)))

func _step(d: int) -> void:
	if roster.is_empty():
		return
	index = (index + d + roster.size()) % roster.size()
	Sound.sfx("tap")
	_show()

func _on_spin_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag_x = e.position.x if e.pressed else null
	elif e is InputEventScreenTouch:
		_drag_x = e.position.x if e.pressed else null
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and _drag_x != null:
		stage.turn((e.position.x - float(_drag_x)) / 120.0)
		_drag_x = e.position.x

func _arrow(icon: String, at: Vector2) -> Button:
	var b := Glass.pill("", Color("#2E7FD0"), Vector2(200, 200), 10)
	b.position = at
	b.size = Vector2(200, 200)
	var ic := TextureRect.new()
	ic.texture = _icon(icon)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(40, 40)
	ic.size = Vector2(120, 120)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	return b

# A move button: its icon over its name, in the move's own colour.
func _move_button(m: Dictionary) -> Button:
	var slot := String(m.get("slot", "quick"))
	var col: Color = Color(String(m.get("color", ""))) if m.get("color") is String else SLOT_COLOR.get(slot, Color("#F46036"))
	var b := Glass.pill("", col.darkened(0.15), Vector2(360, 180), 10)
	b.custom_minimum_size = Vector2(360, 180)
	var ic := TextureRect.new()
	ic.texture = _icon(String(m.get("icon", "fist")))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(130, 14)
	ic.size = Vector2(100, 100)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	var t := Glass.label(String(m.get("name", "")).to_upper(), 30, Color.WHITE, 8)
	t.position = Vector2(10, 116)
	t.size = Vector2(340, 64)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_constant_override("line_spacing", -8)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	b.pressed.connect(func(): show_move(m))
	return b

func _reset_pose() -> void:
	stage.ex_x = 0.0
	stage.ex_arm = 0.0
	stage.ex_lean = 0.0
	stage.ex_jaw = 0.0
	stage.ex_spin = 0.0
	stage.ex_glow = 0.0
	stage.show_shield(false)

## Show off one move on the plinth (src/main.js galleryMove): a guard puts up
## its bubble, a special charges up and bursts, the others lunge and hit.
func show_move(m: Dictionary) -> void:
	if busy or not stage.fighter:
		return
	busy = true
	var slot := String(m.get("slot", "quick"))
	var col: Color = Color(String(m.get("color", ""))) if m.get("color") is String else SLOT_COLOR.get(slot, Color.WHITE)
	var shown: String = roster[index]
	Sound.say(String(m.get("name", "")))
	stage.spin = false
	if slot == "guard":
		Sound.sfx("block")
		stage.show_shield(true, col)
		var tw := create_tween()
		tw.tween_property(stage, "ex_lean", -0.12, 0.15)
		tw.tween_property(stage, "ex_arm", 1.2, 0.15)
		await get_tree().create_timer(0.9).timeout
		if roster[index] == shown:
			stage.show_shield(false)
	elif slot == "special":
		Sound.sfx("charge")
		stage.glow_color = col
		var tw := create_tween().set_parallel(true)
		tw.tween_property(stage, "ex_glow", 1.0, 0.7)
		tw.tween_property(stage, "ex_arm", 1.6, 0.7)
		tw.tween_property(stage, "ex_jaw", 0.35, 0.7)
		await tw.finished
		if roster[index] == shown:
			Sound.sfx("boom")
			_word(String(m.get("name", "")).to_upper() + "!", col, Vector2(960, 230), 64)
			_burst(Vector2(960, 470), [col, Color.WHITE, Glass.GOLD], 40)
			var tw2 := create_tween()
			tw2.tween_property(stage, "ex_spin", TAU, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			await get_tree().create_timer(1.0).timeout
	else:
		var power := slot == "power"
		var tw := create_tween().set_parallel(true)
		tw.tween_property(stage, "ex_lean", -0.25, 0.16)
		tw.tween_property(stage, "ex_arm", -1.4, 0.16)
		await tw.finished
		if roster[index] == shown:
			Sound.sfx("whoosh")
			var tw2 := create_tween().set_parallel(true)
			tw2.tween_property(stage, "ex_x", 0.6, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw2.tween_property(stage, "ex_lean", 0.35, 0.12)
			tw2.tween_property(stage, "ex_arm", 1.8, 0.12)
			await tw2.finished
			Sound.sfx("bigHit" if power else "hit")
			var w = m.get("word")
			_word(String(w) if w is String and w != "" else "POW!", col, Vector2(1180, 300), 70 if power else 56)
			_burst(Vector2(1120, 470), [col, Color.WHITE], 28 if power else 16)
			_shake(0.35 if power else 0.2)
			await get_tree().create_timer(0.2).timeout
	if roster[index] == shown and is_inside_tree():
		var back := create_tween().set_parallel(true)
		for k in ["ex_x", "ex_arm", "ex_lean", "ex_jaw", "ex_glow"]:
			back.tween_property(stage, k, 0.0, 0.32).set_trans(Tween.TRANS_SINE)
		await back.finished
		stage.ex_spin = 0.0
		stage.spin = true
		busy = false

func _word(text: String, col: Color, at: Vector2, size: int) -> void:
	var l := Glass.label(text, size, col, 16)
	l.size = Vector2(900, size * 1.6)
	l.position = at - l.size * 0.5
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2.ONE * 0.4
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * 1.1, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.1)
	tw.tween_interval(0.5)
	tw.parallel().tween_property(l, "position:y", l.position.y - 60, 0.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)

func _burst(at: Vector2, cols: Array, n: int) -> void:
	for i in n:
		var s := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = cols[i % cols.size()]
		sb.set_corner_radius_all(12)
		s.add_theme_stylebox_override("panel", sb)
		var r := randf_range(10, 22)
		s.size = Vector2(r, r)
		s.pivot_offset = s.size * 0.5
		s.position = at - s.size * 0.5
		s.rotation = randf() * TAU
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(s)
		var a := randf() * TAU
		var dist := randf_range(160, 380)
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "position", s.position + Vector2(cos(a), sin(a)) * dist, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "rotation", s.rotation + randf_range(-4, 4), 0.6)
		tw.tween_property(s, "modulate:a", 0.0, 0.6).set_delay(0.2)
		tw.chain().tween_callback(s.queue_free)

func _shake(amount: float) -> void:
	var cam := stage.cam
	var home := cam.position
	var tw := create_tween()
	for i in 6:
		tw.tween_property(cam, "position", home + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * amount * 0.25 * (1.0 - i / 6.0), 0.035)
	tw.tween_property(cam, "position", home, 0.05)

static func _icon(name: String) -> Texture2D:
	var p := "res://ui/icons/%s.svg" % name
	return load(p) if ResourceLoader.exists(p) else load("res://ui/icons/fist.svg")
