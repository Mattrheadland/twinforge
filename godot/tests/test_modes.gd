# Headless test of the modes menu, the tournament ladder and Quick Fight
# (scenes/modes/*), with the run bookkeeping in Game.finish_battle.
#   godot --headless --path godot -s res://tests/test_modes.gd
# Plays a whole tournament by handing finish_battle wins (and one loss), checks the
# run moves one stop per win, a loss changes nothing, the last win gives a trophy
# and CHAMPION!, then a Quick Fight with a picked foe and arena. The real save is
# put back at the end.
extends SceneTree

var passed := 0
var failed := 0
var G: Node
var S: Node
var D: Node


func _initialize() -> void:
	_main.call_deferred()


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)


func frames(n := 3) -> void:
	for i in n:
		await process_frame


func screen() -> String:
	return G.current_name


func _main() -> void:
	G = root.get_node("Game")
	S = root.get_node("Save")
	D = root.get_node("Data")
	await frames(2)
	var keep: Dictionary = S.data.duplicate(true)
	S.data = S.default_save()
	S.data["progress"]["battles"] = 3   # not a first session
	S.data["settings"]["setupOffered"] = true   # the grown-up setup offer has its own test (test_grownup)

	# menu
	G.goto("modes")
	await frames()
	ok(screen() == "modes", "modes screen opens")
	var buttons := _buttons(G.current)
	ok(buttons.size() >= 3, "modes shows tournament, quick fight and back (%d buttons)" % buttons.size())

	# pick a toy for the tournament
	var ids: Array = D.playable_ids()
	var hero: String = ids[0]
	G.goto("toy_pick", {"mode": "tournament"})
	await frames()
	ok(screen() == "toy_pick", "toy pick opens for the tournament")
	G.current._pick(hero, false)
	G.current._go()
	await frames()
	ok(screen() == "ladder", "GO opens the ladder")
	var run: Dictionary = S.data["runs"]["tournament"]
	var stops: int = run.path.size()
	ok(TFModes.is_valid_run(run, D.characters), "a valid tournament run is saved")
	ok(stops == min(TFModes.TOURNAMENT_STOPS, ids.size() - 1), "tournament has %d stops" % stops)
	ok(bool(run.path[stops - 1].get("boss", false)), "last stop is the giant")
	for s in run.path:
		ok(ids.has(s.foeId) and s.foeId != hero, "stop foe %s is playable and not the hero" % s.foeId)

	# a loss changes nothing
	_set_opts("tournament", hero, run)
	G.finish_battle({"result": "lose", "hero": hero, "stars": 0, "xp": 5, "player": {}})
	await frames()
	ok(screen() == "result", "a loss shows the result screen")
	ok(int(S.data["runs"]["tournament"].step) == 0, "a loss keeps the run on stop 1")

	# win every stop
	for i in stops:
		run = S.data["runs"]["tournament"]
		_set_opts("tournament", hero, run)
		G.finish_battle({"result": "win", "hero": hero, "stars": 2, "xp": 30, "player": {"from": 0.1, "to": 0.3}})
		await frames()
		ok(screen() == "result", "win %d shows the result screen" % (i + 1))
		ok(int(S.data["runs"]["tournament"].step) == i + 1, "win %d moves the run on" % (i + 1))
		G.current._next(true)
		await frames()
		ok(screen() == "ladder", "NEXT after win %d goes back to the ladder" % (i + 1))
	run = S.data["runs"]["tournament"]
	ok(bool(run.done), "the run is done after the last stop")
	ok(int(run.stars) == stops * 2, "stars add up")
	ok(int(S.data["records"].get("trophies", 0)) == 1, "one trophy recorded")
	ok(_has_text(G.current, "CHAMPION!"), "ladder shows CHAMPION!")
	# a finished run never moves again or gives a second trophy
	_set_opts("tournament", hero, run)
	G.finish_battle({"result": "win", "hero": hero, "stars": 3, "xp": 30, "player": {}})
	await frames()
	ok(int(S.data["records"].get("trophies", 0)) == 1, "no second trophy for the same run")
	G.goto("modes")
	await frames()
	ok(_has_text(G.current, "Trophies: 1"), "modes shows the trophy count")

	# play again starts a fresh run
	G.goto("ladder")
	await frames()
	G.current._again()
	await frames()
	ok(screen() == "toy_pick" and S.data["runs"]["tournament"] == null, "PLAY AGAIN clears the run and picks a toy")

	# quick fight
	G.goto("toy_pick", {"mode": "arcade"})
	await frames()
	G.current._pick(hero, false)
	G.current._go()
	await frames()
	if screen() == "gear":   # the toy Forged-Up in the tournament, so it has a look to choose first
		G.current._go()
		await frames()
	ok(screen() == "arcade", "GO opens the quick fight picker")
	var foe: String = ids[1] if ids.size() > 1 else ids[0]
	ok(not G.current.foe_btns.has(hero), "the hero is not in the foe list")
	ok(G.current.arena_btns.size() >= 2, "arenas listed (%d)" % G.current.arena_btns.size())
	G.current._foe(foe, false)
	G.current._arena("castle", false)
	G.current._go()
	await frames(1)
	var arun = S.data["runs"]["arcade"]
	ok(TFModes.is_valid_run(arun, D.characters), "a valid arcade run is saved")
	ok(arun.path[0].foeId == foe and arun.path[0].arenaId == "castle", "the picked foe and arena are used")
	ok(G.battle_opts.get("foe") == foe and G.battle_opts.get("arena") == "castle" and G.battle_opts.get("from") == "arcade", "the fight starts with the picks")
	G.finish_battle({"result": "win", "hero": hero, "stars": 3, "xp": 30, "player": {}})
	await frames()
	ok(S.data["runs"]["arcade"] == null, "an arcade win clears the run")
	ok(int(S.data["records"].get("arcadeWins", 0)) == 1, "the arcade win is recorded")
	G.current._next(true)
	await frames()
	ok(screen() == "arcade", "NEXT after a quick fight win picks again")
	# surprise picks still give a real foe and a built arena
	G.current._foe("", false)
	G.current._arena("", false)
	G.current._go()
	await frames(1)
	arun = S.data["runs"]["arcade"]
	ok(ids.has(arun.path[0].foeId) and arun.path[0].foeId != hero, "surprise foe is playable")
	ok(load("res://scenes/battle/arenas.gd").BUILDERS.has(arun.path[0].arenaId), "surprise arena has a 3D build")
	ok(load("res://scenes/battle/arenas.gd").ids_match(), "arena_ids.gd lists exactly the arenas with a 3D build")

	# title PLAY goes to the modes menu
	G.goto("title")
	await frames()
	G.current._play()
	await frames()
	ok(screen() == "modes", "PLAY opens the modes menu")

	S.data = keep
	S.write()
	if is_instance_valid(G.current):
		G.current.queue_free()
	await frames(4)
	print("test_modes: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _set_opts(mode: String, hero: String, run: Dictionary) -> void:
	var s = TFModes.current(run)
	G.battle_opts = {"hero": hero, "foe": s.foeId if s else "tree", "arena": s.arenaId if s else "bedroom", "from": mode}


func _buttons(n: Node) -> Array:
	var out := []
	for c in n.find_children("*", "Button", true, false):
		out.append(c)
	return out


func _has_text(n: Node, t: String) -> bool:
	for c in n.find_children("*", "Label", true, false):
		if (c as Label).text == t:
			return true
	return false
