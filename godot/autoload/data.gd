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
	var model: String = char_def(id).get("art", {}).get("model", "")
	if model == "":
		return {}
	var glb := "res://models/%s.rigged.glb" % model
	if not ResourceLoader.exists(glb):
		return {}
	return {"model": model, "glb": glb,
		"albedo": "res://tex/%s_albedo.png" % model,
		"normal": "res://tex/%s_normal.png" % model,
		"emit": "res://tex/%s_emit.png" % model}

func playable_ids() -> Array:
	var out := []
	for id in roster:
		if not toy_model(id).is_empty():
			out.append(id)
	return out
