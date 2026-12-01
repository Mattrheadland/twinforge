# Who's playing? Up to three player cards (picture toy's colour, name, Forge Level and
# stars); a tap plays as that child. An open slot is a big + that a grown-up
# holds for 1.5 s to add a player. Matches src/ui/profiles-ui.js showProfiles.
extends Node

const SLOT_COLOR := [Color("#D7263D"), Color("#1B4FD8"), Color("#2E9E44")]

var ticks: Array = []
var busy := false

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var head := Glass.label("Who's playing?", 84, Glass.GOLD, 22)
	head.position = Vector2(0, 40)
	head.size = Vector2(1920, 120)
	ui.add_child(head)
	var cards: Array = Save.profiles()
	var w := 480.0
	var gap := 50.0
	var x0 := 960.0 - (3 * w + 2 * gap) * 0.5
	var first: Button
	for i in cards.size():
		var c: Control = _card(cards[i], i)
		c.position = Vector2(x0 + i * (w + gap), 210)
		ui.add_child(c)
		c.pivot_offset = c.size * 0.5
		c.scale = Vector2.ONE * 0.6
		c.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(c, "scale", Vector2.ONE, 0.3).set_delay(0.09 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(0.09 * i)
		if first == null and not cards[i].empty:
			first = c
	if first:
		first.grab_focus.call_deferred()
	var hint := Glass.label("Grown-ups: hold + to add a player", 32, Color(1, 1, 1, 0.6), 8, false)
	hint.position = Vector2(0, 900)
	hint.size = Vector2(1920, 60)
	ui.add_child(hint)
	var home := Glass.pill("BACK", Color("#6A6F86"), Vector2(220, 100), 40)
	home.position = Vector2(40, 30)
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("title"))
	ui.add_child(home)
	Sound.music("title")
	Sound.say("Who's playing?")

func _card(p: Dictionary, i: int) -> Button:
	var col: Color = SLOT_COLOR[i % SLOT_COLOR.size()]
	var b := Glass.pill("", col.darkened(0.25) if not p.empty else Color(0.25, 0.22, 0.36), Vector2(480, 620), 10)
	b.size = Vector2(480, 620)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb = b.get_theme_stylebox(st)
		if sb is StyleBoxFlat:
			(sb as StyleBoxFlat).set_corner_radius_all(64)
			if p.get("active", false):
				(sb as StyleBoxFlat).border_color = Glass.GOLD
	if p.empty:
		var plus := Glass.label("+", 260, Color(1, 1, 1, 0.75), 24)
		plus.size = b.size
		plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(plus)
		var ring := Control.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.size = b.size
		var prog := {"v": 0.0}
		ring.draw.connect(func():
			if prog.v > 0.0:
				ring.draw_arc(ring.size * 0.5, 170, -PI / 2, -PI / 2 + TAU * prog.v, 64, Glass.GOLD, 14, true))
		b.add_child(ring)
		Glass.hold_gate(b, 1.5, func(): Sound.sfx("select"); Game.goto("profile_edit", {"slot": i}),
			func(v): prog.v = v; ring.queue_redraw())
		ticks.append(b.get_meta("hold_tick"))
		return b
	var avatar: String = p.avatar if p.avatar != "" and Data.char_def(p.avatar).size() > 0 else _default_avatar(i)
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", Glass.panel(TFLook.color(avatar), 120, Glass.INK))
	disc.size = Vector2(240, 240)
	disc.position = Vector2(120, 50)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(disc)
	# the picture the grown-up picked: that toy's head and shoulders in the disc
	disc.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	disc.add_child(_face(avatar, disc.size))
	var nm := Glass.label(String(p.name).to_upper(), 58, Glass.GOLD, 16)
	nm.position = Vector2(0, 320)
	nm.size = Vector2(480, 90)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nm)
	var lvl := Glass.label("Forge Level %d" % _forge_level(p), 40, Color.WHITE, 10)
	lvl.position = Vector2(0, 420)
	lvl.size = Vector2(480, 60)
	lvl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(lvl)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(0, 490)
	row.size = Vector2(480, 70)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var star := TextureRect.new()
	star.texture = _icon("star")
	star.custom_minimum_size = Vector2(60, 60)
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(star)
	var sc := Glass.label(" %d" % int(p.stars), 44, Color.WHITE, 10)
	sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sc)
	b.add_child(row)
	b.pressed.connect(_pick.bind(i, String(p.name)))
	return b

## A player's level is their Forge Level (board_core/progress.gd: 1 + every Forge-Up of
## every toy): the one playing now from Progress, the others from their own saves.
func _forge_level(p: Dictionary) -> int:
	if p.get("active", false):
		return Progress.forge_level(Progress.state)
	return Progress.forge_level_of(Save._load_slot(int(p.slot)))

func _pick(i: int, name: String) -> void:
	if busy:
		return
	busy = true
	Sound.sfx("select")
	Sound.say(name)
	Save.switch_to(i)
	Game.goto("modes")

## A small 3D shot of a toy, drawn a few frames and then frozen (no cost after).
func _face(id: String, sz: Vector2) -> Control:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size = sz
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.transparent_bg = true
	vp.own_world_3d = true
	svc.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#D8DCF0")
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-30, -25, 0)
	l.light_energy = 1.3
	vp.add_child(l)
	var f := ProcFighter.make_toy(id)
	vp.add_child(f)
	f.rotation.y = -PI / 2 + 0.45   # faces the camera, a little turned
	var h: float = f.mesh.get_aabb().end.y if f.mesh else 1.9
	var cam := Camera3D.new()
	cam.fov = 30
	vp.add_child(cam)
	# the card isn't in the tree yet, so aim the camera by transform (look_at errors here)
	cam.transform = Transform3D(Basis(), Vector3(0, h * 0.74, h * 1.55)).looking_at(Vector3(0, h * 0.7, 0), Vector3.UP)
	cam.current = true
	var frames := {"n": 0}
	var freeze := func():
		frames.n += 1
		if frames.n >= 4 and is_instance_valid(vp):
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			f.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().process_frame.connect(freeze)
	svc.tree_exiting.connect(func(): if get_tree().process_frame.is_connected(freeze): get_tree().process_frame.disconnect(freeze))
	return svc

static func _default_avatar(i: int) -> String:
	var ids: Array = Data.playable_ids()
	return ids[i % ids.size()] if ids.size() > 0 else "rex"

func _process(dt: float) -> void:
	for t in ticks:
		if t is Callable and t.is_valid():
			t.call(dt)

static func _icon(name: String) -> Texture2D:
	var p := "res://ui/icons/%s.svg" % name
	return load(p) if ResourceLoader.exists(p) else PlaceholderTexture2D.new()
