# Save: up to three players, each with their own local save (user://save.json for
# player 1, save_1.json / save_2.json for the others, each with a .bak copy), same
# shape as the three.js save (src/save.js defaultSave) so the logic ports read it
# unchanged. user://profiles.json is the index: names, pictures, learning pathway
# and who is playing now. Sound and screen settings belong to the device and
# follow whoever is playing (src/save.js DEVICE_SETTINGS).
extends Node

const PATH := "user://save.json"
const BAK := "user://save.json.bak"
const INDEX := "user://profiles.json"
const SLOTS := 3
const NAME_MAX := 12
const PATHWAYS := ["early", "growing", "older"]  # Early (3-5), Growing (5-7), Older (8-10)
const DEVICE_SETTINGS := ["music", "sfx", "voice", "reducedMotion", "haptics", "showFps"]

var data := {}
var slot := 0
var index := {}
var dirty := false        # changed since the last write (see mark_dirty)
var _bak_at := {}         # path -> Time.get_ticks_msec() of its last .bak copy
const BAK_EVERY_MS := 120000

func _ready() -> void:
	index = _load_index()
	slot = int(index.active)
	data = _load_slot(slot)
	data["battle"] = null   # an old build kept quit fights here; nothing restores them, and one blocks the first fight

static func path_for(s: int) -> String:
	return PATH if s == 0 else "user://save_%d.json" % s

func _load_slot(s: int) -> Dictionary:
	var p := path_for(s)
	var d := _load(p)
	if d.is_empty():
		d = _load(p + ".bak")
	return _merge(default_save(), d)

# A missing or broken index is rebuilt: player 1 always exists (the save from
# before profiles simply becomes player 1), other slots exist if their file does.
func _load_index() -> Dictionary:
	var raw := _load(INDEX)
	if not (raw.get("profiles") is Array):
		raw = _load(INDEX + ".bak")
	var profiles := []
	var list: Array = raw.get("profiles", []) if raw.get("profiles") is Array else []
	for i in SLOTS:
		var p = list[i] if i < list.size() else null
		if p is Dictionary:
			profiles.append(_clean_profile(p, i))
		elif list.is_empty() and (i == 0 or FileAccess.file_exists(path_for(i))):
			profiles.append(_clean_profile({"pathway": _load(path_for(i)).get("settings", {}).get("pathway", "early")}, i))
		else:
			profiles.append(null)
	if profiles.count(null) == SLOTS:   # never leave nobody to play as
		profiles[0] = _clean_profile({"pathway": _load(path_for(0)).get("settings", {}).get("pathway", "early")}, 0)
	var active := int(raw.get("active", 0))
	if active < 0 or active >= SLOTS or profiles[active] == null:
		active = 0
		for i in SLOTS:
			if profiles[i] != null:
				active = i
				break
	return {"v": 1, "active": active, "profiles": profiles}

static func clean_name(n, fallback: String) -> String:
	var t := String(n if n != null else "").strip_edges()
	t = t.substr(0, NAME_MAX)
	return t if t != "" else fallback

func _clean_profile(p: Dictionary, i: int) -> Dictionary:
	var pw = p.get("pathway")
	return {"name": clean_name(p.get("name"), "Player %d" % (i + 1)), "avatar": String(p.get("avatar", "") if p.get("avatar") != null else ""),
		"pathway": pw if pw in PATHWAYS else "early", "created": p.get("created", Time.get_unix_time_from_system())}

func write_index() -> void:
	# same safe write as the saves (temp file + swap, with a .bak copy), so a broken
	# index never loses the players' names and pictures
	_write_file(INDEX, index)

func profile(s := -1) -> Variant:
	return index.profiles[slot if s < 0 else s]

func profile_count() -> int:
	return index.profiles.filter(func(p): return p != null).size()

# Each slot as a card: name, picture, pathway, stars and level, or empty.
func profiles() -> Array:
	var out := []
	for i in SLOTS:
		var p = index.profiles[i]
		if p == null:
			out.append({"slot": i, "empty": true})
			continue
		var d: Dictionary = data if i == slot else _load_slot(i)
		var c: Dictionary = p.duplicate()
		c["slot"] = i
		c["empty"] = false
		c["active"] = i == slot
		c["stars"] = int(d.get("progress", {}).get("stars", 0))
		c["level"] = int(d.get("player", {}).get("level", 1))
		c["xp"] = int(d.get("player", {}).get("xp", 0))
		out.append(c)
	return out

func switch_to(s: int) -> void:
	if s < 0 or s >= SLOTS or index.profiles[s] == null:
		push_warning("Save.switch_to: no player in slot %d" % s)
		return
	if s == slot:
		return
	write()
	var device := _device_settings()
	slot = s
	index.active = s
	data = _load_slot(s)
	for k in device:
		data.settings[k] = device[k]
	data.settings["pathway"] = index.profiles[s].pathway
	write()
	write_index()
	_reload_board()

func _device_settings() -> Dictionary:
	var out := {}
	for k in DEVICE_SETTINGS:
		if data.get("settings", {}).has(k):
			out[k] = data.settings[k]
	return out

# A new player in an empty slot; they become the one playing.
func create_profile(s: int, opts: Dictionary) -> bool:
	if s < 0 or s >= SLOTS or index.profiles[s] != null:
		return false
	var p := _clean_profile(opts, s)
	p["created"] = Time.get_unix_time_from_system()
	index.profiles[s] = p
	var fresh := default_save()
	for k in _device_settings():
		fresh.settings[k] = data.settings[k]
	fresh.settings["pathway"] = p.pathway
	_write_file(path_for(s), fresh)
	write_index()
	switch_to(s)
	return true

# Name, picture or pathway. Changing the pathway never erases progress.
func update_profile(s: int, changes: Dictionary) -> void:
	var cur = index.profiles[s] if s >= 0 and s < SLOTS else null
	if cur == null:
		return
	var next: Dictionary = cur.duplicate()
	next.merge(changes, true)
	next = _clean_profile(next, s)
	next["created"] = cur.created
	index.profiles[s] = next
	write_index()
	if s == slot:
		set_setting("pathway", next.pathway)
	else:
		var d := _load_slot(s)
		d.settings["pathway"] = next.pathway
		_write_file(path_for(s), d)

# The one thing that can't be undone, so the grown-up types the name. The last
# player can't be deleted (there is always someone to play as).
func delete_profile(s: int, typed_name: String) -> bool:
	var cur = index.profiles[s] if s >= 0 and s < SLOTS else null
	if cur == null or typed_name != cur.name or profile_count() <= 1:
		return false
	if s == slot:
		for i in SLOTS:
			if i != s and index.profiles[i] != null:
				switch_to(i)
				break
	index.profiles[s] = null
	write_index()
	for f in [path_for(s), path_for(s) + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	return true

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
			# grown-up choices (Dec 1): daily play limit in minutes (0 = Off), every toy
			# open without winning it, and whether the quick setup was offered yet
			"dailyMinutes": 0, "allToysOpen": false, "setupOffered": false,
		},
		"progress": {"stars": 0, "wins": 0, "battles": 0, "lastHero": null, "tutorial": {}},
		"skills": skills, "learning": learning, "battle": null,
		"runs": {"tournament": null, "arcade": null}, "campaign": null, "records": {},
		"player": {"xp": 0, "level": 1}, "toys": {},
		"play": {"days": {}, "extra": {}},   # time played per day (core/play_time.gd)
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
	dirty = false
	data["updated"] = Time.get_unix_time_from_system()
	_write_file(path_for(slot), data)

## Something changed that can wait: it's written with the next write(), or when the
## app loses focus or closes. A fight uses this on the foe's turn so no save lands
## in the middle of an attack (a write there was the hitch on attack frames).
func mark_dirty() -> void:
	dirty = true

func _notification(what: int) -> void:
	if dirty and what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED,
			NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_PREDELETE]:
		write()

func _write_file(p: String, d: Dictionary) -> void:
	var txt := JSON.stringify(d)
	# the .bak is the copy to fall back on if the main file is ever left broken. Copying
	# it on every write cost more than the write itself, so it's refreshed once a
	# session and then at most every two minutes.
	var now := Time.get_ticks_msec()
	if FileAccess.file_exists(p) and (not _bak_at.has(p) or now - int(_bak_at[p]) >= BAK_EVERY_MS):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(p + ".bak"))
		_bak_at[p] = now
	# write a temp file and swap it in, so a crash or closed tab mid-write never
	# leaves the main save empty
	var tmp := p + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Save: could not write (%s)" % FileAccess.get_open_error())
		return
	f.store_string(txt)
	f.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(p))
	if err != OK:
		# rename failed (some file systems): fall back to the old direct write
		var g := FileAccess.open(p, FileAccess.WRITE)
		if g:
			g.store_string(txt)
			g.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))

# Start over for the player playing now; the other players and the device
# settings are kept.
func reset() -> void:
	var device := _device_settings()
	data = default_save()
	for k in device:
		data.settings[k] = device[k]
	var p = profile()
	if p != null:
		data.settings["pathway"] = p.pathway
	write()
	_reload_board()

# Board progress lives in its own autoload, loaded once at boot; it has to follow
# the save in use, or one child's board would be shown (and saved) as another's.
func _reload_board() -> void:
	var pr := get_node_or_null("/root/Progress")
	if pr and pr.has_method("load_game"):
		pr.load_game()
	var bs = load("res://scenes/board/board.gd") if ResourceLoader.exists("res://scenes/board/board.gd") else null
	if bs:
		bs.drop_kept()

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
		# a broken save with settings/progress/player/play set to null or a non-table
		# would replace the default and crash later; keep the default instead
		if k in ["settings", "progress", "player", "play"] and not (raw[k] is Dictionary):
			continue
		if out.get(k) is Dictionary and raw[k] is Dictionary and k in ["settings", "progress", "player"]:
			for k2 in raw[k]:
				out[k][k2] = raw[k][k2]
		else:
			out[k] = raw[k]
	return out
