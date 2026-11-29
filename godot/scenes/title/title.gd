# Title: Battle Rex on the plinth, the name, one big Play button, and the
# grown-up gear (hold it for 1.5 s) that opens settings.
extends Node

var stage: ToyStage
var gear_ring: Control
var _gear_tick: Callable
var _gear_p := 0.0

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	stage = ToyStage.new()
	add_child(stage)
	stage.focus = Vector3(0, 1.0, 0)
	stage.show_toy(Data.playable_ids()[0] if Data.playable_ids().size() > 0 else "rex")
	var ui := CanvasLayer.new()
	add_child(ui)
	var logo := Glass.label("TWINFORGE", 150, Glass.GOLD, 34)
	logo.position = Vector2(0, 50)
	logo.size = Vector2(1920, 180)
	logo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	ui.add_child(logo)
	var sub := Glass.label("Toy Box Battles", 56, Color.WHITE, 14)
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.position = Vector2(0, 205)
	sub.size = Vector2(1920, 70)
	ui.add_child(sub)
	var play := Glass.pill("PLAY", Color("#2E9E44"), Vector2(460, 150), 80)
	play.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	play.position = Vector2(960 - 230, 1080 - 210)
	play.pressed.connect(_play)
	ui.add_child(play)
	play.grab_focus.call_deferred()
	_tween_bob(play)
	# grown-up gear, top right
	var gear := TextureButton.new()
	gear.texture_normal = _icon("gear")
	gear.ignore_texture_size = true
	gear.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	gear.custom_minimum_size = Vector2(110, 110)
	gear.size = Vector2(110, 110)
	gear.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gear.position = Vector2(1920 - 150, 40)
	gear.focus_mode = Control.FOCUS_NONE
	ui.add_child(gear)
	gear_ring = Control.new()
	gear_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear_ring.size = gear.size
	gear_ring.draw.connect(func():
		if _gear_p > 0.0:
			gear_ring.draw_arc(gear_ring.size * 0.5, 62, -PI / 2, -PI / 2 + TAU * _gear_p, 48, Glass.GOLD, 10, true))
	gear.add_child(gear_ring)
	Glass.hold_gate(gear, 1.5, func(): Game.goto("settings"), func(p): _gear_p = p; gear_ring.queue_redraw())
	_gear_tick = gear.get_meta("hold_tick")
	var hint := Glass.label("Grown-ups: hold", 26, Color(1, 1, 1, 0.55), 6, false)
	hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint.position = Vector2(1920 - 330, 158)
	hint.size = Vector2(300, 40)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui.add_child(hint)
	Sound.music("title")

func _process(dt: float) -> void:
	if _gear_tick.is_valid():
		_gear_tick.call(dt)

func _play() -> void:
	Sound.sfx("select")
	Game.goto("toy_pick")

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept"):
		_play()

func _tween_bob(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "scale", Vector2(1.05, 1.05), 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

static func _icon(name: String) -> Texture2D:
	var p := "res://ui/icons/%s.svg" % name
	return load(p) if ResourceLoader.exists(p) else PlaceholderTexture2D.new()
