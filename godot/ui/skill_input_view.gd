# Learning-off skill input (port of src/ui/skill-input.js; the rules are core/skill_input.gd,
# a port of src/logic/skill-input.js). With learning questions off, a power move or special
# still asks for a little skill:
#   "cheer"  one big star to tap, any time -> "cheer"
#   "ring"   a ring shrinks onto the move button on a slow beat (1600 ms, 3 loops); tap when
#            it lands -> "indep" (PERFECT!), "hint" (NICE!), off the beat or no tap ->
#            "support" (GO!), exactly like judgeRing in the JS.
# Picture-first and spoken ("Tap the star to cheer!" / "Tap when the ring lands!").
#
# Usage:  var input := TFSkillInput.off_input_for(pathway, {"timing": Save.setting("offTiming", true)})
#         var q: String = await view.run({"kind": input}, {"kind": "attack", "move": move})
# (input may also be the plain string from off_input_for.)
class_name TFSkillInputView
extends Control

signal _finished(quality: String)

const INK := Color("#14111A")
const WORD := {"indep": "PERFECT!", "hint": "NICE!", "support": "GO!", "cheer": "YAY!"}
# taps this soon after the overlay opens are the move-button tap carrying on, not a try
const SETTLE_MS := 350.0
const TARGET := 260.0

var _running := false
var _gen := 0
var _clock := 0.0
var _kind := "cheer"
var _ring := TFSkillInput.RING
var _done := false
var _root: Control
var _target: PanelContainer
var _ring_node: Control
var _ring_tw: Tween
var _word: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta * 1000.0


## input: {"kind": "ring"|"cheer", "ring": optional ring timings} or the plain string.
## opts: {"kind": "attack"|"special", "move": {color}}. Returns the quality.
func run(input, opts := {}) -> String:
	if _running:
		cancel()
	_gen += 1
	var my := _gen
	_running = true
	_done = false
	_clock = 0.0
	_kind = str(input.get("kind", "cheer")) if input is Dictionary else str(input)
	if _kind != "ring":
		_kind = "cheer"
	_ring = input.get("ring", TFSkillInput.RING) if input is Dictionary else TFSkillInput.RING
	set_process(true)
	_build(opts)
	Sound.sfx("pop")
	_say_later(my)
	if _kind == "ring":
		_timeout(my)
	var q: String = await _finished
	return q


func cancel() -> void:
	if not _running:
		return
	_gen += 1
	_teardown()
	_finished.emit("support")


## Test hook: a tap now, or as if it landed ms after the ring appeared.
func _test_tap(ms := -1.0) -> void:
	_tap(ms if ms >= 0.0 else _clock)


func _build(opts: Dictionary) -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = 0.0
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.12, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.anchor_left = 0.5
	stage.anchor_right = 0.5
	stage.anchor_top = 0.5
	stage.anchor_bottom = 0.5
	stage.offset_left = -TARGET
	stage.offset_right = TARGET
	stage.offset_top = -TARGET
	stage.offset_bottom = TARGET
	_root.add_child(stage)

	var mv: Dictionary = opts.get("move", {}) if opts.get("move") is Dictionary else {}
	var color := Color.from_string(str(mv.get("color", "#FFC914")), Color("#FFC914"))
	var icon := "star" if _kind == "cheer" else ("bolt" if str(opts.get("kind", "attack")) == "special" else "fist")

	_target = PanelContainer.new()
	_target.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFE58A") if _kind == "cheer" else color
	sb.border_color = INK
	sb.set_border_width_all(10)
	sb.set_corner_radius_all(int(TARGET))
	sb.corner_detail = 16
	sb.shadow_color = Color(0.04, 0.02, 0.12, 0.55)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(0, 14)
	var pad := TARGET * 0.17
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	_target.add_theme_stylebox_override("panel", sb)
	_target.custom_minimum_size = Vector2(TARGET, TARGET)
	_target.size = Vector2(TARGET, TARGET)
	_target.position = Vector2(TARGET, TARGET) * 0.5
	_target.pivot_offset = _target.size * 0.5
	var tr := TextureRect.new()
	tr.texture = TFChallengeView._tex(icon)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target.add_child(tr)
	_target.gui_input.connect(_on_target_input)

	if _kind == "ring":
		# the ring lands on the button at the end of every beat (judgeRing)
		_ring_node = RingDraw.new()
		_ring_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ring_node.size = Vector2(TARGET, TARGET)
		_ring_node.position = _target.position
		_ring_node.pivot_offset = _ring_node.size * 0.5
		stage.add_child(_ring_node)
		stage.add_child(_target)
		_ring_node.move_to_front()
		var beat := float(_ring.get("beat", 1600)) / 1000.0
		_ring_node.scale = Vector2(2, 2)
		_ring_node.modulate.a = 0.35
		_ring_tw = _ring_node.create_tween().set_loops()
		_ring_tw.tween_property(_ring_node, "scale", Vector2.ONE, beat).from(Vector2(2, 2))
		_ring_tw.parallel().tween_property(_ring_node, "modulate:a", 1.0, beat * 0.92).from(0.35)
	else:
		stage.add_child(_target)
		if not bool(Save.setting("reducedMotion", false)):
			var tw := _target.create_tween().set_loops()
			tw.tween_property(_target, "scale", Vector2(1.08, 1.08), 0.45).set_trans(Tween.TRANS_SINE)
			tw.tween_property(_target, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)

	_word = Glass.label("", 100, Color("#FFC914"), 18)
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word.size = Vector2(TARGET * 4, 140)
	_word.position = Vector2(-TARGET, -40)
	_word.modulate.a = 0.0
	stage.add_child(_word)

	_root.create_tween().tween_property(_root, "modulate:a", 1.0, 0.2)


func _on_target_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_target.accept_event()
		_tap(_clock)


func _tap(ms: float) -> void:
	if not _running or _done:
		return
	if ms < SETTLE_MS:
		return
	_finish(TFSkillInput.judge_ring(ms, _ring) if _kind == "ring" else "cheer")


func _say_later(my: int) -> void:
	await get_tree().create_timer(0.2, false).timeout
	if my != _gen:
		return
	if bool(Save.setting("readAloud", true)) and float(Save.setting("voice", 1.0)) > 0.0:
		Sound.say("Tap when the ring lands!" if _kind == "ring" else "Tap the star to cheer!")


# an untapped ring is a miss (base hit) once its beats run out; the cheer star waits
func _timeout(my: int) -> void:
	await get_tree().create_timer(float(TFSkillInput.ring_timeout(_ring)) / 1000.0, false).timeout
	if my != _gen or _done:
		return
	_finish("support")


func _finish(q: String) -> void:
	if _done:
		return
	_done = true
	var my := _gen
	if _ring_tw:
		_ring_tw.pause()
	_word.text = WORD.get(q, "")
	_word.create_tween().tween_property(_word, "modulate:a", 1.0, 0.12)
	if q == "indep":
		var sb: StyleBoxFlat = _target.get_theme_stylebox("panel").duplicate()
		sb.shadow_color = Color("#FFC914")
		sb.shadow_size = 18
		sb.shadow_offset = Vector2.ZERO
		_target.add_theme_stylebox_override("panel", sb)
	_target.pivot_offset = _target.size * 0.5
	var pt := _target.create_tween()
	pt.tween_property(_target, "scale", Vector2(0.94, 0.94), 0.06)
	pt.tween_property(_target, "scale", Vector2.ONE, 0.14)
	Sound.sfx("select" if q == "support" else "correct")
	if bool(Save.setting("haptics", true)):
		Input.vibrate_handheld(40 if q == "indep" else 20)
	await get_tree().create_timer(0.65 if q == "indep" else 0.52, false).timeout
	if my != _gen:
		return
	var tw := _root.create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.24)
	await tw.finished
	if my != _gen:
		return
	_gen += 1
	_teardown()
	_finished.emit(q)


func _teardown() -> void:
	_running = false
	set_process(false)
	if _root:
		_root.queue_free()
	_root = null
	_ring_tw = null


class RingDraw extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		draw_arc(c, r, 0, TAU, 64, Color("#14111A"), 22.0, true)
		draw_arc(c, r, 0, TAU, 64, Color.WHITE, 14.0, true)
