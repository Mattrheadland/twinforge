# Headless test of the toy box (scenes/gallery/gallery.gd) and the armor ring /
# evolution gems (ui/gear_look.gd).
#   godot --headless --path godot -s res://tests/test_gallery.gd
# The play menu has a TOY BOX card; the toy box opens on the last toy played,
# the arrows wrap round the roster, each toy shows its four moves, a move plays
# and lets go, the armor button opens gear in preview and comes back to the same
# toy, and BACK goes to the play menu. A base toy in Classic armor shows no ring;
# armor colour and evolutions do. The real save is put back at the end.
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

func secs(t: float) -> void:
	await create_timer(t).timeout

func _look(f: Node) -> Node:
	if f == null:
		return null
	for c in f.get_children():
		if c is GearLook and not c.is_queued_for_deletion():
			return c
	return null

func _main() -> void:
	G = root.get_node("Game")
	S = root.get_node("Save")
	var D = root.get_node("Data")
	await frames(2)
	var keep: Dictionary = S.data.duplicate(true)
	S.data = S.default_save()
	S.data["progress"]["battles"] = 3
	S.data["progress"]["lastHero"] = D.roster[2]

	# the play menu offers the toy box
	G.goto("modes")
	await frames()
	var found := false
	for c in G.current.find_children("*", "Button", true, false):
		for l in c.find_children("*", "Label", true, false):
			if (l as Label).text == "TOY BOX":
				found = true
	ok(found, "the play menu has a TOY BOX card")

	G.goto("gallery")
	await frames(4)
	var g = G.current
	ok(G.current_name == "gallery", "the toy box opens")
	ok(g.index == 2, "it opens on the last toy played")
	ok(g.name_label.text == String(D.char_def(D.roster[2]).get("name", "")).to_upper(), "the name shows")
	ok(g.move_box.get_child_count() == 4, "four move buttons")
	ok(g.stage.fighter != null, "the toy stands on the plinth")
	ok(_look(g.stage.fighter) == null, "a base toy in Classic armor has no ring")

	g._step(-1); g._step(-1); g._step(-1)
	await frames()
	ok(g.index == D.roster.size() - 1, "the left arrow wraps to the last toy")
	g._step(1)
	await frames()
	ok(g.index == 0, "the right arrow wraps to the first")

	# each kind of move plays, then lets go of the toy again
	for slot in ["quick", "power", "guard", "special"]:
		var mv := {}
		for m in g._def.get("moves", []):
			if m.get("slot") == slot:
				mv = m
		if mv.is_empty():
			continue
		g.show_move(mv)
		ok(g.busy, "%s move starts" % slot)
		await secs(2.4)
		ok(not g.busy, "%s move finishes" % slot)
		ok(absf(g.stage.ex_x) < 0.01 and absf(g.stage.ex_glow) < 0.01, "%s move puts the toy back" % slot)
		ok(g.stage.shield == null or not g.stage.shield.visible, "%s move leaves no bubble" % slot)

	# drag spins the toy
	var y0: float = g.stage._yaw
	g.stage.turn(0.8)
	ok(absf(g.stage._yaw - y0 - 0.8) < 0.001 and not g.stage.spin, "dragging turns the toy")

	# an armored, evolved toy wears its ring and gems
	var id: String = D.roster[0]
	S.data["toys"] = {id: {"xp": TFGear.toy_xp_for_level(36), "level": 36, "kit": {"armor": "mighty"}}}
	G.goto("gallery", {"hero": id})
	await frames(4)
	g = G.current
	ok(g.index == 0, "opens on the toy asked for")
	var lk = _look(g.stage.fighter)
	ok(lk != null and lk.ring != null, "armor gives a floor ring")
	ok(lk != null and lk.gems.size() == 2, "Evolution II gives two gems")
	ok(lk != null and is_equal_approx(lk.halo_k, 0.8), "Evolution II halo strength")
	var mat: ShaderMaterial = lk.ring.material_override if lk and lk.ring else null
	ok(mat != null and Color(mat.get_shader_parameter("color")).is_equal_approx(Color("#E8502E")), "the ring is the Mighty armor colour")

	# armor button: gear in preview, DONE comes back to the same toy
	g.index = 0
	G.goto("gear", {"hero": id, "mode": "gallery", "preview": true})
	await frames(4)
	ok(_look(G.current.stage.fighter) != null, "gear up shows the ring too")
	G.current._go()
	await frames(4)
	ok(G.current_name == "gallery" and G.current.index == 0, "DONE goes back to the toy box on the same toy")

	# fights: the hero wears it, the foe doesn't
	G.start_battle({"hero": id, "foe": "tree", "arena": "haunted-forest", "from": "menu", "vs": false})
	await frames(30)
	var b = G.current
	ok(b != null and b.F.has("hero") and _look(b.F.hero) != null, "the hero fights in its ring")
	ok(b != null and b.F.has("foe") and _look(b.F.foe) == null, "the foe has none")

	G.goto("gallery")
	await frames(3)
	G.current.get_tree()
	G.goto("modes")
	await frames()
	ok(G.current_name == "modes", "BACK route reaches the play menu")

	S.data = keep
	S.write()
	if is_instance_valid(G.current):
		G.current.queue_free()
	await frames(4)
	print("test_gallery: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
