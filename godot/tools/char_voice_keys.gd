extends SceneTree
## For a story character's own voice: splits each line into the phrases Sound.say plays
## and prints each phrase's clip key, so tools/char_voice_build.py can record one clip per
## phrase under data/voice_<name>.json.
##   godot --headless -s res://tools/char_voice_keys.gd -- IN.json OUT.json
## IN: [{"voice": "hunter", "text": "..."}]   OUT: [{"voice", "key", "text"}]

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var snd = root.get_node("Sound")
	var jobs: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var out := []
	var seen := {}
	for j in jobs:
		for ph in snd.phrases(str(j.text)):
			var t: Array = snd.tokens(ph)
			if t.is_empty():
				continue
			var end: String = snd._end_of(t[-1].end)
			var key: String = snd._words(t) + "|" + (end if end != "" else ".")
			var id := str(j.voice) + ":" + key
			if seen.has(id):
				continue
			seen[id] = true
			out.append({"voice": j.voice, "key": key, "text": ph})
	var f := FileAccess.open(args[1], FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " "))
	f.close()
	print("phrases: ", out.size())
	quit()
