# Save: one local save (user://save.json, with a .bak copy), same shape as the
# three.js save (src/save.js defaultSave) so the logic ports read it unchanged.
# Profiles (up to 3 players) come later; this is player 1.
extends Node

const PATH := "user://save.json"
const BAK := "user://save.json.bak"
const PATHWAYS := ["early", "growing", "older"]  # Early (3-5), Growing (5-7), Older (8-10)

var data := {}

func _ready() -> void:
	data = _load(PATH)
	if data.is_empty():
		data = _load(BAK)
	data = _merge(default_save(), data)

func default_save() -> Dictionary:
	var skills := {}
	var learning := {}
	var d = _core("difficulty")
	if d and d.has_method("default_skills"):
		skills = d.default_skills()
	var l = _core("learning_log")
	if l and l.has_method("default_learning"):
		learning = l.default_learning()
	return {
		"v": 1, "rev": 2, "created": Time.get_unix_time_from_system(), "updated": 0,
		"settings": {
			"music": 0.6, "sfx": 0.9, "voice": 1.0, "reducedMotion": false, "haptics": true,
			"showFps": false, "learning": true, "offTiming": true, "readAloud": true,
			"voiceSlow": false, "offKinds": [], "pathway": "early", "playerName": "",
		},
		"progress": {"stars": 0, "wins": 0, "battles": 0, "lastHero": null, "tutorial": {}},
		"skills": skills, "learning": learning, "battle": null,
		"runs": {"tournament": null, "arcade": null}, "campaign": null, "records": {},
		"player": {"xp": 0, "level": 1}, "toys": {},
	}

func _core(name: String):
	var p := "res://core/%s.gd" % name
	return load(p) if ResourceLoader.exists(p) else null

func setting(key: String, def = null):
	return data.get("settings", {}).get(key, def)

func set_setting(key: String, value) -> void:
	data["settings"][key] = value
	write()

func write() -> void:
	data["updated"] = Time.get_unix_time_from_system()
	var txt := JSON.stringify(data)
	if FileAccess.file_exists(PATH):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(BAK))
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Save: could not write (%s)" % FileAccess.get_open_error())
		return
	f.store_string(txt)

func reset() -> void:
	data = default_save()
	write()

func _load(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var v = JSON.parse_string(f.get_as_text()) if f else null
	return v if v is Dictionary else {}

# Fill in anything an older save lacks; keep unknown keys.
func _merge(base: Dictionary, raw: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for k in raw:
		if out.get(k) is Dictionary and raw[k] is Dictionary and k in ["settings", "progress", "player"]:
			for k2 in raw[k]:
				out[k][k2] = raw[k][k2]
		else:
			out[k] = raw[k]
	return out
