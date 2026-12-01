# Dev (story thread): screenshots of a story card, a Home! card and the Gloom Zoo.
#   xvfb-run -a godot --rendering-driver opengl3 --path . -s res://tools/story_probe.gd -- <outdir>
extends SceneTree

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1166, 536))
	root.size = Vector2i(1166, 536)
	_run.call_deferred(OS.get_cmdline_user_args()[0])

func _shot(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name, " ", Time.get_ticks_msec())

func _wait(f: int) -> void:
	for i in f:
		await process_frame

func _run(out: String) -> void:
	var ST = load("res://core/story.gd")
	var save = root.get_node("Save")
	var st: Dictionary = ST.new_state()
	ST.bring_home(st, ["rex", "roo", "rexlet", "arthur", "squire"])
	st.pops["rexlet"] = 3; st.skins["rexlet"] = true; st.wear["rexlet"] = true
	st.pops["squirrel"] = 2; st.pops["bass"] = 1
	save.data["story"] = st
	if OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "pick":
		# locked toys: the toy pick, then a Home! card that ends on who to rescue next
		root.get_node("Game").goto("toy_pick", {"mode": "arcade"})
		await _wait(90)
		await _shot(out, "pick")
		root.get_node("Game").current.cards["witch"].pressed.emit()
		await _wait(10)
		await _shot(out, "pick_locked_tap")
		var SC2 = load("res://ui/story_card.gd")
		var host2 := Node.new()
		root.add_child(host2)
		SC2.play_lines(host2, "Rescued!", "Young Arthur is home!", Color("#7FE08A"),
			[{"who": "arthur", "text": "Young Arthur is home!"},
			{"who": "pip", "text": ST.line("can_play") % "Young Arthur"},
			{"who": "pip", "text": ST.next_line("bass", "William Bassford")}], {"cage": "arthur"})
		await _wait(12)
		await _shot(out, "card_can")
		var cc: Node = null
		for n in host2.get_children():
			if n.get_script() == SC2:
				cc = n
		if cc:
			cc._next()
			cc._next()
		await _wait(8)
		await _shot(out, "card_next")
		quit()
		return
	if OS.get_cmdline_user_args().size() > 1:
		st.skins["roo"] = true
		st.wear["roo"] = true
		root.get_node("Game").start_battle({"hero": "roo", "foe": "rex", "arena": "bedroom", "from": "board"})
		await _wait(int(OS.get_cmdline_user_args()[2]) if OS.get_cmdline_user_args().size() > 2 else 400)
		var b = root.get_node("Game").current
		var SL = load("res://ui/shadow_look.gd")
		print("probe story=", root.get_node("Save").data.get("story", {}).get("wear"), " hero_on=", SL.is_on(b.F["hero"]), " foe_on=", SL.is_on(b.F["foe"]))
		for side in ["hero", "foe"]:
			var ms = b.F[side].find_children("*", "MeshInstance3D", true, false)
			print("probe ", side, " meshes=", ms.size(), " overlays=", ms.map(func(m): return m.material_overlay != null))
		await _shot(out, "fight")
		quit()
		return
	root.get_node("Game").goto("modes")
	await _wait(40)
	await _shot(out, "modes")
	root.get_node("Game").goto("zoo")
	await _wait(60)
	await _shot(out, "zoo")
	var SC = load("res://ui/story_card.gd")
	var host := Node.new()
	root.add_child(host)
	SC.play(host, "prologue")
	await _wait(40)
	await _shot(out, "card_narrator")
	var c: Node = null
	for n in host.get_children():
		if n.get_script() == SC:
			c = n
	if c:
		for i in 4:
			c._next()
		await _wait(80)
		await _shot(out, "card_pip")
	if c: c.queue_free()
	SC.play_lines(host, "Rescued!", "Battle Rex is home!", Color("#7FE08A"),
		[{"who": "rex", "text": "Battle Rex is home!"}] + ST.home_lines("rex"), {"cage": "rex"})
	await _wait(12)
	await _shot(out, "card_home")
	await _wait(50)
	await _shot(out, "card_home2")
	await _wait(150)
	host.queue_free()
	root.get_node("Game").start_battle({"hero": "roo", "foe": "rex", "arena": "bedroom", "from": "board", "boss": true})
	await _wait(25)
	await _shot(out, "vs")
	await _wait(260)
	await _shot(out, "fight")
	quit()
