## Plays "Wanda's Message" exactly the way Arrival.play does, so its tests and probes run before
## Arrival.FILMS has a "lore_wanda" entry (cine/arrival.gd is the port lead's file). Once FILMS
## has it, this just calls Arrival.play.
##     var skipped: bool = await WandaPlay.play(host, {"hero": "rex"})
extends RefCounted

const ID := "lore_wanda"
const STYLE := "res://cine/styles/arrival_lore_wanda.gd"
const PLAYER := preload("res://cine/cine_player.gd")

static func play(host: Node, opts: Dictionary = {}) -> bool:
	if Arrival.has_film(ID):
		return await Arrival.play(host, ID, opts)
	var o: Dictionary = opts.duplicate()
	var hero: String = str(o.get("hero", "rex"))
	if hero == "":
		hero = "rex"
	var tree: SceneTree = host.get_tree()
	var stg: Dictionary = Prologue.stage(host, Arrival.layer_name(ID), int(o.get("layer", Arrival.LAYER)))
	var vp: SubViewport = stg.vp
	await tree.process_frame
	if Prologue.gone(stg):
		return true
	var player = PLAYER.new()
	vp.add_child(player)
	player.load_scene(ID)
	var st = load(STYLE).new()
	st.hero = hero
	st.scene_id = ID
	player.style = st
	await st.build(player)
	if Prologue.gone(stg, player):
		return true
	Prologue._swap_lines(player, hero)
	if not o.has("skip_shots"):
		o["skip_shots"] = Arrival.skip_for(player.scene_data, hero)
	var list: Array = Prologue._filter(st.shots(player), st, player, o)
	if OS.get_environment("TF_CINE_LOG") != "":
		print("cine %s: %d shots, hero %s" % [ID, list.size(), st.hero])
	return await Prologue.run(stg, player, list)
