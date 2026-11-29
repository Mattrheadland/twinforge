# Headless test of the toy's own level on the result screen (scenes/result/result.gd
# _toy_result, src/ui/gear-ui.js toyResult) and the battle handing it over.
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
	ok(t.has("EVOLVED!"), "reaching level 15 shouts EVOLVED!")
	var news := ""
	for x in t:
		if String(x).begins_with("NEW: "):
			news = x
	ok(news.contains("EVOLUTION I"), "the evolution is listed as new")
	ok(news.contains("SPEEDY ARMOR"), "Speedy armor opens at 15")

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

	S.data = keep
	S.write()
	if is_instance_valid(G.current):
		G.current.queue_free()
	await frames(4)
	print("test_result_toy: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
