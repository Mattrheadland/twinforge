# Pick your toy: a roster grid of portrait tiles on the right (tap one: it lights
# up, says its name and steps onto the plinth on the left), the picked toy's name
# under it, and GO starts the fight against a foe picked for you.
extends Node

var stage: ToyStage
var picked := ""
var cards := {}
var go: Button
var name_l: Label
var mode := ""   # "tournament" | "arcade" | "" (straight into a fight)

const TILE := Vector2(232, 232)
const GAP := 18.0
const COLS := 4

func setup(args: Dictionary) -> void:
	mode = String(args.get("mode", ""))

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	stage = ToyStage.mount(self)
	# the toy stands centred in the left part of the screen; the grid fills the right
	stage.cam.position = Vector3(2.15, 1.45, 6.9)
	stage.cam.look_at(Vector3(2.15, 1.0, 0), Vector3.UP)
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var head := Glass.label("Pick your toy!", 76, Glass.GOLD, 20)
	head.position = Vector2(0, 4)
	head.size = Vector2(1920, 100)
	ui.add_child(head)
	var ids: Array = Data.playable_ids()
	var rows := int(ceil(ids.size() / float(COLS)))
	var x0 := 1880.0 - COLS * TILE.x - (COLS - 1) * GAP
	var y0 := 124.0
	# a big frosted glass card behind the grid
	var gw := COLS * TILE.x + (COLS - 1) * GAP
	var gh := rows * TILE.y + (rows - 1) * GAP
	var card := Glass.frost(Vector2(gw + 52, gh + 48), Color(0.55, 0.45, 1.0, 0.16), 44.0)
	card.position = Vector2(x0 - 26, y0 - 24)
	ui.add_child(card)
	for i in ids.size():
		var id: String = ids[i]
		var t := Tile.make(Tile.toy_tex(id), String(Data.char_def(id).get("name", id)).to_upper(), TFLook.color(id), TILE, false, 24)
		t.position = Vector2(x0 + (i % COLS) * (TILE.x + GAP), y0 + (i / COLS) * (TILE.y + GAP))
		t.pressed.connect(_pick.bind(id, true))
		ui.add_child(t)
		cards[id] = t
	# the picked toy's name on a banner under the plinth
	var plate := Glass.frost(Vector2(620, 92), Color(0.06, 0.04, 0.14, 0.62), 46.0, 0.5, 0.0)
	plate.position = Vector2(70, 845)
	ui.add_child(plate)
	var rim := Panel.new()
	var rsb := Glass.panel(Color.TRANSPARENT, 46)
	rsb.draw_center = false
	rsb.shadow_size = 0
	rim.add_theme_stylebox_override("panel", rsb)
	rim.position = plate.position
	rim.size = plate.size
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(rim)
	name_l = Glass.label("", 50, Color.WHITE, 14)
	name_l.position = plate.position
	name_l.size = plate.size
	ui.add_child(name_l)
	var home := Glass.pill("BACK", Color("#6A6F86"), Vector2(220, 100), 40)
	home.position = Vector2(40, 22)  # top corner, away from the big GO
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("modes" if mode != "" else "title"))
	ui.add_child(home)
	go = Glass.pill("GO!", Color("#2E9E44"), Vector2(330, 120), 70)
	var grid_bottom := y0 + rows * TILE.y + (rows - 1) * GAP
	go.position = Vector2(x0 + (COLS * TILE.x + (COLS - 1) * GAP) * 0.5 - 165, minf(grid_bottom + 26, 1080 - 136))
	go.pressed.connect(_go)
	ui.add_child(go)
	_bob(go)
	var last: String = Save.data.get("lastToy", "")
	_pick(last if last in ids else (ids[0] if ids.size() > 0 else "rex"), false)
	(cards[picked] as Button).grab_focus.call_deferred()
	Sound.music("title")
	Sound.say("Pick your toy!")

func _pick(id: String, speak: bool) -> void:
	picked = id
	stage.show_toy(id)
	for k in cards:
		Tile.mark(cards[k], k == id)
	name_l.text = String(Data.char_def(id).get("name", id)).to_upper()
	name_l.add_theme_color_override("font_color", TFLook.color(id).lightened(0.35))
	if speak:
		Sound.sfx("select")
		Sound.say(String(Data.char_def(id).get("name", "")))

func _bob(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "scale", Vector2(1.05, 1.05), 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

func _go() -> void:
	if picked == "":
		return
	Sound.sfx("ready")
	Save.data["lastToy"] = picked
	Save.write()
	# Choose Character -> Choose Armor -> Choose Moves -> Battle, skipped while the
	# toy has nothing to choose yet (src/main.js goSelect / gearUp)
	if TFGear.has_choices(Save.data.get("toys", {}).get(picked, {})):
		Game.goto("gear", {"hero": picked, "mode": mode})
	else:
		Game.go_with_toy(picked, mode)
