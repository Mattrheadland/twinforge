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
	"gate": "res://scenes/grownup/gate.gd", "setup": "res://scenes/grownup/setup.gd",
	"rest": "res://scenes/grownup/rest.gd", "more_time": "res://scenes/grownup/more_time.gd",
	"cine": "res://cine/cine_screen.gd",   # dev screen for the Prologue cutscene (?cine=prologue); story plays it with Prologue.play
	"films": "res://cine/films_screen.gd",   # every story film in story order (?films, the "watch the films" page)
}

const PlayTime := preload("res://core/play_time.gd")
# Grown-up screens only open through the grown-up check (scenes/grownup/gate.gd),
# however they are asked for: a button, the quick setup, or a ?scene= link.
const GROWN_UP := ["settings", "report", "profile_edit", "setup", "more_time"]
# Screens that start or lead into a fight; once the day's play time is used up
# they show the rest screen instead (the fight already under way still finishes).
const PLAY_SCREENS := ["modes", "toy_pick", "vs", "battle", "ladder", "arcade", "board"]
# Screens where the play clock doesn't run (menus, grown-up screens, resting).
const NO_CLOCK := ["", "title", "profiles", "gate", "rest", "films"]   # films: a grown-up watching the film list (?films) on the family phone doesn't use up the day's play time
const IDLE_S := 90.0   # no touch for this long: not playing, so the clock stops
const FLUSH_S := 10.0

var current: Node
var current_name := ""
var battle_opts := {}     # what start_battle was called with
var last_result := {}
var show_fps := false
var warmed := false       # every effect and shader compiled once (scenes/boot)
var query := ""
var _changed_at := -100000   # msec of the last screen change
var _changed_frame := -100   # and its frame: a heavy screen can take one long frame to open
var grown_up_open := false   # the grown-up check was passed; ends on the next kid screen
var _args := {}              # what the screen showing now was opened with
var _touched_at := 0         # msec of the last touch, click or key
var _play_acc := 0.0         # seconds played and not yet added to the save

# A child's quick double tap used to land its second tap on the next screen:
# BACK twice went two screens back. Taps that start in the first moments after a
# screen change are dropped, and so are taps that were waiting while a heavy
# screen took its first long frames to open. (Nodes get _input before the
# buttons do.) Nov 29 QA.
const TAP_GUARD_MS := 300
const TAP_GUARD_FRAMES := 3

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventKey:
		_touched_at = Time.get_ticks_msec()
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
	_flush_play()
	if name in GROWN_UP:
		if not grown_up_open:
			_open("gate", {"next": name, "args": args, "back": _gate_back()})
			return
	elif name != "gate":
		grown_up_open = false
	# the quick grown-up setup is offered once per player, on the way out of the
	# result screen after a win; "Later" (or backing out) never asks again
	if current_name == "result" and name != "result" and str(last_result.get("result", "")) == "win" \
			and not bool(Save.setting("setupOffered", false)):
		Save.set_setting("setupOffered", true)
		_open("gate", {"next": "setup", "args": {"then": [name, args]}, "back": [name, args], "later": true})
		return
	if name in PLAY_SCREENS and time_up() and not (name == "board" and args.has("result")):
		_open("rest", {})
		return
	_open(name, args)

## The grown-up check was passed: open the screen it was guarding.
func pass_gate(next: String, args: Dictionary) -> void:
	grown_up_open = true
	goto(next, args)

# Where the grown-up check goes back to when it's backed out of or failed: the
# kid screen it was opened from, if that screen can simply be shown again.
func _gate_back() -> Array:
	if current_name in ["title", "profiles", "rest", "modes"]:
		return [current_name, _args]
	return ["title", {}]

func _open(name: String, args: Dictionary) -> void:
	var path: String = SCENES.get(name, "")
	if path == "" or not ResourceLoader.exists(path):
		push_warning("Game.goto: no scene '%s' yet" % name)
		if name != "title":
			goto("title")
		return
	if _needs_more_art(name, args):
		_wait_for_art(name, args)
		return
	if _art_cover and is_instance_valid(_art_cover):
		_art_cover.queue_free()
	_art_cover = null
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
	_args = args
	_changed_at = Time.get_ticks_msec()
	_changed_frame = Engine.get_process_frames()
	root.add_child.call_deferred(scene)
	screen_changed.emit(name)

# ---------------------------------------------------------------- toys still downloading
# On a first visit nine of the twelve toys' art arrives in the background while the
# child plays the guided fight (autoload/packs.gd). A screen that would show one of
# them waits behind a short cover until it lands; it is usually in long before.
var _art_cover: CanvasLayer
var _art_wait := []
var _art_bar: ProgressBar
var _art_note: Label
var _art_since := 0

func _needs_more_art(name: String, args: Dictionary) -> bool:
	if not Packs.later():
		return false
	match name:
		"battle":
			return not (Packs.has_art(str(args.get("hero", "rex"))) and Packs.has_art(str(args.get("foe", "tree"))))
		"result":
			return not Packs.has_art(str(args.get("hero", "rex")))
		"toy_pick", "gallery", "gear", "zoo", "board", "profile_edit", "arcade", "ladder", "cine", "films":
			return true
	return false

func _wait_for_art(name: String, args: Dictionary) -> void:
	var first := _art_wait.is_empty()
	_art_wait = [name, args]   # the latest ask wins
	if not first:
		return
	_art_since = Time.get_ticks_msec()
	_art_cover = CanvasLayer.new()
	_art_cover.layer = 90
	Glass.center_layer(_art_cover)
	get_tree().root.add_child(_art_cover)
	var under := CanvasLayer.new()   # the plain background, edge to edge on any screen shape
	under.layer = 89
	_art_cover.add_child(under)
	var bg := ColorRect.new()
	bg.color = Color(0.078, 0.067, 0.102)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	under.add_child(bg)
	_art_note = Glass.label("Getting the toys ready...", 64, Glass.GOLD, 16)
	_art_note.position = Vector2(0, 430)
	_art_note.size = Vector2(1920, 100)
	_art_cover.add_child(_art_note)
	_art_bar = ProgressBar.new()
	_art_bar.show_percentage = false
	_art_bar.position = Vector2(960 - 400, 580)
	_art_bar.size = Vector2(800, 34)
	_art_bar.max_value = 1.0
	_art_cover.add_child(_art_bar)
	var tick := Timer.new()
	tick.wait_time = 0.25
	tick.autostart = true
	_art_cover.add_child(tick)
	tick.timeout.connect(_art_tick)
	Packs.rest_ready.connect(_art_landed, CONNECT_ONE_SHOT)

func _art_tick() -> void:
	if not _art_bar or not is_instance_valid(_art_bar):
		return
	var p: Array = Packs.progress()
	if float(p[1]) > 0.0:
		_art_bar.value = clampf(float(p[0]) / float(p[1]), 0.0, 1.0)
	if Time.get_ticks_msec() - _art_since > 20000 and _art_note:
		_art_note.text = "Still getting the toys... check the connection"

func _art_landed() -> void:
	var w := _art_wait
	_art_wait = []
	if w.size() == 2:
		_open(w[0], w[1])   # takes the cover down once the screen is open
	elif _art_cover and is_instance_valid(_art_cover):
		_art_cover.queue_free()

# ---------------------------------------------------------------- play time
# Counts time actually played by the player playing now: the clock runs on play
# screens while someone has touched the screen in the last 90 s, and stops on
# menus, grown-up screens and while the app is in the background (a long frame on
# coming back counts as half a second at most).
func _process(dt: float) -> void:
	if current_name in NO_CLOCK or current_name in GROWN_UP or Time.get_ticks_msec() - _touched_at > IDLE_S * 1000.0:
		return
	_play_acc += minf(dt, 0.5)
	if _play_acc >= FLUSH_S:
		_flush_play()

func _flush_play() -> void:
	if _play_acc <= 0.0:
		return
	var d := PlayTime.clean(Save.data.get("play"))
	PlayTime.add(d, PlayTime.today(), _play_acc)
	Save.data["play"] = d
	_play_acc = 0.0
	Save.mark_dirty()   # written with the next save, or when the app closes or hides

func daily_limit() -> int:
	return PlayTime.minutes(Save.setting("dailyMinutes", 0))

## The grown-up's daily limit is set and today's time (with any added) is used up.
func time_up() -> bool:
	return PlayTime.time_up(Save.data.get("play"), PlayTime.today(), daily_limit())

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
