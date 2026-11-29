# Headless test of the gear-up screen (scenes/gear/gear.gd).
#   godot --headless --path godot -s res://tests/test_gear.gd
# A new toy skips gear; a levelled toy opens it from toy pick; locked armor and
# moves can't be picked; open ones save at once and reach the fight; FIGHT goes on
# to the mode the child chose. The real save is put back at the end.
extends SceneTree

var passed := 0
var failed := 0
var G: Node
var S: Node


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


func _main() -> void:
	G = root.get_node("Game")
	S = root.get_node("Save")
	await frames(2)
	var keep: Dictionary = S.data.duplicate(true)
	S.data = S.default_save()
	S.data["progress"]["battles"] = 3

	# a brand-new toy has nothing to choose, so GO skips gear
	G.goto("toy_pick", {"mode": "arcade"})
	await frames()
	G.current._pick("rex", false)
	G.current._go()
	await frames()
	ok(G.current_name == "arcade", "a new toy goes straight to the quick fight picker")

	# level 10: Tough armor, Zippy and Heavy open; Speedy and Heal still locked
	S.data["toys"] = {"rex": {"xp": TFGear.toy_xp_for_level(10), "level": 10}}
	G.goto("toy_pick", {"mode": "arcade"})
	await frames()
	G.current._pick("rex", false)
	G.current._go()
	await frames()
	ok(G.current_name == "gear", "a levelled toy opens gear up")
	var gs = G.current
	ok(gs.u.armors.has("tough") and not gs.u.armors.has("swift"), "level 10 opens Tough, not Speedy")
	ok(gs.armor_box.get_child_count() == 5, "five armor tiles, locked ones shown")
	ok(gs.move_box.get_child_count() == 4, "one row per move slot")
	ok(gs.form_box.get_child_count() == 0, "no looks row before the first evolution")

	gs._pick_armor("swift")
	await frames(1)
	ok(gs.kit.armor == "classic", "a locked armor can't be picked")
	ok(gs.caption.text.contains("15"), "the caption says when it opens")
	gs._pick_armor("tough")
	await frames(1)
	ok(S.data.toys.rex.kit.armor == "tough", "Tough is saved at once")
	gs._pick_move("power", "healing")
	await frames(1)
	ok(gs.kit.moves.power == "signature", "a locked move style can't be picked")
	gs._pick_move("quick", "zippy")
	gs._pick_move("power", "heavy")
	await frames(1)
	ok(S.data.toys.rex.kit.moves.quick == "zippy" and S.data.toys.rex.kit.moves.power == "heavy", "move styles saved")
	ok(int(S.data.toys.rex.xp) == TFGear.toy_xp_for_level(10), "picking gear keeps the toy's xp")

	# FIGHT goes on to the quick fight picker with the hero
	gs._go()
	await frames()
	ok(G.current_name == "arcade" and G.current.hero == "rex", "FIGHT carries on to the quick fight picker")

	# the fight uses the kit
	G.start_battle({"hero": "rex", "foe": "tree", "arena": "castle", "from": "arcade", "vs": false})
	await frames(4)
	var b = G.current
	var def: Dictionary = b.chars["rex"]
	ok(def.kit.armor == "tough", "the fight uses Tough armor")
	ok(def.maxHp == TFUtil.jround(root.get_node("Data").char_def("rex").maxHp * 1.15), "Tough adds health in the fight")
	var styles := {}
	for m in def.moves:
		styles[m.slot] = m.get("style", "signature")
	ok(styles.quick == "zippy" and styles.power == "heavy", "the fight uses the picked move styles")

	# an evolved toy gets the looks row, and an older look can be picked
	S.data["toys"] = {"rex": {"xp": TFGear.toy_xp_for_level(36), "level": 36}}
	G.goto("gear", {"hero": "rex", "mode": "tournament"})
	await frames()
	gs = G.current
	ok(gs.form_box.get_child_count() == 3, "level 36 shows three looks")
	gs._pick_form(0)
	await frames(1)
	ok(S.data.toys.rex.kit.form == 0, "the base look is saved")
	gs._pick_form(2)
	await frames(1)
	ok(S.data.toys.rex.kit.form == null, "picking the newest look clears the choice")
	gs._go()
	await frames()
	ok(G.current_name == "ladder", "FIGHT in a tournament opens the ladder")

	# preview: DONE goes back without starting anything
	G.goto("gear", {"hero": "rex", "mode": "arcade", "preview": true})
	await frames()
	G.current._go()
	await frames()
	ok(G.current_name == "toy_pick", "DONE in preview goes back to toy pick")

	S.data = keep
	S.write()
	if is_instance_valid(G.current):
		G.current.queue_free()
	await frames(4)
	print("test_gear: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
