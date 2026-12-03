## The film list: every story film in story order, each played exactly as story mode plays it
## (Prologue.play with the locked v5 script, Arrival.play for the rest), with the same subtitles,
## voices, tap-to-skip-a-line and hold-to-skip-the-scene. Open the game with ?films (the
## "watch the films" page on the site sends people here). WATCHING AS picks the toy the
## player plays as, since some films change lines or shots for it. Nothing is saved.
extends Node

## story order: [film id, kicker, title]
const FILMS := [
	["prologue", "OPENING", "The Big Boom"],
	["ch1", "CHAPTER 1", "Under the Bed"],
	["ch2", "CHAPTER 2", "The Castle"],
	["ch3", "CHAPTER 3", "The Fishing Pier"],
	["ch4", "CHAPTER 4", "The Bog Shack"],
	["lore_wanda", "CHAPTER 4", "Wanda's Message"],
	["ch5", "CHAPTER 5", "The Haunted Forest"],
	["ch6", "CHAPTER 6", "The Mountaintop"],
	["finale", "FINALE", "Every Toy Is Home"],
	["epilogue", "EPILOGUE", "Morning"],
]
const HEROES := ["rex", "rockfish", "tree", "bass", "roo", "crookhook", "arthur", "payne", "nightwing", "witch"]

const FILM_START_S := 30.0
const FILM_MAX_S := 420.0
signal _film_over

var hero := "rex"
var seen := {}
var next_i := 0
var _ui: CanvasLayer
var _playing := false

func setup(args: Dictionary) -> void:
	var h := str(args.get("hero", "rex")).to_lower()
	hero = h if h in HEROES else "rex"
	seen = args.get("seen", {}) if args.get("seen", {}) is Dictionary else {}
	next_i = clampi(int(args.get("next", 0)), 0, FILMS.size() - 1)

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.055, 0.047, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_build()

func _hero_name(id: String) -> String:
	return str(Data.char_def(id).get("name", id)).to_upper()

func _build() -> void:
	if _ui:
		_ui.queue_free()
	_ui = CanvasLayer.new()
	_ui.layer = 10
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(root)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 90; box.offset_right = -90; box.offset_top = 40; box.offset_bottom = -30
	box.add_theme_constant_override("separation", 22)
	root.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 30)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(top)
	top.add_child(Glass.label("THE FILMS", 76, Glass.GOLD, 16))
	var who := Glass.pill("WATCHING AS: " + _hero_name(hero), Color("#5A4FB0"), Vector2(860, 104), 40)
	who.pressed.connect(_next_hero)
	top.add_child(who)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 18)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	# fill down the left column first (1-5), then the right (6-10), so story order reads top to bottom
	var half := int(ceil(FILMS.size() / 2.0))
	for row in half:
		for col in 2:
			var i := row + col * half
			if i >= FILMS.size():
				grid.add_child(Control.new())
				continue
			grid.add_child(_film_button(i))

func _film_button(i: int) -> Button:
	var f: Array = FILMS[i]
	var col := Color("#3CB25A") if i == next_i else (Color("#4A4E66") if seen.has(f[0]) else Color("#2F7FD0"))
	var mark := "  (WATCHED)" if seen.has(f[0]) else ""
	var b := Glass.pill("%d. %s%s" % [i + 1, f[2].to_upper(), mark], col, Vector2(820, 142), 38)
	b.tooltip_text = f[1]
	b.disabled = not _available(f[0])
	b.pressed.connect(func(): _play(i))
	return b

func _available(id: String) -> bool:
	return id == "prologue" or Arrival.has_film(id)

func _next_hero() -> void:
	Sound.sfx("tap")
	hero = HEROES[(HEROES.find(hero) + 1) % HEROES.size()]
	_build()

func _play(i: int) -> void:
	if _playing:
		return
	_playing = true
	Sound.sfx("tap")
	var id: String = FILMS[i][0]
	_ui.visible = false
	await get_tree().process_frame
	var layer := "PrologueFilm" if id == "prologue" else Arrival.layer_name(id)
	# Watchdog, as board_game.gd _story_film: a film still building after FILM_START_S, or
	# running past FILM_MAX_S, is taken down and the list comes back, so nobody is left on a
	# black screen
	var over := [false]
	var end_film := func():
		if not over[0]:
			over[0] = true
			_film_over.emit()
	var run := func():
		if id == "prologue":
			await Prologue.play(self, {"hero": hero, "v5": true})   # as board_game.gd plays it
		else:
			await Arrival.play(self, id, {"hero": hero})   # as board_game.gd plays it
		end_film.call()
	run.call()
	# Timer nodes on this screen (not tree timers), so they go away with it: the list is rebuilt
	# after every film, and an old timer must never fire into a freed screen
	_watch(FILM_START_S, func():
		if over[0]:
			return
		var f := get_node_or_null(layer)
		if f and f.get_node_or_null("Cover"):
			push_warning("films: %s still building after %d s, skipped" % [id, int(FILM_START_S)])
			end_film.call())
	_watch(FILM_MAX_S, func():
		if over[0]:
			return
		push_warning("films: %s ran past %d s, skipped" % [id, int(FILM_MAX_S)])
		end_film.call())
	if not over[0]:
		await _film_over
	var film := get_node_or_null(layer)
	if film:
		film.queue_free()
	seen[id] = true
	next_i = mini(i + 1, FILMS.size() - 1)
	_playing = false
	# rebuild the list fresh (the film freed its own world) with the next one lit up
	Game.goto("films", {"hero": hero, "seen": seen, "next": next_i})

## a one-shot Timer owned by this screen, freed with it
func _watch(secs: float, fn: Callable) -> void:
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = secs
	add_child(t)
	t.timeout.connect(func():
		fn.call()
		t.queue_free())
	t.start()
