# The question screen of the strike fight (port of src/ui/challenge.js with cfg.strike,
# src/ui/answer-gate.js and the strike CSS in src/styles.css).
#
# Picture-first, no timer. The question sits in a slim banner at the top, the 3D fight
# stays visible behind (no dim), and the answers float near the bottom as crystal gems.
#   right gem   gem_right(center, quality, color) fires (the battle flies it into the toy
#               as a bolt), then a little praise
#   wrong       the gem cracks and greys out
#   hint        a gentle hint plays and the question is said again: after the 1st wrong
#               for ages 3-5, after the 2nd for ages 6+ (they try once more on their own)
#   answer      only the right gem is left, glowing (full support): after the 2nd wrong for
#               ages 3-5, the 3rd for ages 6+, or once one gem is left after a 2nd wrong
#   quality     right first time = "indep", answer shown = "support", between = "hint"
#               (TFChallenges.help_for / quality_with_help)
# Answer gate: nothing counts before 800 ms after the gems appear, and taps within a 450 ms
# burst of the tap before are ignored (kids hammer the move button that opened this).
#
# Usage:  var q: String = await view.run(ch, {"kind": "attack", "move": move, "pathway": "early"})
# Widgets are built once per question; nothing is drawn per frame (tweens only).
class_name TFChallengeView
extends Control

signal gem_right(center: Vector2, quality: String, color: Color)
signal gem_wrong(center: Vector2, color: Color)
signal _finished(quality: String)

const INK := Color("#14111A")
const CREAM := Color("#FFF3D6")
const TRAY := Color("#F6DFA6")
const YELLOW := Color("#FFC914")
const GO := Color("#3DBE55")
const RED := Color("#D7263D")
const PURPLE := Color("#6A3FA0")
const SKY := Color("#6CC4F0")
const GEM_COLORS: Array[Color] = [Color("#5FE3FF"), Color("#FF6FD8"), Color("#B58CFF"), Color("#FFC94A")]
const ITEM_COLORS: Array[Color] = [Color("#D7263D"), Color("#1B4FD8"), Color("#2E9E44"), Color("#6A3FA0"), Color("#F46036")]
const TOKEN_HEX := {"red": Color("#D7263D"), "blue": Color("#1B4FD8"), "yellow": Color("#FFC914"), "green": Color("#2E9E44"), "purple": Color("#6A3FA0")}
const COLORED_ITEMS := ["block", "ball"]
# dice faces on a 3x3 grid (cells 0-8), for the quick-look dots
const DICE := {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8]}
const PRAISE := ["Yes!", "Great job!", "You got it!", "Brilliant!", "Well done!", "Super!", "Nice one!", "Amazing!"]
const HELPED := ["That's it!", "There you go!", "Good trying!"]
const COUNTABLE := ["count", "add", "sub", "story"]
const WORD_LABEL := {"yoyo": "yo-yo"}

const ANSWER_MIN_MS := 800.0
const HAMMER_GAP_MS := 450.0
const LIFT_ROOM := 48.0  # space above each gem for the raised middle gems and the float

var last_stats := {}

var _running := false
var _gen := 0
var _clock := 0.0  # ms, follows Engine.time_scale (so tests can run fast)
var _ch := {}
var _opts := {}
var _steps: Array = []
var _si := 0
var _wrongs := 0
var _step_wrongs := 0
var _busy := false
var _t0 := 0.0
var _first_ms := -1.0
var _wrong_picks: Array = []
var _gate_last := 0.0
var _gate_burst := true
var _may_answer := false
var _support := false
var _shown := false  # the answer was shown on some step
var _help := {}
var _solved := false
var _cover_tok := 0
var _last_say := -1000.0

var _root: Control
var _card: PanelContainer
var _prompt_box: Container
var _row: HBoxContainer
var _gems: Array = []
var _items: Array = []
var _target: Control
var _cover: Control
var _slots: Array = []
var _word_letters: Array = []
var _pic_words: Array = []

static var _tex_cache := {}
static var _pics_map := {}
static var _glow_tex: GradientTexture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_process(false)
	set_process_input(false)


func _process(delta: float) -> void:
	_clock += delta * 1000.0


func _now() -> float:
	return _clock


# ------------------------------------------------------------------ public API

## Shows the question and waits for the right answer. Returns "indep" | "hint" | "support".
## opts: {"kind": "attack"|"special", "move": {name, color}, "pathway": "early"|"growing"|"older"}
func run(ch: Dictionary, opts := {}) -> String:
	if _running:
		cancel()
	_gen += 1
	var my := _gen
	_running = true
	_ch = ch
	_opts = opts
	_steps = ch.get("steps", []) if ch.get("steps") is Array and not ch.get("steps", []).is_empty() else [{"answer": ch.get("answer"), "options": ch.get("options", [])}]
	_si = 0
	_wrongs = 0
	_step_wrongs = 0
	_busy = false
	_support = false
	_shown = false
	_help = TFChallenges.help_for(opts.get("pathway"))
	_solved = false
	_first_ms = -1.0
	_wrong_picks = []
	last_stats = {}
	_clock = 0.0
	_t0 = 0.0
	_gate_last = 0.0
	_gate_burst = true
	_may_answer = false
	set_process(true)
	set_process_input(true)
	_build()
	Sound.sfx("pop")
	_say_later(my, 0.25)
	_flash_for(float(ch.get("ms", 0)) + 400.0)
	_show_step()
	var q: String = await _finished
	return q


## Ends a running question at once (returns "support" from run) and removes its widgets.
func cancel() -> void:
	if not _running:
		return
	_gen += 1
	_teardown()
	_finished.emit("support")


func is_running() -> bool:
	return _running


## Test hook: a tap on option index i of the current step (goes through the answer gate).
func _test_tap(i: int) -> bool:
	if i < 0 or i >= _gems.size():
		return false
	_gate_down()
	_on_gem_pressed(_gems[i])
	return true


## Test hook: index of the right option in the current step.
func _test_right_index() -> int:
	var ans := _s(_steps[_si].get("answer"))
	for i in _gems.size():
		if _s(_gems[i].value) == ans:
			return i
	return -1


func _test_ready() -> bool:
	return _running and not _busy and _now() - _t0 >= ANSWER_MIN_MS and _gems.size() > 0


# ------------------------------------------------------------------ input / gate

func _input(event: InputEvent) -> void:
	if not _running:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_gate_down()


# answerGate.down(now): a tap answers once the gems had time to pop in and the burst of
# taps that opened the question is over (the first 450 ms pause ends it for good).
func _gate_down() -> void:
	var now := _now()
	if _gate_burst and now - _gate_last >= HAMMER_GAP_MS:
		_gate_burst = false
	_gate_last = now
	_may_answer = not _gate_burst and now - _t0 >= ANSWER_MIN_MS


# ------------------------------------------------------------------ flow

func _show_step() -> void:
	_step_wrongs = 0
	for g in _gems:
		g.get_parent().queue_free()
	_gems.clear()
	var step: Dictionary = _steps[_si]
	var options: Array = step.get("options", [])
	var n := options.size()
	var four := n > 3
	var big := 1.15 if str(_opts.get("pathway", "")) == "early" else 1.0
	var gw := (150.0 if four else 168.0) * big
	var gh := (166.0 if four else 186.0) * big
	for i in n:
		var o = options[i]
		var raise := 0.0
		if n == 3 and i == 1:
			raise = 36.0
		elif four and (i == 1 or i == 2):
			raise = 28.0
		var g: Gem = _make_gem(o, i, gw, gh, four, big)
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.custom_minimum_size = Vector2(g.size.x, gh + LIFT_ROOM)
		_row.add_child(holder)
		holder.add_child(g)
		g.base_y = LIFT_ROOM - raise
		g.position = Vector2(0, g.base_y)
		_gems.append(g)
		g.pop_in((0.06 if _si > 0 else 0.25) + i * 0.09, i, _reduced())
	_refresh_slots()


func _on_gem_pressed(g) -> void:
	if not _running or _busy or g.state == "gone" or not _may_answer:
		return
	var my := _gen
	if _first_ms < 0.0:
		_first_ms = _now() - _t0
	var step: Dictionary = _steps[_si]
	if _s(g.value) == _s(step.get("answer")):
		var kind := str(_ch.get("kind", ""))
		if kind == "spell" and _si < _slots.size():
			_fill_slot(_slots[_si], _s(g.value))
		if kind == "missing":
			var pos := int(_ch.get("pos", 0))
			if pos < _slots.size():
				_fill_slot(_slots[pos], _s(g.value))
		if _si < _steps.size() - 1:
			_busy = true
			g.set_state("right")
			Sound.sfx("select")
			_set_support(false)
			await _wait(0.32)
			if my != _gen:
				return
			_si += 1
			_show_step()
			_busy = false
			return
		_finish(g, my)
		return
	# wrong
	_busy = true
	_wrongs += 1
	_step_wrongs += 1
	_wrong_picks.append(g.value)
	Sound.sfx("tryAgain")
	_buzz(30)
	g.set_state("nope")
	gem_wrong.emit(g.center(), g.color)
	await _wait(0.42)
	if my != _gen:
		return
	g.set_state("gone")
	var kind := str(_ch.get("kind", ""))
	var countable := kind in COUNTABLE
	var left := _gems.filter(func(x): return x.state != "gone").size()
	# the first wrong tap never goes straight to the answer; after that the answer shows
	# as soon as it's the only gem left
	if _step_wrongs < int(_help.show) and (left > 1 or _step_wrongs == 1):
		if _step_wrongs != int(_help.hint):
			_busy = false  # ages 6+: one more try on their own before any help
			return
		if countable:
			_pulse_items(my)  # the hint plays while the gems stay tappable
		elif _cover:
			_flash_for(float(_ch.get("ms", 1200)))
		elif _target:
			_wiggle(_target)
		if str(_ch.get("say", "")) != "" and not countable and kind != "flash":
			if kind == "spell":
				_say("%s. %s." % [_ch.get("word", ""), _s(step.get("answer"))])
			else:
				_say_question()
	else:
		_shown = true
		if countable:
			await _count_along(my, 0.26)
			if my != _gen:
				return
		if _cover:
			_cover_tok += 1
			_set_covered(false)
		for x in _gems:
			if _s(x.value) == _s(step.get("answer")):
				x.set_state("glow")
		_set_support(true)
	_busy = false


func _finish(g, my: int) -> void:
	_busy = true
	_cover_tok += 1
	var q := "support" if _shown else TFChallenges.quality_with_help(_wrongs, _help)
	var total := _now() - _t0
	last_stats = {"ms": int(total), "wrongs": _wrongs, "firstMs": int(_first_ms), "totalMs": int(total), "wrongPicks": _wrong_picks.duplicate()}
	g.set_state("right")
	gem_right.emit(g.center(), q, g.color)
	_set_support(false)
	_solved = true
	_show_pic_words(true)
	if _cover:
		_set_covered(false)
	for wl in _word_letters:
		_letter_mark(wl, "done")
	Sound.sfx("supportCorrect" if q == "support" else "correct")
	_buzz(20)
	_pulse(_card, 2 if q == "indep" else 1)
	var kind := str(_ch.get("kind", ""))
	if kind == "spell" or kind == "missing":
		_say(str(_ch.get("word", "")))
	else:
		var lines: Array = HELPED if q == "support" else PRAISE
		_say(lines[randi() % lines.size()])
	if kind in COUNTABLE and q != "support":
		await _count_along(my, minf(0.14, 1.3 / maxf(1.0, _items.size())))
		if my != _gen:
			return
	await _wait(0.28)
	if my != _gen:
		return
	var tw := _root.create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.18)
	await tw.finished
	if my != _gen:
		return
	_gen += 1
	_teardown()
	_finished.emit(q)


func _teardown() -> void:
	_running = false
	set_process(false)
	set_process_input(false)
	if _root:
		_root.queue_free()
	_root = null
	_card = null
	_row = null
	_gems.clear()
	_items.clear()
	_slots.clear()
	_word_letters.clear()
	_pic_words.clear()
	_target = null
	_cover = null


# ------------------------------------------------------------------ voice

func _speech_on() -> bool:
	return bool(Save.setting("readAloud", true)) and float(Save.setting("voice", 1.0)) > 0.0


func _say(text: String) -> bool:
	if text == "" or not _speech_on():
		return false
	return Sound.say(text, bool(Save.setting("voiceSlow", false)))


func _say_later(my: int, sec: float) -> void:
	await _wait(sec)
	if my != _gen:
		return
	_say_question()


func _say_question() -> void:
	var line := str(_ch.get("say", ""))
	if line == "":
		line = str(_ch.get("prompt", ""))
	var ok := _say(line)
	if not ok and _ch.has("cue"):
		ok = _say(str(_ch.cue))  # no clip for the whole line yet: a short one that has one (the card shows it all)
	# a listening question with no voice can't be answered: put the line up for a grown-up
	if not ok and _speech_on() and _ch.has("reveal"):
		_show_line()


func _on_card_resized() -> void:
	if is_instance_valid(_card):
		_card.pivot_offset = Vector2(_card.size.x * 0.5, 0)


func _on_sound_button(e: InputEvent, btn: Control) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_press_squash(btn)
		_replay()


func _replay() -> void:
	if _now() - _last_say < 300.0:
		return
	_last_say = _now()
	_say_question()


# ------------------------------------------------------------------ building

func _build() -> void:
	_root = Control.new()
	_root.name = "Challenge"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = 0.0
	add_child(_root)
	_items = []
	_slots = []
	_word_letters = []
	_pic_words = []
	_target = null
	_cover = null

	# soft shade behind the banner only (the fight stays undimmed)
	var shade := TextureRect.new()
	shade.texture = _glow()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.modulate = Color(0.04, 0.02, 0.12, 0.35)
	shade.anchor_left = 0.15
	shade.anchor_right = 0.85
	shade.offset_top = -520
	shade.offset_bottom = 520
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_root.add_child(shade)

	# banner card
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := _style(Color("#FAEED5"), 36, 7, Vector2(0, 14))
	sb.shadow_color = Color(0.02, 0.01, 0.08, 0.5)
	sb.shadow_size = 18
	sb.content_margin_left = 84
	sb.content_margin_right = 84
	sb.content_margin_top = 20
	sb.content_margin_bottom = 24
	_card.add_theme_stylebox_override("panel", sb)
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.offset_top = 130  # below the health bars, so it never covers them
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(_card)
	_card.resized.connect(_on_card_resized)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	_card.add_child(col)
	_prompt_box = HBoxContainer.new()
	_prompt_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_box.add_theme_constant_override("separation", 14)
	_prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_prompt_box)
	_fill_prompt()
	var body_box := CenterContainer.new()
	body_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(body_box)
	var body := _build_body()
	if body:
		body_box.add_child(body)

	# corner badge (the move) and the replay-sound button
	var deco := Control.new()
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(deco)
	var mv: Dictionary = _opts.get("move", {}) if _opts.get("move") is Dictionary else {}
	var mcol := Color.from_string(str(mv.get("color", "#D7263D")), RED)
	var badge := _icon_button(_tex("bolt" if str(_opts.get("kind", "attack")) == "special" else "fist"), mcol, Vector2(104, 104), 26, false)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(-84 - 40, -20 - 40)
	deco.add_child(badge)
	_wiggle(badge, 0.3)
	if _speech_on():
		var speak := _icon_button(_tex("sound"), SKY, Vector2(92, 92), 46, true)
		speak.anchor_left = 1.0
		speak.anchor_right = 1.0
		speak.position = Vector2(84 - 92 + 40, -20 - 36)
		deco.add_child(speak)
		speak.gui_input.connect(_on_sound_button.bind(speak))

	# the gems
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 28)
	_row.anchor_left = 0.5
	_row.anchor_right = 0.5
	_row.anchor_top = 1.0
	_row.anchor_bottom = 1.0
	_row.offset_bottom = -40
	_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.add_child(_row)

	# in: fade + the banner springs open
	var tw := _root.create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.2)
	var k := _card_scale()
	var w := _card.get_combined_minimum_size().x
	if w > 1.0:
		k = minf(k, 1840.0 / w)  # long reading cards never run off the screen
	k = maxf(k, minf(1.0, 1840.0 / maxf(w, 1.0)))
	_card.scale = Vector2(0.6, 0.6) * k
	var tw2 := _card.create_tween()
	tw2.tween_property(_card, "scale", Vector2.ONE * k, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# The card reads from across the room for the youngest kids: phone screens are
# small and 3-5 year olds need the picture big, older kids get room for words.
func _card_scale() -> float:
	match str(_opts.get("pathway", "")):
		"early": return 1.5
		"growing": return 1.3
	return 1.15


func _fill_prompt() -> void:
	for c in _prompt_box.get_children():
		c.queue_free()
	var text := str(_ch.get("prompt", ""))
	if not _speech_on() and _ch.has("reveal"):
		text = str(_ch.get("reveal"))
	var l := _lbl(text, 30, Color("#4A3A5C"))
	_prompt_box.add_child(l)
	if _speech_on() and _ch.has("reveal"):
		var b := Button.new()
		b.text = "Can't hear it?"
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", Glass.font(true))
		b.add_theme_font_size_override("font_size", 22)
		for st in ["normal", "hover", "pressed", "focus"]:
			var s := _style(Color("#F3ECFA"), 999, 3, Vector2.ZERO, Color("#CBB8DE"))
			s.content_margin_left = 16
			s.content_margin_right = 16
			s.content_margin_top = 6
			s.content_margin_bottom = 6
			b.add_theme_stylebox_override(st, s)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, Color("#5A4A6A"))
		b.pressed.connect(_show_line)
		_prompt_box.add_child(b)


# "Can't hear it?" (or the voice failing): the line goes up for a grown-up to read
func _show_line() -> void:
	if not _running or not _ch.has("reveal") or _prompt_box.has_meta("revealed"):
		return
	_prompt_box.set_meta("revealed", true)
	for c in _prompt_box.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_lbl(str(_ch.get("reveal")), 40, INK))
	v.add_child(_lbl("No voice? Turn off Silent mode and turn the volume up.", 20, Color("#7A6A8A")))
	_prompt_box.add_child(v)


func _build_body() -> Control:
	var ch := _ch
	var kind := str(ch.get("kind", ""))
	match kind:
		"count":
			return _tray(int(ch.get("n", 1)), 0, 1 << 30)
		"add":
			return _math_row(int(ch.get("a", 0)), int(ch.get("b", 0)))
		"sub":
			return _tray(int(ch.get("a", 0)), 0, int(ch.get("a", 0)) - int(ch.get("b", 0)))
		"story":
			if str(ch.get("op", "add")) == "add":
				return _math_row(int(ch.get("a", 0)), int(ch.get("b", 0)))
			return _tray(int(ch.get("a", 0)), 0, int(ch.get("a", 0)) - int(ch.get("b", 0)))
		"flash":
			_target = _flash_box(int(ch.get("n", 1)))
			return _target
		"teen":
			var row := _hbox(18)
			row.add_child(_ten_frame(10))
			row.add_child(_ten_frame(int(ch.get("n", 10)) - 10))
			_target = row
			return row
		"oneMore":
			var row := _hbox(18)
			row.add_child(_num_tile(_s(ch.get("n")), false, false))
			var more := str(ch.get("dir", "more")) == "more"
			row.add_child(_badge_text("+1" if more else "−1", GO if more else RED))
			row.add_child(_num_tile("?", true, false))
			_target = row
			return row
		"seq", "skip":
			var row := _hbox(12)
			var i := 0
			for x in ch.get("seq", []):
				var t := _num_tile("?" if x == null else _s(x), x == null, true)
				row.add_child(t)
				_drop_in(t, i * 0.06)
				i += 1
			_target = row
			return row
		"bigger":
			_target = _cmp_card("most" if str(ch.get("mode", "")) == "biggest" else "fewest")
			return _target
		"compare":
			_target = _cmp_card("most" if str(ch.get("mode", "")) == "most" else "fewest")
			return _target
		"numeral":
			_target = _ltr_card(_s(ch.get("n")), 120)
			return _target
		"shape", "sight":
			_target = _hear_btn()
			return _target
		"pattern":
			var p := PanelContainer.new()
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_theme_stylebox_override("panel", _pad(_style(TRAY, 6, 5, Vector2.ZERO), 16, 14))
			var row := _hbox(10)
			p.add_child(row)
			var i := 0
			for t in ch.get("seq", []):
				var tok := _token(str(t), 70)
				row.add_child(tok)
				_drop_in(tok, i * 0.07)
				i += 1
			row.add_child(_q_disc(70))
			_target = p
			return p
		"letter":
			if str(ch.get("mode", "hear")) == "hear":
				_target = _hear_btn()
				return _target
			var row := _hbox(32)
			_target = _ltr_card(str(ch.get("shown", "")), 128)
			row.add_child(_target)
			row.add_child(_eq_bars())
			return row
		"starts":
			_target = _pic_card(ch, true, false)
			return _target
		"rhyme":
			var row := _hbox(26)
			_target = _pic_card(ch, true, true)
			row.add_child(_target)
			var note := _icon_rect(_tex("note"), Vector2(80, 80))
			row.add_child(note)
			return row
		"word":
			_target = _word_card(str(ch.get("word", "")), 88)
			return _target
		"pickStart":
			_target = _ltr_card(str(ch.get("letter", "")), 128)
			return _target
		"ends", "digraph":
			var row := _hbox(18)
			_target = _pic_card(ch, true, false)
			row.add_child(_target)
			row.add_child(_sound_pos(kind == "ends" or str(ch.get("pos", "")) == "end"))
			return row
		"missing", "spell":
			return _spell_body(ch, kind)
		"groups":
			var flow := HFlowContainer.new()
			flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			flow.alignment = FlowContainer.ALIGNMENT_CENTER
			flow.add_theme_constant_override("h_separation", 16)
			flow.add_theme_constant_override("v_separation", 12)
			var a := int(ch.get("a", 1))
			var per := int(ch.get("b", 1))
			var box_w := 0.0
			for i in a:
				var gb := PanelContainer.new()
				gb.mouse_filter = Control.MOUSE_FILTER_IGNORE
				gb.add_theme_stylebox_override("panel", _pad(_style(CREAM, 18, 4, Vector2.ZERO), 10, 10))
				var d := _dots(per, 20.0)
				gb.add_child(d)
				flow.add_child(gb)
				box_w = d.custom_minimum_size.x + 28
			flow.custom_minimum_size.x = minf(a, 5) * (box_w + 16)
			_target = flow
			return flow
		"tens":
			if str(ch.get("form", "")) != "text" and int(ch.get("b", 0)) <= 9:
				var flow := HFlowContainer.new()
				flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
				flow.alignment = FlowContainer.ALIGNMENT_CENTER
				flow.add_theme_constant_override("h_separation", 14)
				flow.add_theme_constant_override("v_separation", 12)
				var frames := int(ch.get("a", 1)) + (1 if int(ch.get("b", 0)) > 0 else 0)
				for i in int(ch.get("a", 1)):
					flow.add_child(_ten_frame(10, 22.0))
				if int(ch.get("b", 0)) > 0:
					flow.add_child(_ten_frame(int(ch.get("b", 0)), 22.0))
				var fw := 5 * 22.0 + 4 * 5 + 24
				flow.custom_minimum_size.x = minf(frames, 5) * (fw + 14)
				_target = flow
				return flow
			_target = _text_card(str(ch.get("show", "")))
			return _target
	# the upper ladder's sums, sentences and stories: printed on a card
	if ch.has("show"):
		_target = _text_card(str(ch.get("show", "")))
		return _target
	return null


# ------------------------------------------------------------------ body pieces

func _math_row(a: int, b: int) -> Control:
	var row := _hbox(16)
	row.add_child(_tray(a, 0, 1 << 30))
	row.add_child(_lbl("+", 80, INK))
	row.add_child(_tray(b, a, 1 << 30))
	return row


# a tray of counting items, rows of five; items from cross_from on are crossed out (take away)
func _tray(n: int, start: int, cross_from: int) -> Control:
	var many: bool = n > 10 or (_ch.get("kind") in ["add", "story"] and int(_ch.get("a", 0)) + int(_ch.get("b", 0)) > 10)
	var sz := 50.0 if many else 70.0
	var gap := 7 if many else 10
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := _pad(_style(TRAY, 4, 5, Vector2.ZERO), 16, 14)
	p.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", gap)
	p.add_child(col)
	var per := 5 if n > 5 else maxi(1, n)
	var row: HBoxContainer
	for i in n:
		if i % per == 0:
			row = _hbox(gap)
			row.alignment = BoxContainer.ALIGNMENT_BEGIN
			col.add_child(row)
		var idx := start + i
		var crossed := idx >= cross_from
		var it := _item(idx, sz, crossed)
		row.add_child(it)
		_drop_in(it, idx * 0.055)
		if not crossed:
			_items.append(it)
	return p


func _item(i: int, sz: float, crossed: bool) -> Control:
	var kind := str(_ch.get("item", "block"))
	var name := ("item_%s_%d" % [kind, (i + int(_ch.get("n", 0))) % ITEM_COLORS.size()]) if kind in COLORED_ITEMS else "item_" + kind
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(sz, sz)
	c.pivot_offset = Vector2(sz, sz) * 0.5
	var tr := _icon_rect(_tex(name), Vector2(sz, sz))
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(tr)
	if crossed:
		tr.modulate.a = 0.45
		c.add_child(_painter(func(cv: Control):
			var r := Rect2(Vector2(4, 4), cv.size - Vector2(8, 8))
			cv.draw_line(r.position, r.end, RED, 7.0, true)
			cv.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), RED, 7.0, true), Vector2(sz, sz), true))
	# the count-along number (hidden until counted)
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", _pad(_style(INK, 18, 0, Vector2.ZERO), 7, 0))
	var bl := _lbl("", 24, Color.WHITE)
	badge.add_child(bl)
	badge.position = Vector2(sz - 22, -20)
	badge.custom_minimum_size = Vector2(36, 36)
	badge.pivot_offset = Vector2(18, 18)
	badge.scale = Vector2.ZERO
	c.add_child(badge)
	c.set_meta("badge", badge)
	c.set_meta("num", bl)
	return c


func _flash_box(n: int) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _pad(_style(TRAY, 8, 5, Vector2.ZERO), 22, 16))
	var row := _hbox(22)
	p.add_child(row)
	if n <= 6:
		row.add_child(_die(n))
	else:
		row.add_child(_die(5))
		row.add_child(_die(n - 5))
	_cover = _cover_panel("?", 110)
	p.add_child(_cover)
	return p


func _die(k: int) -> Control:
	var cells: Array = DICE.get(k, [])
	var d := 30.0
	var g := 8.0
	var pad := 14.0
	var s := pad * 2 + d * 3 + g * 2
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _style(Color.WHITE, 20, 5, Vector2.ZERO))
	p.add_child(_painter(func(cv: Control):
		for i in 9:
			if i in cells:
				var cpos := Vector2(pad + (i % 3) * (d + g) + d * 0.5, pad + (i / 3) * (d + g) + d * 0.5)
				cv.draw_circle(cpos, d * 0.5, INK, true, -1.0, true)
				cv.draw_circle(cpos, d * 0.5 - 4, RED, true, -1.0, true), Vector2(s, s)))
	return p


func _ten_frame(k: int, d := 32.0) -> Control:
	var g := 7.0 if d > 26 else 5.0
	var pad := 12.0 if d > 26 else 9.0
	var size := Vector2(pad * 2 + d * 5 + g * 4, pad * 2 + d * 2 + g)
	var on := Color("#1B4FD8")
	var off := Color("#C9BFD8")
	return _painter(func(cv: Control):
		cv.draw_rect(Rect2(Vector2.ZERO, size), INK)
		cv.draw_rect(Rect2(Vector2(5, 5), size - Vector2(10, 10)), Color.WHITE)
		for i in 10:
			var cpos := Vector2(pad + (i % 5) * (d + g) + d * 0.5, pad + (i / 5) * (d + g) + d * 0.5)
			if i < k:
				cv.draw_circle(cpos, d * 0.5, INK, true, -1.0, true)
				cv.draw_circle(cpos, d * 0.5 - 3.5, on, true, -1.0, true)
			else:
				cv.draw_arc(cpos, d * 0.5 - 2, 0, TAU, 24, off, 2.5, true), size)


func _num_tile(text: String, q: bool, small: bool) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _pad(_style(PURPLE if q else CREAM, 16, 6, Vector2(4, 7)), 12, 0))
	p.custom_minimum_size = Vector2(92, 112) if small else Vector2(110, 128)
	var l := _lbl(text, 70 if small else 88, Color.WHITE if q else INK, 14 if q else 0)
	p.add_child(l)
	return p


func _badge_text(text: String, col: Color) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _pad(_style(col, 18, 5, Vector2.ZERO), 16, 4))
	p.add_child(_lbl(text, 62, Color.WHITE, 12))
	return p


func _cmp_card(mode: String) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _style(TRAY, 18, 7, Vector2(6, 9)))
	p.custom_minimum_size = Vector2(200, 160)
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_icon_rect(_tex(mode), Vector2(124, 124)))
	p.add_child(c)
	return p


func _ltr_card(text: String, fsize: int) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _style(YELLOW, 18, 7, Vector2(6, 9)))
	p.custom_minimum_size = Vector2(172, 172)
	p.add_child(_lbl(text, fsize, INK))
	return p


func _eq_bars() -> Control:
	return _painter(func(cv: Control):
		cv.draw_rect(Rect2(0, 6, 56, 16), INK)
		cv.draw_rect(Rect2(0, 38, 56, 16), INK), Vector2(56, 60))


func _hear_btn() -> Control:
	var b := _icon_button(_tex("sound"), SKY, Vector2(176, 160), 22, true)
	b.gui_input.connect(_on_sound_button.bind(b))
	if not _reduced():
		b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
		var tw := b.create_tween().set_loops()
		tw.tween_property(b, "scale", Vector2(1.08, 1.08), 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	return b


# a picture card; the word under it shows once solved or with support (or always for rhymes)
func _pic_card(ch: Dictionary, with_word: bool, word_shown: bool, small := false) -> Control:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _style(CREAM, 18, 7, Vector2(6, 9)))
	p.custom_minimum_size = Vector2(150, 140) if small else Vector2(180, 164)
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := 96.0 if small else 116.0
	c.add_child(_icon_rect(_pic(str(ch.get("word", "")), str(ch.get("pic", ""))), Vector2(s, s)))
	p.add_child(c)
	v.add_child(p)
	if with_word:
		var word := str(ch.get("word", ""))
		var l := _lbl(WORD_LABEL.get(word, word), 34, INK)
		l.modulate.a = 1.0 if word_shown else 0.0
		if not word_shown:
			_pic_words.append(l)
		v.add_child(l)
	v.resized.connect(func(): v.pivot_offset = v.size * 0.5)
	return v


func _sound_pos(at_end: bool) -> Control:
	var grey := Color("#C9BFD8")
	return _painter(func(cv: Control):
		var x := 14.0
		for i in 3:
			var big := (i == 2 and at_end) or (i == 0 and not at_end)
			var r := 20.0 if big else 13.0
			cv.draw_circle(Vector2(x + r, 30), r, INK, true, -1.0, true)
			cv.draw_circle(Vector2(x + r, 30), r - 4, YELLOW if big else grey, true, -1.0, true)
			x += r * 2 + 10, Vector2(150, 60))


func _word_card(text: String, fsize: int) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _pad(_style(CREAM, 18, 7, Vector2(6, 9)), 36, 8))
	p.custom_minimum_size = Vector2(180, 160)
	var l := _lbl(text, fsize, INK)
	p.add_child(l)
	p.resized.connect(func(): p.pivot_offset = p.size * 0.5)
	return p


# sums, sentences and stories (upper ladder); long ones wrap
func _text_card(text: String) -> Control:
	var n := text.length()
	if n <= 14:
		return _word_card(text, 88)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _pad(_style(CREAM, 18, 7, Vector2(6, 9)), 30, 16))
	var l := _lbl(text, 34 if n > 80 else 50, INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1150.0 if n > 80 else minf(900.0, 30.0 * n + 40)
	if n > 80:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	p.add_child(l)
	p.resized.connect(func(): p.pivot_offset = p.size * 0.5)
	return p


func _spell_body(ch: Dictionary, kind: String) -> Control:
	var word := str(ch.get("word", ""))
	var pos := int(ch.get("pos", -1))
	var slots_row := _hbox(8)
	var spell := kind == "spell"
	for i in word.length():
		var state := "empty" if spell else ("q" if i == pos else "plain")
		var txt := "" if spell else ("?" if i == pos else word[i])
		var sl := PanelContainer.new()
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sl.custom_minimum_size = Vector2(84, 100) if spell else Vector2(96, 114)
		var l := _lbl(txt, 68 if spell else 80, INK)
		sl.add_child(l)
		sl.set_meta("label", l)
		sl.set_meta("state", state)
		sl.pivot_offset = sl.custom_minimum_size * 0.5
		_slot_style(sl, state)
		slots_row.add_child(sl)
		_slots.append(sl)
	_target = slots_row
	var top := _hbox(24)
	top.add_child(_pic_card(ch, false, false, true))
	if spell and str(ch.get("mode", "")) != "sound":
		# copy: the word stays printed; peek: it hides after a moment
		var printed := str(ch.get("printed", word))
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", _pad(_style(CREAM, 18, 7, Vector2(6, 9)), 22, 8))
		var lr := _hbox(4)
		for c in printed:
			var wl := PanelContainer.new()
			wl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wl.custom_minimum_size = Vector2(58, 92)
			wl.add_theme_stylebox_override("panel", _style(Color(0, 0, 0, 0), 12, 0, Vector2.ZERO))
			var l := _lbl(c, 80, INK)
			wl.add_child(l)
			wl.set_meta("label", l)
			wl.pivot_offset = wl.custom_minimum_size * 0.5
			lr.add_child(wl)
			_word_letters.append(wl)
		p.add_child(lr)
		if str(ch.get("mode", "")) == "peek":
			_cover = _cover_panel("?", 86)
			p.add_child(_cover)
		top.add_child(p)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 16)
		top.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(top)
		var sc := CenterContainer.new()
		sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sc.add_child(slots_row)
		v.add_child(sc)
		return v
	top.add_child(slots_row)
	return top


func _slot_style(sl: Control, state: String) -> void:
	var bg := Color.WHITE
	var border := INK
	var bw := 6
	var shadow := Vector2(4, 7)
	match state:
		"q":
			bg = PURPLE
		"empty":
			bg = Color("#EFE8F8")
			border = Color("#8C7FA6")
			bw = 5
		"now":
			bg = Color("#EFE8F8")
			border = YELLOW
			bw = 9
		"filled":
			bg = GO
	sl.add_theme_stylebox_override("panel", _style(bg, 14, bw, shadow, border))
	var l: Label = sl.get_meta("label")
	var white := state == "q"
	l.add_theme_color_override("font_color", Color.WHITE if white else INK)
	l.add_theme_constant_override("outline_size", 14 if white else 0)
	sl.set_meta("state", state)


func _fill_slot(sl: Control, text: String) -> void:
	(sl.get_meta("label") as Label).text = text
	_slot_style(sl, "filled")
	sl.scale = Vector2(0.4, 0.4)
	sl.create_tween().tween_property(sl, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh_slots() -> void:
	if str(_ch.get("kind", "")) == "spell":
		for k in _slots.size():
			var sl: Control = _slots[k]
			var st := str(sl.get_meta("state"))
			if st == "filled":
				continue
			_slot_style(sl, "now" if k == _si else "empty")
	for k in _word_letters.size():
		_letter_mark(_word_letters[k], "now" if k == _si else ("done" if k < _si else ""))


func _letter_mark(wl: Control, mark: String) -> void:
	var l: Label = wl.get_meta("label")
	var sb := _style(YELLOW if mark == "now" else Color(0, 0, 0, 0), 12, 5 if mark == "now" else 0, Vector2.ZERO)
	wl.add_theme_stylebox_override("panel", sb)
	l.add_theme_color_override("font_color", Color("#2E9E44") if mark == "done" else INK)
	wl.scale = Vector2(1.12, 1.12) if mark == "now" else Vector2.ONE


func _cover_panel(text: String, fsize: int) -> Control:
	var c := PanelContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_theme_stylebox_override("panel", _style(PURPLE, 14, 6, Vector2.ZERO))
	c.add_child(_lbl(text, fsize, Color.WHITE, 16))
	c.modulate.a = 0.0
	return c


func _token(tok: String, s: float) -> Control:
	var parts := tok.split(":")
	var shape := parts[0]
	var col: Color = TOKEN_HEX.get(parts[1] if parts.size() > 1 else "", Color.from_string(parts[1] if parts.size() > 1 else "#ffffff", Color.WHITE))
	var tr := _icon_rect(_tex("shape_" + shape), Vector2(s, s))
	tr.self_modulate = col
	return tr


func _q_disc(s: float) -> Control:
	var c := _painter(func(cv: Control):
		cv.draw_circle(Vector2(s, s) * 0.5, s * 0.5, INK, true, -1.0, true)
		cv.draw_circle(Vector2(s, s) * 0.5, s * 0.5 - 5, PURPLE, true, -1.0, true), Vector2(s, s))
	var l := _lbl("?", int(s * 0.8), Color.WHITE, 12)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(l)
	return c


# a grid of coloured dots (the "group" answers and groups of)
func _dots(n: int, d: float, white_rim := false) -> Control:
	var per := 4 if n > 6 else 3
	per = mini(per, maxi(1, n))
	var g := d * 0.3
	var rows := int(ceil(float(n) / per))
	var size := Vector2(per * d + (per - 1) * g, rows * d + (rows - 1) * g)
	return _painter(func(cv: Control):
		for i in n:
			var cpos := Vector2((i % per) * (d + g) + d * 0.5, (i / per) * (d + g) + d * 0.5)
			if white_rim:
				cv.draw_circle(cpos, d * 0.5 + 2.5, Color.WHITE, true, -1.0, true)
			cv.draw_circle(cpos, d * 0.5, INK, true, -1.0, true)
			cv.draw_circle(cpos, d * 0.5 - 3.0, ITEM_COLORS[i % ITEM_COLORS.size()], true, -1.0, true), size)


# ------------------------------------------------------------------ gems

func _make_gem(o, i: int, gw: float, gh: float, four: bool, big: float) -> Gem:
	var g := Gem.new()
	g.view = self
	g.value = o
	g.index = i
	g.color = GEM_COLORS[i % GEM_COLORS.size()]
	var opt_type := str(_ch.get("optType", "num"))
	var content: Control
	match opt_type:
		"pic":
			content = _icon_rect(_pic(_s(o), ""), Vector2.ONE * (88.0 if four else 100.0) * big)
		"group":
			content = _dots(int(o), (18.0 if four else 21.0) * big, true)
			gw = maxf(gw, content.custom_minimum_size.x + 70)
		"shape":
			var tr := _icon_rect(_tex("shape_" + _s(o)), Vector2.ONE * (88.0 if four else 104.0) * big)
			content = tr
		"token":
			content = _token(_s(o), (88.0 if four else 104.0) * big)
		_:
			var txt := _s(o)
			var word := opt_type == "word"
			var fs := int((44.0 if four else 56.0) * big) if word else int((70.0 if four else 86.0) * big)
			if not word and txt.length() >= 3:
				fs = int(fs * 0.8)
			var l := _lbl(txt, fs, Color.WHITE, 16)
			content = l
			var tw := Glass.font(true).get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			gw = maxf(gw, tw + (60.0 if word else 50.0) * big)
	g.setup(Vector2(gw, gh), content)
	g.pressed_cb = _on_gem_pressed
	return g


class Gem extends Control:
	var view: Control
	var value
	var index := 0
	var color := Color.WHITE
	var state := ""
	var base_y := 0.0
	var pressed_cb: Callable
	var _face := PackedVector2Array()
	var _ink := PackedVector2Array()
	var _shadow := PackedVector2Array()
	var _facets: Array = []  # [PackedVector2Array, shade]
	var _low: Array = []
	var _hi: Array = []
	var _crack := PackedVector2Array()
	var _glow: TextureRect
	var _float: Tween
	var _glow_tw: Tween

	func setup(sz: Vector2, content: Control) -> void:
		size = sz
		custom_minimum_size = sz
		pivot_offset = sz * 0.5
		mouse_filter = Control.MOUSE_FILTER_STOP
		var w := sz.x
		var h := sz.y
		var rel := [Vector2(0.5, 0), Vector2(0.93, 0.2), Vector2(1, 0.58), Vector2(0.5, 1), Vector2(0, 0.58), Vector2(0.07, 0.2)]
		for p in rel:
			_face.append(Vector2(p.x * w, p.y * h))
		var grown := Geometry2D.offset_polygon(_face, 6.0, Geometry2D.JOIN_MITER)
		_ink = grown[0] if grown.size() > 0 else _face
		for p in _ink:
			_shadow.append(p + Vector2(0, 10))
		var c := Vector2(0.5 * w, 0.4 * h)
		var light := Vector2(-0.6, -0.8).normalized()
		for i in _face.size():
			var a := _face[i]
			var b := _face[(i + 1) % _face.size()]
			var mid := ((a + b) * 0.5 - c).normalized()
			_facets.append([PackedVector2Array([c, a, b]), mid.dot(light)])
		_low = Geometry2D.intersect_polygons(_face, PackedVector2Array([Vector2(-10, 0.57 * h), Vector2(w + 10, 0.57 * h), Vector2(w + 10, h + 10), Vector2(-10, h + 10)]))
		# the white band across the upper left (the CSS 118deg highlight)
		var band := PackedVector2Array([Vector2(-w, 0.05 * h), Vector2(0.44 * w, -h), Vector2(0.62 * w, -h * 0.9), Vector2(-w * 0.8, 0.42 * h)])
		_hi = Geometry2D.intersect_polygons(_face, band)
		_crack = PackedVector2Array([Vector2(0.42 * w, 0.04 * h), Vector2(0.52 * w, 0.3 * h), Vector2(0.4 * w, 0.48 * h), Vector2(0.56 * w, 0.7 * h), Vector2(0.48 * w, 0.95 * h)])
		_glow = TextureRect.new()
		_glow.texture = TFChallengeView._glow()
		_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glow.show_behind_parent = true
		_glow.position = -sz * 0.45
		_glow.size = sz * 1.9
		_glow.modulate = Color(color, 0.55)
		add_child(_glow)
		var cc := CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cc.offset_top = -10
		cc.offset_bottom = -26
		add_child(cc)
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(content)

	func center() -> Vector2:
		return get_global_transform_with_canvas() * (size * 0.5)

	func _has_point(p: Vector2) -> bool:
		# the whole gem box (plus a little) is the tap target: small fingers miss the corners
		return Rect2(Vector2(-10, -10), size + Vector2(20, 20)).has_point(p)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if pressed_cb.is_valid():
				pressed_cb.call(self)

	func _draw() -> void:
		var grey := state == "nope" or state == "gone"
		var base := color
		if grey:
			var l := base.get_luminance()
			base = Color(l, l, l).lerp(base, 0.2).darkened(0.3)
		draw_colored_polygon(_shadow, Color(0.03, 0.02, 0.09, 0.45))
		draw_colored_polygon(_ink, TFChallengeView.INK)
		var hi_c := base.lerp(Color.WHITE, 0.55)
		var lo_c := base.lerp(TFChallengeView.INK, 0.4)
		for f in _facets:
			var t: float = f[1]
			var col := base.lerp(hi_c, t) if t >= 0.0 else base.lerp(lo_c, -t)
			draw_colored_polygon(f[0], col)
		for p in _low:
			draw_colored_polygon(p, Color(0.08, 0.04, 0.16, 0.22))
		for p in _hi:
			draw_colored_polygon(p, Color(1, 1, 1, 0.5))
		if grey:
			draw_polyline(_crack, TFChallengeView.INK, 5.0, true)

	func pop_in(delay: float, i: int, reduced: bool) -> void:
		modulate.a = 0.0
		scale = Vector2(0.3, 0.3)
		position.y = base_y + 70
		var tw := create_tween().set_parallel()
		tw.tween_property(self, "modulate:a", 1.0, 0.2).set_delay(delay)
		tw.tween_property(self, "scale", Vector2.ONE, 0.45).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "position:y", base_y, 0.45).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if reduced:
			return
		tw.chain().tween_callback(func():
			_float = create_tween().set_loops()
			_float.tween_interval(fmod(i * 0.6, 2.4) * 0.25)
			_float.tween_property(self, "position:y", base_y - 8, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_float.tween_property(self, "position:y", base_y, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))

	func set_state(s: String) -> void:
		state = s
		queue_redraw()
		match s:
			"nope":
				_glow.modulate.a = 0.0
				var tw := create_tween()
				for r in [[-9.0, -0.1], [8.0, 0.09], [0.0, 0.0]]:
					tw.parallel().tween_property(self, "position:x", r[0], 0.1)
					tw.parallel().tween_property(self, "rotation", r[1], 0.1)
					tw.chain()
			"gone":
				mouse_filter = Control.MOUSE_FILTER_IGNORE
				if _float:
					_float.kill()
				var tw := create_tween().set_parallel()
				tw.tween_property(self, "scale", Vector2(0.2, 0.2), 0.3)
				tw.tween_property(self, "position:y", position.y + 40, 0.3)
				tw.tween_property(self, "modulate:a", 0.0, 0.3)
			"right":
				mouse_filter = Control.MOUSE_FILTER_IGNORE
				if _float:
					_float.kill()
				var tw := create_tween().set_parallel()
				tw.tween_property(self, "scale", Vector2(1.35, 1.35), 0.22).set_ease(Tween.EASE_IN)
				tw.tween_property(self, "position:y", position.y - 20, 0.22).set_ease(Tween.EASE_IN)
				tw.tween_property(self, "modulate:a", 0.0, 0.22).set_ease(Tween.EASE_IN)
			"glow":
				create_tween().tween_property(self, "scale", Vector2(1.12, 1.12), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_glow_tw = create_tween().set_loops()
				_glow_tw.tween_property(_glow, "modulate", Color(color.lerp(Color.WHITE, 0.5), 1.0), 0.45).set_trans(Tween.TRANS_SINE)
				_glow_tw.tween_property(_glow, "modulate", Color(color, 0.55), 0.45).set_trans(Tween.TRANS_SINE)


# ------------------------------------------------------------------ hints and effects

func _set_support(on: bool) -> void:
	_support = on
	_show_pic_words(on or _solved)


func _show_pic_words(on: bool) -> void:
	for l in _pic_words:
		if is_instance_valid(l):
			l.create_tween().tween_property(l, "modulate:a", 1.0 if on else 0.0, 0.3)


# the quick-look dots / peeked word show for ms, then hide again
func _flash_for(ms: float) -> void:
	if _cover == null:
		return
	_set_covered(false)
	_cover_tok += 1
	var tok := _cover_tok
	var my := _gen
	await _wait(ms / 1000.0)
	if my != _gen or tok != _cover_tok or _support or _solved:
		return
	_set_covered(true)


func _set_covered(on: bool) -> void:
	if _cover and is_instance_valid(_cover):
		_cover.create_tween().tween_property(_cover, "modulate:a", 1.0 if on else 0.0, 0.25)


func is_covered() -> bool:
	return _cover != null and is_instance_valid(_cover) and _cover.modulate.a > 0.5


func _pulse_items(my: int) -> void:
	for it in _items:
		if my != _gen:
			return
		_pulse(it, 1)
		await _wait(0.15)


func _count_along(my: int, step: float) -> void:
	for i in _items.size():
		if my != _gen:
			return
		var it: Control = _items[i]
		(it.get_meta("num") as Label).text = str(i + 1)
		var badge: Control = it.get_meta("badge")
		badge.create_tween().tween_property(badge, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var tr: Control = it.get_child(0)
		tr.create_tween().tween_property(tr, "position:y", -6.0, 0.15)
		Sound.sfx("count", i + 1)
		await _wait(step)


func _pulse(c: Control, times: int) -> void:
	if c == null or not is_instance_valid(c):
		return
	if c.pivot_offset == Vector2.ZERO:
		c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	for k in times:
		tw.tween_property(c, "scale", Vector2(1.08, 1.08), 0.17)
		tw.tween_property(c, "scale", Vector2.ONE, 0.18)


func _wiggle(c: Control, delay := 0.0) -> void:
	if c == null or not is_instance_valid(c):
		return
	if c.pivot_offset == Vector2.ZERO:
		c.pivot_offset = c.size * 0.5 if c.size != Vector2.ZERO else c.custom_minimum_size * 0.5
	var tw := c.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	for rep in (1 if delay > 0.0 else 2):
		for deg in [-9.0, 8.0, -6.0, 4.0, 0.0]:
			tw.tween_property(c, "rotation_degrees", deg, 0.12)


func _drop_in(c: Control, delay: float) -> void:
	if _reduced():
		return
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(c, "modulate:a", 1.0, 0.15)


func _press_squash(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(0.92, 0.92), 0.06)
	tw.tween_property(c, "scale", Vector2.ONE, 0.12)


func _buzz(ms: int) -> void:
	if bool(Save.setting("haptics", true)):
		Input.vibrate_handheld(ms)


func _reduced() -> bool:
	return bool(Save.setting("reducedMotion", false))


func _wait(sec: float) -> Signal:
	return get_tree().create_timer(sec, false).timeout


# ------------------------------------------------------------------ small builders

func _style(bg: Color, radius: int, border: int, shadow: Vector2, border_col := INK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_col
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 6
	sb.anti_aliasing = true
	if shadow != Vector2.ZERO:
		sb.shadow_color = INK
		sb.shadow_size = 1
		sb.shadow_offset = shadow
	return sb


func _pad(sb: StyleBoxFlat, h: float, v: float) -> StyleBoxFlat:
	sb.content_margin_left = h
	sb.content_margin_right = h
	sb.content_margin_top = v
	sb.content_margin_bottom = v
	return sb


func _hbox(sep: int) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_theme_constant_override("separation", sep)
	return b


func _lbl(text: String, size: int, col: Color, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", Glass.font(true))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _icon_rect(tex: Texture2D, sz: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = sz
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


# a round (or rounded) ink-rimmed button face with an icon
func _icon_button(tex: Texture2D, bg: Color, sz: Vector2, radius: int, tappable: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = sz
	p.size = sz
	p.mouse_filter = Control.MOUSE_FILTER_STOP if tappable else Control.MOUSE_FILTER_IGNORE
	var sb := _style(bg, radius, 6, Vector2(3, 7))
	_pad(sb, sz.x * 0.16, sz.y * 0.14)
	p.add_theme_stylebox_override("panel", sb)
	var t := _icon_rect(tex, Vector2.ZERO)
	p.add_child(t)
	return p


func _painter(fn: Callable, sz: Vector2, full := false) -> Control:
	var p := Painter.new()
	p.fn = fn
	p.custom_minimum_size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if full:
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return p


class Painter extends Control:
	var fn: Callable

	func _draw() -> void:
		if fn.is_valid():
			fn.call(self)


static func _s(v) -> String:
	if v is float and is_finite(v) and v == floorf(v):
		return str(int(v))
	return str(v)


static func _glow() -> GradientTexture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = g
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(0.5, 0.0)
		_glow_tex.width = 128
		_glow_tex.height = 128
	return _glow_tex


# an icon from res://ui/icons (made by tools/export-godot-icons.mjs)
static func _tex(name: String) -> Texture2D:
	var key := "i:" + name
	if _tex_cache.has(key):
		return _tex_cache[key]
	var path := "res://ui/icons/%s.svg" % name
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	elif FileAccess.file_exists(path):
		var img := Image.new()
		if img.load_svg_from_string(FileAccess.get_file_as_string(path), 1.0) == OK:
			t = ImageTexture.create_from_image(img)
	_tex_cache[key] = t
	return t


# a picture word's emoji from res://ui/pics (made by tools/make_pics.py)
static func _pic(word: String, emoji: String) -> Texture2D:
	if _pics_map.is_empty():
		var f := "res://ui/pics/pics.json"
		var d = JSON.parse_string(FileAccess.get_file_as_string(f)) if FileAccess.file_exists(f) else null
		_pics_map = d if d is Dictionary else {"words": {}, "emoji": {}}
	var file: String = _pics_map.get("words", {}).get(word, "")
	if file == "" and emoji != "":
		file = _pics_map.get("emoji", {}).get(emoji, "")
	if file == "":
		return null
	var key := "p:" + file
	if _tex_cache.has(key):
		return _tex_cache[key]
	var path := "res://ui/pics/" + file
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	else:
		var img := Image.load_from_file(path)
		if img:
			t = ImageTexture.create_from_image(img)
	_tex_cache[key] = t
	return t
