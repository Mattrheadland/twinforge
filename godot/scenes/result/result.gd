# After a fight. Win: YOU WIN!, up to 3 stars popping in with rising chimes, the
# XP bar filling, then Home or Next. Loss: NAP TIME! with a kind Try again
# (never a fail screen for the youngest: the toy just needs a nap).
extends Node

var r := {}

func setup(args: Dictionary) -> void:
	r = args

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	var bd := Backdrop.new()
	var win: bool = r.get("result", "") == "win"
	bd.glow_col = Color(0.85, 0.55, 0.15) if win else Color(0.25, 0.3, 0.6)
	back.add_child(bd)
	var stage := ToyStage.mount(self)
	stage.show_toy(r.get("hero", "rex"))
	stage.cam.position = Vector3(0, 1.4, 7.4)
	stage.cam.look_at(Vector3(0, 0.6, 0), Vector3.UP)
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var head := Glass.label("YOU WIN!" if win else "NAP TIME!", 150, Glass.GOLD if win else Color("#9FB4FF"), 34)
	head.position = Vector2(0, 40)
	head.size = Vector2(1920, 190)
	head.pivot_offset = Vector2(960, 95)
	ui.add_child(head)
	head.scale = Vector2.ONE * 0.3
	create_tween().tween_property(head, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.music("victory" if win else "nap")
	if win:
		var stars := int(r.get("stars", 1))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 40)
		row.position = Vector2(960 - 330, 250)
		ui.add_child(row)
		for i in 3:
			var s := TextureRect.new()
			s.texture = _icon("star" if i < stars else "starEmpty")
			s.custom_minimum_size = Vector2(180, 180)
			s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			s.pivot_offset = Vector2(90, 90)
			s.scale = Vector2.ZERO
			row.add_child(s)
			var tw := create_tween()
			tw.tween_interval(0.5 + i * 0.38)
			tw.tween_callback(func(): if i < stars: Sound.sfx("star", i))
			tw.tween_property(s, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_xp_bar(ui)
		var run = r.get("run")
		if run is Dictionary and r.get("from", "") == "tournament":
			var msg := "TOURNAMENT WON!" if run.get("done", false) else "Fight %d of %d done!" % [int(run.step), run.path.size()]
			var tl := Glass.label(msg, 46, Glass.GOLD if run.get("done", false) else Color.WHITE, 12)
			tl.position = Vector2(0, 610)
			tl.size = Vector2(1920, 70)
			ui.add_child(tl)
	else:
		var sub := Glass.label("TRY AGAIN?", 70, Color.WHITE, 16)
		sub.position = Vector2(0, 240)
		sub.size = Vector2(1920, 100)
		ui.add_child(sub)
	var home := Glass.pill("HOME", Color("#6A6F86"), Vector2(300, 120), 52)
	home.position = Vector2(960 - 340, 1080 - 170)
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("modes" if r.get("from", "menu") in ["tournament", "arcade"] else "title"))
	ui.add_child(home)
	var next := Glass.pill("NEXT" if win else "RETRY", Color("#2E9E44"), Vector2(300, 120), 52)
	next.position = Vector2(960 + 40, 1080 - 170)
	next.pressed.connect(_next.bind(win))
	ui.add_child(next)
	next.grab_focus.call_deferred()

func _next(win: bool) -> void:
	Sound.sfx("select")
	var from: String = r.get("from", "menu")
	if win and from == "tournament":
		Game.goto("ladder")
		return
	if win and from == "arcade":
		Game.goto("arcade", {"hero": r.get("hero", "rex")})
		return
	var o: Dictionary = Game.battle_opts.duplicate()
	o.erase("guided")
	if from != "tournament" and from != "arcade":
		o["from"] = "menu"
	if win:
		o.erase("foe")   # a new foe
		Game.start_battle(o)
	else:
		o["retry"] = true
		Game.start_battle(o)

func _xp_bar(ui: CanvasLayer) -> void:
	var p: Dictionary = r.get("player", {})
	var from: float = p.get("from", 0.0)
	var to: float = p.get("to", 0.0)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", Glass.panel(Color(0.08, 0.06, 0.13, 0.9), 22))
	frame.position = Vector2(560, 470)
	frame.size = Vector2(800, 64)
	ui.add_child(frame)
	var fill := ColorRect.new()
	fill.color = Color("#5FE3FF")
	fill.position = Vector2(572, 482)
	fill.size = Vector2(776 * from, 40)
	ui.add_child(fill)
	var lab := Glass.label("+%d XP" % int(r.get("xp", 0)), 44, Color.WHITE, 12)
	lab.position = Vector2(560, 540)
	lab.size = Vector2(800, 60)
	ui.add_child(lab)
	var tw := create_tween()
	tw.tween_interval(1.7)
	tw.tween_property(fill, "size:x", 776.0 * clamp(to, 0.0, 1.0), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

static func _icon(name: String) -> Texture2D:
	var p := "res://ui/icons/%s.svg" % name
	return load(p) if ResourceLoader.exists(p) else PlaceholderTexture2D.new()
