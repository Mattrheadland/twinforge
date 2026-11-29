# Pick your toy: the chosen toy turns on the plinth (left), the toys are big
# cards on the right (name + colour + a tap says the name), and GO starts the
# fight against a foe picked for you.
extends Node

var stage: ToyStage
var picked := ""
var cards := {}
var go: Button
var mode := ""   # "tournament" | "arcade" | "" (straight into a fight)

func setup(args: Dictionary) -> void:
	mode = String(args.get("mode", ""))

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	stage = ToyStage.mount(self)
	# shift the plinth into the left half of the screen
	# the toy stands centred in the left half; the names fill the right half
	stage.cam.position = Vector3(1.75, 1.55, 6.6)
	stage.cam.look_at(Vector3(1.75, 1.0, 0), Vector3.UP)
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var head := Glass.label("Pick your toy!", 80, Glass.GOLD, 20)
	head.position = Vector2(0, 26)
	head.size = Vector2(1920, 110)
	ui.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 14)
	grid.position = Vector2(960, 140)   # 12 toys: six rows of 80 end at 690, clear of GO
	ui.add_child(grid)
	var ids: Array = Data.playable_ids()
	for id in ids:
		var c := _card(id)
		grid.add_child(c)
		cards[id] = c
	var home := Glass.pill("BACK", Color("#6A6F86"), Vector2(220, 100), 40)
	home.position = Vector2(40, 30)  # top corner, away from the big GO
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("modes" if mode != "" else "title"))
	ui.add_child(home)
	go = Glass.pill("GO!", Color("#2E9E44"), Vector2(360, 130), 72)
	go.position = Vector2(1232, 730)  # right under the names, where the thumb already is
	go.pressed.connect(_go)
	ui.add_child(go)
	var last: String = Save.data.get("lastToy", "")
	_pick(last if last in ids else (ids[0] if ids.size() > 0 else "rex"), false)
	Sound.music("title")
	Sound.say("Pick your toy!")

func _card(id: String) -> Button:
	var def: Dictionary = Data.char_def(id)
	var col := TFLook.color(id)
	var b := Glass.pill(String(def.get("name", id)).to_upper(), col.darkened(0.15), Vector2(440, 80), 32)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.clip_text = true
	b.pressed.connect(func(): _pick(id, true))
	return b

func _pick(id: String, speak: bool) -> void:
	picked = id
	stage.show_toy(id)
	for k in cards:
		var c: Button = cards[k]
		c.modulate = Color.WHITE if k == id else Color(0.72, 0.72, 0.8)
		c.scale = Vector2.ONE * (1.06 if k == id else 1.0)
		c.pivot_offset = c.size * 0.5
	if speak:
		Sound.sfx("select")
		Sound.say(String(Data.char_def(id).get("name", "")))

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
