extends SceneTree
## Lists every story line (data/story.json, core/story.gd) that Emma has no single
## recording for, as JSON jobs for tools/voice_build.py. The displayed words make the
## key; the spoken text gets the name respellings from story/pronunciation.md so Kokoro
## says them right ("Ragin'" as RAY-jin, not "raging").
##   godot --headless -s res://tools/story_voice.gd -- OUT.json [all]
## "all" lists every story phrase, recorded or not.

const SAY_AS := [
	["(?i)\\bragin'", "Rayjin"],
	["(?i)\\bremy\\b", "Remmy"],
	["(?i)\\brexlet\\b", "Rex-let"],
	["(?i)\\bbassford\\b", "Basford"],
]

func _initialize() -> void:
	_main.call_deferred()

static func spoken(ph: String) -> String:
	var s := ph
	for r in SAY_AS:
		s = RegEx.create_from_string(r[0]).sub(s, r[1], true)
	return s

func _main() -> void:
	var snd = root.get_node("Sound")
	var D = root.get_node("Data")
	var args := OS.get_cmdline_user_args()
	var every := args.size() > 1 and args[1] == "all"
	var names := {}
	for id in TFStory.ZOO_ORDER:
		if Roster.HEROES.has(id) or Roster.MINIONS.has(id):
			names[id] = Roster.display_name(id)
		else:
			names[id] = str(D.char_def(id).get("name", id))
	var texts := TFStory.all_lines(names)
	for t in ["Shadow look on!", "Boss battle!"]:
		texts.append(t)
	var need := {}
	for text in texts:
		for ph in snd.phrases(text):
			var t: Array = snd.tokens(ph)
			if t.is_empty():
				continue
			var end: String = snd._end_of(t[-1].end)
			var key: String = snd._words(t) + "|" + (end if end != "" else ".")
			var plan = snd.plan_phrase(ph)
			if not every and plan != null and plan.size() == 1 and spoken(ph) == ph:
				continue
			need[key] = spoken(ph)
	var jobs := []
	for k in need:
		jobs.append({"key": k, "text": need[k], "kind": "line"})
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(jobs, "  "))
	print("story voice jobs: %d" % jobs.size())
	quit()
