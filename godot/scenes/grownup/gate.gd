# The grown-up check in front of every grown-up screen (settings, the learning
# report, the player editor, the quick setup, more play time). Game.goto sends
# any grown-up screen here first, so a button, the quick setup or a ?scene= link
# all meet it. A multiplication written in words ("fourteen times six": a
# two-digit number, beyond the game's own times tables) typed on a big number
# pad. Never read aloud. A wrong answer brings new numbers; after three, or on
# BACK / LATER, it quietly goes back where it came from.
extends Node

const WORDS := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten",
	"eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
const TRIES := 3
const MAX_DIGITS := 3

var next := "settings"
var next_args := {}
var back: Array = ["title", {}]
var later := false   # the quick setup offer: LATER instead of BACK, and a word on what it is
var question := {}
var asked: Array = []   # this visit's questions, so a retry never repeats one
var typed := ""
var wrong := 0
var rng := RandomNumberGenerator.new()
var q_label: Label
var shown: Label
var note: Label
var done := false

## A new question: {"text": "fourteen times six", "answer": 84}, never one in `avoid`.
static func make_question(r: RandomNumberGenerator, avoid: Array = []) -> Dictionary:
	var q := {}
	while q.is_empty() or avoid.has(q.text):
		var a := r.randi_range(12, 19)
		var b := r.randi_range(3, 9)
		q = {"text": "%s times %s" % [WORDS[a], WORDS[b]], "answer": a * b}
	return q

func setup(args: Dictionary) -> void:
	next = String(args.get("next", "settings"))
	next_args = args.get("args", {}) if args.get("args") is Dictionary else {}
	if args.get("back") is Array and (args.back as Array).size() == 2:
		back = args.back
	later = bool(args.get("later", false))

func _ready() -> void:
	rng.randomize()
	var bgl := CanvasLayer.new()
	bgl.layer = -1
	add_child(bgl)
	var bd := Backdrop.new()
	bd.glow_col = Color(0.2, 0.25, 0.5)
	bgl.add_child(bd)
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var title := Glass.label("Quick grown-up setup" if later else "For grown-ups", 72, Glass.GOLD, 18)
	title.position = Vector2(0, 30)
	title.size = Vector2(1920, 100)
	ui.add_child(title)
	var leave := Glass.pill("LATER" if later else "BACK", Color("#6A6F86"), Vector2(260, 100), 40)
	leave.position = Vector2(40, 30)
	leave.pressed.connect(_leave)
	ui.add_child(leave)

	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", Glass.panel())
	panel.position = Vector2(100, 170)
	panel.size = Vector2(960, 760)
	ui.add_child(panel)
	var intro := _text(ui, ("Pick the age group, learning and a daily play time. It takes half a minute, and it's all in settings later too.\n\n"
		if later else "") + "To go on, type the answer:", 32, Color(1, 1, 1, 0.8), Vector2(150, 200), 860)
	intro.custom_minimum_size.y = 230 if later else 60
	q_label = _text(ui, "", 64, Color.WHITE, Vector2(150, 440 if later else 300), 860)
	q_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Glass.panel(Color(1, 1, 1, 0.08), 28, Color(1, 1, 1, 0.35)))
	box.position = Vector2(380, 600 if later else 500)
	box.size = Vector2(400, 150)
	ui.add_child(box)
	shown = Glass.label("", 96, Glass.GOLD, 14)
	shown.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(shown)
	note = _text(ui, "", 30, Color(1, 1, 1, 0.65), Vector2(150, 780 if later else 690), 860)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# the pad: 1-9, then DEL 0 OK; each key about a fingertip wide on a phone
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "DEL", "0", "OK"]
	for i in keys.size():
		var k: String = keys[i]
		var col := Color("#2E9E44") if k == "OK" else (Color("#6A6F86") if k == "DEL" else Color("#4E5BD8"))
		var b := Glass.pill(k, col, Vector2(200, 150), 64 if k.length() == 1 else 44)
		b.position = Vector2(1150 + (i % 3) * 225, 170 + int(i / 3.0) * 175)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_key.bind(k))
		ui.add_child(b)
	_new_question()
	Sound.say("Ask a grown-up to help!")

func _text(ui: CanvasLayer, t: String, size: int, col: Color, at: Vector2, w: float) -> Label:
	var l := Glass.label(t, size, col, 6, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = at
	l.size = Vector2(w, 0)
	l.custom_minimum_size = Vector2(w, 0)
	ui.add_child(l)
	return l

func _new_question() -> void:
	question = make_question(rng, asked)
	asked.append(question.text)
	q_label.text = String(question.text)
	typed = ""
	_show()

func _show() -> void:
	shown.text = typed if typed != "" else "_ _"

func _key(k: String) -> void:
	if done:
		return
	Sound.sfx("tap")
	if k == "DEL":
		typed = typed.substr(0, maxi(0, typed.length() - 1))
	elif k == "OK":
		_check()
		return
	elif typed.length() < MAX_DIGITS:
		typed += k
	_show()

func _check() -> void:
	if typed == "":
		return
	if int(typed) == int(question.answer):
		done = true
		Sound.sfx("select")
		Game.pass_gate(next, next_args)
		return
	wrong += 1
	if wrong >= TRIES:
		_leave()
		return
	note.text = "Not quite. Here's a new one."
	var tw := shown.create_tween()
	for dx in [-18.0, 18.0, -10.0, 0.0]:
		tw.tween_property(shown, "position:x", dx, 0.05)
	_new_question()

func _leave() -> void:
	if done:
		return
	done = true
	Sound.sfx("tap")
	Game.goto(String(back[0]), back[1] if back[1] is Dictionary else {})

# a keyboard works too (desktop, or a tablet with one)
func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	var kc: int = (e as InputEventKey).keycode
	if kc >= KEY_0 and kc <= KEY_9:
		_key(str(kc - KEY_0))
	elif kc >= KEY_KP_0 and kc <= KEY_KP_9:
		_key(str(kc - KEY_KP_0))
	elif kc == KEY_BACKSPACE:
		_key("DEL")
	elif kc == KEY_ENTER or kc == KEY_KP_ENTER:
		_key("OK")
	elif kc == KEY_ESCAPE:
		_leave()
	else:
		return
	get_viewport().set_input_as_handled()
