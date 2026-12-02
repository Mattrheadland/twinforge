## The arrival films (Style A), playable from anywhere, the same way as the Prologue:
##
##     var skipped: bool = await Arrival.play(self, "ch1", {"hero": hero_id})
##
## Options (all optional):
##   hero        the toy the player plays as (default "rex")
##   skip_shots  shot numbers to leave out (default: the hero's as_variants skip list)
##   layer       the CanvasLayer the film draws on (default 80)
##
## Each film is a style script (cine/styles/arrival_<id>.gd, built on arrival_set.gd) plus its
## scene data (cine/data/<id>.json, from the locked script) and voices (cine/voice/<id>/). Story
## mode plays a film in place of its story card (board_game._story_card); a card with no film yet
## keeps playing as a card. Builds its own SubViewport world on the film stage (Prologue.stage:
## black cover, taps blocked, 1080-tall 2D), plays, frees it all at the end or on SKIP.
##
## Adding the next chapter (ch2..ch5, epilogue), nothing else in the game changes:
##   1. cine/data/<id>.json: the scene copied from the locked script, as cine/data/ch1.json
##      (shots with line/pace, plus the as_variants lines that touch the scene)
##   2. python tools/cine_voice.py <id>   -> cine/voice/<id>/NN.mp3 (+ NN_<hero>.mp3), then
##      godot --headless --import
##   3. cine/styles/arrival_<id>.gd extending arrival_set.gd: ARENA_ID (and ARENA_SCRIPT for a
##      film version of the arena), dress() for the cast and props, shots() for the camera and
##      acting (shot 0 the music-only arrival with title_card())
##   4. add "<id>": "res://cine/styles/arrival_<id>.gd" to FILMS below
## Render check: copy tools/ch1_film_probe.gd; abort check: tools/ch1_abort_probe.gd.
class_name Arrival
extends RefCounted

const PLAYER := preload("res://cine/cine_player.gd")
const LAYER := 80
## story card id -> the film that plays in its place. Add ch2..ch5 and the epilogue here as
## they're built (each a subclass of cine/styles/arrival_set.gd).
const FILMS := {
	"ch1": "res://cine/styles/arrival_ch1.gd",
	"lore_wanda": "res://cine/styles/arrival_lore_wanda.gd",
	"ch2": "res://cine/styles/arrival_ch2.gd",
	"ch3": "res://cine/styles/arrival_ch3.gd",
	"ch4": "res://cine/styles/arrival_ch4.gd",
	"ch5": "res://cine/styles/arrival_ch5.gd",
	"epilogue": "res://cine/styles/arrival_epilogue.gd",
	"ch6": "res://cine/styles/arrival_ch6.gd",
	"ch6_hiding": "res://cine/styles/arrival_ch6.gd",
	"finale": "res://cine/styles/arrival_finale.gd",
}

static func has_film(id: String) -> bool:
	return FILMS.has(id) and ResourceLoader.exists(FILMS[id]) and FileAccess.file_exists("res://cine/data/%s.json" % id)

## the film's CanvasLayer name (the board's watchdog finds the film by it)
static func layer_name(id: String) -> String:
	return "ArrivalFilm_" + id

static func play(host: Node, id: String, opts = {}) -> bool:
	if not has_film(id):
		return false
	var o: Dictionary = opts if opts is Dictionary else {"hero": str(opts)}
	var hero := str(o.get("hero", "rex"))
	if hero == "":
		hero = "rex"
	var tree := host.get_tree()
	var stg := Prologue.stage(host, layer_name(id), int(o.get("layer", LAYER)))
	var vp: SubViewport = stg.vp
	await tree.process_frame
	if Prologue.gone(stg):   # the board's watchdog took the film down while this waited
		return true
	var player = PLAYER.new()
	vp.add_child(player)
	player.load_scene(id)
	var st = load(FILMS[id]).new()
	st.hero = hero
	st.scene_id = id
	player.style = st
	await st.build(player)
	if Prologue.gone(stg, player):   # the board's watchdog took it down
		return true
	Prologue._swap_lines(player, hero)
	if not o.has("skip_shots"):
		o = o.duplicate()
		o["skip_shots"] = skip_for(player.scene_data, hero)
	var list: Array = Prologue._filter(st.shots(player), st, player, o)
	if OS.get_environment("TF_CINE_LOG") != "":
		print("cine %s: %d shots, hero %s" % [id, list.size(), st.hero])
	return await Prologue.run(stg, player, list)

## shots a "playing as" hero skips in this scene (as_variants.<hero>.skip); never null, so the
## Prologue's Wanda default doesn't apply here
static func skip_for(scene_data: Dictionary, hero: String) -> Array:
	var v = scene_data.get("as_variants", {}).get(hero, {})
	var sk = v.get("skip", []) if v is Dictionary else []
	return sk if sk is Array else []
