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
}

var current: Node
var current_name := ""
var battle_opts := {}     # what start_battle was called with
var last_result := {}
var show_fps := false
var warmed := false       # every effect and shader compiled once (scenes/boot)
var query := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search", true)
		query = str(q) if q != null else ""
	else:
		query = OS.get_environment("TF_QUERY")
	show_fps = "fps" in query or bool(Save.setting("showFps", false))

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
	last_result = result
	battle_finished.emit(result)
	if result["from"] == "board" and ResourceLoader.exists(SCENES["board"]):
		# the board node was freed when the fight started, so hand it the result
		goto("board", {"result": result})
		return
	goto("result", result)

# A foe with a Godot model, never the hero itself (src/data/characters.js opponentFor).
func opponent_for(hero: String) -> String:
	var ids: Array = Data.playable_ids().filter(func(i): return i != hero)
	return ids[randi() % ids.size()] if ids.size() > 0 else "tree"

func is_first_session() -> bool:
	var p: Dictionary = Save.data.get("progress", {})
	return int(p.get("battles", 0)) == 0 and int(p.get("wins", 0)) == 0 and Save.data.get("battle") == null
