extends SceneTree
## Every phrase the story's own-voice characters (Pip, the Hunter, Czernobog) speak, as
## clip keys for tools/char_voice_build.py. "say" carries the name respellings from
## tools/story_voice.gd so Kokoro says them right.
##   godot --headless -s res://tools/char_voice_story.gd -- OUT.json [voice]

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var only := args[1] if args.size() > 1 else ""
	var snd = root.get_node("Sound")
	var D = root.get_node("Data")
	var SV = load("res://tools/story_voice.gd")
	var names := {}
	for id in TFStory.ZOO_ORDER:
		if Roster.HEROES.has(id) or Roster.MINIONS.has(id):
			names[id] = Roster.display_name(id)
		else:
			names[id] = str(D.char_def(id).get("name", id))
	var out := []
	var seen := {}
	for j in TFStory.voiced_lines(names):
		if only != "" and j.voice != only:
			continue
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
			out.append({"voice": j.voice, "key": key, "text": ph, "say": SV.spoken(ph)})
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " "))
	f.close()
	print("phrases: ", out.size())
	quit()
