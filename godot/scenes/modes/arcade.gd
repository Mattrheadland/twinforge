# Quick Fight: pick who to fight and where (or SURPRISE! for either), then FIGHT!
# One fight; a win counts toward the arcade record. Matches modes-ui.js arcade.
extends Node

const ArenaList := preload("res://scenes/battle/arenas.gd")

var hero := ""
var foe := ""       # "" = surprise
var arena := ""     # "" = surprise
var foe_btns := {}
var arena_btns := {}

func setup(args: Dictionary) -> void:
	hero = String(args.get("hero", Save.data.get("lastToy", "rex")))

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var head := Glass.label("Who do you want to fight?", 64, Glass.GOLD, 18)
	head.position = Vector2(0, 24)
	head.size = Vector2(1920, 90)
	ui.add_child(head)
	var foes := GridContainer.new()
	foes.columns = 5
	foes.add_theme_constant_override("h_separation", 18)
	foes.add_theme_constant_override("v_separation", 16)
	foes.position = Vector2(150, 120)
	ui.add_child(foes)
	var surprise_f := Glass.pill("SURPRISE!", Color("#8A4FD0"), Vector2(310, 100), 32)
	surprise_f.pressed.connect(func(): _foe(""))
	foes.add_child(surprise_f)
	foe_btns[""] = surprise_f
	for id in Data.playable_ids():
		if id == hero:
			continue
		var b := Glass.pill(String(Data.char_def(id).get("name", id)).to_upper(), TFLook.color(id).darkened(0.15), Vector2(310, 100), 28)
		b.clip_text = true
		b.pressed.connect(_foe.bind(id))
		foes.add_child(b)
		foe_btns[id] = b

	var where := Glass.label("Where?", 56, Glass.GOLD, 16)
	where.position = Vector2(0, 372)
	where.size = Vector2(1920, 80)
	ui.add_child(where)
	var arenas := GridContainer.new()
	arenas.columns = 5
	arenas.add_theme_constant_override("h_separation", 18)
	arenas.add_theme_constant_override("v_separation", 16)
	arenas.position = Vector2(150, 456)
	ui.add_child(arenas)
	var surprise_a := Glass.pill("SURPRISE!", Color("#8A4FD0"), Vector2(310, 100), 32)
	surprise_a.pressed.connect(func(): _arena(""))
	arenas.add_child(surprise_a)
	arena_btns[""] = surprise_a
	var defs: Dictionary = TFModes.arenas()
	for id in TFModes.arena_ids():
		if not ArenaList.BUILDERS.has(id):
			continue
		var nm := String(defs[id].get("name", id)).to_upper()
		var b := Glass.pill(nm, Color("#3B5C8C"), Vector2(310, 100), 24 if nm.length() <= 16 else 19)
		b.clip_text = true
		b.pressed.connect(_arena.bind(id))
		arenas.add_child(b)
		arena_btns[id] = b

	var home := Glass.pill("BACK", Color("#6A6F86"), Vector2(220, 100), 40)
	home.position = Vector2(40, 18)
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("toy_pick", {"mode": "arcade"}))
	ui.add_child(home)
	var go := Glass.pill("FIGHT!", Color("#2E9E44"), Vector2(380, 120), 64)
	go.position = Vector2(960 - 190, 1080 - 150)
	go.pressed.connect(_go)
	ui.add_child(go)
	_foe("", false)
	_arena("", false)
	go.grab_focus.call_deferred()
	Sound.music("title")
	Sound.say("Who do you want to fight?")

func _mark(btns: Dictionary, sel: String) -> void:
	for k in btns:
		var c: Button = btns[k]
		c.modulate = Color.WHITE if k == sel else Color(0.7, 0.7, 0.78)
		c.pivot_offset = c.size * 0.5
		c.scale = Vector2.ONE * (1.07 if k == sel else 1.0)

func _foe(id: String, speak := true) -> void:
	foe = id
	_mark(foe_btns, id)
	if speak:
		Sound.sfx("select")
		Sound.say("Surprise!" if id == "" else String(Data.char_def(id).get("name", "")))

func _arena(id: String, speak := true) -> void:
	arena = id
	_mark(arena_btns, id)
	if speak:
		Sound.sfx("select")
		Sound.say("Surprise!" if id == "" else String(TFModes.arenas()[id].get("name", "")))

func _go() -> void:
	Sound.sfx("ready")
	var roster: Array = Data.playable_ids()
	var built := []
	for id in TFModes.arena_ids():
		if ArenaList.BUILDERS.has(id):
			built.append(id)
	var run := TFModes.new_run("arcade", hero, {"chars": Data.characters, "roster": roster,
		"foeId": foe if foe != "" else null, "arenaId": arena if arena != "" else built[randi() % built.size()]})
	Game.set_run("arcade", run)
	var s: Dictionary = TFModes.current(run)
	Game.start_battle({"hero": hero, "foe": String(s.foeId), "arena": String(s.arenaId), "from": "arcade"})
