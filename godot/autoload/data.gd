# Data: the game's tables, exported from src/data by tools/export-godot-data.mjs.
# Read-only. Keys stay as in the JS (camelCase) so logic ports and saves match.
extends Node

var characters := {}
var roster: Array = []
var minions := {}
var minion_of := {}
var strike_sets := {}
var arenas := {}

func _ready() -> void:
	var c: Dictionary = _json("res://data/characters.json")
	characters = c.get("characters", {})
	roster = c.get("roster", [])
	minions = c.get("minions", {})
	minion_of = c.get("minion_of", {})
	strike_sets = _json("res://data/strike_moves.json").get("sets", {})
	arenas = _json("res://data/arenas.json")

func _json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Data: missing " + path)
		return {}
	var v = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}

func char_def(id: String) -> Dictionary:
	return characters.get(id, {})

func move(id: String, slot: String) -> Dictionary:
	for m in char_def(id).get("moves", []):
		if m.get("slot") == slot:
			return m
	return {}

# The three named standard attacks for the answer-is-the-attack fight.
func strikes(id: String) -> Array:
	return strike_sets.get(id, [move(id, "power")])

# Godot-ready toy model for a character (rigged GLB + textures), or {} when the
# toy has no Godot model yet. Model ids come from art.model in characters.js.
func toy_model(id: String) -> Dictionary:
	var art: Dictionary = char_def(id).get("art", {})
	var model: String = art.get("model", "")
	if model == "":
		# the code-built toys (Crookhook, Jack-Knife, Wolfgang, Galactic Hunter):
		# baked from the live game's rig code (scenes/battle/proc_fighter.gd)
		var proc := "res://models/proc/%s.glb" % str(art.get("draw", id))
		if art.get("kind", "") == "procedural" and ResourceLoader.exists(proc):
			return {"model": id, "glb": proc, "proc": true}
		return {}
	var glb := "res://models/%s.rigged.glb" % model
	# on a first visit nine toys' art is still downloading (autoload/packs.gd): the toy
	# is still a toy, its art just can't be loaded until Packs.has_art(id)
	if not ResourceLoader.exists(glb) and not (Packs.later() and not (model in Packs.FIRST_MODELS)):
		return {}
	return {"model": model, "glb": glb,
		"albedo": "res://tex/%s_albedo.png" % model,
		"normal": "res://tex/%s_normal.png" % model,
		"emit": "res://tex/%s_emit.png" % model}

# Load every toy's model and textures once, a piece per frame, while the first
# screens are up, and keep them, so no fight or toy pick has to read a model
# from disk at the moment it's needed (the fight thread's audit).
var _held: Array = []
var _preloading := false

var _held_paths := {}

func preload_toys() -> void:
	if _preloading:
		return
	_preloading = true
	await _hold_toys()
	if Packs.later():
		# the rest of the toys' art lands a little later on a first visit
		await Packs.rest_ready
		await _hold_toys()

func _hold_toys() -> void:
	for id in playable_ids():
		var m := toy_model(id)
		for k in ["glb", "albedo", "normal", "emit"]:
			var path: String = m.get(k, "")
			if path != "" and not _held_paths.has(path) and ResourceLoader.exists(path):
				_held_paths[path] = true
				# never during a fight once it's on screen (only behind its warm-up cover)
				while Game.current_name == "battle" and Game.warmed:
					await get_tree().create_timer(0.5).timeout
				_held.append(load(path))
				await get_tree().process_frame

func playable_ids() -> Array:
	var out := []
	for id in roster:
		if not toy_model(id).is_empty():
			out.append(id)
	return out
