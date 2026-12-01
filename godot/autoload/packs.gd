# The game's art (toy models, their textures, sounds) ships in packs next to the
# game's code, so a new version of the game only downloads the small code pack and
# the phone keeps the art from last time (each pack's name carries a hash of what's
# inside, so it only changes when the art does).
#
# The art comes in two packs:
#   - the first pack: the three starter toys (Battle Rex, Spooky Tree, Ragin' Rockfish)
#     and the sounds. The page fetches it with the engine and puts it at ART before the
#     engine starts, so the first fight never waits for it.
#   - the rest: the other nine toys. On a first visit the page fetches it in the
#     background once the game is running (the child is already in the guided fight)
#     and hands it to the game's file system at REST; it is mounted here as soon as it
#     lands. When the phone already has it saved, the page puts it at REST before the
#     engine starts, like the first pack, and nothing ever waits.
# Until the rest is in, Game.goto holds a screen that would show one of those nine
# toys behind a short "Getting the toys ready" cover (Packs.later(), has_art()).
#
# It must be mounted before any other autoload is loaded, since their scripts preload
# art: this is the first autoload and mounts in _init (autoloads are loaded and created
# one after another, in order). Native test runs point TF_ASSETS_PCK (and TF_REST_PCK)
# at exported packs; the editor and headless tests read the project folder and mount
# nothing.
extends Node

signal rest_ready

const ART := "/tmp/tf_assets.pck"
const REST := "/tmp/tf_rest.pck"
# model names (art.model in characters.json) whose art is in the first pack
const FIRST_MODELS := ["battle-rex", "spooky-tree", "ragin-rockfish"]

static var mounted := ""
static var rest_mounted := false
static var _expect_rest := false   # the page is fetching the rest in the background
var _poll := 0.0

func _init() -> void:
	var web := OS.has_feature("web")
	var p := ART if web else OS.get_environment("TF_ASSETS_PCK")
	if p != "" and FileAccess.file_exists(p):
		if ProjectSettings.load_resource_pack(p):
			mounted = p
		else:
			push_error("couldn't mount the art pack " + p)
	var r := REST if web else OS.get_environment("TF_REST_PCK")
	if r != "" and FileAccess.file_exists(r):
		if ProjectSettings.load_resource_pack(r):
			rest_mounted = true
		else:
			push_error("couldn't mount the rest of the art " + r)
	elif web:
		_expect_rest = str(JavaScriptBridge.eval("typeof window.tfRest === 'object' ? 'yes' : 'no'", true)) == "yes"
	set_process(_expect_rest and not rest_mounted)

## True while some toys' art is still on its way (first visit, the first minutes).
static func later() -> bool:
	return _expect_rest and not rest_mounted

## The toy's model and textures can be loaded now.
static func has_art(id: String) -> bool:
	if not later():
		return true
	var m: Dictionary = (Engine.get_main_loop() as SceneTree).root.get_node("/root/Data").toy_model(id)
	if m.is_empty() or m.get("proc", false):
		return true
	return str(m.get("model", "")) in FIRST_MODELS

## [bytes in, bytes in all] of the background download, for the waiting cover.
func progress() -> Array:
	if not OS.has_feature("web"):
		return [0.0, 0.0]
	var s := str(JavaScriptBridge.eval("(() => { const s = window.tfRest || {}; return [s.got || 0, s.total || 0].join('|'); })()", true)).split("|")
	return [float(s[0]), float(s[1])] if s.size() == 2 else [0.0, 0.0]

func _process(dt: float) -> void:
	_poll += dt
	if _poll < 0.25:
		return
	_poll = 0.0
	var st := str(JavaScriptBridge.eval("(window.tfRest && window.tfRest.state) || ''", true))
	if st != "done" or not FileAccess.file_exists(REST):
		return
	set_process(false)
	# replace_files off: never swap a file the game already has open
	if ProjectSettings.load_resource_pack(REST, false):
		rest_mounted = true
		rest_ready.emit()
	else:
		push_error("couldn't mount the rest of the art " + REST)
