# Headless test of the toy's own level on the result screen (scenes/result/result.gd
# _toy_result, src/ui/gear-ui.js toyResult) and the battle handing it over, and the
# toy's Forge-Up bar and what's-next line (board_core/progress.gd).
#   godot --headless --path godot -s res://tests/test_result_toy.gd
extends SceneTree

var passed := 0
var failed := 0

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

func _texts(n: Node) -> Array:
	var out := []
	for l in n.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out

func _main() -> void:
	var G = root.get_node("Game")
	var S = root.get_node("Save")
	await frames(2)
	var keep: Dictionary = S.data.duplicate(true)
	S.data = S.default_save()
	var base := {"result": "win", "hero": "rex", "foe": "tree", "stars": 3, "xp": 20, "turns": 6, "player": {"from": 0, "to": 0.2, "level": 1}}

	var l14 := TFGear.toy_xp_for_level(14)
	var l15 := TFGear.toy_xp_for_level(15)
	G.goto("result", base.merged({"toy": {"id": "rex", "name": "Battle Rex", "from": {"xp": l14, "level": 14}, "to": {"xp": l15 + 5, "level": 15}}}))
	await frames(4)
	var t := _texts(G.current)
	ok(t.has("BATTLE REX"), "the toy's name shows")
	ok(t.has("15"), "its new level shows")
	ok(t.has("LEVEL UP!") and not t.has("EVOLVED!"), "toy level 15 is a level up, not an evolution (Forge-Up is by wins)")
	var news := ""
	for x in t:
		if String(x).begins_with("NEW: "):
			news = x
	ok(not news.contains("EVOLUTION"), "no evolution listed from toy level")
	ok(news.contains("SPEEDY ARMOR"), "Speedy armor opens at 15")

	# the Forge-Up bar and the next line
	var P = root.get_node("Progress")
	var fs: Dictionary = P.new_state()
	P.add_fight(fs, "rex", true)
	G.goto("result", base.merged({"forge": P.add_fight(fs, "rex", true)}))
	await frames(4)
	t = _texts(G.current)
	ok(t.has("FORGE-UP!"), "the second win shows FORGE-UP!")
	ok(t.has("8 more wins to Forge-Up!"), "the next Forge-Up is shown in one line")
	ok(t.has("FORGE LEVEL 2"), "the player's Forge Level shows on the bar")
	var nl: Array = G.current._next_lines()
	ok(nl.size() >= 1 and nl[0] == "8 more wins to Forge-Up!", "the Forge-Up line comes first (the story's rescue line may follow)")
	G.goto("result", base.merged({"result": "lose", "forge": P.add_fight(fs, "rex", false)}))
	await frames(4)
	t = _texts(G.current)
	ok(t.has("8 more wins to Forge-Up!") and not t.has("FORGE-UP!"), "a nap shows the next line, no Forge-Up")

	G.goto("result", base.merged({"toy": {"id": "rex", "name": "Battle Rex", "from": {"xp": 0, "level": 1}, "to": {"xp": TFGear.toy_xp_for_level(2), "level": 2}}}))
	await frames(4)
	t = _texts(G.current)
	ok(t.has("LEVEL UP!") and not t.has("EVOLVED!"), "a plain level up says LEVEL UP!")

	G.goto("result", base.merged({"toy": {"id": "rex", "name": "Battle Rex", "from": {"xp": 10, "level": 1}, "to": {"xp": 10, "level": 1}}}))
	await frames(4)
	t = _texts(G.current)
	ok(not t.has("BATTLE REX"), "no toy line when it gained nothing")

	# a real fight hands the toy over
	var got := {}
	G.battle_finished.connect(func(res): got = res)
	G.start_battle({"hero": "rex", "foe": "tree", "arena": "haunted-forest", "from": "menu", "vs": false})
	await frames(20)
	var b = G.current
	ok(b.toy_start.has("xp") and b.toy_start.has("level"), "the fight notes the toy's start")
	var tr: Dictionary = b._toy_result()
	ok(tr.id == "rex" and tr.has("from") and tr.has("to"), "the fight builds the toy result")

	# a finished quick fight is counted on the track and hands the result screen result.forge
	var wins0 := int(P.toy_rec(P.state, "arthur").wins)
	var res := {"result": "win", "hero": "arthur", "foe": "tree", "from": "menu"}
	G.battle_finished.emit(res)
	ok(res.get("forge") is Dictionary and int(res.forge.wins) == wins0 + 1, "a quick fight win counts on the Forge-Up track")
	# a toy gets a record only once it has a stage to show (progress.gd sync_gear), so on a
	# fresh save Arthur's first win leaves him without one: read it with a default
	var arec = S.data.toys.get("arthur", {})
	ok(int(arec.get("forge", 0) if arec is Dictionary else 0) == P.tier_for_wins(wins0 + 1), "the toy record gets the stage the fights read")
	var board_res := {"result": "win", "hero": "arthur", "foe": "tree", "from": "board"}
	G.battle_finished.emit(board_res)
	ok(not board_res.has("forge") and int(P.toy_rec(P.state, "arthur").wins) == wins0 + 1, "a board fight is left for the board to count")

	S.data = keep
	S.write()
	P.load_game()   # the board progress back to the real save's
	if is_instance_valid(G.current):
		G.current.queue_free()
	await frames(4)
	print("test_result_toy: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
