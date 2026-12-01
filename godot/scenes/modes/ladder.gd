# Tournament ladder: your toy on the plinth, the seven stops in a row (beaten
# ones gold with their stars, the next one glowing, the GIANT last with a crown),
# and one big FIGHT! button. When the last stop falls: CHAMPION! and a trophy.
extends Node

var run := {}
var stage: ToyStage

func _ready() -> void:
	run = Save.data.get("runs", {}).get("tournament", {})
	if not TFModes.is_valid_run(run, Data.characters):
		Game.goto.call_deferred("modes")
		return
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	var bd := Backdrop.new()
	if run.get("done", false):
		bd.glow_col = Color(0.85, 0.55, 0.15)
	back.add_child(bd)
	stage = ToyStage.mount(self)
	stage.show_toy(String(run.heroId))
	stage.cam.position = Vector3(0, 2.1, 7.8)
	stage.cam.look_at(Vector3(0, 1.75, 0), Vector3.UP)
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var done: bool = run.get("done", false)
	var head := Glass.label("CHAMPION!" if done else "TOURNAMENT", 110 if done else 84, Glass.GOLD, 26)
	head.position = Vector2(0, 26)
	head.size = Vector2(1920, 130)
	ui.add_child(head)
	_path(ui)
	var home := Glass.pill("BACK", Color("#6A6F86"), Vector2(220, 100), 40)
	home.position = Vector2(40, 30)
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("modes"))
	ui.add_child(home)
	if done:
		_trophy(ui)
		var again := Glass.pill("PLAY AGAIN", Color("#2E9E44"), Vector2(460, 130), 60)
		again.position = Vector2(960 - 230, 1080 - 175)
		again.pressed.connect(_again)
		ui.add_child(again)
		again.grab_focus.call_deferred()
		Sound.music("victory")
		Sound.say("Champion! You won the tournament!")
		return
	var stop: Dictionary = TFModes.current(run)
	var foe_name := String(Data.char_def(stop.foeId).get("name", stop.foeId))
	var next := Glass.label(("Next: GIANT " if stop.get("boss", false) else "Next: ") + foe_name.to_upper(), 52, Color.WHITE, 14)
	next.position = Vector2(0, 372)
	next.size = Vector2(1920, 80)
	ui.add_child(next)
	var fight := Glass.pill("FIGHT!", Color("#2E9E44"), Vector2(420, 130), 72)
	fight.position = Vector2(960 - 210, 1080 - 190)
	fight.pressed.connect(_fight)
	ui.add_child(fight)
	fight.grab_focus.call_deferred()
	var quit := Glass.pill("START OVER", Color("#6A6F86"), Vector2(300, 90), 32)
	quit.position = Vector2(1920 - 340, 40)
	quit.pressed.connect(func(): _start_over(quit))
	ui.add_child(quit)
	Sound.music("title")
	Sound.say(("Next, a giant! " if stop.get("boss", false) else "Next up: ") + foe_name)

# The seven stops as discs on a gold line along the bottom third.
func _path(ui: CanvasLayer) -> void:
	var path: Array = run.path
	var n := path.size()
	var step := int(run.step)
	var span := 1560.0
	var x0 := 960.0 - span * 0.5
	var y := 250.0
	var line := ColorRect.new()
	line.color = Color(1, 0.79, 0.08, 0.55)
	line.position = Vector2(x0, y - 5)
	line.size = Vector2(span, 10)
	ui.add_child(line)
	for i in n:
		var s: Dictionary = path[i]
		var x: float = x0 + span * (float(i) / max(1, n - 1))
		var beaten := i < step
		var here: bool = i == step and not run.get("done", false)
		var boss: bool = s.get("boss", false)
		var r := 74.0 if boss else 58.0
		var disc := Panel.new()
		var col := TFLook.color(String(s.foeId))
		var face := Glass.GOLD if beaten else (col if here else col.darkened(0.55))
		disc.add_theme_stylebox_override("panel", Glass.panel(face, int(r), Glass.INK if not here else Color.WHITE))
		disc.size = Vector2(r * 2, r * 2)
		disc.position = Vector2(x - r, y - r)
		disc.pivot_offset = disc.size * 0.5
		ui.add_child(disc)
		var ic := TextureRect.new()
		ic.texture = _icon("check" if beaten else ("crown" if boss else "fist"))
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.size = disc.size * 0.6
		ic.position = disc.size * 0.2
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		disc.add_child(ic)
		var nm := Glass.label(String(Data.char_def(s.foeId).get("name", s.foeId)), 24, Color.WHITE if (beaten or here) else Color(1, 1, 1, 0.6), 8, false)
		nm.position = Vector2(x - 110, y + r + 6)
		nm.size = Vector2(220, 60)
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ui.add_child(nm)
		if here:
			var tw := disc.create_tween().set_loops()
			tw.tween_property(disc, "scale", Vector2.ONE * 1.12, 0.55).set_trans(Tween.TRANS_SINE)
			tw.tween_property(disc, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)

func _trophy(ui: CanvasLayer) -> void:
	var t := TextureRect.new()
	t.texture = _icon("trophy")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(260, 260)
	t.position = Vector2(1920 - 420, 230)
	t.pivot_offset = t.size * 0.5
	t.scale = Vector2.ZERO
	ui.add_child(t)
	create_tween().tween_property(t, "scale", Vector2.ONE, 0.45).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var stars := Glass.label("%d stars" % int(run.get("stars", 0)), 48, Color.WHITE, 12)
	stars.position = Vector2(1920 - 470, 500)
	stars.size = Vector2(360, 70)
	ui.add_child(stars)

func _fight() -> void:
	Sound.sfx("ready")
	var s: Dictionary = TFModes.current(run)
	Game.start_battle({"hero": String(run.heroId), "foe": String(s.foeId), "arena": String(s.arenaId),
		"boss": bool(s.get("boss", false)), "from": "tournament"})

func _again() -> void:
	Sound.sfx("select")
	Save.data["runs"]["tournament"] = null
	Save.write()
	Game.goto("toy_pick", {"mode": "tournament"})

# Two taps: the first asks, the second clears the run (no surprise resets).
func _start_over(b: Button) -> void:
	Sound.sfx("tap")
	if b.text != "SURE?":
		b.text = "SURE?"
		b.set_meta("asked_at", Time.get_ticks_msec())
		get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_valid(b): b.text = "START OVER")
		return
	# a child's quick double tap lands both taps inside a moment: only a second,
	# deliberate tap clears the run
	if Time.get_ticks_msec() - int(b.get_meta("asked_at", 0)) < 700:
		return
	Save.data["runs"]["tournament"] = null
	Save.write()
	Game.goto("toy_pick", {"mode": "tournament"})

static func _icon(name: String) -> Texture2D:
	var p := "res://ui/icons/%s.svg" % name
	return load(p) if ResourceLoader.exists(p) else PlaceholderTexture2D.new()
