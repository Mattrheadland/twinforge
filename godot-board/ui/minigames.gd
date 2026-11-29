## Party minigame overlays: star_catch, pop_count, cup_shuffle.
## Full-screen, tap only, no reading needed. Everything is drawn in code (no emoji, no textures).
## Use: var mg := Minigames.create("pop_count", 2); mg.say.connect(...); parent.add_child(mg)
##      var stars: int = await mg.finished   # always 1..3; the caller frees the overlay.
class_name Minigames
extends Control

## Every instruction or reaction. The game plays a recorded voice keyed on these exact lines.
signal say(line: String)
## Emitted once when the Done button is pressed. Always 1 to 3.
signal finished(stars: int)

const LINE_STARS := "Catch the falling stars!"
const LINE_BALLOONS := "How many balloons? Tap the number!"
const LINE_CUPS := "Watch the star. Where did it go?"
const LINE_GREAT := "Great job!"
const LINE_TRY := "Nice try!"

const KINDS := ["star_catch", "pop_count", "cup_shuffle"]
const FRAME_SIZE := Vector2(1200, 610)
const STAR_GOLD := Color("#FFD23A")
const PINK := Color("#FF6FB5")
const BALLOON_COLS := [Color("#E8473A"), Color("#3E7FE0"), Color("#3DBA5A"), Color("#8E54D8"), Color("#F39A1E"), Color("#FF6FB5")]
const CONFETTI := [Color("#FFD23A"), Color("#E8473A"), Color("#3E7FE0"), Color("#3DBA5A"), Color("#FF6FB5"), Color("#FFFFFF")]

var kind := "star_catch"
var level := 1
## Stars awarded (set when the result card shows).
var stars_earned := 1

var _rng := RandomNumberGenerator.new()
var _state := "intro"
var _done_sent := false
var _scrim: ColorRect
var _frame: Control
var _area: PlayBg
var _under: Node2D
var _objects: Node2D
var _fx: Node2D
var _hud: Control
var _top_fx: Node2D
var _round_dots: Gfx
var _round_vals: Array[int] = []
var _round := 0
var _successes := 0
var _idle := 0.0

# star_catch
var _falling: Array[Gfx] = []
var _caught := 0
var _spawned := 0
var _play_time := 0.0
var _spawn_timer := 0.4
var _last_x := -999.0
var _sc_duration := 18.0
var _sc_interval := 1.05
var _sc_speed := Vector2(115, 150)
var _sc_r := 64.0
var _count_label: Label
var _hud_star: Gfx

# pop_count
var _balloons: Array[Gfx] = []
var _answer := 0
var _num_buttons: Array[Button] = []
var _plus: Gfx

# cup_shuffle
var _cups: Array[Gfx] = []
var _shadows: Array[Gfx] = []
var _star: Gfx
var _star_cup := 0
var _table_y := 472.0
var _cup_y := 372.0
const CUP_R := 100.0
const CUP_LIFT := 178.0


## kind: "star_catch", "pop_count", "cup_shuffle". level 1 = ages 3-5, 2 = 6-7, 3 = 8-10.
static func create(kind: String, level: int = 1) -> Minigames:
	var m := Minigames.new()
	if not KINDS.has(kind):
		push_warning("Minigames: unknown kind '%s', using star_catch" % kind)
		kind = "star_catch"
	m.kind = kind
	m.level = clampi(level, 1, 3)
	return m


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_build()
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_run()


# ---------------------------------------------------------------- layout

func _view_size() -> Vector2:
	if size.x > 10.0 and size.y > 10.0:
		return size
	return get_viewport_rect().size


func _layout() -> void:
	if _frame == null:
		return
	var vs := _view_size()
	_frame.position = ((vs - FRAME_SIZE) * 0.5).round()


func _build() -> void:
	_scrim = ColorRect.new()
	_scrim.color = Color(UIStyle.INK.r, UIStyle.INK.g, UIStyle.INK.b, 0.0)
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scrim)
	_scrim.create_tween().tween_property(_scrim, "color:a", 0.5, 0.3)

	_frame = Control.new()
	_frame.size = FRAME_SIZE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	var shadow_box := UIStyle.glass(Color(1, 1, 1), 0.25, 30, 3)
	shadow_box.shadow_size = 22
	shadow_box.shadow_offset = Vector2(0, 10)
	_frame.draw.connect(func() -> void: _frame.draw_style_box(shadow_box, Rect2(Vector2.ZERO, FRAME_SIZE)))

	_area = PlayBg.new()
	_area.size = FRAME_SIZE
	_area.clip_contents = true
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match kind:
		"star_catch":
			_area.setup("night")
		"pop_count":
			_area.setup("day")
		_:
			_area.table_y = _table_y
			_area.setup("party")
	_frame.add_child(_area)
	_under = Node2D.new()
	_area.add_child(_under)
	_objects = Node2D.new()
	_area.add_child(_objects)
	_fx = Node2D.new()
	_fx.z_index = 10
	_area.add_child(_fx)
	_hud = Control.new()
	_hud.size = FRAME_SIZE
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.z_index = 20
	_area.add_child(_hud)

	var rim_box := UIStyle.glass(Color(1, 1, 1), 0.0, 30, 4)
	rim_box.draw_center = false
	rim_box.shadow_size = 0
	var rim := Control.new()
	rim.size = FRAME_SIZE
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.draw.connect(func() -> void: rim.draw_style_box(rim_box, Rect2(Vector2.ZERO, FRAME_SIZE)))
	_frame.add_child(rim)
	_top_fx = Node2D.new()
	_top_fx.z_index = 30
	_frame.add_child(_top_fx)

	_frame.pivot_offset = FRAME_SIZE * 0.5
	_frame.scale = Vector2(0.86, 0.86)
	_frame.modulate.a = 0.0
	var tw := _frame.create_tween().set_parallel(true)
	tw.tween_property(_frame, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_frame, "modulate:a", 1.0, 0.22)

	match kind:
		"star_catch":
			_build_star_hud()
		"pop_count":
			_build_round_dots()
		"cup_shuffle":
			_build_round_dots()
			_build_cups()


func _build_round_dots() -> void:
	_round_vals = [-1, -1, -1]
	_round_dots = Gfx.new()
	_round_dots.kind = "rounds"
	_round_dots.vals = _round_vals
	_round_dots.cur = 0
	_round_dots.position = Vector2(FRAME_SIZE.x - 120.0, 52)
	_hud.add_child(_round_dots)


func _build_star_hud() -> void:
	var holder := Control.new()
	holder.position = Vector2(22, 18)
	holder.size = Vector2(200, 92)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(holder)
	var p := UIStyle.panel(UIStyle.INK, 0.4)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = holder.size
	holder.add_child(p)
	_hud_star = Gfx.new()
	_hud_star.kind = "star"
	_hud_star.col = STAR_GOLD
	_hud_star.r = 32
	_hud_star.position = Vector2(54, 46)
	holder.add_child(_hud_star)
	_count_label = UIStyle.label("0", 58)
	_count_label.position = Vector2(92, 0)
	_count_label.size = Vector2(96, 92)
	_count_label.pivot_offset = _count_label.size * 0.5
	holder.add_child(_count_label)


# ---------------------------------------------------------------- flow

func _wait(t: float) -> void:
	var tw := create_tween()
	tw.tween_interval(t)
	await tw.finished


func _run() -> void:
	await _wait(0.25)
	match kind:
		"star_catch":
			say.emit(LINE_STARS)
		"pop_count":
			say.emit(LINE_BALLOONS)
		_:
			say.emit(LINE_CUPS)
	await _intro_icon()
	await _countdown()
	match kind:
		"star_catch":
			_start_star_catch()
		"pop_count":
			_pop_round()
		_:
			_cup_round()


func _intro_icon() -> void:
	var icon := Gfx.new()
	match kind:
		"star_catch":
			icon.kind = "star"
			icon.col = STAR_GOLD
			icon.face = true
			icon.r = 120
		"pop_count":
			icon.kind = "balloon"
			icon.col = UIStyle.RED
			icon.r = 105
		_:
			icon.kind = "cup"
			icon.col = UIStyle.RED
			icon.r = 115
	icon.position = FRAME_SIZE * 0.5 + Vector2(0, -10)
	icon.scale = Vector2(0.1, 0.1)
	_top_fx.add_child(icon)
	var tw := icon.create_tween()
	tw.tween_property(icon, "scale", Vector2(1.15, 0.85), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(icon, "scale", Vector2(0.92, 1.1), 0.12)
	tw.tween_property(icon, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(icon, "rotation", 0.12, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(icon, "rotation", -0.12, 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(icon, "rotation", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
	_burst(_top_fx, icon.position, 14, [STAR_GOLD, UIStyle.WHITE], "spark", 210.0, 16.0)
	await _wait(1.5)
	var out := icon.create_tween().set_parallel(true)
	out.tween_property(icon, "scale", Vector2(0.05, 0.05), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	out.tween_property(icon, "modulate:a", 0.0, 0.25)
	out.chain().tween_callback(icon.queue_free)
	await _wait(0.2)


func _countdown() -> void:
	var cols := [UIStyle.RED, UIStyle.ORANGE, UIStyle.GREEN]
	for i in 3:
		var n := 3 - i
		var c: Color = cols[i]
		var center := FRAME_SIZE * 0.5
		var ring := Gfx.new()
		ring.kind = "ring"
		ring.col = c.lightened(0.3)
		ring.r = 120
		ring.position = center
		ring.scale = Vector2(0.5, 0.5)
		_top_fx.add_child(ring)
		var rt := ring.create_tween().set_parallel(true)
		rt.tween_property(ring, "scale", Vector2(2.0, 2.0), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		rt.tween_property(ring, "modulate:a", 0.0, 0.6)
		rt.chain().tween_callback(ring.queue_free)
		var l := UIStyle.label(str(n), 250, c.lightened(0.15), 22)
		l.size = Vector2(400, 330)
		l.position = center - l.size * 0.5
		l.pivot_offset = l.size * 0.5
		l.scale = Vector2(2.2, 2.2)
		l.modulate.a = 0.0
		_frame.add_child(l)
		var tw := l.create_tween()
		tw.set_parallel(true)
		tw.tween_property(l, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "modulate:a", 1.0, 0.12)
		tw.chain().tween_interval(0.22)
		tw.chain().tween_property(l, "scale", Vector2(0.5, 0.5), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(l, "modulate:a", 0.0, 0.15)
		tw.chain().tween_callback(l.queue_free)
		await _wait(0.78)
	_burst(_top_fx, FRAME_SIZE * 0.5, 26, CONFETTI, "mix", 320.0, 16.0)


# ---------------------------------------------------------------- input

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var p := Vector2.INF
	if e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		if st.pressed:
			p = (make_input_local(st) as InputEventScreenTouch).position
	elif e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		# Mouse events made up from a touch carry DEVICE_ID_EMULATION; the touch itself already counted.
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and mb.device != InputEvent.DEVICE_ID_EMULATION:
			p = (make_input_local(mb) as InputEventMouseButton).position
	if p != Vector2.INF:
		tap_at(p)


## A tap at a point in this overlay's local coordinates (tests call this directly).
func tap_at(p: Vector2) -> void:
	var a := p - _frame.position
	match kind:
		"star_catch":
			_tap_star(a)
		"cup_shuffle":
			_tap_cup(a)


# ---------------------------------------------------------------- juice helpers

func _squash(n: Node2D, base: Vector2 = Vector2.ONE, amt: float = 0.3) -> void:
	if n.has_meta("sq"):
		var old := n.get_meta("sq") as Tween
		if old != null and old.is_valid():
			old.kill()
	var tw := n.create_tween()
	n.set_meta("sq", tw)
	tw.tween_property(n, "scale", base * Vector2(1.0 + amt, 1.0 - amt), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "scale", base * Vector2(1.0 - amt * 0.5, 1.0 + amt * 0.5), 0.09)
	tw.tween_property(n, "scale", base, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Little burst of tweened shapes. style: spark, confetti, dot, mix.
func _burst(parent: Node, at: Vector2, count: int, cols: Array, style: String = "spark", spread: float = 160.0, sz: float = 14.0) -> void:
	var styles := ["spark", "confetti", "dot"]
	for i in count:
		var p := Gfx.new()
		p.kind = styles[i % 3] if style == "mix" else style
		p.col = cols[i % cols.size()]
		p.r = sz * _rng.randf_range(0.7, 1.3)
		p.position = at
		p.rotation = _rng.randf() * TAU
		parent.add_child(p)
		var ang := _rng.randf() * TAU
		var speed := spread * _rng.randf_range(0.8, 1.9)
		var vel := Vector2(cos(ang), sin(ang)) * speed - Vector2(0, spread * 0.35)
		var grav := spread * (3.2 if p.kind == "confetti" else 1.6)
		var dur := _rng.randf_range(0.55, 0.9)
		var spin := _rng.randf_range(-9.0, 9.0)
		var rot0 := p.rotation
		var mover := func(t: float) -> void:
			p.position = at + vel * t + Vector2(0, 0.5 * grav * t * t)
			p.rotation = rot0 + spin * t
			var k := t / dur
			p.modulate.a = clampf(1.6 - k * 1.6, 0.0, 1.0)
			var s := 1.0 - maxf(0.0, k - 0.5) * 1.6
			p.scale = Vector2(s, s)
		var tw := p.create_tween()
		tw.tween_method(mover, 0.0, dur, dur)
		tw.tween_callback(p.queue_free)


func _ring(parent: Node, at: Vector2, c: Color, r: float, grow: float = 1.8) -> void:
	var ring := Gfx.new()
	ring.kind = "ring"
	ring.col = c
	ring.r = r
	ring.position = at
	ring.scale = Vector2(0.4, 0.4)
	parent.add_child(ring)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(grow, grow), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.45)
	tw.chain().tween_callback(ring.queue_free)


func _mark_round(success: bool) -> void:
	if _round < _round_vals.size():
		_round_vals[_round] = 1 if success else 0
	if success:
		_successes += 1
	if _round_dots != null:
		_round_dots.vals = _round_vals
		_round_dots.cur = _round + 1
		_round_dots.queue_redraw()
		_burst(_hud, _round_dots.position + Vector2((_round - 1) * 66.0, 0), 10, [STAR_GOLD, UIStyle.WHITE], "spark", 90.0, 10.0)


# ---------------------------------------------------------------- star_catch

func _start_star_catch() -> void:
	match level:
		1:
			_sc_duration = 18.0
			_sc_interval = 1.05
			_sc_speed = Vector2(115, 150)
			_sc_r = 64.0
		2:
			_sc_duration = 20.0
			_sc_interval = 0.8
			_sc_speed = Vector2(165, 215)
			_sc_r = 58.0
		_:
			_sc_duration = 22.0
			_sc_interval = 0.6
			_sc_speed = Vector2(220, 290)
			_sc_r = 52.0
	_state = "play"


func _spawn_star() -> void:
	var s := Gfx.new()
	s.kind = "star"
	s.col = STAR_GOLD
	s.face = true
	s.r = _sc_r * _rng.randf_range(0.92, 1.08)
	var margin := s.r + 40.0
	var x := _rng.randf_range(margin, FRAME_SIZE.x - margin)
	var tries := 0
	while absf(x - _last_x) < 220.0 and tries < 8:
		x = _rng.randf_range(margin, FRAME_SIZE.x - margin)
		tries += 1
	_last_x = x
	s.base_x = x
	s.position = Vector2(x, -s.r - 10.0)
	s.vel = Vector2(0, _rng.randf_range(_sc_speed.x, _sc_speed.y))
	s.phase = _rng.randf() * TAU
	s.spin = _rng.randf_range(0.8, 1.4)
	_objects.add_child(s)
	_falling.append(s)
	_spawned += 1


func _process_star_catch(dt: float) -> void:
	_play_time += dt
	if _play_time < _sc_duration:
		_spawn_timer -= dt
		if _spawn_timer <= 0.0:
			_spawn_star()
			_spawn_timer = _sc_interval * _rng.randf_range(0.75, 1.25)
	else:
		_end_star_catch()
		return
	for s in _falling.duplicate():
		s.phase += dt * s.spin
		s.position.y += s.vel.y * dt
		s.position.x = s.base_x + sin(s.phase * 1.7) * 26.0
		s.rotation = sin(s.phase * 1.2) * 0.22
		if s.position.y > FRAME_SIZE.y + s.r + 10.0:
			_falling.erase(s)
			s.queue_free()


func _tap_star(a: Vector2) -> void:
	if _state != "play":
		return
	var best: Gfx = null
	var best_d := INF
	for s in _falling:
		var hit := maxf(s.r * 1.3, 72.0)
		var d := s.position.distance_to(a)
		if d < hit and d < best_d:
			best = s
			best_d = d
	if best == null:
		_ring(_fx, a, Color(1, 1, 1, 0.5), 30.0, 1.4)
		return
	_falling.erase(best)
	_caught += 1
	var at := best.position
	_burst(_fx, at, 16, [STAR_GOLD, UIStyle.WHITE, Color("#FFF2A8")], "spark", 170.0, 15.0)
	_ring(_fx, at, Color("#FFF2A8"), best.r, 2.0)
	best.glow = 1.0
	_squash(best, Vector2(1.25, 1.25), 0.35)
	# fly to the counter
	var target: Vector2 = _area.get_global_transform().affine_inverse() * _hud_star.get_global_transform().origin
	best.reparent(_fx)
	var tw := best.create_tween()
	tw.tween_interval(0.22)
	tw.set_parallel(true)
	tw.tween_property(best, "position", target, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(best, "rotation", best.rotation + TAU, 0.45)
	tw.tween_property(best, "scale", Vector2(0.45, 0.45), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		best.queue_free()
		_count_label.text = str(_caught)
		_squash(_hud_star, Vector2.ONE, 0.4)
		var lt := _count_label.create_tween()
		lt.tween_property(_count_label, "scale", Vector2(1.35, 1.35), 0.08)
		lt.tween_property(_count_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_burst(_hud, Vector2(76, 64), 8, [STAR_GOLD, UIStyle.WHITE], "spark", 80.0, 9.0)
	)


func _end_star_catch() -> void:
	_state = "ending"
	var left := _falling.size()
	for s in _falling:
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "position:y", s.position.y - 120.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(s, "modulate:a", 0.0, 0.8)
		tw.chain().tween_callback(s.queue_free)
	_falling.clear()
	var chances := maxi(1, _spawned - left)
	var ratio := float(_caught) / float(chances)
	var stars := 1
	if ratio >= 0.35 and _caught >= 2:
		stars = 2
	if ratio >= 0.65 and _caught >= 4:
		stars = 3
	await _wait(0.5)
	say.emit(LINE_GREAT)
	_burst(_top_fx, FRAME_SIZE * 0.5, 30, CONFETTI, "mix", 320.0, 16.0)
	await _wait(1.1)
	_show_result(stars)


# ---------------------------------------------------------------- pop_count

func _balloon_r() -> float:
	match level:
		1:
			return 66.0
		2:
			return 56.0
	return 46.0


## Positions for n balloons in neat rows (easy to count), centred on cx.
func _formation(n: int, per_row: int, cx: float, r: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var rows := ceili(float(n) / float(per_row))
	var gx := r * 2.4
	var gy := r * 2.6
	var y0 := r + 36.0 if rows > 1 else 200.0
	var left := n
	for row in rows:
		var in_row := mini(per_row, left)
		left -= in_row
		for i in in_row:
			out.append(Vector2(cx + (float(i) - float(in_row - 1) * 0.5) * gx, y0 + row * gy))
	return out


func _pop_round() -> void:
	_state = "watch"
	if _round > 0:
		say.emit(LINE_BALLOONS)
	var r := _balloon_r()
	var homes: Array[Vector2] = []
	var cols: Array[Color] = []
	var cx := FRAME_SIZE.x * 0.5
	if level == 3:
		var a := _rng.randi_range(1, 6)
		var b := _rng.randi_range(1, 6)
		while a + b > 12 or a + b < 3:
			a = _rng.randi_range(1, 6)
			b = _rng.randi_range(1, 6)
		_answer = a + b
		for p in _formation(a, 3, cx - 230.0, r):
			homes.append(p)
			cols.append(UIStyle.RED)
		for p in _formation(b, 3, cx + 230.0, r):
			homes.append(p)
			cols.append(UIStyle.BLUE)
		_plus = Gfx.new()
		_plus.kind = "plus"
		_plus.col = UIStyle.WHITE
		_plus.r = 40
		_plus.position = Vector2(cx, 190)
		_objects.add_child(_plus)
		_plus.scale = Vector2.ZERO
		_plus.create_tween().tween_property(_plus, "scale", Vector2.ONE, 0.5).set_delay(0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		var mx := 5 if level == 1 else 8
		var mn := 1 if level == 1 else 2
		_answer = _rng.randi_range(mn, mx)
		var per_row := 3 if level == 1 else 4
		if _answer == 4 and level == 1:
			per_row = 2
		homes = _formation(_answer, per_row, cx, r)
		var start := _rng.randi() % BALLOON_COLS.size()
		for i in homes.size():
			cols.append(BALLOON_COLS[(start + i) % BALLOON_COLS.size()])
	for i in homes.size():
		var bl := Gfx.new()
		bl.kind = "balloon"
		bl.col = cols[i]
		bl.r = r
		bl.home = homes[i]
		bl.phase = _rng.randf() * TAU
		bl.position = Vector2(homes[i].x + _rng.randf_range(-60, 60), FRAME_SIZE.y + r * 2.0 + i * 30.0)
		_objects.add_child(bl)
		_balloons.append(bl)
		var tw := bl.create_tween()
		tw.tween_interval(i * 0.07)
		tw.tween_property(bl, "position", bl.home, 1.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void: bl.bob = true)
	await _wait(1.2 + homes.size() * 0.07)
	_show_number_buttons()
	await _wait(0.4)
	_state = "answer"
	_idle = 0.0


func _show_number_buttons() -> void:
	var opts: Array[int] = [_answer]
	var top := 7 if level == 1 else (10 if level == 2 else 14)
	var guard := 0
	while opts.size() < 3 and guard < 100:
		guard += 1
		var d := _answer + _rng.randi_range(-2, 2)
		if d >= 1 and d <= top and not opts.has(d):
			opts.append(d)
	var v := 1
	while opts.size() < 3:
		if not opts.has(v):
			opts.append(v)
		v += 1
	# shuffle
	for i in range(opts.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := opts[i]
		opts[i] = opts[j]
		opts[j] = tmp
	var tints := [UIStyle.BLUE, UIStyle.PURPLE, UIStyle.ORANGE]
	var sz := Vector2(220, 186)
	for i in 3:
		var b := UIStyle.button("", tints[i], sz, 40)
		b.size = sz
		b.position = Vector2(FRAME_SIZE.x * 0.5 + (i - 1) * 280.0 - sz.x * 0.5, FRAME_SIZE.y - sz.y - 22.0)
		var lab := UIStyle.label(str(opts[i]), 110, UIStyle.WHITE, 16)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.size = Vector2(sz.x, sz.y - (44.0 if level == 1 else 0.0))
		lab.position = Vector2(0, 2)
		b.add_child(lab)
		if level == 1:
			var dots := Gfx.new()
			dots.kind = "dots"
			dots.n = opts[i]
			dots.r = 11
			dots.position = Vector2(sz.x * 0.5, sz.y - 38.0)
			b.add_child(dots)
		b.set_meta("value", opts[i])
		b.pressed.connect(_on_number.bind(opts[i], b))
		_hud.add_child(b)
		_num_buttons.append(b)
		UIStyle.pop_in(b, i * 0.08)


func _on_number(v: int, b: Button) -> void:
	if _state != "answer":
		return
	_state = "react"
	var right: Button = null
	for nb in _num_buttons:
		nb.disabled = true
		if int(nb.get_meta("value")) == _answer:
			right = nb
	var ok := v == _answer
	_mark_round(ok)
	if right != null:
		right.add_theme_stylebox_override("disabled", UIStyle.glass(UIStyle.GREEN.lightened(0.1), 0.85))
		var gt := right.create_tween().set_loops(3)
		gt.tween_property(right, "scale", Vector2(1.12, 1.12), 0.18).set_trans(Tween.TRANS_SINE)
		gt.tween_property(right, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE)
		_burst(_hud, right.position + right.size * 0.5, 14, [STAR_GOLD, UIStyle.WHITE, UIStyle.GREEN.lightened(0.4)], "spark", 150.0, 13.0)
	for nb in _num_buttons:
		if nb != right:
			nb.create_tween().tween_property(nb, "modulate:a", 0.45, 0.25)
	if ok:
		say.emit(LINE_GREAT)
		var i := 0
		for bl in _balloons:
			_pop_balloon(bl, 0.15 + i * 0.1)
			i += 1
		if _plus != null:
			var pt := _plus.create_tween()
			pt.tween_property(_plus, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await _wait(0.6 + _balloons.size() * 0.1)
	else:
		say.emit(LINE_TRY)
		b.modulate.a = 1.0
		var wt := b.create_tween()
		for k in 5:
			wt.tween_property(b, "rotation", 0.12 * (1.0 - k * 0.2) * (1.0 if k % 2 == 0 else -1.0), 0.07).set_trans(Tween.TRANS_SINE)
		wt.tween_property(b, "rotation", 0.0, 0.08)
		wt.tween_property(b, "modulate:a", 0.45, 0.3)
		await _wait(1.3)
		for bl in _balloons:
			bl.bob = false
			var ft := bl.create_tween().set_parallel(true)
			ft.tween_property(bl, "position:y", bl.position.y - 560.0, 1.1 + _rng.randf() * 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		if _plus != null:
			_plus.create_tween().tween_property(_plus, "modulate:a", 0.0, 0.4)
		await _wait(0.9)
	await _wait(0.45)
	for nb in _num_buttons:
		var ct := nb.create_tween().set_parallel(true)
		ct.tween_property(nb, "scale", Vector2(0.2, 0.2), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		ct.tween_property(nb, "modulate:a", 0.0, 0.22)
		ct.chain().tween_callback(nb.queue_free)
	_num_buttons.clear()
	for bl in _balloons:
		if is_instance_valid(bl):
			bl.queue_free()
	_balloons.clear()
	if _plus != null:
		_plus.queue_free()
		_plus = null
	await _wait(0.4)
	_round += 1
	if _round < 3:
		_pop_round()
	else:
		await _wait(0.2)
		_show_result(clampi(_successes, 1, 3))


func _pop_balloon(bl: Gfx, delay: float) -> void:
	await _wait(delay)
	if not is_instance_valid(bl):
		return
	bl.bob = false
	var at := bl.position
	_burst(_fx, at, 16, [bl.col, bl.col.lightened(0.4), STAR_GOLD, UIStyle.WHITE], "confetti", 190.0, 13.0)
	_ring(_fx, at, UIStyle.WHITE, bl.r * 0.8, 2.2)
	var tw := bl.create_tween().set_parallel(true)
	tw.tween_property(bl, "scale", Vector2(1.45, 1.3), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(bl, "modulate:a", 0.0, 0.1).set_delay(0.04)


# ---------------------------------------------------------------- cup_shuffle

func _cup_count() -> int:
	return 4 if level == 3 else 3


func _slot_x(i: int, n: int) -> float:
	var gap := 270.0 if n == 4 else 330.0
	return FRAME_SIZE.x * 0.5 + (float(i) - float(n - 1) * 0.5) * gap


func _build_cups() -> void:
	var n := _cup_count()
	_cup_y = _table_y - CUP_R
	_star = Gfx.new()
	_star.kind = "star"
	_star.col = STAR_GOLD
	_star.face = true
	_star.r = 54
	_star.visible = false
	_objects.add_child(_star)
	for i in n:
		var sh := Gfx.new()
		sh.kind = "shadow"
		sh.r = CUP_R * 1.05
		sh.position = Vector2(_slot_x(i, n), _table_y + 4.0)
		_under.add_child(sh)
		_shadows.append(sh)
		var c := Gfx.new()
		c.kind = "cup"
		c.col = UIStyle.RED
		c.r = CUP_R
		c.position = Vector2(_slot_x(i, n), _cup_y - 420.0)
		_objects.add_child(c)
		_cups.append(c)
		var tw := c.create_tween()
		tw.tween_interval(0.35 + i * 0.12)
		tw.tween_property(c, "position:y", _cup_y, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _process_cups(dt: float) -> void:
	for i in _cups.size():
		var c := _cups[i]
		var sh := _shadows[i]
		sh.position.x = c.position.x
		var lift := clampf((_cup_y - c.position.y) / 300.0, 0.0, 1.0)
		sh.scale = Vector2.ONE * (1.0 - lift * 0.45) * c.scale.x
		sh.modulate.a = 1.0 - lift * 0.6
		if _state == "pick" and _idle > 4.0:
			c.rotation = sin(_idle * 7.0 + i * 1.3) * 0.045
		elif _state == "pick":
			c.rotation = 0.0
	if _state == "pick":
		_idle += dt


func _move_cup_y(c: Gfx, y: float, dur: float, bounce: bool = false) -> void:
	var tw := c.create_tween()
	var tr := tw.tween_property(c, "position:y", y, dur)
	if bounce:
		tr.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		tr.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_star_under(c: Gfx) -> void:
	_star.position = Vector2(c.position.x, _table_y - 58.0)
	_star.visible = true
	_star.rotation = 0.0
	_star.scale = Vector2(0.1, 0.1)
	var tw := _star.create_tween()
	tw.tween_property(_star, "scale", Vector2(1.2, 0.85), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_star, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var gt := _star.create_tween()
	gt.tween_property(_star, "glow", 1.0, 0.2)
	gt.tween_property(_star, "glow", 0.35, 0.6)


func _cup_land(c: Gfx) -> void:
	await _wait(0.26)
	_squash(c, Vector2.ONE, 0.12)
	for side in [-1.0, 1.0]:
		_burst(_fx, Vector2(c.position.x + side * CUP_R * 0.9, _table_y - 6.0), 5, [Color(1, 1, 1, 0.8)], "dot", 60.0, 9.0)


func _cup_round() -> void:
	_state = "watch"
	if _round == 0:
		await _wait(0.4)
	else:
		say.emit(LINE_CUPS)
	var n := _cups.size()
	_star_cup = _rng.randi() % n
	var c := _cups[_star_cup]
	_move_cup_y(c, _cup_y - CUP_LIFT, 0.38)
	await _wait(0.28)
	_show_star_under(c)
	_burst(_fx, Vector2(c.position.x, _table_y - 58.0), 14, [STAR_GOLD, UIStyle.WHITE], "spark", 150.0, 13.0)
	await _wait(1.05)
	_move_cup_y(c, _cup_y, 0.28, true)
	_cup_land(c)
	await _wait(0.3)
	_star.visible = false
	_star.glow = 0.0
	await _wait(0.4)
	var swaps := 3
	var dur := 0.75
	match level:
		2:
			swaps = 5
			dur = 0.55
		3:
			swaps = 7
			dur = 0.42
	for k in swaps:
		var order := _cups_by_x()
		var i := 0
		var j := 0
		if level == 1:
			i = _rng.randi_range(0, n - 2)
			j = i + 1
		else:
			i = _rng.randi_range(0, n - 1)
			j = (i + _rng.randi_range(1, n - 1)) % n
		await _swap(order[i], order[j], dur)
		await _wait(0.06)
	_state = "pick"
	_idle = 0.0


func _cups_by_x() -> Array[Gfx]:
	var order: Array[Gfx] = _cups.duplicate()
	order.sort_custom(func(a: Gfx, b: Gfx) -> bool: return a.position.x < b.position.x)
	return order


func _swap(ca: Gfx, cb: Gfx, dur: float) -> void:
	var xa := ca.position.x
	var xb := cb.position.x
	var by := _cup_y
	ca.z_index = 0
	cb.z_index = 1
	var step := func(t: float) -> void:
		var e := (1.0 - cos(PI * t)) * 0.5
		var s := sin(PI * t)
		ca.position = Vector2(lerpf(xa, xb, e), by - s * 50.0)
		ca.scale = Vector2.ONE * (1.0 - s * 0.09)
		cb.position = Vector2(lerpf(xb, xa, e), by + s * 18.0)
		cb.scale = Vector2.ONE * (1.0 + s * 0.06)
	var tw := create_tween()
	tw.tween_method(step, 0.0, 1.0, dur)
	await tw.finished
	ca.position = Vector2(xb, by)
	cb.position = Vector2(xa, by)
	ca.scale = Vector2.ONE
	cb.scale = Vector2.ONE


func _tap_cup(a: Vector2) -> void:
	if _state != "pick":
		return
	for i in _cups.size():
		var c := _cups[i]
		var rect := Rect2(c.position - Vector2(CUP_R * 1.08, CUP_R * 1.15), Vector2(CUP_R * 2.16, CUP_R * 2.35))
		if rect.has_point(a):
			_pick_cup(i)
			return


func _pick_cup(i: int) -> void:
	_state = "react"
	for c in _cups:
		c.rotation = 0.0
	var picked := _cups[i]
	var ok := i == _star_cup
	_mark_round(ok)
	_squash(picked, Vector2.ONE, 0.18)
	_move_cup_y(picked, _cup_y - CUP_LIFT, 0.36)
	await _wait(0.25)
	if ok:
		_show_star_under(picked)
		say.emit(LINE_GREAT)
		var at := Vector2(picked.position.x, _table_y - 58.0)
		_burst(_fx, at, 24, CONFETTI, "mix", 230.0, 14.0)
		_ring(_fx, at, Color("#FFF2A8"), 60.0, 2.2)
		var jt := _star.create_tween()
		jt.tween_interval(0.3)
		jt.tween_property(_star, "position:y", at.y - 60.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		jt.tween_property(_star, "position:y", at.y, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		await _wait(1.35)
	else:
		say.emit(LINE_TRY)
		await _wait(0.2)
		var wt := picked.create_tween()
		for k in 4:
			wt.tween_property(picked, "rotation", 0.12 * (1.0 - k * 0.22) * (1.0 if k % 2 == 0 else -1.0), 0.08).set_trans(Tween.TRANS_SINE)
		wt.tween_property(picked, "rotation", 0.0, 0.08)
		await _wait(0.4)
		var right := _cups[_star_cup]
		_move_cup_y(right, _cup_y - CUP_LIFT, 0.36)
		await _wait(0.25)
		_show_star_under(right)
		_burst(_fx, Vector2(right.position.x, _table_y - 58.0), 14, [STAR_GOLD, UIStyle.WHITE], "spark", 150.0, 13.0)
		var gt := _star.create_tween().set_loops(3)
		gt.tween_property(_star, "glow", 1.0, 0.25)
		gt.tween_property(_star, "glow", 0.4, 0.25)
		await _wait(1.6)
	for c in _cups:
		if c.position.y < _cup_y - 1.0:
			_move_cup_y(c, _cup_y, 0.28, true)
			_cup_land(c)
	await _wait(0.3)
	_star.visible = false
	_star.glow = 0.0
	await _wait(0.35)
	_round += 1
	if _round < 3:
		_cup_round()
	else:
		await _wait(0.2)
		_show_result(clampi(_successes, 1, 3))


# ---------------------------------------------------------------- per frame

func _process(dt: float) -> void:
	match kind:
		"star_catch":
			if _state == "play":
				_process_star_catch(dt)
		"pop_count":
			var t := Time.get_ticks_msec() / 1000.0
			for bl in _balloons:
				if bl.bob:
					bl.position = bl.home + Vector2(sin(t * 1.3 + bl.phase) * 4.0, sin(t * 2.1 + bl.phase) * 7.0)
					bl.rotation = sin(t * 1.6 + bl.phase) * 0.07
		"cup_shuffle":
			_process_cups(dt)


# ---------------------------------------------------------------- result card

func _show_result(stars: int) -> void:
	stars_earned = clampi(stars, 1, 3)
	_state = "result"
	if kind != "star_catch":
		say.emit(LINE_GREAT)
	var res := Control.new()
	res.set_anchors_preset(Control.PRESET_FULL_RECT)
	res.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res.z_index = 100  # above the play area's raised layers (cups, effects, hud)
	add_child(res)
	var dim := ColorRect.new()
	dim.color = Color(UIStyle.INK.r, UIStyle.INK.g, UIStyle.INK.b, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res.add_child(dim)
	dim.create_tween().tween_property(dim, "color:a", 0.55, 0.3)

	var vs := _view_size()
	var card_size := Vector2(660, 470)
	var holder := Control.new()
	holder.size = card_size
	holder.position = ((vs - card_size) * 0.5).round()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res.add_child(holder)
	var rays := Gfx.new()
	rays.kind = "rays"
	rays.col = STAR_GOLD
	rays.r = 520
	rays.position = Vector2(card_size.x * 0.5, 175)
	rays.modulate.a = 0.0
	holder.add_child(rays)
	rays.create_tween().tween_property(rays, "modulate:a", 1.0, 0.6)
	var rt := rays.create_tween().set_loops()
	rt.tween_property(rays, "rotation", TAU, 24.0).from(0.0)
	var card := UIStyle.panel(Color("#3D55C8"), 0.82)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size = card_size
	holder.add_child(card)
	UIStyle.pop_in(holder)
	resized.connect(func() -> void:
		if is_instance_valid(holder):
			holder.position = ((_view_size() - card_size) * 0.5).round())

	var fx := Node2D.new()
	fx.z_index = 5
	holder.add_child(fx)
	var spots := [Vector2(card_size.x * 0.5 - 190, 200), Vector2(card_size.x * 0.5, 160), Vector2(card_size.x * 0.5 + 190, 200)]
	var sizes := [74.0, 92.0, 74.0]
	var tilts := [-0.2, 0.0, 0.2]
	var slots: Array[Gfx] = []
	for i in 3:
		var slot := Gfx.new()
		slot.kind = "star_slot"
		slot.r = sizes[i]
		slot.position = spots[i]
		slot.rotation = tilts[i]
		holder.add_child(slot)
		slots.append(slot)
	var btn := UIStyle.button("Done", UIStyle.GREEN, Vector2(280, 116), 54)
	btn.size = Vector2(280, 116)
	btn.position = Vector2((card_size.x - 280) * 0.5, card_size.y - 116 - 34)
	btn.modulate.a = 0.0
	btn.disabled = true
	btn.pressed.connect(_on_done.bind(btn))
	holder.add_child(btn)
	await _wait(0.5)
	for i in stars_earned:
		var s := Gfx.new()
		s.kind = "star"
		s.col = STAR_GOLD
		s.face = true
		s.r = sizes[i]
		s.position = spots[i]
		s.rotation = tilts[i] - 0.8
		s.scale = Vector2(2.4, 2.4)
		s.modulate.a = 0.0
		holder.add_child(s)
		fx.move_to_front()
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "rotation", float(tilts[i]), 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "modulate:a", 1.0, 0.12)
		await _wait(0.3)
		_burst(fx, spots[i], 18, [STAR_GOLD, UIStyle.WHITE, Color("#FFF2A8")], "spark", 200.0, 15.0)
		_ring(fx, spots[i], Color("#FFF2A8"), float(sizes[i]), 2.0)
		var gt := s.create_tween()
		gt.tween_property(s, "glow", 1.0, 0.12)
		gt.tween_property(s, "glow", 0.0, 0.6)
		await _wait(0.25)
	if stars_earned == 3:
		_burst(fx, Vector2(card_size.x * 0.5, 170), 34, CONFETTI, "confetti", 330.0, 15.0)
	await _wait(0.25)
	btn.disabled = false
	UIStyle.pop_in(btn)
	await _wait(0.5)
	# gentle "press me" pulse on Done
	var pt := btn.create_tween().set_loops()
	pt.tween_interval(1.2)
	pt.tween_property(btn, "scale", Vector2(1.07, 1.07), 0.18).set_trans(Tween.TRANS_SINE)
	pt.tween_property(btn, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	btn.set_meta("pulse", pt)


func _on_done(btn: Button) -> void:
	if _done_sent:
		return
	_done_sent = true
	btn.disabled = true
	if btn.has_meta("pulse"):
		var pt := btn.get_meta("pulse") as Tween
		if pt != null and pt.is_valid():
			pt.kill()
	btn.scale = Vector2.ONE
	finished.emit(stars_earned)


# ---------------------------------------------------------------- geometry

static func rounded_rect(r: Rect2, rad: float, seg: int = 6) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad), Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	for c in 4:
		var cc: Vector2 = corners[c]
		var a0 := -PI * 0.5 + c * PI * 0.5
		for i in seg + 1:
			var a := a0 + (PI * 0.5) * float(i) / float(seg)
			pts.append(cc + Vector2(cos(a), sin(a)) * rad)
	return pts


static func star_points(ro: float, ri: float, n: int = 5, rot: float = -PI * 0.5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n * 2:
		var a := rot + PI * float(i) / float(n)
		var rr := ro if i % 2 == 0 else ri
		pts.append(Vector2(cos(a), sin(a)) * rr)
	return pts


static func ellipse_points(c: Vector2, rx: float, ry: float, seg: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in seg:
		var a := TAU * float(i) / float(seg)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


# ---------------------------------------------------------------- drawn things

## One code-drawn shape: star, balloon, cup, spark, confetti, dot, ring, rays, plus, dots, shadow, star_slot, rounds.
class Gfx extends Node2D:
	var kind := "star"
	var col := Color.WHITE:
		set(v):
			col = v
			queue_redraw()
	var r := 40.0
	var face := false
	var glow := 0.0:
		set(v):
			glow = v
			queue_redraw()
	var n := 0
	var vals: Array[int] = []
	var cur := -1
	# motion helpers used by the games
	var vel := Vector2.ZERO
	var phase := 0.0
	var spin := 1.0
	var base_x := 0.0
	var home := Vector2.ZERO
	var bob := false
	var _t := 0.0

	func _process(dt: float) -> void:
		if kind == "rounds":
			_t += dt
			queue_redraw()

	func _draw() -> void:
		if glow > 0.01:
			for i in 6:
				draw_circle(Vector2.ZERO, r * (1.1 + 0.16 * i), Color(1.0, 0.93, 0.55, glow * (0.2 - 0.03 * i)))
		match kind:
			"star":
				_draw_star(r, col, face)
			"balloon":
				_draw_balloon()
			"cup":
				_draw_cup()
			"spark":
				draw_colored_polygon(Minigames.star_points(r, r * 0.32, 4), col)
			"confetti":
				draw_rect(Rect2(-r * 0.5, -r * 0.28, r, r * 0.56), col)
			"dot":
				draw_circle(Vector2.ZERO, r * 0.5, col)
			"ring":
				draw_arc(Vector2.ZERO, r, 0, TAU, 48, col, maxf(4.0, r * 0.07), true)
			"rays":
				_draw_rays()
			"plus":
				_draw_plus()
			"dots":
				_draw_dots()
			"shadow":
				draw_colored_polygon(Minigames.ellipse_points(Vector2.ZERO, r, r * 0.2), Color(0.06, 0.04, 0.18, 0.32))
			"star_slot":
				var base := Minigames.star_points(r * 0.9, r * 0.45)
				for p: PackedVector2Array in Geometry2D.offset_polygon(base, r * 0.1, Geometry2D.JOIN_ROUND):
					draw_colored_polygon(p, Color(0.08, 0.1, 0.3, 0.35))
					var loop := p.duplicate()
					loop.append(p[0])
					draw_polyline(loop, Color(1, 1, 1, 0.55), 4.0, true)
			"rounds":
				_draw_rounds()

	func _draw_star(rr: float, c: Color, with_face: bool) -> void:
		var base := Minigames.star_points(rr * 0.88, rr * 0.46)
		for p: PackedVector2Array in Geometry2D.offset_polygon(base, rr * 0.12 + maxf(3.0, rr * 0.07), Geometry2D.JOIN_ROUND):
			draw_colored_polygon(p, c.darkened(0.42))
		for p: PackedVector2Array in Geometry2D.offset_polygon(base, rr * 0.12, Geometry2D.JOIN_ROUND):
			draw_colored_polygon(p, c)
		# top highlight for a puffy look
		var hl := Minigames.star_points(rr * 0.5, rr * 0.25)
		for i in hl.size():
			hl[i] += Vector2(-rr * 0.06, -rr * 0.1)
		draw_colored_polygon(hl, c.lightened(0.3))
		draw_circle(Vector2(-rr * 0.2, -rr * 0.42), rr * 0.07, Color(1, 1, 1, 0.85))
		if with_face:
			var ink := UIStyle.INK
			for sx in [-1.0, 1.0]:
				var e := Vector2(sx * rr * 0.2, -rr * 0.02)
				draw_circle(e, rr * 0.085, ink)
				draw_circle(e + Vector2(-rr * 0.025, -rr * 0.03), rr * 0.03, Color.WHITE)
				draw_circle(Vector2(sx * rr * 0.36, rr * 0.14), rr * 0.075, Color(1.0, 0.45, 0.55, 0.55))
			draw_arc(Vector2(0, rr * 0.1), rr * 0.15, 0.25, PI - 0.25, 12, ink, maxf(2.5, rr * 0.06), true)

	func _draw_balloon() -> void:
		var pts := PackedVector2Array()
		for i in 44:
			var a := TAU * float(i) / 44.0
			var s := sin(a)
			var x := cos(a) * r * 0.84
			if s > 0.0:
				x *= 1.0 - 0.2 * s * s
			pts.append(Vector2(x, s * r * (1.0 + 0.08 * maxf(s, 0.0))))
		# string first (behind)
		var knot_y := r * 1.08
		var line := PackedVector2Array()
		for i in 10:
			var t := float(i) / 9.0
			line.append(Vector2(sin(t * PI * 2.2) * r * 0.1, knot_y + t * r * 1.25))
		draw_polyline(line, Color(1, 1, 1, 0.85), 3.0, true)
		for p: PackedVector2Array in Geometry2D.offset_polygon(pts, maxf(3.0, r * 0.06), Geometry2D.JOIN_ROUND):
			draw_colored_polygon(p, col.darkened(0.45))
		draw_colored_polygon(pts, col)
		# soft inner shade on the lower right
		var shade := PackedVector2Array()
		for p in pts:
			shade.append(p * 0.78 + Vector2(r * 0.12, r * 0.14))
		draw_colored_polygon(shade, col.darkened(0.12))
		var core := PackedVector2Array()
		for p in pts:
			core.append(p * 0.62 + Vector2(-r * 0.04, -r * 0.06))
		draw_colored_polygon(core, col)
		# knot
		var knot := PackedVector2Array([Vector2(0, knot_y - r * 0.1), Vector2(r * 0.13, knot_y + r * 0.08), Vector2(-r * 0.13, knot_y + r * 0.08)])
		draw_colored_polygon(knot, col.darkened(0.3))
		# shine
		var shine := Minigames.ellipse_points(Vector2.ZERO, r * 0.14, r * 0.27, 20)
		var xf := Transform2D(-0.5, Vector2(-r * 0.38, -r * 0.38))
		draw_colored_polygon(xf * shine, Color(1, 1, 1, 0.6))
		draw_circle(Vector2(-r * 0.2, -r * 0.66), r * 0.06, Color(1, 1, 1, 0.6))

	func _draw_cup() -> void:
		var hh := r
		var tw := r * 0.66
		var bw := r * 0.9
		var rim_h := r * 0.17
		var by := hh - rim_h * 0.6
		var cr := r * 0.16
		# body with rounded top corners
		var body := PackedVector2Array()
		for i in 7:
			var a := PI + (PI * 0.5) * float(i) / 6.0
			body.append(Vector2(-tw + cr, -hh + cr) + Vector2(cos(a), sin(a)) * cr)
		for i in 7:
			var a := -PI * 0.5 + (PI * 0.5) * float(i) / 6.0
			body.append(Vector2(tw - cr, -hh + cr) + Vector2(cos(a), sin(a)) * cr)
		body.append(Vector2(bw, by))
		body.append(Vector2(-bw, by))
		for p: PackedVector2Array in Geometry2D.offset_polygon(body, 4.5, Geometry2D.JOIN_ROUND):
			draw_colored_polygon(p, col.darkened(0.5))
		var cols := PackedColorArray()
		for v in body:
			var k := (v.x / bw + 1.0) * 0.5
			cols.append(col.lightened(0.14).lerp(col.darkened(0.22), k))
		draw_polygon(body, cols)
		# one white band near the rim
		var y0 := lerpf(-hh, by, 0.66)
		var y1 := lerpf(-hh, by, 0.8)
		var w0 := lerpf(tw, bw, 0.66)
		var w1 := lerpf(tw, bw, 0.8)
		draw_polygon(PackedVector2Array([Vector2(-w0, y0), Vector2(w0, y0), Vector2(w1, y1), Vector2(-w1, y1)]), PackedColorArray([Color(1, 1, 1, 0.95), Color(0.85, 0.85, 0.95, 0.95), Color(0.85, 0.85, 0.95, 0.95), Color(1, 1, 1, 0.95)]))
		# polka dots
		for d in [Vector2(-0.34, -0.42), Vector2(0.3, -0.5), Vector2(0.02, -0.08), Vector2(-0.48, 0.14), Vector2(0.48, 0.08)]:
			draw_circle(Vector2(d.x * r * (1.0 + d.y * -0.2), d.y * r), r * 0.085, Color(1, 1, 1, 0.85))
		# glossy highlight strip
		var hl := PackedVector2Array([Vector2(-tw * 0.66, -hh + cr), Vector2(-tw * 0.4, -hh + cr), Vector2(-bw * 0.5, by - 8), Vector2(-bw * 0.76, by - 8)])
		draw_colored_polygon(hl, Color(1, 1, 1, 0.25))
		# rim lip
		var rim := Minigames.rounded_rect(Rect2(-bw - 6, hh - rim_h, bw * 2 + 12, rim_h), rim_h * 0.48, 4)
		for p: PackedVector2Array in Geometry2D.offset_polygon(rim, 3.5, Geometry2D.JOIN_ROUND):
			draw_colored_polygon(p, col.darkened(0.55))
		draw_colored_polygon(rim, col.darkened(0.12))
		draw_line(Vector2(-bw, hh - rim_h + 5), Vector2(bw, hh - rim_h + 5), Color(1, 1, 1, 0.35), 3.0, true)

	func _draw_rays() -> void:
		var count := 14
		for i in count:
			var a0 := TAU * float(i) / count
			var a1 := a0 + TAU / count * 0.5
			var tri := PackedVector2Array([Vector2.ZERO, Vector2(cos(a0), sin(a0)) * r, Vector2(cos(a1), sin(a1)) * r])
			draw_polygon(tri, PackedColorArray([Color(col.r, col.g, col.b, 0.42), Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.0)]))

	func _draw_plus() -> void:
		var w := r * 0.42
		var a := Minigames.rounded_rect(Rect2(-r, -w * 0.5, r * 2, w), w * 0.4, 4)
		var b := Minigames.rounded_rect(Rect2(-w * 0.5, -r, w, r * 2), w * 0.4, 4)
		var merged := Geometry2D.merge_polygons(a, b)
		for p: PackedVector2Array in merged:
			for o: PackedVector2Array in Geometry2D.offset_polygon(p, 5.0, Geometry2D.JOIN_ROUND):
				draw_colored_polygon(o, UIStyle.INK)
		for p: PackedVector2Array in merged:
			draw_colored_polygon(p, col)

	func _draw_dots() -> void:
		var per := 5
		var rows := ceili(float(n) / float(per))
		var left := n
		for row in rows:
			var in_row := mini(per, left)
			left -= in_row
			for i in in_row:
				var c := Vector2((float(i) - float(in_row - 1) * 0.5) * r * 2.6, (float(row) - float(rows - 1) * 0.5) * r * 2.3)
				draw_circle(c, r + 2.5, UIStyle.INK)
				draw_circle(c, r, Color.WHITE)

	func _draw_rounds() -> void:
		for i in 3:
			var c := Vector2((i - 1) * 66.0, 0)
			var v: int = vals[i] if i < vals.size() else -1
			draw_circle(c, 27, Color(0.08, 0.1, 0.3, 0.4))
			var ring_col := Color(1, 1, 1, 0.8)
			var width := 4.0
			if i == cur and v < 0:
				var pulse := 0.5 + 0.5 * sin(_t * 5.0)
				ring_col = Color(1.0, 0.95, 0.6, 0.6 + 0.4 * pulse)
				width = 4.0 + 2.0 * pulse
			draw_arc(c, 27, 0, TAU, 32, ring_col, width, true)
			if v == 1:
				draw_set_transform(c)
				_draw_star(25, Minigames.STAR_GOLD, false)
				draw_set_transform(Vector2.ZERO)
			elif v == 0:
				draw_circle(c, 13, Color(1, 1, 1, 0.9))


## The play-area background: night sky, daytime sky, or a party table. Rounded, gradient, drawn in code.
class PlayBg extends Control:
	var mode := "night"
	var top := Color("#1E2C6E")
	var bottom := Color("#6A3FA0")
	var table_y := 470.0
	var _t := 0.0
	var _twinkle: Array[Vector3] = []
	var _clouds: Array[Vector3] = []
	var _dots: Array[Vector3] = []
	var _ground: Array[PackedVector2Array] = []
	var _ground_size := Vector2.ZERO

	func setup(m: String) -> void:
		mode = m
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		match m:
			"night":
				top = Color("#16205A")
				bottom = Color("#5B3C9E")
				for i in 60:
					_twinkle.append(Vector3(rng.randf_range(20, 1180), rng.randf_range(20, 470), rng.randf() * TAU))
			"day":
				top = Color("#5FB4F2")
				bottom = Color("#CDEBFF")
				for i in 5:
					_clouds.append(Vector3(rng.randf_range(0, 1400), rng.randf_range(60, 330), rng.randf_range(0.7, 1.2)))
			_:
				top = Color("#4B3DB8")
				bottom = Color("#C163C9")
				for i in 26:
					_dots.append(Vector3(rng.randf_range(20, 1180), rng.randf_range(20, 380), rng.randf_range(6, 16)))

	func _process(dt: float) -> void:
		_t += dt
		if mode != "party":
			queue_redraw()

	func _col_at(y: float) -> Color:
		return top.lerp(bottom, clampf(y / maxf(size.y, 1.0), 0.0, 1.0))

	func _clip(poly: PackedVector2Array) -> Array[PackedVector2Array]:
		var out: Array[PackedVector2Array] = []
		for p: PackedVector2Array in Geometry2D.intersect_polygons(poly, Minigames.rounded_rect(Rect2(Vector2.ZERO, size), 28.0)):
			out.append(p)
		return out

	func _build_ground() -> void:
		_ground_size = size
		_ground.clear()
		var hill := PackedVector2Array()
		var steps := 48
		var base_y := size.y - 70.0
		if mode == "party":
			base_y = table_y - 34.0
		for i in steps + 1:
			var x := size.x * float(i) / steps
			var y := base_y
			if mode == "night":
				y = base_y + sin(x * 0.006 + 0.7) * 26.0 + sin(x * 0.017) * 9.0
			elif mode == "day":
				y = base_y + sin(x * 0.005 + 2.0) * 22.0 + sin(x * 0.013) * 8.0
			hill.append(Vector2(x, y))
		hill.append(Vector2(size.x, size.y + 10))
		hill.append(Vector2(0, size.y + 10))
		_ground = _clip(hill)

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var pts := Minigames.rounded_rect(rect, 28.0)
		var cols := PackedColorArray()
		for p in pts:
			cols.append(_col_at(p.y))
		draw_polygon(pts, cols)
		if _ground_size != size:
			_build_ground()
		match mode:
			"night":
				_draw_night()
			"day":
				_draw_day()
			_:
				_draw_party()

	func _draw_night() -> void:
		for tw in _twinkle:
			var a := 0.35 + 0.65 * (0.5 + 0.5 * sin(_t * 2.2 + tw.z))
			var s := 2.0 + 2.5 * fmod(tw.z, 1.0)
			draw_set_transform(Vector2(tw.x, tw.y))
			draw_colored_polygon(Minigames.star_points(s * 2.2, s * 0.6, 4, 0.0), Color(1, 1, 0.9, a * 0.8))
			draw_set_transform(Vector2.ZERO)
		var mc := Vector2(size.x - 150, 120)
		for i in 5:
			draw_circle(mc, 58.0 + i * 16.0, Color(1, 0.95, 0.7, 0.06))
		var moon := Minigames.ellipse_points(mc, 58, 58, 40)
		var bite := Minigames.ellipse_points(mc + Vector2(30, -16), 52, 52, 40)
		for p: PackedVector2Array in Geometry2D.clip_polygons(moon, bite):
			draw_colored_polygon(p, Color("#FFF4C2"))
		for p in _ground:
			draw_colored_polygon(p, Color(0.1, 0.07, 0.3, 0.7))

	func _draw_day() -> void:
		var sun := Vector2(130, 110)
		for i in 5:
			draw_circle(sun, 50.0 + i * 15.0, Color(1, 0.95, 0.6, 0.1))
		draw_circle(sun, 50, Color("#FFE680"))
		for c in _clouds:
			var x := fmod(c.x + _t * 18.0 * c.z, size.x + 360.0) - 180.0
			_cloud(Vector2(x, c.y), c.z)
		for p in _ground:
			draw_colored_polygon(p, Color("#62C46E"))
		for p in _ground:
			var edge := p.duplicate()
			draw_polyline(edge, Color(1, 1, 1, 0.25), 3.0, true)

	func _cloud(c: Vector2, s: float) -> void:
		var col := Color("#F5FAFF")
		draw_circle(c + Vector2(-46, 8) * s, 34 * s, col)
		draw_circle(c + Vector2(0, -10) * s, 46 * s, col)
		draw_circle(c + Vector2(48, 6) * s, 36 * s, col)
		draw_rect(Rect2(c + Vector2(-46, 8) * s, Vector2(94, 34) * s), col)

	func _draw_party() -> void:
		for d in _dots:
			draw_circle(Vector2(d.x, d.y), d.z, Color(1, 1, 1, 0.1))
		# spotlight glow behind the cups
		var sc := Vector2(size.x * 0.5, table_y - 80.0)
		for i in 6:
			draw_colored_polygon(Minigames.ellipse_points(sc, 520.0 - i * 70.0, 200.0 - i * 26.0, 40), Color(1, 0.9, 1, 0.05))
		# table top + front edge
		for p in _ground:
			var cols := PackedColorArray()
			for v in p:
				var k := clampf((v.y - (table_y - 34.0)) / 60.0, 0.0, 1.0)
				cols.append(Color("#FFD08A").lerp(Color("#E59A4C"), k))
			draw_polygon(p, cols)
		var front_y := table_y + 70.0
		var front := _clip(PackedVector2Array([Vector2(0, front_y), Vector2(size.x, front_y), Vector2(size.x, size.y + 10), Vector2(0, size.y + 10)]))
		for p in front:
			draw_colored_polygon(p, Color("#B8692F"))
		draw_line(Vector2(0, table_y - 34.0), Vector2(size.x, table_y - 34.0), Color(1, 1, 1, 0.45), 3.0, true)
		draw_line(Vector2(0, front_y), Vector2(size.x, front_y), Color(1, 0.85, 0.6, 0.6), 3.0, true)
