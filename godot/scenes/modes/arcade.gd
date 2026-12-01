# Quick Fight: pick who to fight and where (or SURPRISE! for either), then FIGHT!
# One fight; a win counts toward the arcade record. Matches modes-ui.js arcade.
extends Node

# only the ids: arenas.gd itself loads every arena (the fight loads it behind the VS card)
const ArenaIds := preload("res://scenes/battle/arena_ids.gd")

var hero := ""
var foe := ""       # "" = surprise
var arena := ""     # "" = surprise
var foe_btns := {}
var arena_btns := {}

func setup(args: Dictionary) -> void:
	hero = String(args.get("hero", Save.data.get("lastToy", "rex")))

const FOE_TILE := Vector2(172, 172)
const ARENA_TILE := Vector2(296, 172)

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var head := Glass.label("Who do you want to fight?", 60, Glass.GOLD, 18)
	head.position = Vector2(0, 14)
	head.size = Vector2(1920, 84)
	ui.add_child(head)
	# foes: a roster grid of portrait tiles, SURPRISE! first
	var foe_ids: Array = [""]
	for id in Data.playable_ids():
		if id != hero:
			foe_ids.append(id)
	var fcols := int(ceil(foe_ids.size() / 2.0))
	var fx0 := 960.0 - (fcols * FOE_TILE.x + (fcols - 1) * 14.0) * 0.5
	var fcard := Glass.frost(Vector2(fcols * FOE_TILE.x + (fcols - 1) * 14.0 + 40, 2 * FOE_TILE.y + 14 + 28), Color(0.55, 0.45, 1.0, 0.16), 38.0)
	fcard.position = Vector2(fx0 - 20, 88)
	ui.add_child(fcard)
	for i in foe_ids.size():
		var id: String = foe_ids[i]
		var t: Button
		if id == "":
			t = Tile.make(null, "SURPRISE!", Color("#8A4FD0"), FOE_TILE, false, 22)
		else:
			t = Tile.make(Tile.toy_tex(id), String(Data.char_def(id).get("name", id)).to_upper(), TFLook.color(id), FOE_TILE, false, 19)
		t.position = Vector2(fx0 + (i % fcols) * (FOE_TILE.x + 14.0), 102 + (i / fcols) * (FOE_TILE.y + 14.0))
		t.pressed.connect(_foe.bind(id))
		ui.add_child(t)
		foe_btns[id] = t

	var where := Glass.label("Where?", 48, Glass.GOLD, 16)
	where.position = Vector2(0, 467)
	where.size = Vector2(1920, 52)
	ui.add_child(where)
	# arenas: picture tiles of each arena, SURPRISE! first
	var arena_ids: Array = [""]
	var defs: Dictionary = TFModes.arenas()
	for id in TFModes.arena_ids():
		if ArenaIds.IDS.has(id):
			arena_ids.append(id)
	var acols := int(ceil(arena_ids.size() / 2.0))
	var ax0 := 960.0 - (acols * ARENA_TILE.x + (acols - 1) * 16.0) * 0.5
	var acard := Glass.frost(Vector2(acols * ARENA_TILE.x + (acols - 1) * 16.0 + 40, 2 * ARENA_TILE.y + 16 + 28), Color(0.55, 0.45, 1.0, 0.16), 38.0)
	acard.position = Vector2(ax0 - 20, 522)
	ui.add_child(acard)
	for i in arena_ids.size():
		var id: String = arena_ids[i]
		var t: Button
		if id == "":
			t = Tile.make(null, "SURPRISE!", Color("#8A4FD0"), ARENA_TILE, true, 22)
		else:
			var nm := String(defs[id].get("name", id)).to_upper()
			t = Tile.make(Tile.arena_tex(id), nm, Color("#3B5C8C"), ARENA_TILE, true, 22 if nm.length() <= 16 else 19)
		t.position = Vector2(ax0 + (i % acols) * (ARENA_TILE.x + 16.0), 536 + (i / acols) * (ARENA_TILE.y + 16.0))
		t.pressed.connect(_arena.bind(id))
		ui.add_child(t)
		arena_btns[id] = t

	var home := Glass.pill("BACK", Color("#6A6F86"), Vector2(220, 100), 40)
	home.position = Vector2(40, 12)
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("toy_pick", {"mode": "arcade"}))
	ui.add_child(home)
	var go := Glass.pill("FIGHT!", Color("#2E9E44"), Vector2(380, 116), 62)
	go.position = Vector2(960 - 190, 1080 - 130)
	go.pressed.connect(_go)
	ui.add_child(go)
	_foe("", false)
	_arena("", false)
	go.grab_focus.call_deferred()
	Sound.music("title")
	Sound.say("Who do you want to fight?")

func _mark(btns: Dictionary, sel: String) -> void:
	for k in btns:
		Tile.mark(btns[k], k == sel)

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
		if ArenaIds.IDS.has(id):
			built.append(id)
	var run := TFModes.new_run("arcade", hero, {"chars": Data.characters, "roster": roster,
		"foeId": foe if foe != "" else null, "arenaId": arena if arena != "" else built[randi() % built.size()]})
	Game.set_run("arcade", run)
	var s: Dictionary = TFModes.current(run)
	Game.start_battle({"hero": hero, "foe": String(s.foeId), "arena": String(s.arenaId), "from": "arcade"})
