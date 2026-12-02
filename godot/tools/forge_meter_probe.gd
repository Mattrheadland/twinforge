extends Node
## Render check for the Forge Star meter on the real board HUD: dark, mid, a shard
## mid-flight, a boss's leftover shards mid top-up, the chunks after it, the Hunter's notch
## lighting and full, at the size TF_PROBE_SIZE (default 1280x720). Holds a Golden Die, a key
## and a clover so the star counter is at its widest. Story cards off (TF_QUERY=nostory).
##   TF_QUERY=nostory TF_NOWARM=1 TF_PROBE_OUT=DIR TF_PROBE_SIZE=2556x1179 xvfb-run -a -s "-screen 0 2600x1300x24" \
##     godot --rendering-driver opengl3 --resolution 2556x1179 --path . res://tools/forge_meter_probe.tscn
func _ready() -> void:
	_main.call_deferred()

func _shot(out: String, name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().root.get_texture().get_image().save_png(out + "/" + name + ".png")
	print("saved ", name)

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _main() -> void:
	var out := OS.get_environment("TF_PROBE_OUT")
	var sz := OS.get_environment("TF_PROBE_SIZE")
	if sz == "":
		sz = "1280x720"
	var wh := sz.split("x")
	get_tree().root.size = Vector2i(int(wh[0]), int(wh[1]))
	var ps: Dictionary = Progress.state
	ps["hero"] = "rex"
	ps["stars"] = 12
	ps["board_runs"] = {"rex": {"v": 1, "layout": 2, "hero": "rex", "pos": 3, "cleared": [0], "flags": {},
		"items": {"golden_die": 1, "key": 1, "clover": 2}, "rolls": 0, "done": false}}
	Progress.ensure_slots(ps)
	(ps.slots[Progress.slot_index(ps)] as Dictionary)["forge"] = ForgeMeter.new_rec()
	var bg: Node = load("res://board/board_game.tscn").instantiate()
	add_child(bg)
	await _wait(6.0)
	bg._dim_shards()
	var hud: BoardHUD = bg.hud
	hud.caption("Your turn! Tap roll!", 30.0)
	var tag := sz
	hud.set_forge(0.0)
	await _wait(0.6)
	await _shot(out, "forge-dark-" + tag)
	var ids: Array = ForgeMeter.shard_ids()
	if OS.get_environment("TF_PROBE_DIM") != "":
		await _dim_check(bg, ps, ids, out)
		get_tree().quit(0)
		return
	# mid: the Bedroom and the Castle won, two Pier shards (about 48%)
	var gates: Array = ForgeMeter.gate_ids()
	for w in 2:
		ForgeMeter.win_gate(ps, int(gates[w]))
	var pier: Array = ids.filter(func(i): return ForgeMeter.world_of(int(i)) == 2)
	ForgeMeter.take(ps, int(pier[0]))
	ForgeMeter.take(ps, int(pier[1]))
	hud.set_forge(ForgeMeter.fraction(ps))
	await _wait(0.3)
	await _shot(out, "forge-mid-" + tag)
	# a shard flying in from the toy (the spark and the pulse)
	var bog: Array = ids.filter(func(i): return ForgeMeter.world_of(int(i)) == 3)
	var gw2: int = int(gates[2])
	ForgeMeter.win_gate(ps, gw2)   # the Pier's boss, filled at once for this shot
	hud.set_forge(ForgeMeter.fraction(ps))
	ForgeMeter.take(ps, int(bog[0]))
	var from: Vector2 = bg.cam.unproject_position(bg.token.global_position + Vector3(0, 3.4, 0))
	Engine.time_scale = 0.25   # slow the flight down so the screenshot catches the spark mid-air
	hud.forge.collect(from, ForgeMeter.fraction(ps))
	await _wait(0.25)
	await _shot(out, "forge-spark-" + tag)
	Engine.time_scale = 1.0
	await _wait(1.5)
	# the Bog's boss popped: its two leftover shards burst out of where it stood (a board
	# space on screen stands in for it) and fly in one after the other
	var steps: Array = ForgeMeter.gate_steps(ps, int(gates[3]))
	ForgeMeter.win_gate(ps, int(gates[3]))
	var pop: Vector2 = bg.cam.unproject_position(bg.board.spaces[2].pos + Vector3(0, 1.5, 0))
	print("top-up steps ", steps)
	Engine.time_scale = 0.25
	hud.forge.release(pop, steps)
	await _wait(0.3)
	await _shot(out, "forge-topup-" + tag)
	Engine.time_scale = 1.0
	await _wait(2.0)
	await _shot(out, "forge-chunks-" + tag)
	# the Mountaintop: the notch lights
	ForgeMeter.catch_hunter_shard(ps)
	Engine.time_scale = 0.25
	hud.forge.brighten(1.0)
	await _wait(0.75)
	await _shot(out, "forge-notch-moment-" + tag)
	Engine.time_scale = 1.0
	await _wait(2.0)
	await _shot(out, "forge-full-" + tag)
	get_tree().quit(0)

## A used shard space next to an unused one (TF_PROBE_DIM=1): the camera looks down on the
## Castle's keep path (three shard spaces), before and after the first one is taken.
func _dim_check(bg: Node, ps: Dictionary, ids: Array, out: String) -> void:
	var a: Vector3 = bg.board.spaces[int(ids[6])].pos
	var b: Vector3 = bg.board.spaces[int(ids[8])].pos
	var mid := (a + b) * 0.5
	bg.cam_mode = "shot"
	bg.cam_target_pos = mid + Vector3(0, 9, 9)
	bg.cam_target_look = mid + Vector3(0, 1.5, 0)
	bg.cam.global_position = bg.cam_target_pos
	bg.cam_look = bg.cam_target_look
	await _wait(1.0)
	var fx: MapFx = bg.world.get_node("MapFx")
	print("shard items ", fx.shard_items.size(), " stars ", fx.mms["stars"].instance_count, " vis ", fx.get_node("stars").is_visible_in_tree())
	for k in [6, 7, 8]:
		var it: Array = fx.shard_items[int(ids[k])]
		var xf: Transform3D = fx.mms["stars"].get_instance_transform(it[0])
		print("space ", ids[k], " star at ", xf.origin, " screen ", bg.cam.unproject_position(xf.origin), " behind ", bg.cam.is_position_behind(xf.origin))
	await _shot(out, "forge-dimcheck-before")
	ForgeMeter.take(ps, int(ids[6]))
	bg._dim_shards()
	await _wait(0.5)
	await _shot(out, "forge-dimcheck-after")
