# The Gloom Zoo (the campaign story, core/story.gd): a wall of 21 cages, one for every
# toy the hunter caught. A toy still caught shows as a dark silhouette behind bars; a
# toy you brought home shows in colour with a HOME tag. Under each, three dots count its
# popped Shadow Twins; three earn its Shadow look, which the Kid can switch on here and
# then wear into any fight. Everything is earned on the board: nothing random, nothing
# for sale.
extends Node

const COLS := 7
const CELL := Vector2(228, 262)
const GAP := Vector2(14, 12)
const GLOOM := Color("#B98CFF")

var st: Dictionary = {}
var ui: CanvasLayer
var _cells := {}

func _ready() -> void:
	st = TFStory.fix(Save.data.get("story"))
	Save.data["story"] = st
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.03, 0.12, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(dim)
	ui = CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)

	var pip := Pip.new()
	pip.position = Vector2(1390, 14)
	pip.size = Vector2(140, 140)
	ui.add_child(pip)
	var head := Glass.label(TFStory.line("zoo_title"), 72, GLOOM, 18)
	head.position = Vector2(0, 26)
	head.size = Vector2(1920, 96)
	ui.add_child(head)
	var n := TFStory.home_count(st)
	var all := TFStory.ZOO_ORDER.size()
	var sub := Glass.label(TFStory.line("zoo_all") if n >= all else "%d of %d toys are home" % [n, all], 38, Color.WHITE, 10)
	sub.position = Vector2(0, 112)
	sub.size = Vector2(1920, 56)
	ui.add_child(sub)

	var grid_w := COLS * CELL.x + (COLS - 1) * GAP.x
	var x0 := 960.0 - grid_w * 0.5
	var y0 := 186.0
	for i in all:
		var id: String = TFStory.ZOO_ORDER[i]
		var c := _cell(id)
		c.position = Vector2(x0 + (i % COLS) * (CELL.x + GAP.x), y0 + (i / COLS) * (CELL.y + GAP.y))
		c.pivot_offset = CELL * 0.5
		c.scale = Vector2.ONE * 0.7
		c.modulate.a = 0.0
		ui.add_child(c)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(c, "scale", Vector2.ONE, 0.25).set_delay(0.02 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "modulate:a", 1.0, 0.18).set_delay(0.02 * i)

	var home := Glass.pill("BACK", Color("#6A6F86"), Vector2(220, 100), 40)
	home.position = Vector2(40, 30)
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("modes"))
	ui.add_child(home)
	Sound.music("title")
	Sound.say(TFStory.line("zoo_all") if n >= all else TFStory.line("zoo_sub"))

static func toy_name(id: String) -> String:
	if Roster.HEROES.has(id) or Roster.MINIONS.has(id):
		return Roster.display_name(id)
	var d: Dictionary = Data.char_def(id)
	return str(d.get("name", id))

func _cell(id: String) -> Button:
	var home := TFStory.is_home(st, id)
	var b := Button.new()
	b.size = CELL
	b.custom_minimum_size = CELL
	b.focus_mode = Control.FOCUS_ALL
	var box := Glass.panel(Color(0.12, 0.08, 0.2, 0.9) if not home else Color(0.1, 0.16, 0.14, 0.9), 30,
		GLOOM.darkened(0.2) if not home else Color("#7FE08A"))
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(s, box)
	var pic := TextureRect.new()
	pic.texture = Tile.toy_tex(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = Vector2(18, 14)
	pic.size = Vector2(CELL.x - 36, 150)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var bars := Bars.new()
	bars.position = pic.position
	bars.size = pic.size
	b.add_child(bars)
	var nm := Glass.label(toy_name(id) if home else "???", 24, Color.WHITE, 8)
	nm.position = Vector2(6, 168)
	nm.size = Vector2(CELL.x - 12, 40)
	nm.clip_text = true
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nm)
	var dots := Dots.new()
	dots.position = Vector2(CELL.x * 0.5 - 60, 212)
	dots.size = Vector2(120, 36)
	b.add_child(dots)
	var tag := Glass.label("", 22, Color("#7FE08A"), 8)
	tag.position = Vector2(0, 2)
	tag.size = Vector2(CELL.x, 30)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tag)
	_cells[id] = {"b": b, "pic": pic, "bars": bars, "dots": dots, "tag": tag, "name": nm}
	_paint(id)
	b.pressed.connect(_tap.bind(id))
	return b

func _paint(id: String) -> void:
	var c: Dictionary = _cells[id]
	var home := TFStory.is_home(st, id)
	var real_foe := not TFStory.is_shadow(id)
	(c.pic as TextureRect).modulate = Color.WHITE if home else Color(0.13, 0.06, 0.24)
	(c.bars as Bars).on = not home
	(c.dots as Dots).count = TFStory.pops(st, id)
	(c.dots as Dots).goal = TFStory.skin_goal()
	(c.dots as Dots).visible = not real_foe
	var tag: Label = c.tag
	if TFStory.wearing(st, id):
		tag.text = "SHADOW LOOK ON"
		tag.add_theme_color_override("font_color", GLOOM)
		(c.pic as TextureRect).modulate = Color(0.62, 0.48, 0.95)
	elif TFStory.has_skin(st, id):
		tag.text = "SHADOW LOOK!"
		tag.add_theme_color_override("font_color", GLOOM)
	elif home:
		tag.text = "HOME"
		tag.add_theme_color_override("font_color", Color("#7FE08A"))
	else:
		tag.text = ""

## A tap: a toy that's home says hello (and switches its earned Shadow look on or off);
## a toy still caught tells the Kid how to free it.
func _tap(id: String) -> void:
	var c: Dictionary = _cells[id]
	var b: Button = c.b
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2.ONE * 0.92, 0.06)
	tw.tween_property(b, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if TFStory.has_skin(st, id):
		TFStory.set_wear(st, id, not TFStory.wearing(st, id))
		Save.write()
		Sound.sfx("reward" if TFStory.wearing(st, id) else "tap")
		Sound.say("Shadow look on!" if TFStory.wearing(st, id) else "%s is home!" % toy_name(id))
		_paint(id)
	elif TFStory.is_home(st, id):
		Sound.sfx("select")
		Sound.say("%s is home!" % toy_name(id))
	else:
		Sound.sfx("tap")
		Sound.say(TFStory.line("zoo_sub"))

## Cage bars over a caught toy, with a soft gloom glow behind them.
class Bars extends Control:
	var on := true:
		set(v):
			on = v
			queue_redraw()
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if not on:
			return
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2(w * 0.2, h * 0.1), Vector2(w * 0.6, h * 0.8)), Color(0.72, 0.55, 1.0, 0.10))
		var bar := Color("#2A1F3D")
		var hi := Color(0.75, 0.6, 1.0, 0.55)
		for i in 6:
			var x := w * (0.1 + 0.16 * i)
			draw_line(Vector2(x, 4), Vector2(x, h - 4), bar, 8.0, true)
			draw_line(Vector2(x - 2, 6), Vector2(x - 2, h - 6), hi, 2.0, true)
		draw_line(Vector2(6, 6), Vector2(w - 6, 6), bar, 10.0, true)
		draw_line(Vector2(6, h - 6), Vector2(w - 6, h - 6), bar, 10.0, true)

## Popped Shadow Twins toward the Shadow look: three gloomy dots.
class Dots extends Control:
	var count := 0:
		set(v):
			count = v
			queue_redraw()
	var goal := 3
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := 13.0
		var gap := size.x / goal
		for i in goal:
			var c := Vector2(gap * (i + 0.5), size.y * 0.5)
			draw_circle(c, r + 3.0, Glass.INK)
			draw_circle(c, r, Color("#B98CFF") if i < count else Color(1, 1, 1, 0.16))
