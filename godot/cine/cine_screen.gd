## The dev screen for the Prologue cutscene: Game.goto("cine", {"hero": "rex"}), or open the
## game with ?cine=prologue (?cine=a still works) and optionally &hero=<toy id>. Plays the film
## through Prologue.play (the same call story mode uses), then offers WATCH AGAIN and DONE.
## Render helpers: TF_CINE_FROM / TF_CINE_TO / TF_CINE_SCALE / TF_CINE_LOG, and TF_CINE_QUIT
## quits when the film ends.
extends Node

var hero := "rex"
var part := {}   # a piece of the film for previews: {"from", "to", "only", "rift"}
var _end: CanvasLayer

## args: hero, plus the preview options from, to, only ("6,7,8"), rift (the shadow-dimension set
## piece) and v5 (the locked v5 script). ?cine=gloom is v5 shots 1 to 3 (Act 0 in the Gloom);
## ?cine=entrance is v5 shots 10 to 16 (the Hunter from deep space); ?cine=v5 is every v5 shot
## built so far; ?cine=entrance_v4 is the older entrance (shots 5 to 9 of the v4 film); ?cine=rift
## is the rift set piece alone.
func setup(args: Dictionary) -> void:
	hero = str(args.get("hero", "rex")).to_lower()
	if hero == "":
		hero = "rex"
	part = {}
	for k in ["from", "to"]:
		if int(args.get(k, 0)) > 0:
			part[k] = int(args[k])
	if str(args.get("only", "")) != "":
		part["only"] = str(args.only)
	if bool(args.get("rift", false)):
		part["rift"] = true
	if bool(args.get("v5", false)):
		part["v5"] = true
	match str(args.get("cine", "")):
		"entrance":
			# the villain entrance on the locked v5 script: shots 10 to 16 (the little door, deep
			# space, the cockpit, the dive and landing, the frost, the Hunter through the door)
			part["v5"] = true
			part["from"] = part.get("from", 10)
			part["to"] = part.get("to", 16)
		"gloom":
			# Act 0 in the Gloom on the locked v5 script: shots 1 to 3 (Czernobog's world, the
			# crack in the sky, the jar)
			part["v5"] = true
			part["from"] = part.get("from", 1)
			part["to"] = part.get("to", 3)
		"v5":
			part["v5"] = true
		"entrance_v4":
			part["from"] = part.get("from", 5)
			part["to"] = part.get("to", 9)
		"rift":
			part["only"] = "101"
			part["rift"] = true

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	await get_tree().process_frame
	var opts := {"hero": hero}
	opts.merge(part)
	var skipped: bool = await Prologue.play(self, opts)
	if OS.get_environment("TF_CINE_LOG") != "":
		print("cine done frame %d skipped %s" % [Engine.get_frames_drawn(), skipped])
	if OS.get_environment("TF_CINE_QUIT") != "":
		get_tree().quit()
		return
	_end_menu()

func _end_menu() -> void:
	_end = CanvasLayer.new()
	_end.layer = 60
	add_child(_end)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end.add_child(dim)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 34)
	box.anchor_left = 0.5; box.anchor_right = 0.5; box.anchor_top = 0.5; box.anchor_bottom = 0.5
	box.offset_left = -560; box.offset_right = 560; box.offset_top = -260; box.offset_bottom = 260
	_end.add_child(box)
	box.add_child(Glass.label("PROLOGUE", 64, Glass.GOLD, 14))
	var again := Glass.pill("WATCH AGAIN", Color("#3CB25A"), Vector2(560, 120), 50)
	var args := {"hero": hero}
	args.merge(part)
	again.pressed.connect(func(): Sound.sfx("tap"); Game.goto("cine", args))
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(again)
	var done := Glass.pill("DONE", Color("#6A6F86"), Vector2(320, 104), 44)
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	done.pressed.connect(func(): Sound.sfx("tap"); Game.goto("title"))
	box.add_child(done)
	box.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(dim, "color:a", 0.7, 0.5)
	tw.parallel().tween_property(box, "modulate:a", 1.0, 0.5)
