extends SceneTree
# Tap sweep: opens each menu screen at phone size, finds every visible button
# and checks that a tap on its centre reaches that button, not something laid
# over it. Prints TAP_OK / TAP_BLOCKED lines and exits 1 if anything is blocked.
const SCREENS := ["title", "profiles", "profile_edit", "modes", "toy_pick", "arcade", "ladder", "gear", "settings", "report", "gallery", "result",
	"gate", "setup", "more_time", "rest"]
var bad := 0

func _initialize() -> void:
	_run()

func _buttons(n: Node, out: Array) -> void:
	if n is BaseButton and n.is_visible_in_tree():
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)

func _scrolled_out(b: Control) -> bool:
	var p := b.get_parent()
	while p != null:
		if p is ScrollContainer:
			return not (p as Control).get_global_rect().has_point(b.get_global_rect().get_center())
		p = p.get_parent()
	return false

func _run() -> void:
	await process_frame
	root.size = Vector2i(1748, 804)
	var game = root.get_node("/root/Game")
	for name in SCREENS:
		var args := {}
		if name == "result":
			args = {"result": "win", "hero": "rex", "foe": "tree", "stars": 3, "xp": 20, "turns": 6, "player": {"from": 0, "to": 20, "level": 1}}
		if name == "ladder":
			var data = root.get_node("/root/Data")
			var save = root.get_node("/root/Save")
			if not (save.data.get("runs") is Dictionary):
				save.data["runs"] = {}
			save.data["runs"]["tournament"] = TFModes.new_run("tournament", "rex", {"chars": data.characters, "roster": data.playable_ids()})
		if name == "gear":
			var save2 = root.get_node("/root/Save")
			if not (save2.data.get("toys") is Dictionary):
				save2.data["toys"] = {}
			save2.data["toys"]["rex"] = {"xp": 8400, "level": 36}
			args = {"hero": "rex", "mode": "arcade"}
		print("TAP_SCREEN ", name)
		if name in game.GROWN_UP:
			game.grown_up_open = true   # sweep the grown-up screen itself, not the check in front of it
		game.goto(name, args)
		for i in 90: await process_frame
		var list := []
		_buttons(game.current, list)
		var vp := root.get_viewport()
		for b in list:
			var spos: Vector2 = b.get_viewport().get_final_transform() * b.get_global_transform_with_canvas() * (b.size * 0.5)
			if _scrolled_out(b):
				continue  # hidden inside a scroll list until the kid scrolls to it
			if not Rect2(Vector2.ZERO, Vector2(root.size)).has_point(spos):
				print("TAP_OFFSCREEN ", name, " ", b.get_path(), " at ", spos); bad += 1; continue
			var mm := InputEventMouseMotion.new(); mm.position = spos; mm.global_position = spos
			vp.push_input(mm)
			await process_frame
			var h: Control = vp.gui_get_hovered_control()
			if h == b or (h != null and b.is_ancestor_of(h)):
				print("TAP_OK ", name, " ", b.get("text") if b.get("text") else b.get_class())
			else:
				bad += 1
				print("TAP_BLOCKED ", name, " button ", b.get_path(), " hit ", (h.get_path() if h else "nothing"), " script ", (h.get_script().resource_path if h and h.get_script() else "-"))
	print("TAP_SWEEP done, blocked=", bad)
	quit(1 if bad > 0 else 0)
