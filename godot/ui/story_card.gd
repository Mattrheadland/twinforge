## A story card: the campaign's chapter intros, boss moments and "Home!" rescues
## (core/story.gd, data/story.json). A storybook panel over the frozen screen with the
## speaker's picture (Pip, a toy, the Hunter, Czernobog, or the Forge Star for the
## storyteller), each line read aloud by Emma and shown as it's read. Lines move on by
## themselves when the voice ends, a tap moves on sooner, BACK shows and reads the line
## before again (after that the card waits for a tap on each line). SKIP (Matt, Dec 2): a tap
## moves on to the next line now, like pressing A through a chat; holding it for a second (a
## ring fills beside it) ends the card.
##   await StoryCard.play(host, "ch1")
##   await StoryCard.play_lines(host, "Home!", "Battle Rex is home!", tint, lines, {"cage": "rex"})
class_name StoryCard
extends CanvasLayer

signal done

const W := 1920.0
const H := 1080.0
## "gloom" is the hidden voice in the dark (Czernobog when you play him: nobody names him, eyes only)
const NAMES := {"pip": "PIP", "narrator": "", "hunter": "THE HUNTER", "payne": "THE HUNTER", "nightwing": "CZERNOBOG", "gloom": ""}
const VILLAINS := ["hunter", "payne", "nightwing", "gloom"]
# Pacing (Matt, Dec 1: "I don't want the cadence to be rushed at all", classic Nintendo):
# the picture settles before a line, and each line is held after it ends: longer after a
# question, longest after the villain or a dramatic line.
const SETTLE := 0.6
# the story characters with their own voices (Emma reads everyone else)
const VOICE_OF := {"pip": "pip", "hunter": "hunter", "payne": "hunter", "nightwing": "czernobog", "gloom": "czernobog"}
static func hold_after(who: String, text: String) -> float:
	var t := text.strip_edges()
	if who == "nightwing" or who == "gloom":
		return 1.0   # his own echo already rings out about a second: ~2 s of quiet in all
	if t.ends_with("...") or (t.ends_with("!") and who == "hunter"):
		return 1.8
	if t.ends_with("?"):
		return 1.3
	return 1.0

var kicker := ""
var title := ""
var tint := Color("#FFC640")
var lines: Array = []
var cage := ""          # a toy id: its cage bursts open on the first line
var _i := -1
var _root: Control
var _panel: Control
var _pic_box: Control
var _name_l: Label
var _text_l: Label
var _dots: HBoxContainer
var _next_arrow: Control
var _pip: Pip
var _reveal: Tween
var _line_gen := 0
var _tap_ok_at := 0
var _finished := false
var _line_done := false   # the current line has been read out: only then does a tap move on
var _back: Button
var _manual := false     # BACK was used: lines wait for a tap instead of moving on alone
var _caged := false
var _hold_t := -1.0      # how long SKIP has been held (-1: not held)
var _hold_ring: Control
var _skip_tap_at := 0
const HOLD_S := 1.0

static func play(host: Node, card_id: String, hero := "") -> void:
	var c := TFStory.card_for(card_id, hero)
	if c.is_empty() or c.get("lines", []).is_empty():
		return
	await play_lines(host, str(c.get("kicker", "")), str(c.get("title", "")), Color(str(c.get("tint", "#FFC640"))), c.lines)

static func play_lines(host: Node, kick: String, head: String, col: Color, ls: Array, opts := {}) -> void:
	if host == null or not host.is_inside_tree() or ls.is_empty():
		return
	var card := StoryCard.new()
	card.kicker = kick
	card.title = head
	card.tint = col
	card.lines = ls
	card.cage = str(opts.get("cage", ""))
	var freeze := host.has_method("_freeze_board")
	if freeze:
		host.call("_freeze_board", true)
	host.add_child(card)
	await card.done
	if freeze and is_instance_valid(host):
		host.call("_freeze_board", false)

func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	_root = Control.new()
	_root.size = Vector2(W, H)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_fit()
	get_tree().root.size_changed.connect(_fit)
	_build()
	_root.gui_input.connect(_on_input)
	_tap_ok_at = Time.get_ticks_msec() + 450   # the tap that opened the moment doesn't skip its first line
	Sound.sfx("whoosh")
	UIStyle.pop_in(_panel)
	_next()

func _exit_tree() -> void:
	if get_tree() and get_tree().root.size_changed.is_connected(_fit):
		get_tree().root.size_changed.disconnect(_fit)

# The card is laid out on a 1920 x 1080 page and scaled to fit any screen (the board
# runs a 1280 x 720 canvas, the menus 1920 x 1080), centred, with its dim filling the rest.
func _fit() -> void:
	if not is_inside_tree():
		return
	var vis := get_viewport().get_visible_rect()
	var s := minf(vis.size.x / W, vis.size.y / H)
	scale = Vector2(s, s)
	offset = vis.position + (vis.size - Vector2(W, H) * s) * 0.5

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.1, 0.78)
	dim.position = Vector2(-3000, -3000)
	dim.size = Vector2(W + 6000, H + 6000)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	if kicker != "":
		var k := Glass.label(kicker.to_upper(), 46, Glass.GOLD, 12)
		k.position = Vector2(0, 86)
		k.size = Vector2(W, 70)
		_root.add_child(k)
	var t := Glass.label(title, 104, tint.lightened(0.15), 22)
	t.position = Vector2(80, 150)
	t.size = Vector2(W - 160, 150)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(t)
	_panel = Control.new()
	_panel.position = Vector2(170, 370)
	_panel.size = Vector2(1580, 470)
	_panel.pivot_offset = _panel.size * 0.5
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_panel)
	var frost := Glass.frost(_panel.size, Color(tint.r, tint.g, tint.b, 0.14), 44.0)
	frost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(frost)
	_pic_box = Control.new()
	_pic_box.position = Vector2(36, 35)
	_pic_box.size = Vector2(400, 400)
	_pic_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_pic_box)
	_name_l = Glass.label("", 46, Glass.GOLD, 12)
	_name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name_l.position = Vector2(480, 34)
	_name_l.size = Vector2(1060, 70)
	_panel.add_child(_name_l)
	_text_l = Glass.label("", 56, Color.WHITE, 12)
	_text_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_l.position = Vector2(480, 100)
	_text_l.size = Vector2(1050, 330)
	_panel.add_child(_text_l)
	_next_arrow = NextArrow.new()
	_next_arrow.position = Vector2(1490, 400)
	_next_arrow.size = Vector2(56, 56)
	_next_arrow.visible = false
	_panel.add_child(_next_arrow)
	_dots = HBoxContainer.new()
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots.add_theme_constant_override("separation", 18)
	_dots.position = Vector2(0, 880)
	_dots.size = Vector2(W, 40)
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_dots)
	for i in lines.size():
		var d := Dot.new()
		d.custom_minimum_size = Vector2(26, 26)
		_dots.add_child(d)
	_back = Glass.pill("BACK", Color("#4F86E8"), Vector2(250, 104), 44)
	_back.position = Vector2(60, H - 104 - 50)
	_back.pressed.connect(_go_back)
	_back.visible = false
	_root.add_child(_back)
	var skip := Glass.pill("SKIP", Color("#6A6F86"), Vector2(250, 104), 44)
	skip.position = Vector2(W - 250 - 60, H - 104 - 50)
	skip.button_down.connect(func(): _hold_t = 0.0)
	skip.button_up.connect(_on_skip_up)
	_root.add_child(skip)
	_hold_ring = CineHoldRing.new()
	_hold_ring.position = Vector2(W - 250 - 60 - 112, H - 104 - 50 + 4)
	_hold_ring.size = Vector2(96, 96)
	_hold_ring.visible = false
	_root.add_child(_hold_ring)

## SKIP let go before the hold filled: the next line, now (a double tap counts once)
func _on_skip_up() -> void:
	if _hold_t < 0.0 or _finished:
		return
	_hold_t = -1.0
	_hold_ring.visible = false
	skip_line()

## a tap on SKIP: stop this line and go on to the next (the last line ends the card)
func skip_line() -> bool:
	if _finished or Time.get_ticks_msec() - _skip_tap_at < 300:
		return false
	_skip_tap_at = Time.get_ticks_msec()
	Sound.sfx("tap")
	Sound.stop_voice()
	if _reveal and _reveal.is_valid():
		_reveal.kill()
	if _pip:
		_pip.talking = false
	_next()
	return true

func _process(dt: float) -> void:
	if _hold_t < 0.0:
		return
	_hold_t += dt
	_hold_ring.visible = _hold_t > 0.18 and not _finished
	(_hold_ring as CineHoldRing).fill = clampf((_hold_t - 0.18) / (HOLD_S - 0.18), 0.0, 1.0)
	if _hold_t >= HOLD_S:
		_hold_t = -1.0
		_hold_ring.visible = false
		Sound.sfx("whoosh")
		_end()

func _on_input(e: InputEvent) -> void:
	var tap: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)
	if not tap or Time.get_ticks_msec() < _tap_ok_at:
		return
	_tap_ok_at = Time.get_ticks_msec() + 300
	_root.accept_event()
	if _reveal and _reveal.is_valid() and _reveal.is_running():
		_reveal.kill()
		_text_l.visible_ratio = 1.0
	# Matt's pacing (Dec 1): nothing rushed, every line lands before the next. A tap only
	# moves on once the current line has been read out; SKIP always works.
	if not _line_done:
		return
	_next()

## BACK: the line before, shown and read again.
func _go_back() -> void:
	if _finished or _i <= 0:
		return
	Sound.sfx("tap")
	_manual = true
	_tap_ok_at = Time.get_ticks_msec() + 300
	if _reveal and _reveal.is_valid():
		_reveal.kill()
	_i -= 2
	_next()

func _next() -> void:
	if _finished:
		return
	_i += 1
	if _i >= lines.size():
		_end()
		return
	_back.visible = _i > 0
	_line_gen += 1
	var my := _line_gen
	var l: Dictionary = lines[_i]
	var who := str(l.get("who", "narrator"))
	var text := str(l.get("text", ""))
	for j in _dots.get_child_count():
		(_dots.get_child(j) as Dot).state = 2 if j < _i else (1 if j == _i else 0)
		_dots.get_child(j).queue_redraw()
	_show_speaker(who)
	_text_l.text = text
	_text_l.visible_ratio = 0.0
	_next_arrow.visible = false
	_reveal = create_tween()
	_reveal.tween_property(_text_l, "visible_ratio", 1.0, clampf(text.length() * 0.022, 0.5, 2.2))
	if _i == 0 and cage != "" and not _caged:
		_caged = true
		_burst_cage()
	_line_done = false
	if who == "nightwing" or who == "gloom":
		Sound.sfx("thunder", 0.9)
	# the picture settles before anyone speaks (classic-Nintendo cadence, not rushed)
	await get_tree().create_timer(SETTLE).timeout
	if my != _line_gen or not is_inside_tree():
		return
	# a line can name its voice ("emma": the narrator reads it under a character's picture)
	var spoke := Sound.say(text, false, str(l.get("voice", VOICE_OF.get(who, ""))))
	if _pip:
		_pip.talking = spoke and who == "pip"
	# move on when the voice ends (or after a reading pause when there's no recording)
	var t0 := Time.get_ticks_msec()
	if spoke:
		while my == _line_gen and is_inside_tree() and (Sound.talking or Time.get_ticks_msec() - t0 < 900) and Time.get_ticks_msec() - t0 < 14000:
			await get_tree().process_frame
	else:
		await get_tree().create_timer(1.6 + text.length() * 0.055).timeout
	if my != _line_gen or not is_inside_tree():
		return
	if _pip:
		_pip.talking = false
	_line_done = true
	_next_arrow.visible = true
	if _manual:
		return   # after BACK the reader sets the pace: a tap moves on
	await get_tree().create_timer(hold_after(who, text)).timeout
	if my == _line_gen and is_inside_tree():
		_next()

func _show_speaker(who: String) -> void:
	for c in _pic_box.get_children():
		c.queue_free()
	_pip = null
	var villain := VILLAINS.has(who)
	var nm: String = NAMES.get(who, "")
	if nm == "" and who != "narrator" and who != "pip" and who != "gloom":
		nm = String(Data.char_def(who).get("name", who)).to_upper()
	_name_l.text = nm
	_name_l.add_theme_color_override("font_color", Color("#D6B4FF") if villain else Glass.GOLD)
	if who == "pip" or who == "narrator":
		var p := Pip.new()
		p.size = _pic_box.size
		p.face = who == "pip"
		_pic_box.add_child(p)
		_pip = p
		return
	var id: String = "payne" if who == "hunter" else ("nightwing" if who == "gloom" else who)
	var ring := Ring.new()
	ring.size = _pic_box.size
	ring.col = Color("#7A3FD0") if villain else tint
	_pic_box.add_child(ring)
	var pic := TextureRect.new()
	pic.texture = Tile.toy_tex(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = Vector2(30, 30)
	pic.size = _pic_box.size - Vector2(60, 60)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if who == "nightwing":
		pic.modulate = Color(0.62, 0.5, 0.85)
	elif who == "gloom":
		_add_gloom_eyes(pic)   # only eyes in the dark: no picture, no name
		pic.queue_free()
		return
	_pic_box.add_child(pic)
	pic.pivot_offset = pic.size * 0.5
	var tw := pic.create_tween()
	tw.tween_property(pic, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _burst_cage() -> void:
	var c := Cage.new()
	c.size = _pic_box.size
	_pic_box.add_child(c)
	Sound.sfx("bigHit")
	var tw := c.create_tween()
	tw.tween_interval(0.35)
	tw.tween_callback(func(): Sound.sfx("reward"))
	tw.tween_property(c, "open", 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): Sound.sfx("cheer"))
	tw.tween_callback(c.queue_free)

func _end() -> void:
	if _finished:
		return
	_finished = true
	_line_gen += 1
	Sound.stop_voice()
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.22)
	await tw.finished
	done.emit()
	queue_free()

# ---------------------------------------------------------------- drawn bits

class Dot extends Control:
	var state := 0   # 0 to come, 1 now, 2 done
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * (0.5 if state == 1 else 0.36)
		draw_circle(c, r, Color("#FFC640") if state == 1 else (Color(1, 1, 1, 0.75) if state == 2 else Color(1, 1, 1, 0.25)))

class NextArrow extends Control:
	var _t := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()
	func _draw() -> void:
		var dx := sin(_t * 6.0) * 6.0
		var s := size
		var pts := PackedVector2Array([Vector2(s.x * 0.2 + dx, s.y * 0.15), Vector2(s.x * 0.85 + dx, s.y * 0.5), Vector2(s.x * 0.2 + dx, s.y * 0.85)])
		draw_colored_polygon(pts, Color("#FFC640"))
		pts.append(pts[0])
		draw_polyline(pts, Color("#14111A"), 4.0, true)

## the round glowing frame behind a speaker's picture
class Ring extends Control:
	var col := Color("#FFC640")
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		for i in 3:
			draw_circle(c, r * (1.0 - i * 0.03), Color(col.r, col.g, col.b, 0.12 + i * 0.05))
		draw_circle(c, r * 0.9, Color(0.08, 0.05, 0.16, 0.85))
		draw_arc(c, r * 0.9, 0, TAU, 64, col, 7.0, true)

## gloom-cage bars over a freed toy that burst outward ("Home!")
class Cage extends Control:
	var open := 0.0:
		set(v):
			open = v
			queue_redraw()
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var a := 1.0 - open
		var bar := Color(0.22, 0.1, 0.36, a)
		var glow := Color(0.75, 0.4, 1.0, a)
		var n := 6
		for i in n:
			var x := size.x * (0.12 + 0.76 * i / float(n - 1))
			var side := -1.0 if x < size.x * 0.5 else 1.0
			var off := Vector2(side * open * size.x * 0.7, -open * size.y * 0.25 * (1.0 + i % 2))
			var top := Vector2(x, size.y * 0.06) + off
			var bot := Vector2(x + side * open * 60.0, size.y * 0.94) + off
			draw_line(top, bot, glow, 22.0, true)
			draw_line(top, bot, bar, 14.0, true)
		if open < 0.4:
			var rail := Color(0.22, 0.1, 0.36, 1.0 - open * 2.5)
			draw_line(Vector2(size.x * 0.08, size.y * 0.06 - open * 200), Vector2(size.x * 0.92, size.y * 0.06 - open * 200), rail, 18.0, true)
			draw_line(Vector2(size.x * 0.08, size.y * 0.94 + open * 200), Vector2(size.x * 0.92, size.y * 0.94 + open * 200), rail, 18.0, true)

## Two glowing eyes over the dark, for the voice nobody names.
func _add_gloom_eyes(pic: Control) -> void:
	var ew := maxf(pic.size.x * 0.16, 18.0)
	var eh := maxf(ew * 0.38, 7.0)
	for x in [0.36, 0.64]:
		var glow := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#FFD86B")
		sb.set_corner_radius_all(int(eh))
		sb.shadow_color = Color(1.0, 0.75, 0.25, 0.75)
		sb.shadow_size = int(eh * 1.2)
		glow.add_theme_stylebox_override("panel", sb)
		glow.size = Vector2(ew, eh)
		glow.position = pic.position + Vector2(pic.size.x * x - ew * 0.5, pic.size.y * 0.4)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pic_box.add_child(glow)
		var tw := glow.create_tween().set_loops()
		tw.tween_property(glow, "modulate:a", 0.55, 1.2).set_trans(Tween.TRANS_SINE)
		tw.tween_property(glow, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)
