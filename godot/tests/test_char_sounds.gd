## Every character has its own sounds (Matt, Dec 1: "Remy Roo has a roar sound just like Battle
## Rex. Each character needs to have their own unique sound, whether they have a full voice or
## not." Remy is a dog). Walks every toy, villain, boss and board minion and every character
## sound beat, the way the game resolves them (Sound.cue_key, with "select" falling back to
## "cry"), and fails when a character has no sound for a beat every character needs, when a
## sound file is missing, or when two characters would play the same file.
##   godot --headless -s res://tests/test_char_sounds.gd
extends SceneTree

const BEATS := ["cry", "select", "win", "attack", "hurt", "charge", "fire", "each", "end", "guard"]

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	var snd = root.get_node("Sound")
	var chars: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters.json"))
	var ids := []
	for id in chars.get("characters", {}).keys() + chars.get("minions", {}).keys() + Roster.HEROES.keys() + Roster.MINIONS.keys():
		if not ids.has(id):
			ids.append(id)
	snd._load_move_table()
	var required: Array = snd.move_table.get("required_beats", [])
	var ok := 0
	var bad := 0
	if required.is_empty():
		print("FAIL move_sounds.json lists no required_beats")
		bad += 1
	var owner := {}   # file -> first character that plays it
	for id in ids:
		var fails := []
		var keys := []
		for beat in BEATS:
			var k: String = snd.cue_key(id, beat)
			if k == "":
				if required.has(beat):
					fails.append("no %s sound" % beat)
				continue
			if not snd.move_table.get("sounds", {}).has(k):
				fails.append("%s: unknown sound %s" % [beat, k])
				continue
			keys.append(k)
		# sounds a fight loads for this character outside the cue table (e.g. Crookhook's parrot)
		for k in snd.move_table.get("fighters", {}).get(id, []):
			if not keys.has(k):
				keys.append(k)
		var files := []
		for k in keys:
			var fl: Array = snd.sound_files(k)
			if fl.is_empty():
				fails.append("sound %s has no file" % k)
			for f in fl:
				if not files.has(f):
					files.append(f)
		for f in files:
			if not ResourceLoader.exists("res://audio/moves/%s.mp3" % f):
				fails.append("missing file %s.mp3" % f)
			if owner.has(f) and owner[f] != id:
				fails.append("shares %s.mp3 with %s" % [f, owner[f]])
			else:
				owner[f] = id
		if fails.is_empty():
			ok += 1
			print("ok   %-10s %s" % [id, ", ".join(files)])
		else:
			bad += 1
			print("FAIL %-10s %s" % [id, "; ".join(fails)])
	# the toy pick: a new toy's cry stops the last one, so fast taps never pile cries up
	if snd.has_method("char_sound"):
		# sound effects on for this check (a local save may have them at 0); not written to disk
		var sv = root.get_node("Save")
		if not sv.data.get("settings") is Dictionary:
			sv.data["settings"] = {}
		var had_sfx = sv.data.settings.get("sfx", null)
		sv.data.settings["sfx"] = 0.9
		snd.char_sound("rex", "select")
		var rex_live: Array = snd._cry_live()
		var rex_streams := rex_live.map(func(p): return p.stream)
		snd.char_sound("roo", "select")
		var still := 0
		for i in rex_live.size():
			var p = rex_live[i]
			if p.playing and p.stream == rex_streams[i]:   # a pooled player may now be playing Remy's bark
				still += 1
		if rex_live.is_empty() or still > 0:
			bad += 1
			print("FAIL toy pick: picking Remy didn't stop Rex's cry (%d of %d still playing)" % [still, rex_live.size()])
		else:
			ok += 1
			print("ok   toy pick: a new pick stops the last cry")
		snd.stop_cry()
		if snd.cry_playing():
			bad += 1
			print("FAIL toy pick: stop_cry left a cry playing")
		else:
			ok += 1
			print("ok   toy pick: stop_cry stops it")
		if had_sfx == null:
			sv.data.settings.erase("sfx")
		else:
			sv.data.settings["sfx"] = had_sfx
	print("character sounds: %d passed, %d failed (%d characters, %d files)" % [ok, bad, ids.size(), owner.size()])
	quit(1 if bad else 0)
