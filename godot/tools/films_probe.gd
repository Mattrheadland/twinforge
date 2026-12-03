# Headless probe: the film list (?films). All 10 story films in story order, each one playable,
# the toy picker cycles, and a film that ends brings the list back with it marked watched and the
# next one lit.
#   godot --headless --path godot res://tools/films_probe.tscn
# (a probe scene, not a -s test: the screen needs the game's autoloads)
extends Node
var passed := 0
var failed := 0
func ok(c: bool, what: String) -> void:
	if c: passed += 1
	else:
		failed += 1
		print("FAIL ", what)

func _ready() -> void:
	_main.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _buttons(n: Node) -> Array:
	var out := []
	for b in n.find_children("*", "Button", true, false):
		out.append(b)
	return out

func _main() -> void:
	var FS = load("res://cine/films_screen.gd")
	var ids := []
	for f in FS.FILMS:
		ids.append(f[0])
	ok(ids == ["prologue", "ch1", "ch2", "ch3", "ch4", "lore_wanda", "ch5", "ch6", "finale", "epilogue"], "10 films in story order")
	for id in ids:
		if id != "prologue":
			ok(Arrival.has_film(id), "film exists: " + id)
	ok(ResourceLoader.exists(Prologue.STYLE_V5), "the v5 opening exists")
	ok(FileAccess.get_file_as_string("res://autoload/game.gd").contains('"films": "res://cine/films_screen.gd"'), "films screen registered")
	var s = FS.new()
	s.setup({})
	get_tree().root.add_child(s)
	await _frames(4)
	var bs := _buttons(s)
	var films := bs.filter(func(b): return str(b.text).find(". ") > 0)
	ok(films.size() == 10, "10 film buttons (got %d)" % films.size())
	ok(films.all(func(b): return not b.disabled), "every film button is enabled")
	var names := films.map(func(b): return str(b.text))
	ok(names.has("1. THE BIG BOOM") and names.has("4. THE FISHING PIER") and names.has("10. MORNING"), "titles and numbers")
	var who = bs.filter(func(b): return str(b.text).begins_with("WATCHING AS"))
	ok(who.size() == 1 and str(who[0].text).ends_with("BATTLE REX"), "starts watching as Battle Rex")
	who[0].pressed.emit()
	await _frames(3)
	var who2 = _buttons(s).filter(func(b): return str(b.text).begins_with("WATCHING AS"))
	ok(s.hero == "rockfish" and who2.size() == 1 and str(who2[0].text).ends_with("RAGIN' ROCKFISH"), "the picker moves to the next toy")
	for i in s.HEROES.size():
		s._next_hero()
	ok(s.hero == "rockfish", "the picker wraps around")
	s.hero = "rex"
	s._build()
	await _frames(3)   # the rebuilt lists free at the end of the frame
	# play the Bog Shack film (the shortest) to its end
	var bog = _buttons(s).filter(func(b): return str(b.text) == "5. THE BOG SHACK")
	ok(bog.size() == 1, "Bog Shack button")
	bog[0].pressed.emit()
	await _frames(30)
	ok(s._playing and not s._ui.visible, "the list hides while the film plays")
	ok(s.find_child("ArrivalFilm_ch4", true, false) != null, "the ch4 film is playing")
	var t0 := Time.get_ticks_msec()
	while s and is_instance_valid(s) and s._playing and Time.get_ticks_msec() - t0 < 180000:
		await get_tree().process_frame
	await _frames(10)
	var fs = null
	for n in get_tree().root.find_children("*", "Node", true, false):
		if n.get_script() == FS and is_instance_valid(n) and n != s:
			fs = n
	if fs == null:
		for n in get_tree().root.get_children():
			if n.get_script() == FS:
				fs = n
	ok(fs != null, "the list comes back after the film")
	if fs:
		ok(fs.seen.has("ch4") and fs.next_i == 5, "Bog Shack marked watched, Wanda's Message is next")
		var lit = _buttons(fs).filter(func(b): return str(b.text) == "5. THE BOG SHACK  (WATCHED)")
		ok(lit.size() == 1, "watched mark on the button")
	print("films screen: %d passed, %d failed" % [passed, failed])
	get_tree().quit()
