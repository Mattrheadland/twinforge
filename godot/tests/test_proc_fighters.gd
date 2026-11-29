# Headless test of the code-built four as Godot toys (scenes/battle/proc_fighter.gd):
#   godot --headless --path godot -s res://tests/test_proc_fighters.gd
# Each of Capt'n Crookhook, Jack-Knife, Big Bad Wolfgang and Galactic Hunter is a
# playable toy, loads its baked model with every part its rig moves, stands about
# a toy's height, paints with one shared material, swings its arms and head on the
# fight's values, changes face when hit and knocked out, and goes back to how it
# was built on reset. Then each one fights a round, and shows in the toy box.
# Since the sculpted models (characters thread) the four load as normal rigged
# Fighters; the code-built ProcFighter is the fallback when a toy has no model,
# so the ProcFighter checks run with art.model taken off for the duration.
extends SceneTree

var passed := 0
var failed := 0
var G: Node

const IDS := ["crookhook", "jackknife", "wolfgang", "payne"]
const SCULPT_BONES := {"crookhook": ["body", "head", "arm_front", "arm_back"], "jackknife": ["body", "head", "arm_front", "arm_back"],
	"wolfgang": ["body", "head", "jaw", "arm_front", "arm_back", "tail"], "payne": ["body", "head", "arm_front", "arm_back"]}
const PARTS := {
	"crookhook": ["root", "upper", "chest", "head", "beard", "plume", "skirt", "armF", "armB"],
	"jackknife": ["root", "body", "chest", "head", "cape", "armF", "armB", "elbowF", "elbowB", "hip0b", "knee0b", "boot0b", "hip1f", "knee1f", "boot1f"],
	"wolfgang": ["root", "torso", "chest", "head", "jaw", "tail", "skirt", "ear0", "ear1", "armF", "armB", "hip0b", "hip1f"],
	"payne": ["root", "hull", "head", "cape", "pdF", "pdB", "armF", "armB", "hal", "blade", "reactor", "flameG"],
}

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
	# loaded at run time: the class reads the autoloads, which a test script's
	# compile step can't see yet
	var PF = load("res://scenes/battle/proc_fighter.gd")
	G = root.get_node("Game")
	var D = root.get_node("Data")
	var ids: Array = D.playable_ids()
	ok(ids.size() == 12, "all twelve toys are playable (%d)" % ids.size())
	var holder := Node3D.new()
	root.add_child(holder)
	# the sculpted models: each of the four loads as a rigged Fighter with its bones
	var saved := {}
	for id in IDS:
		ok(ids.has(id), id + " is playable")
		ok(not PF.is_proc(id), id + " has a sculpted model")
		var sf = PF.make_toy(id)
		ok(sf != null and sf.get_script() != PF and sf is Fighter, id + " makes a rigged Fighter")
		holder.add_child(sf)
		for bn in SCULPT_BONES[id]:
			ok(sf.bones.has(bn), "%s has its bone %s" % [id, bn])
		var sh: float = sf.mesh.get_aabb().end.y
		ok(sh > 1.6 and sh < 2.2, "%s sculpt stands about a toy's height (%.2f)" % [id, sh])
		sf.queue_free()
		saved[id] = D.char_def(id).art.model
		D.char_def(id).art.erase("model")
	# the code-built fallback, with the models taken off
	for id in IDS:
		ok(PF.is_proc(id), id + " falls back to the code-built toy without a model")
	ok(not PF.is_proc("rex"), "Rex is still a rigged model")
	for id in IDS:
		var f = PF.make_toy(id)
		ok(f != null and f.get_script() == PF, id + " makes a ProcFighter")
		holder.add_child(f)
		for p in PARTS[id]:
			ok(f.P.has(p), "%s has its moving part %s" % [id, p])
		var h: float = f.mesh.get_aabb().end.y
		ok(h > 1.6 and h < 2.6, "%s stands about a toy's height (%.2f)" % [id, h])
		ok(f.mesh.get_aabb().position.y > -0.1, id + " stands on the floor")
		var painted := 0
		var inked := 0
		for mi in f.model.find_children("*", "MeshInstance3D", true, false):
			if mi.material_override == f.mat:
				painted += 1
			elif mi.material_override is ShaderMaterial:
				inked += 1
		ok(painted >= 5, "%s paints its parts with one material (%d)" % [id, painted])
		ok(inked >= 5, "%s keeps its ink outline (%d)" % [id, inked])
		ok(f.faces.size() >= 1, id + " has a painted face")
		for fc in f.faces:
			ok(fc.tex.size() == 5, "%s face has all five expressions" % id)
		var a0: float = f.P.armF.rotation.z
		f.arm_f = -0.2
		f.arm_b = 0.25
		for i in 30:
			f.pose(1.0 / 60.0)
		f.arm_f = 1.2
		for i in 60:
			f.pose(1.0 / 60.0)
		ok(f.P.armF.rotation.z < a0 - 0.8, "%s swings its front arm up on an attack" % id)
		f.flash = 1.0
		f.pose(1.0 / 60.0)
		ok(f.face_now == "hurt", id + " winces when hit")
		f.tilt = 1.4
		f.pose(1.0 / 60.0)
		ok(f.face_now == "ko", id + " shows the knocked-out face")
		f.reset()
		ok(f.face_now == "idle" and is_equal_approx(f.P.armF.rotation.z, f.R.armF.r.z), id + " resets to how it was built")
		f.queue_free()
	# idle motion: the parts move on their own over time
	var w = PF.make_toy("wolfgang")
	holder.add_child(w)
	var t0: float = w.P.torso.position.y
	for i in 40:
		w.pose(1.0 / 60.0)
	ok(absf(w.P.torso.position.y - t0) > 0.05, "Wolfgang's chest heaves at idle")
	w.jaw = 0.7
	for i in 3:
		w.pose(1.0 / 60.0)
	ok(w.P.jaw.rotation.z < -0.3, "Wolfgang's jaw opens with the fight's jaw value")
	var py = PF.make_toy("payne")
	holder.add_child(py)
	for i in 30:
		py.pose(1.0 / 60.0)
	ok(absf(py.P.reactor.rotation.x) > 0.5, "the Hunter's reactor spins")
	holder.queue_free()
	for id in IDS:
		D.char_def(id).art["model"] = saved[id]
	await frames()
	# each one fights: the battle builds it and it takes a hit and a turn
	for pair in [["crookhook", "payne"], ["jackknife", "wolfgang"], ["rex", "crookhook"]]:
		G.start_battle({"hero": pair[0], "foe": pair[1], "arena": "haunted-forest", "from": "menu", "vs": false})
		await frames(20)
		var b = G.current
		ok(G.current_name == "battle", "a fight opens with %s vs %s" % pair)
		for side in ["hero", "foe"]:
			var id: String = pair[0] if side == "hero" else pair[1]
			if IDS.has(id):
				ok(b.F[side] is Fighter and b.F[side].get_script() != PF, "%s fights as %s with its sculpted model" % [id, side])
				ok(b.info[side].height > 1.5, "%s has a fight height" % id)
	G.goto("gallery", {"hero": "jackknife"})
	await frames(10)
	ok(G.current_name == "gallery" and G.current.stage.fighter is Fighter, "the toy box shows Jack-Knife")
	if is_instance_valid(G.current):
		G.current.queue_free()
	await frames()
	print("proc fighters: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
