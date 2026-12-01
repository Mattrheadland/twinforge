# How do you want to play? Big glass cards: Tournament (six toys and a GIANT,
# picks up where it left off), Quick Fight (pick who and where), the Board, and
# the Toy Box (spin your toys, try their moves). Matches src/ui/modes-ui.js.
extends Node

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var head := Glass.label("How do you want to play?", 76, Glass.GOLD, 20)
	head.position = Vector2(0, 40)
	head.size = Vector2(1920, 110)
	ui.add_child(head)

	var cards := []
	var run = Save.data.get("runs", {}).get("tournament")
	var going: bool = TFModes.is_valid_run(run, Data.characters) and not run.get("done", false)
	var t_sub := "Beat 6 toys and a GIANT!"
	if going:
		t_sub = "Keep going: fight %d of %d" % [int(run.step) + 1, run.path.size()]
	cards.append(_card("TOURNAMENT", t_sub, "trophy", Color("#C9861A"), _tournament))
	cards.append(_card("QUICK FIGHT", "Pick who and where", "fist", Color("#2E7FD0"), func(): Game.goto("toy_pick", {"mode": "arcade"})))
	if ResourceLoader.exists(Game.SCENES["board"]):
		cards.append(_card("BOARD GAME", "Roll, race and battle", "map", Color("#2E9E44"), func(): Game.goto("board")))
	cards.append(_card("TOY BOX", "Spin your toys, try their moves", "gallery", Color("#6A3FA0"), func(): Game.goto("gallery")))
	# four cards fit across by drawing them a little smaller (the card scales about its centre)
	var k := 1.0 if cards.size() <= 3 else 0.82
	var w := 520.0 * k
	var gap := 48.0 if cards.size() <= 3 else 36.0
	var x0 := 960.0 - (cards.size() * w + (cards.size() - 1) * gap) * 0.5
	for i in cards.size():
		var c: Control = cards[i]
		var cx := x0 + i * (w + gap) + w * 0.5
		c.position = Vector2(cx - 260.0, 210)
		ui.add_child(c)
		c.scale = Vector2.ONE * 0.6 * k
		c.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(c, "scale", Vector2.ONE * k, 0.3).set_delay(0.06 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(0.06 * i)
	(cards[0] as Button).grab_focus.call_deferred()

	var rec: Dictionary = TFModes.record_run(Save.data.get("records", {}), {})
	var tro := Glass.label("Trophies: %d" % int(rec.get("trophies", 0)), 44, Color.WHITE, 12)
	tro.position = Vector2(0, 880)
	tro.size = Vector2(1920, 70)
	ui.add_child(tro)

	# the campaign's Gloom Zoo: who's home, who's still caught, which Shadow looks are earned
	var st := TFStory.fix(Save.data.get("story"))
	var zoo := Glass.pill("GLOOM ZOO  %d/%d" % [TFStory.home_count(st), TFStory.ZOO_ORDER.size()], Color("#5A3A99"), Vector2(420, 100), 38)
	zoo.position = Vector2(1920 - 60 - 420, 935)
	zoo.pressed.connect(func(): Sound.sfx("select"); Sound.say(TFStory.line("zoo_title")); Game.goto("zoo"))
	ui.add_child(zoo)

	var home := Glass.pill("BACK", Color("#6A6F86"), Vector2(220, 100), 40)
	home.position = Vector2(40, 30)
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("title"))
	ui.add_child(home)
	Sound.music("title")
	Sound.say("How do you want to play?")

func _tournament() -> void:
	var run = Save.data.get("runs", {}).get("tournament")
	if TFModes.is_valid_run(run, Data.characters) and not run.get("done", false):
		Game.goto("ladder")
	else:
		Game.goto("toy_pick", {"mode": "tournament"})

# A tall glass card: icon on top, the name, one short line, the whole card taps.
func _card(title: String, sub: String, icon: String, col: Color, on_tap: Callable) -> Button:
	var b := Glass.pill("", col.darkened(0.1), Vector2(520, 600), 10)
	b.size = Vector2(520, 600)
	b.pivot_offset = b.size * 0.5
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb = b.get_theme_stylebox(st)
		if sb is StyleBoxFlat:
			(sb as StyleBoxFlat).set_corner_radius_all(64)
	# coloured frosted glass inside the ink rim: the bedroom shows through, blurred
	var fr := Glass.frost(Vector2(506, 586), Color(col.r, col.g, col.b, 0.62), 57.0, 0.7, 0.05)
	fr.position = Vector2(7, 7)
	b.add_child(fr)
	var ic := TextureRect.new()
	ic.texture = _icon(icon)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(110, 60)
	ic.size = Vector2(300, 260)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	var t := Glass.label(title, 62, Color.WHITE, 16)
	t.position = Vector2(0, 340)
	t.size = Vector2(520, 90)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	var s := Glass.label(sub, 34, Color(1, 1, 1, 0.92), 10, false)
	s.position = Vector2(30, 430)
	s.size = Vector2(460, 120)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(s)
	b.pressed.connect(func(): Sound.sfx("select"); Sound.say(title.capitalize()); on_tap.call())
	return b

static func _icon(name: String) -> Texture2D:
	var p := "res://ui/icons/%s.svg" % name
	return load(p) if ResourceLoader.exists(p) else PlaceholderTexture2D.new()
