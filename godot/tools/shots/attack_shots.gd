# Every attack of one toy, played by the real fight scene, saved frame by frame
# so the moves can be compared side by side (picture strips and clips).
# Run (fixed 30 fps so frames are evenly spaced however slow the machine is):
#   xvfb-run -a -s "-screen 0 960x540x24" godot --fixed-fps 30 --rendering-method gl_compatibility \
#     --resolution 960x540 --path godot res://tools/shots/attack_shots.tscn -- <out_dir> <hero> [foe] [slots]
# slots: comma list of quick, p0, p1, p2, special (default all). Frames land in
# <out_dir>/<hero>/<n>_<slot>/f####.jpg.
extends Node

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/attacks"
	var hero: String = args[1] if args.size() > 1 else "rex"
	var foe: String = args[2] if args.size() > 2 and args[2] != "" else ("bass" if hero != "bass" else "rex")
	var slots: Array = Array(args[3].split(",")) if args.size() > 3 else ["quick", "p0", "p1", "p2", "special"]
	# little toys (minions) only ever fight as the foe, so play them from the
	# foe's side against a hero
	var minion: bool = Data.minions.has(hero)
	var att := "foe" if minion else "hero"
	var dfd := "hero" if minion else "foe"
	var B = load("res://scenes/battle/battle.gd")
	var b = B.new()
	if minion:
		b.setup({"hero": args[2] if args.size() > 2 and args[2] != "" else "rex", "foe": hero, "arena": "haunted-forest"})
	else:
		b.setup({"hero": hero, "foe": foe, "arena": "haunted-forest"})
	add_child(b)
	for i in 30 * 7:
		await get_tree().process_frame
	var def: Dictionary = b.chars[hero]
	var set: Array = TFStrike.strike_set(def)
	var n := 0
	for slot in slots:
		var move: Dictionary
		match slot:
			"quick": move = TFBattle.move_for(def, "quick")
			"special": move = TFBattle.move_for(def, "special")
			_:
				var k := int(String(slot).substr(1))
				if k >= set.size():
					continue
				move = set[k]
		n += 1
		var dir := "%s/%s/%d_%s" % [out, hero, n, slot]
		DirAccess.make_dir_recursive_absolute(dir)
		if b.hud: b.hud.visible = false
		if b.qlayer: b.qlayer.visible = false
		b.phase = att
		b.locked = true
		var state := {"done": false}
		var run := func():
			if slot == "special":
				await b._special(att, dfd, move, {}, func(): pass)
			else:
				await b._attack(att, dfd, move, {}, func(): pass, Color(-1, 0, 0), "first")
			state.done = true
		run.call()
		var f := 0
		var tail := 0
		while tail < 18 and f < 30 * 9:
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_jpg("%s/f%04d.jpg" % [dir, f], 0.85)
			f += 1
			if state.done:
				tail += 1
		print("ATTACK_SHOT %s %s %s frames=%d" % [hero, slot, move.get("name", ""), f])
		for i in 30:
			await get_tree().process_frame
	get_tree().quit()
