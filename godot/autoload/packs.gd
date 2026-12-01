# The game's art (toy models, their textures, sounds) ships in its own pack next to
# the game's code, so a new version of the game only downloads the small code pack
# and the phone keeps the art from last time (the art pack's name carries a hash of
# what's inside, so it only changes when the art does).
#
# On the web the page fetches the art pack with the engine and puts it at ART before
# the engine starts (tools/web_offline_patch.py). It must be mounted before any other
# autoload is loaded, since their scripts preload art: this is the first autoload and
# mounts it in _init (autoloads are loaded and created one after another, in order).
# Native test runs point TF_ASSETS_PCK at an exported art pack; the editor and
# headless tests read the project folder and mount nothing.
extends Node

const ART := "/tmp/tf_assets.pck"

static var mounted := ""

func _init() -> void:
	var p := ART if OS.has_feature("web") else OS.get_environment("TF_ASSETS_PCK")
	if p == "" or not FileAccess.file_exists(p):
		return
	if ProjectSettings.load_resource_pack(p):
		mounted = p
	else:
		push_error("couldn't mount the art pack " + p)
