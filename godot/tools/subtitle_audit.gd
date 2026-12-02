extends SceneTree
## Every spoken story-card line, with the words on screen and how its voice plays. A card
## shows its line's text and Sound.say speaks the same text: the clip is looked up by those
## words, so a line can only be spoken as written, read by Emma in a character's place, or
## stay silent. This lists each line and fails on any line that is silent or that a
## character's own voice can't say whole (Emma would step in).
##   godot --headless -s res://tools/subtitle_audit.gd -- OUT.json

const VOICE_OF := {"pip": "pip", "hunter": "hunter", "payne": "hunter", "nightwing": "czernobog", "gloom": "czernobog"}

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	var snd = root.get_node("Sound")
	var d := TFStory.data()
	var rows: Array = []
	var add := func(where: String, l: Dictionary) -> void:
		var who := str(l.get("who", "narrator"))
		var text := str(l.get("text", ""))
		if text.strip_edges() == "":
			return
		var want := str(l.get("voice", VOICE_OF.get(who, "")))
		var how := ""
		var pieces := 0
		if want != "" and snd.voices.has(want):
			var whole := true
			for ph in snd.phrases(text):
				var plan = snd.plan_phrase(ph, snd.voices[want].clips)
				if plan == null or plan.is_empty():
					whole = false
				else:
					pieces += plan.size()
			if whole:
				how = want
		if how == "":
			var whole := true
			pieces = 0
			for ph in snd.phrases(text):
				var plan = snd.plan_phrase(ph)
				if plan == null or plan.is_empty():
					whole = false
				else:
					pieces += plan.size()
			how = ("emma" if want == "" or want == "emma" else "EMMA IN PLACE OF " + want) if whole else "SILENT"
		rows.append({"where": where, "who": who, "subtitle": text, "voice": how, "clips": pieces,
			"phrases": snd.phrases(text).size(), "ok": how == want or (want == "" and how == "emma") or (want == "emma" and how == "emma")})
	for cid in d.get("cards", {}):
		var c: Dictionary = d.cards[cid]
		for l in c.get("lines", []):
			add.call("card " + cid, l)
		if c.get("as") is Dictionary:
			for hero in c.as:
				for l in c.as[hero]:
					add.call("card %s (as %s)" % [cid, hero], l)
	for k in d.get("home", {}):
		for l in d.home[k]:
			add.call("home " + k, l)
	for k in d.get("home_variants", {}):
		if d.home_variants[k] is Dictionary:
			for hero in d.home_variants[k]:
				for l in d.home_variants[k][hero]:
					add.call("home %s (as %s)" % [k, hero], l)
	for k in d.get("home_as", {}):
		if d.home_as[k] is Dictionary:
			for l in d.home_as[k].get("lines", []):
				add.call("home_as " + k, l)
	var bad := 0
	for r in rows:
		if not r.ok:
			bad += 1
			print("PROBLEM  %s  %s: %s  -> %s" % [r.where, r.who, r.subtitle, r.voice])
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		var f := FileAccess.open(args[0], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows, " "))
	print("subtitle_audit: %d spoken lines, %d problems" % [rows.size(), bad])
	quit(1 if bad > 0 else 0)
