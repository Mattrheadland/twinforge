# Headless test: grown-up "playing as" swaps in the opening film (cine/prologue.gd _swap_lines).
#   godot --headless --path godot -s res://tests/test_prologue_variants.gd
# On a Wanda run Pip talks to her in shots 17 and 18 (script writer, Dec 1) with his own recorded
# clips; every other hero keeps the story's lines and voices.
extends SceneTree

class FakePlayer:
	var r: Control
	func title_root() -> Control:
		return r

var passed := 0
var failed := 0

func _initialize() -> void:
	_main.call_deferred()

func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)

func _fresh():
	var p = load("res://cine/cine_player.gd").new()
	p.load_scene("prologue")
	for n in [1, 3, 4, 5, 7, 9, 11, 12, 13, 14, 16, 17, 18, 19]:
		p.voice_files[n] = "res://cine/voice/p%02d.mp3" % n
	return p

func _main() -> void:
	var Pro = load("res://cine/prologue.gd")
	var w = _fresh()
	var story17: String = w.lines[17].text
	var story18: String = w.lines[18].text
	ok(story17.contains("Wanda's anvil"), "story shot 17 is the normal intro")
	Pro._swap_lines(w, "witch")
	ok(w.lines[17].text == "Ow. Hi! I'm Pip. The last spark off your anvil!", "Wanda run shot 17 line")
	ok(w.lines[18].text.begins_with("Everyone's gone. But you're still here, Wanda!"), "Wanda run shot 18 line")
	ok(w.lines[17].who == "pip" and w.lines[18].who == "pip", "Pip still says them")
	ok(w.voice_files[17] == "res://cine/voice/p17w.mp3" and w.voice_files[18] == "res://cine/voice/p18w.mp3", "Wanda run uses the w clips")
	ok(ResourceLoader.exists(w.voice_files[17]) and ResourceLoader.exists(w.voice_files[18]), "the w clips are imported")
	ok(w.voice_files[19] == "res://cine/voice/p19.mp3" and w.lines[19].text == _fresh().lines[19].text, "shot 19 untouched")
	ok(not w.lines[18].text.contains("Even Wanda"), "no 'Even Wanda' on a Wanda run")
	ok(not w.lines[17].has("pace") or w.lines[17].pace is Dictionary, "pace kept")
	for hero in ["rex", "roo", "payne", "nightwing", "arthur"]:
		var p = _fresh()
		Pro._swap_lines(p, hero)
		ok(p.lines[17].text == story17 and p.lines[18].text == story18, hero + " keeps the story lines")
		ok(p.voice_files[17] == "res://cine/voice/p17.mp3", hero + " keeps the story clip")
		p.free()
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/prologue.json"))
	ok(d.skip_if_player_is_witch == [13.0, 14.0], "Wanda run still skips 13-14 (no second Wanda)")
	# safety: taps never reach the board under the film, and a stuck film gives the board back
	var pro_src := FileAccess.get_file_as_string("res://cine/prologue.gd")
	ok(pro_src.contains("svc.mouse_filter = Control.MOUSE_FILTER_STOP"), "film blocks taps to the board")
	ok(pro_src.contains('cover.name = "Cover"') and pro_src.contains('cl.name = layer_name') and pro_src.contains('stage(host, "PrologueFilm"'), "film names its layer and cover for the watchdog")
	var bg := FileAccess.get_file_as_string("res://board/board_game.gd")
	# the watchdog is shared by every film (board_game._story_film); the prologue plays through it
	var pf := bg.substr(bg.find("func _story_prologue"), 600)
	ok(pf.contains('await _story_film(func(): await Prologue.play(self, {"hero": hero_id, "v5": true}), "PrologueFilm")'), "prologue plays through the shared film watchdog")
	var fn := bg.substr(bg.find("func _story_film"), 2600)
	ok(fn.contains("FILM_START_S") and fn.contains("FILM_MAX_S") and fn.contains('get_node_or_null("Cover")'), "watchdog on start and length")
	ok(fn.find("vp.disable_3d = was_off") > fn.find("await _film_over"), "3D comes back after the film or the watchdog")
	ok(fn.contains("music.stream_paused = false"), "board music comes back")
	# subtitles: laid out on a 1080-tall canvas at any screen size, grow up, never off-screen
	var st = load("res://cine/styles/style_a.gd").new()
	for sz in [Vector2i(1280, 720), Vector2i(2556, 1179), Vector2i(1920, 1080)]:
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		Pro.fit_2d(vp)
		var cl := CanvasLayer.new()
		vp.add_child(cl)
		var c := Control.new()
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		cl.add_child(c)
		st.make_sub(null, c, "PIP", w.lines[18].text, "pip")
		for i in 4:
			await process_frame
		var col: Control = c.get_child(0)
		var tx: Label = col.get_child(1)
		ok(is_equal_approx(c.size.y, 1080.0), "film canvas is 1080 tall at %s" % sz)
		ok(tx.get_line_count() <= 2, "Wanda shot 18 subtitle fits in 2 lines at %s" % sz)
		ok(col.position.y + col.size.y <= 1080.0 - 8.0, "subtitle stays on screen at %s" % sz)
		ok(col.get_child(0).position.y < tx.position.y, "speaker name sits above the line at %s" % sz)
		vp.free()
	# the closing title card is centred on wide screens too (iPhone film canvas about 2341 wide)
	for sz in [Vector2i(1280, 720), Vector2i(2556, 1179), Vector2i(1920, 1080)]:
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		Pro.fit_2d(vp)
		var cl := CanvasLayer.new()
		vp.add_child(cl)
		var c := Control.new()
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		cl.add_child(c)
		var fp := FakePlayer.new()
		fp.r = c
		st.p = fp
		st.title_card()
		await process_frame
		var holder: Control = c.get_child(c.get_child_count() - 1)
		var centre := holder.position.x + holder.size.x * 0.5
		ok(absf(centre - c.size.x * 0.5) < 2.0, "title card centred at %s (centre %.0f of %.0f)" % [sz, centre, c.size.x])
		vp.free()
	w.free()
	print("prologue variants: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
