# Grown-up settings (behind the grown-up check, scenes/grownup/gate.gd): learning
# pathway, learning on or off, how learning-off plays, daily play time, all toys
# open, voice and volumes, calm motion, the fps readout, and a reset that needs its own hold.
# Every change saves at once. The quick setup and more-time screens
# (scenes/grownup/) reuse its frame and rows.
extends Node

var box: VBoxContainer
var scroll: ScrollContainer

const PATHWAY_NAMES := {"early": "Early (3-5)", "growing": "Growing (5-7)", "older": "Older (8-10)"}
const LIMIT_NAMES := {0: "Off", 15: "15", 30: "30", 45: "45", 60: "60"}
const PlayTime := preload("res://core/play_time.gd")

func _ready() -> void:
	var ui := _frame("Grown-up settings")
	_players_row()
	_choice("Learning level", "pathway", ["early", "growing", "older"], PATHWAY_NAMES)
	_report_row()
	_toggle("Learning questions", "learning", true, "Off: a fair battle with a cheer or timing tap instead of questions")
	_toggle("Timing ring when learning is off (6+)", "offTiming", true, "")
	_toggle("Read questions aloud", "readAloud", true, "")
	_toggle("Slower voice", "voiceSlow", false, "")
	_daily_row()
	_toggle("All toys open", "allToysOpen", false, "Every toy can be picked, even ones not won yet")
	_slider("Music", "music", 0.6)
	_slider("Sound effects", "sfx", 0.9)
	_slider("Voice", "voice", 1.0)
	_toggle("Calm motion (less shake and flash)", "reducedMotion", false, "")
	_toggle("Show frame rate", "showFps", false, "")
	_reset_row()
	var done := Glass.pill("DONE", Color("#2E9E44"), Vector2(360, 120), 56)
	done.position = Vector2(960 - 180, 1080 - 150)
	done.pressed.connect(func(): Sound.sfx("select"); Game.goto("title"))
	ui.add_child(done)

func _row(text: String) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 24)
	var l := Glass.label(text, 40, Color.WHITE, 8, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(620, 80)
	r.add_child(l)
	box.add_child(r)
	return r

func _choice(text: String, key: String, values: Array, names: Dictionary, size := Vector2(240, 80)) -> void:
	var r := _row(text)
	var group := ButtonGroup.new()
	for v in values:
		var b := Glass.pill(str(names.get(v, v)), Color("#4E5BD8"), size, 30)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = Save.setting(key, values[0]) == v
		var on := b.get_theme_stylebox("pressed").duplicate() as StyleBoxFlat
		on.bg_color = Glass.GOLD.darkened(0.1)
		b.add_theme_stylebox_override("pressed", on)
		b.toggled.connect(func(p):
			if not p:
				return
			if key == "pathway":
				Save.update_profile(Save.slot, {"pathway": v})   # the player's card keeps it too
			else:
				Save.set_setting(key, v)
			Sound.sfx("select"))
		r.add_child(b)

# Players: each one's name (tap to edit), the one playing now in gold, and an
# Add button for an open slot. Settings below are for the player playing now.
func _players_row() -> void:
	var r := _row("Players")
	for c in Save.profiles():
		var b: Button
		if c.empty:
			b = Glass.pill("+ ADD", Color("#3B5C8C"), Vector2(240, 80), 30)
		else:
			b = Glass.pill(String(c.name).to_upper(), Glass.GOLD.darkened(0.15) if c.active else Color("#4E5BD8"), Vector2(240, 80), 28)
			b.clip_text = true
		b.pressed.connect(func(): Sound.sfx("select"); Game.goto("profile_edit", {"slot": c.slot, "back": "settings"}))
		r.add_child(b)

func _toggle(text: String, key: String, def: bool, note: String) -> void:
	var r := _row(text)
	var c := Glass.switch(bool(Save.setting(key, def)), func(p): Save.set_setting(key, p); Sound.sfx("select"))
	r.add_child(c)
	if note != "":
		var n := Glass.label(note, 24, Color(1, 1, 1, 0.65), 4, false)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(500, 60)
		r.add_child(n)

func _slider(text: String, key: String, def: float) -> void:
	var r := _row(text)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(Save.setting(key, def))
	s.custom_minimum_size = Vector2(600, 80)
	s.value_changed.connect(func(v):
		Save.data["settings"][key] = v   # live while the finger moves; written once on release
		Sound.apply_volumes())
	r.add_child(s)
	# On a phone a thumb scrolling the list used to land on a slider and change
	# the volume (the slider grabs the press). The slider now ignores the finger,
	# and this pad decides: sideways moves the slider, up/down scrolls the list,
	# a plain tap sets the level where it lands. Nov 29 QA.
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad := Control.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_STOP
	s.add_child(pad)
	var st := {"down": false, "mode": "", "start": Vector2.ZERO, "scroll0": 0}
	pad.gui_input.connect(func(e): _slider_pad(e, s, pad, key, st))

const SLIDE_DEADZONE := 24.0   # page px (about 11 screen px on a phone)

func _slider_pad(e: InputEvent, s: HSlider, pad: Control, key: String, st: Dictionary) -> void:
	var at := pad.get_global_mouse_position()   # page coords: steady while the list scrolls
	var set_at := func():
		var r := pad.get_global_rect()
		s.value = clampf((at.x - r.position.x) / maxf(1.0, r.size.x), 0.0, 1.0) * s.max_value
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			st.down = true
			st.mode = ""
			st.start = at
			st.scroll0 = scroll.scroll_vertical
		elif st.down:
			st.down = false
			if st.mode == "":
				set_at.call()
			if st.mode != "v":
				Save.set_setting(key, s.value)
				Sound.sfx("select")
		pad.accept_event()
	elif e is InputEventMouseMotion and st.down:
		var d: Vector2 = at - st.start
		if st.mode == "":
			if absf(d.x) > SLIDE_DEADZONE and absf(d.x) > absf(d.y):
				st.mode = "h"
			elif absf(d.y) > SLIDE_DEADZONE:
				st.mode = "v"
		if st.mode == "h":
			set_at.call()
		elif st.mode == "v":
			scroll.scroll_vertical = int(st.scroll0 - d.y)
		pad.accept_event()

func _report_row() -> void:
	var r := _row("How learning is going")
	var b := Glass.pill("LEARNING REPORT", Color("#4E5BD8"), Vector2(420, 80), 30)
	b.pressed.connect(func(): Sound.sfx("select"); Game.goto("report"))
	r.add_child(b)

func _reset_row() -> void:
	var r := _row("Start over (hold 2 s)")
	var b := Glass.pill("RESET", Color("#D7263D"), Vector2(260, 80), 34)
	r.add_child(b)
	var tick: Callable
	var p := {"v": 0.0}
	Glass.hold_gate(b, 2.0, func():
		Save.reset()
		Sound.sfx("blockDrop")
		Game.goto("settings"), func(v): p.v = v; b.modulate = Color.WHITE.lerp(Color(1, 0.6, 0.6), v))
	tick = b.get_meta("hold_tick")
	b.set_process(true)
	set_meta("reset_tick", tick)

func _process(dt: float) -> void:
	if has_meta("reset_tick"):
		get_meta("reset_tick").call(dt)

# The backdrop, the gold title and the scrolling panel the rows go in.
func _frame(heading: String) -> CanvasLayer:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	var bd := Backdrop.new()
	bd.glow_col = Color(0.2, 0.25, 0.5)
	back.add_child(bd)
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var title := Glass.label(heading, 72, Glass.GOLD, 18)
	title.position = Vector2(0, 30)
	title.size = Vector2(1920, 100)
	ui.add_child(title)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Glass.panel())
	panel.position = Vector2(260, 150)
	panel.size = Vector2(1400, 760)
	ui.add_child(panel)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 22)
	scroll.add_child(box)
	return ui

# Off, or minutes a day; when they're used up the fight going on finishes, then
# the toys rest until tomorrow (or a grown-up adds time).
func _daily_row() -> void:
	_choice("Daily play time (min)", "dailyMinutes", PlayTime.LIMITS, LIMIT_NAMES, Vector2(112, 80))
