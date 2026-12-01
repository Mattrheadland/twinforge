# Game: switches screens and carries a battle from start to finish.
# Other threads plug in here (see PORT_PLAN.md "Contract for other threads").
extends Node

signal battle_finished(result: Dictionary)
signal screen_changed(name: String)

const SCENES := {
	"title": "res://scenes/title/title.gd",
	"toy_pick": "res://scenes/toy_pick/toy_pick.gd",
	"vs": "res://scenes/toy_pick/vs.gd",
	"battle": "res://scenes/battle/battle.gd",
	"result": "res://scenes/result/result.gd",
	"settings": "res://scenes/settings/settings.gd",
	"board": "res://scenes/board/board.gd",
	"progression": "res://scenes/progression/progression.gd",
	"modes": "res://scenes/modes/modes.gd",
	"ladder": "res://scenes/modes/ladder.gd",
	"arcade": "res://scenes/modes/arcade.gd",
	"profiles": "res://scenes/profiles/profiles.gd",
	"profile_edit": "res://scenes/profiles/profile_edit.gd",
	"gear": "res://scenes/gear/gear.gd",
	"gallery": "res://scenes/gallery/gallery.gd", "report": "res://scenes/report/report.gd",
	"zoo": "res://scenes/zoo/zoo.gd",
}

var current: Node
var current_name := ""
var battle_opts := {}     # what start_battle was called with
var last_result := {}
var show_fps := false
var warmed := false       # every effect and shader compiled once (scenes/boot)
var query := ""
var _changed_at := -100000   # msec of the last screen change
var _changed_frame := -100   # and its frame: a heavy screen can take one long frame to open

# A child's quick double tap used to land its second tap on the next screen:
# BACK twice went two screens back. Taps that start in the first moments after a
# screen change are dropped, and so are taps that were waiting while a heavy
# screen took its first long frames to open. (Nodes get _input before the
# buttons do.) Nov 29 QA.
const TAP_GUARD_MS := 300
const TAP_GUARD_FRAMES := 3

func _input(e: InputEvent) -> void:
	if Time.get_ticks_msec() - _changed_at >= TAP_GUARD_MS and Engine.get_process_frames() - _changed_frame >= TAP_GUARD_FRAMES:
		return
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
		get_viewport().set_input_as_handled()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search", true)
		query = str(q) if q != null else ""
	else:
		query = OS.get_environment("TF_QUERY")
	show_fps = "fps" in query or bool(Save.setting("showFps", false))
	# Portrait phones: every 3D camera keeps its width instead of its height, so a
	# tall screen shows the same side-to-side view (both toys) with more sky and
	# floor, instead of cutting the toys off at the sides.
	get_tree().node_added.connect(_fit_cam)
	# deferred: on a turn, the toy-stage SubViewports take their new size after this
	# signal, and the camera fit has to read the new shape
	get_tree().root.size_changed.connect(func(): _fit_all_cams.call_deferred())
	if OS.has_feature("web") and "probe" in query:
		add_child(load("res://autoload/web_probe.gd").new())   # test hook, ?probe only

func _keep_for(n: Node) -> int:
	var vp := n.get_viewport()
	var sz: Vector2 = vp.get_visible_rect().size if vp else Vector2(16, 9)
	return Camera3D.KEEP_WIDTH if sz.x < sz.y else Camera3D.KEEP_HEIGHT

func _fit_cam(n: Node) -> void:
	if n is Camera3D:
		(n as Camera3D).keep_aspect = _keep_for(n)
	elif n is Node3D and "camera_3d_resource" in n:
		var cr = n.get("camera_3d_resource")
		if cr != null:
			cr.keep_aspect = _keep_for(n)

func _fit_all_cams() -> void:
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		_fit_cam(n)

func pathway() -> String:
	var p: String = Save.setting("pathway", "early")
	return p if p in Save.PATHWAYS else "early"

func goto(name: String, args := {}) -> void:
	var path: String = SCENES.get(name, "")
	if path == "" or not ResourceLoader.exists(path):
		push_warning("Game.goto: no scene '%s' yet" % name)
		if name != "title":
			goto("title")
		return
	var root := get_tree().root
	var scene = load(path).new()
	if scene.has_method("setup"):
		scene.setup(args)
	if current and is_instance_valid(current):
		if current.has_method("release"):
			current.release()   # the battle keeps its forest and toys for the next fight
		current.queue_free()
	current = scene
	current_name = name
	_changed_at = Time.get_ticks_msec()
	_changed_frame = Engine.get_process_frames()
	root.add_child.call_deferred(scene)
	screen_changed.emit(name)

# opts: hero, foe, arena ("haunted-forest"), boss, from ("menu" | "board" | "first"), guided
func start_battle(opts: Dictionary) -> void:
	battle_opts = opts.duplicate()
	if not battle_opts.has("foe"):
		battle_opts["foe"] = opponent_for(battle_opts.get("hero", "rex"))
	if battle_opts.get("vs", true) and not battle_opts.get("guided", false):
		goto("vs", battle_opts)
	else:
		goto("battle", battle_opts)

func finish_battle(result: Dictionary) -> void:
	result["from"] = battle_opts.get("from", "menu")
	_record_run(result)
	last_result = result
	battle_finished.emit(result)
	if result["from"] == "board" and ResourceLoader.exists(SCENES["board"]):
		# the board node was freed when the fight started, so hand it the result
		goto("board", {"result": result})
		return
	goto("result", result)

# After the toy (and its gear) is picked: a new tournament, the quick fight
# picker, or straight into a fight.
func go_with_toy(hero: String, mode: String) -> void:
	if mode == "tournament":
		set_run("tournament", TFModes.new_run("tournament", hero, {"chars": Data.characters, "roster": Data.playable_ids()}))
		goto("ladder")
	elif mode == "arcade":
		goto("arcade", {"hero": hero})
	else:
		start_battle({"hero": hero, "arena": "haunted-forest", "from": "menu"})

# Save a mode's run (tournament / arcade) so a closed app picks up where it left off.
func set_run(mode: String, run) -> void:
	if not (Save.data.get("runs") is Dictionary):
		Save.data["runs"] = {}
	Save.data["runs"][mode] = run
	Save.write()

# A win moves the tournament one stop on (and a finished run earns its trophy)
# the moment the fight ends, so closing the app on the result screen keeps it.
func _record_run(result: Dictionary) -> void:
	var mode: String = result["from"]
	if mode != "tournament" and mode != "arcade":
		return
	var run = Save.data.get("runs", {}).get(mode)
	if not TFModes.is_valid_run(run, Data.characters) or run.get("done", false):
		return
	if result.get("result", "") != "win":
		return
	run = TFModes.win_stop(run, int(result.get("stars", 0)))
	result["run"] = run
	if run.get("done", false):
		Save.data["records"] = TFModes.record_run(Save.data.get("records", {}), run)
	set_run(mode, null if mode == "arcade" else run)

# A foe with a Godot model, never the hero itself (src/data/characters.js opponentFor).
func opponent_for(hero: String) -> String:
	var ids: Array = Data.playable_ids().filter(func(i): return i != hero)
	return ids[randi() % ids.size()] if ids.size() > 0 else "tree"

# Only on a one-player device (src/logic/first-session.js): with two or more
# players, a new player who hasn't fought yet must not be dropped straight into
# a fight on the next launch, skipping "Who's playing?" for whoever picked up the phone.
func is_first_session() -> bool:
	var p: Dictionary = Save.data.get("progress", {})
	return Save.profile_count() <= 1 and int(p.get("battles", 0)) == 0 and int(p.get("wins", 0)) == 0 and Save.data.get("battle") == null
