# First screen. Shows the name while the autoloads settle, then goes straight
# into the guided first fight for a brand-new player (0 taps to the first action)
# or to the title for everyone else. ?scene=<name> jumps to a screen for testing.
extends Node

func _ready() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	var bg := ColorRect.new()
	bg.color = Color(0.078, 0.067, 0.102)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(bg)
	var l := Glass.label("TWINFORGE", 140, Glass.GOLD, 28)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(l)
	await get_tree().process_frame
	await get_tree().process_frame
	Data.preload_toys()   # runs a piece per frame in the background
	var jump := _query_value("scene")
	if jump != "":
		if jump == "battle":
			Game.start_battle({"hero": _query_value("hero", "rex"), "foe": _query_value("foe", "tree"), "arena": "haunted-forest", "from": "menu", "vs": false, "boss": "boss" in Game.query})
		elif jump == "gear":
			# test view: a toy at the given level, nothing saved
			Game.goto("gear", {"hero": _query_value("hero", "rex"), "demo_level": int(_query_value("lv", "36"))})
		elif jump == "gallery":
			Game.goto("gallery", {"hero": _query_value("hero", "")})
		elif jump == "report":
			Game.goto("report", {"demo": "demo" in Game.query, "y": int(_query_value("y", "0"))})
		else:
			Game.goto(jump)
	elif Game.is_first_session():
		Game.start_battle({"hero": "rex", "foe": "tree", "arena": "haunted-forest", "guided": true, "from": "first", "vs": false})
	else:
		Game.goto("title")
	queue_free()

func _query_value(key: String, def := "") -> String:
	for part in Game.query.trim_prefix("?").split("&"):
		var kv := part.split("=")
		if kv.size() == 2 and kv[0] == key:
			return kv[1].uri_decode()
	return def
