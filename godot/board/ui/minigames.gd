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
## Every sound effect, by file name (board/assets/audio, else the game's res://audio/sfx).
## The board plays them: sound(name, pitch, vol_db).
signal sound(name: String, pitch: float, vol_db: float)

## Mix level of each shared effect, the same balance the rest of the game plays them at
## (autoload/sound.gd SAMPLES gains, in dB). The mini game's own effects are mastered to sit at 0.
const SFX_DB := {
	"gem": -8.6, "coin": -9.4, "pop": -6.2, "success": -2.7, "retry": -11.0, "start": -1.3,
	"step": 0.0, "streak": -3.6, "select": -4.4, "press": -1.9, "whoosh": -5.7, "cheer": -2.5,
	"reward": -5.5, "jump": -5.2,
}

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
var _stage: Stage
var _res_stage: Stage
var _res_holder: Control
var _trail_t := 0.0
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


## Build each play-area stage (and the result card's) once under `parent`, with a star,
## a balloon and a cup bound, so the first real minigame finds its shaders compiled and
## its textures and meshes cached. Called behind the board's loading cover; the caller
## frees the returned nodes after a couple of frames.
static func prewarm(parent: Node) -> Array[Node]:
	var out: Array[Node] = []
	for m in ["night", "day", "party", "result"]:
		var st := Stage.new()
		parent.add_child(st)
		st.build(m, FRAME_SIZE if m != "result" else Vector2(660, 470), 472.0)
		for k in ["star", "balloon", "cup"]:
			var g := Gfx.new()
			g.kind = k
			g.col = BALLOON_COLS[0] if k == "balloon" else STAR_GOLD
			out.append(g)
			st.bind(g, "table" if k == "cup" and m == "party" else "plane")
		out.append(st)
	return out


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
	_area.plain = true
	_area.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_stage = Stage.new()
	_area.add_child(_stage)
	_stage.build(_area.mode, FRAME_SIZE, _table_y)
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


## Play an effect now or after a delay (pitch bends it, vol_db sits it lower or higher).
func _snd(name: String, pitch: float = 1.0, vol_db: float = 0.0, delay: float = 0.0) -> void:
	if delay > 0.0:
		await _wait(delay)
	if is_inside_tree():
		sound.emit(name, pitch, float(SFX_DB.get(name, 0.0)) + vol_db)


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
			# "Watch the star": the star hovers over the cups it will hide under
			icon.kind = "star"
			icon.col = STAR_GOLD
			icon.face = true
			icon.r = 100
	icon.position = FRAME_SIZE * 0.5 + Vector2(0, -10)
	if kind == "cup_shuffle":
		icon.position.y -= 95.0
	icon.scale = Vector2(0.1, 0.1)
	_top_fx.add_child(icon)
	_stage.bind(icon, "near")
	var tw := icon.create_tween()
	tw.tween_property(icon, "scale", Vector2(1.15, 0.85), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(icon, "scale", Vector2(0.92, 1.1), 0.12)
	tw.tween_property(icon, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(icon, "rotation", 0.12, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(icon, "rotation", -0.12, 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(icon, "rotation", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
	_burst(_top_fx, icon.position, 14, [STAR_GOLD, UIStyle.WHITE], "spark", 210.0, 16.0)
	_snd("whoosh", 1.25, -2.0)
	_snd("squeak" if kind == "pop_count" else "twinkle", 1.0, 0.0, 0.12)
	await _wait(1.5)
	_snd("whoosh", 1.6, -8.0)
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
		_snd("step", 1.0 + i * 0.12)
		await _wait(0.78)
	_snd("start")
	_burst(_top_fx, FRAME_SIZE * 0.5, 26, CONFETTI, "mix", 320.0, 16.0)


# ---------------------------------------------------------------- input

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var p := Vector2.INF
	if e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		# a touch made up from a mouse click (the game emulates touch) comes with the click itself
		if st.pressed and st.device != InputEvent.DEVICE_ID_EMULATION:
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
	_stage.bind(s, "plane")
	_falling.append(s)
	_spawned += 1
	# soft, so a busy level 3 sky never crowds the catch chime
	_snd("twinkle", _rng.randf_range(0.92, 1.12), -10.0)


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
	_trail_t -= dt
	var trail := _trail_t <= 0.0
	if trail:
		_trail_t = 0.07
	# walk the list in place (no per-frame copy); a star that falls off is removed here
	var i := 0
	while i < _falling.size():
		var s: Gfx = _falling[i]
		if trail:
			_trail_spark(s.position + Vector2(_rng.randf_range(-0.4, 0.4), -0.7) * s.r)
		s.phase += dt * s.spin
		s.position.y += s.vel.y * dt
		s.position.x = s.base_x + sin(s.phase * 1.7) * 26.0
		s.rotation = sin(s.phase * 1.2) * 0.22
		if s.position.y > FRAME_SIZE.y + s.r + 10.0:
			_falling.remove_at(i)
			s.queue_free()
			continue
		i += 1


func _trail_spark(at: Vector2) -> void:
	var p := Gfx.new()
	p.kind = "spark" if _rng.randf() < 0.6 else "dot"
	p.col = Color("#FFF2A8") if _rng.randf() < 0.6 else UIStyle.WHITE
	p.r = _rng.randf_range(6.0, 12.0)
	p.position = at
	p.rotation = _rng.randf() * TAU
	_fx.add_child(p)
	var tw := p.create_tween().set_parallel(true)
	tw.tween_property(p, "position", at + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-30, -8)), 0.55)
	tw.tween_property(p, "scale", Vector2(0.1, 0.1), 0.55)
	tw.tween_property(p, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(p.queue_free)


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
		_snd("press", 0.8, -8.0)
		return
	_falling.erase(best)
	_caught += 1
	# each catch rings a step higher, up an octave, then starts the climb again
	_snd("gem", pow(2.0, float((_caught - 1) % 8) / 8.0))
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
		_snd("coin", 1.0, -6.0)
	)


func _end_star_catch() -> void:
	_state = "ending"
	var left := _falling.size()
	_snd("whistle")
	if left > 0:
		_snd("whoosh", 1.3, -8.0, 0.15)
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
		_snd("pop", 1.2, 0.0, 0.95)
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
		_stage.bind(bl, "plane")
		_balloons.append(bl)
		var tw := bl.create_tween()
		tw.tween_interval(i * 0.07)
		tw.tween_property(bl, "position", bl.home, 1.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void: bl.bob = true)
		# each balloon squeaks as it settles into place (a little lower or higher, never the same)
		_snd("squeak", _rng.randf_range(0.88, 1.22), -3.0 - minf(6.0, homes.size() * 0.5), 0.75 + i * 0.07)
	_snd("whoosh", 0.8, -3.0)
	await _wait(1.2 + homes.size() * 0.07)
	_show_number_buttons()
	# a quick child taps as the buttons pop in: take that tap rather than swallow it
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
		# thicker glass so the 3D fence behind never muddies the number
		var tint: Color = tints[i]
		b.add_theme_stylebox_override("normal", UIStyle.glass(tint, 0.9))
		b.add_theme_stylebox_override("hover", UIStyle.glass(tint.lightened(0.12), 0.93))
		var pr := UIStyle.glass(tint.darkened(0.15), 0.96)
		pr.shadow_size = 3
		pr.shadow_offset = Vector2(0, 1)
		b.add_theme_stylebox_override("pressed", pr)
		b.add_theme_stylebox_override("disabled", UIStyle.glass(tint.lerp(Color(0.62, 0.64, 0.72), 0.55), 0.85))
		var gloss := Panel.new()
		var gsb := StyleBoxFlat.new()
		gsb.bg_color = Color(1, 1, 1, 0.16)
		gsb.set_corner_radius_all(22)
		gsb.corner_radius_bottom_left = 60
		gsb.corner_radius_bottom_right = 60
		gsb.anti_aliasing = true
		gloss.add_theme_stylebox_override("panel", gsb)
		gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gloss.position = Vector2(10, 8)
		gloss.size = Vector2(sz.x - 20, sz.y * 0.42)
		b.add_child(gloss)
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
		_snd("select", 1.0 + i * 0.12, -2.0, i * 0.08)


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
	_snd("press")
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
		_snd("success", 1.0, 0.0, 0.05)
		# the balloons pop one by one, each a step higher, so the pops count up with them
		var i := 0
		for bl in _balloons:
			_pop_balloon(bl, 0.15 + i * 0.1, pow(2.0, float(mini(i, 13)) / 12.0))
			i += 1
		if _plus != null:
			var pt := _plus.create_tween()
			pt.tween_property(_plus, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await _wait(0.6 + _balloons.size() * 0.1)
	else:
		say.emit(LINE_TRY)
		_snd("retry", 1.0, 0.0, 0.05)
		b.modulate.a = 1.0
		var wt := b.create_tween()
		for k in 5:
			wt.tween_property(b, "rotation", 0.12 * (1.0 - k * 0.2) * (1.0 if k % 2 == 0 else -1.0), 0.07).set_trans(Tween.TRANS_SINE)
		wt.tween_property(b, "rotation", 0.0, 0.08)
		wt.tween_property(b, "modulate:a", 0.45, 0.3)
		await _wait(1.3)
		_snd("whoosh", 0.75, -2.0)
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


func _pop_balloon(bl: Gfx, delay: float, pitch: float = 1.0) -> void:
	await _wait(delay)
	if not is_instance_valid(bl):
		return
	bl.bob = false
	_snd("pop", pitch, 2.0)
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
	_stage.bind(_star, "table")
	for i in n:
		var sh := Gfx.new()
		sh.kind = "shadow"
		sh.r = CUP_R * 1.05
		sh.position = Vector2(_slot_x(i, n), _table_y + 4.0)
		sh.visible = false  # the 3D light casts real shadows
		_under.add_child(sh)
		_shadows.append(sh)
		var c := Gfx.new()
		c.kind = "cup"
		c.col = UIStyle.RED
		c.r = CUP_R
		c.position = Vector2(_slot_x(i, n), _cup_y - 420.0)
		_objects.add_child(c)
		_stage.bind(c, "table")
		_cups.append(c)
		var tw := c.create_tween()
		tw.tween_interval(0.35 + i * 0.12)
		tw.tween_property(c, "position:y", _cup_y, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		# the bounce first touches the table about a third of the way in
		_snd("tock", 0.95 + i * 0.06, 0.0, 0.35 + i * 0.12 + 0.18)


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
		_nudge(dt, "Tap the cup with the star!")


## No timer on an answer (a small child may need a while), but the game keeps
## them company: after 8 s quiet it asks again, then every 12 s.
var _nudge_at := 8.0
func _nudge(_dt: float, line: String) -> void:
	if _idle < 1.0:
		_nudge_at = 8.0
	if _idle >= _nudge_at:
		_nudge_at = _idle + 12.0
		say.emit(line)


func _move_cup_y(c: Gfx, y: float, dur: float, bounce: bool = false) -> void:
	var tw := c.create_tween()
	var tr := tw.tween_property(c, "position:y", y, dur)
	if bounce:
		tr.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		tr.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_star_under(c: Gfx) -> void:
	_snd("twinkle", 1.0, -2.0)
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
	_snd("tock", _rng.randf_range(0.95, 1.05))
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
	_snd("whoosh", 1.6, -4.0)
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
	# a slide across the table, quicker and brighter as the shuffle speeds up
	_snd("slide", clampf(0.6 / dur, 0.85, 1.5), -2.0)
	var step := func(t: float) -> void:
		var e := (1.0 - cos(PI * t)) * 0.5
		var s := sin(PI * t)
		ca.position = Vector2(lerpf(xa, xb, e), by - s * 14.0)
		ca.depth = -s
		cb.position = Vector2(lerpf(xb, xa, e), by)
		cb.depth = s * 0.7
	var tw := create_tween()
	tw.tween_method(step, 0.0, 1.0, dur)
	await tw.finished
	ca.position = Vector2(xb, by)
	cb.position = Vector2(xa, by)
	ca.depth = 0.0
	cb.depth = 0.0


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
	_snd("press")
	_squash(picked, Vector2.ONE, 0.18)
	_move_cup_y(picked, _cup_y - CUP_LIFT, 0.36)
	_snd("whoosh", 1.6, -4.0)
	await _wait(0.25)
	if ok:
		_show_star_under(picked)
		say.emit(LINE_GREAT)
		_snd("success")
		_snd("jump", 1.2, 0.0, 0.3)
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
		_snd("retry")
		await _wait(0.2)
		var wt := picked.create_tween()
		for k in 4:
			wt.tween_property(picked, "rotation", 0.12 * (1.0 - k * 0.22) * (1.0 if k % 2 == 0 else -1.0), 0.08).set_trans(Tween.TRANS_SINE)
		wt.tween_property(picked, "rotation", 0.0, 0.08)
		await _wait(0.4)
		var right := _cups[_star_cup]
		_move_cup_y(right, _cup_y - CUP_LIFT, 0.36)
		_snd("whoosh", 1.6, -4.0)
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
			if _state == "answer":
				_idle += dt
				_nudge(dt, "Tap the number!")
			for i in _num_buttons.size():
				var nb := _num_buttons[i]
				if not is_instance_valid(nb):
					continue
				nb.pivot_offset = nb.size * 0.5
				nb.rotation = sin(_idle * 7.0 + i * 1.3) * 0.05 if _state == "answer" and _idle > 5.0 else 0.0
			for bl in _balloons:
				if bl.bob:
					bl.position = bl.home + Vector2(sin(t * 1.3 + bl.phase) * 4.0, sin(t * 2.1 + bl.phase) * 7.0)
					bl.rotation = sin(t * 1.6 + bl.phase) * 0.07
		"cup_shuffle":
			_process_cups(dt)
	if _stage != null:
		_stage.sync(dt, _area)
	if _res_stage != null and is_instance_valid(_res_holder):
		_res_stage.sync(dt, _res_holder)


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
	_snd("whoosh", 0.9, 0.0)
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
	# the earned stars are the same puffy 3D stars as in play, in a small see-through viewport
	_res_stage = Stage.new()
	holder.add_child(_res_stage)
	_res_stage.build("result", card_size, 0.0)
	_res_holder = holder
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
		_res_stage.bind(s, "plane")
		fx.move_to_front()
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "rotation", float(tilts[i]), 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "modulate:a", 1.0, 0.12)
		await _wait(0.3)
		slots[i].visible = false  # the 3D star now fills its slot
		_snd("gem", [1.0, 1.26, 1.5][i], 3.0)
		_burst(fx, spots[i], 18, [STAR_GOLD, UIStyle.WHITE, Color("#FFF2A8")], "spark", 200.0, 15.0)
		_ring(fx, spots[i], Color("#FFF2A8"), float(sizes[i]), 2.0)
		var gt := s.create_tween()
		gt.tween_property(s, "glow", 1.0, 0.12)
		gt.tween_property(s, "glow", 0.0, 0.6)
		await _wait(0.25)
	if stars_earned == 3:
		_burst(fx, Vector2(card_size.x * 0.5, 170), 34, CONFETTI, "confetti", 330.0, 15.0)
		_snd("streak")
		_snd("cheer", 1.0, 0.0, 0.1)
	else:
		_snd("reward")
	await _wait(0.25)
	btn.disabled = false
	UIStyle.pop_in(btn)
	_snd("select", 1.0, -2.0)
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
	_snd("press")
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
	## True when a 3D twin on the Stage draws this object (2D body is skipped).
	var use3d := false
	## Front/back offset used by the cup swap (3D only).
	var depth := 0.0
	var _t := 0.0

	func _process(dt: float) -> void:
		if kind == "rounds":
			_t += dt
			queue_redraw()

	func _draw() -> void:
		if use3d:
			return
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
			for sx: float in [-1.0, 1.0]:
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
	## Plain: only the rounded gradient (used as the clip shape under the 3D stage).
	var plain := false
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
		if plain:
			# only the static gradient is drawn: nothing to animate, stop ticking
			set_process(false)
			return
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
		if plain:
			return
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


# ---------------------------------------------------------------- 3D stage
# Each minigame plays over its own small lit 3D set (SubViewport with its own world).
# Gameplay stays in 2D: every Gfx that is "bound" here gets a 3D twin placed where the
# 2D object is on screen, so taps, tweens and timing are unchanged.

const SH_TOY := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough = 0.45;
uniform float spec = 0.5;
uniform float glow = 0.0;
uniform float emit = 0.0;
uniform float rim = 0.3;
uniform float sway = 0.0;
uniform float gloss = 0.0;
void vertex() {
	if (sway > 0.0) {
		float w = sin(TIME * 1.6 + NODE_POSITION_WORLD.x * 0.7 + VERTEX.x * 0.5);
		VERTEX.z += w * sway * max(0.0, -VERTEX.y);
		VERTEX.x += w * sway * 0.4 * max(0.0, -VERTEX.y);
	}
}
void fragment() {
	if (dot(NORMAL, VIEW) < 0.0) { NORMAL = -NORMAL; }
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * tint;
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	// painted-on toy highlight, independent of the lights (reads as glossy plastic)
	float spot = smoothstep(0.955, 0.99, dot(NORMAL, normalize(vec3(-0.42, 0.55, 0.72))));
	EMISSION = c * (emit + glow) * COLOR.a + mix(c, vec3(1.0), 0.2) * f * rim * COLOR.a + vec3(1.0) * spot * gloss * COLOR.a;
}
"""

const SH_TEX := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex_a : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float uv_scale = 0.25;
uniform float bump = 1.0;
uniform float contrast = 1.0;
uniform float emit = 0.0;
uniform float rough_mul = 1.0;
uniform float use_vc = 0.0;
void fragment() {
	if (dot(NORMAL, VIEW) < 0.0) { NORMAL = -NORMAL; }
	vec2 uv = UV * uv_scale;
	vec4 a = texture(tex_a, uv);
	vec3 d = clamp(mix(vec3(1.0), a.rgb / 0.46, contrast), 0.0, 2.2);
	vec3 c = tint * d * mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), use_vc);
	ALBEDO = c;
	ROUGHNESS = clamp(a.a * rough_mul, 0.05, 1.0);
	NORMAL_MAP = texture(tex_n, uv).rgb;
	NORMAL_MAP_DEPTH = bump;
	EMISSION = c * emit;
}
"""

const SH_SKY := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 top_col : source_color = vec3(0.1, 0.1, 0.3);
uniform vec3 mid_col : source_color = vec3(0.3, 0.2, 0.5);
uniform vec3 bottom_col : source_color = vec3(0.5, 0.3, 0.6);
uniform float stars = 0.0;
uniform float bokeh = 0.0;
uniform vec2 sun_pos = vec2(-1.0, -1.0);
uniform vec3 sun_col : source_color = vec3(1.0, 0.9, 0.6);
uniform float bright = 1.0;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	vec3 c = mix(top_col, mid_col, smoothstep(0.0, 0.55, uv.y));
	c = mix(c, bottom_col, smoothstep(0.5, 1.0, uv.y));
	if (stars > 0.0) {
		for (int L = 0; L < 2; L++) {
			vec2 g = uv * vec2(110.0, 42.0) * (1.0 + float(L) * 0.7);
			vec2 id = floor(g);
			vec2 f = fract(g) - 0.5;
			float r = h21(id + float(L) * 17.0);
			if (r > 0.82) {
				vec2 o = vec2(h21(id + 3.1), h21(id + 7.7)) - 0.5;
				float d = length(f - o * 0.6);
				float tw = 0.55 + 0.45 * sin(TIME * (1.2 + r * 3.0) + r * 40.0);
				vec3 sc = mix(vec3(1.0, 0.92, 0.75), vec3(0.75, 0.85, 1.0), h21(id + 1.7));
				c += sc * (smoothstep(0.16, 0.0, d) * 1.6 + smoothstep(0.5, 0.0, d) * 0.15) * tw * stars * (r - 0.8) * 5.0 * (1.0 - uv.y * 0.6);
			}
		}
		// soft milky band
		float band = exp(-pow((uv.y - 0.18 - uv.x * 0.25) * 6.0, 2.0));
		c += vec3(0.25, 0.2, 0.45) * band * 0.35 * stars;
	}
	if (bokeh > 0.0) {
		for (int L = 0; L < 2; L++) {
			vec2 g = uv * vec2(16.0, 6.0) * (1.0 + float(L) * 0.6) + vec2(float(L) * 0.37, 0.0);
			vec2 id = floor(g);
			vec2 f = fract(g) - 0.5;
			float r = h21(id + float(L) * 9.3);
			vec2 o = vec2(h21(id + 1.3), h21(id + 5.1)) - 0.5;
			float d = length(f - o * 0.45);
			float rad = 0.12 + 0.22 * r;
			vec3 bc = mix(vec3(1.0, 0.72, 0.4), vec3(1.0, 0.45, 0.8), h21(id + 9.0));
			c += bc * smoothstep(rad, rad - 0.06, d) * bokeh * (0.25 + 0.75 * r) * (0.8 + 0.2 * sin(TIME * 0.8 + r * 20.0)) * (1.0 - uv.y * 0.5);
		}
	}
	if (sun_pos.x >= 0.0) {
		vec2 dv = (uv - sun_pos) * vec2(2.4, 1.0);
		float d = length(dv);
		c += sun_col * (smoothstep(0.55, 0.0, d) * 0.45 + smoothstep(0.075, 0.06, d) * 1.6);
	}
	ALBEDO = c * bright;
}
"""

const SH_POOL := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.85, 0.6);
uniform float strength = 0.35;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = smoothstep(1.0, 0.0, d);
	ALBEDO = col * a * a * strength;
}
"""


class Stage extends SubViewportContainer:
	var vp: SubViewport
	var world: Node3D
	var cam: Camera3D
	var binds: Array = []
	var anims: Array = []
	var table_px := 472.0
	var plane_depth := 14.0
	var cam_base := Vector3.ZERO
	var cam_look := Vector3.ZERO
	var mode := "night"
	var t := 0.0
	static var _shaders := {}
	static var _meshes := {}
	static var _mats := {}
	static var _texs := {}

	## The shared detail maps ship without mipmaps; far tiles shimmer without them, so build
	## a 512 px mipmapped copy once per session.
	static func tex_res(path: String, normal: bool) -> Texture2D:
		if _texs.has(path):
			return _texs[path]
		var src := load(path) as Texture2D
		var out: Texture2D = src
		if src != null:
			var img := src.get_image()
			if img != null:
				if img.is_compressed():
					img.decompress()
				if img.get_width() > 512:
					img.resize(512, 512, Image.INTERPOLATE_BILINEAR)
				img.generate_mipmaps(normal)
				out = ImageTexture.create_from_image(img)
		_texs[path] = out
		return out

	# ------------------------------------------------------------ materials

	static func shader(code_key: String) -> Shader:
		if _shaders.has(code_key):
			return _shaders[code_key]
		var s := Shader.new()
		match code_key:
			"toy":
				s.code = Minigames.SH_TOY
			"tex":
				s.code = Minigames.SH_TEX
			"sky":
				s.code = Minigames.SH_SKY
			_:
				s.code = Minigames.SH_POOL
		_shaders[code_key] = s
		return s

	static func toy(tint: Color = Color.WHITE, rough: float = 0.45, emit: float = 0.0, rim: float = 0.3, spec: float = 0.5, sway: float = 0.0, gloss: float = 0.0) -> ShaderMaterial:
		var key := "toy%s_%.2f_%.2f_%.2f_%.2f_%.2f_%.2f" % [tint.to_html(), rough, emit, rim, spec, sway, gloss]
		if _mats.has(key):
			return _mats[key]
		var m := ShaderMaterial.new()
		m.shader = shader("toy")
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("rough", rough)
		m.set_shader_parameter("emit", emit)
		m.set_shader_parameter("rim", rim)
		m.set_shader_parameter("spec", spec)
		m.set_shader_parameter("sway", sway)
		m.set_shader_parameter("gloss", gloss)
		_mats[key] = m
		return m

	static func tex(name: String, tint: Color, uv_scale: float = 0.25, bump: float = 1.0, contrast: float = 1.0, emit: float = 0.0, use_vc: bool = false, rough_mul: float = 1.4) -> ShaderMaterial:
		var key := "tex%s%s_%.2f_%.2f_%.2f_%.2f_%s_%.2f" % [name, tint.to_html(), uv_scale, bump, contrast, emit, use_vc, rough_mul]
		if _mats.has(key):
			return _mats[key]
		var m := ShaderMaterial.new()
		m.shader = shader("tex")
		m.set_shader_parameter("tex_a", tex_res("res://board/assets/tex/%s_a.png" % name, false))
		m.set_shader_parameter("tex_n", tex_res("res://board/assets/tex/%s_n.png" % name, true))
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("uv_scale", uv_scale)
		m.set_shader_parameter("bump", bump)
		m.set_shader_parameter("contrast", contrast)
		m.set_shader_parameter("emit", emit)
		m.set_shader_parameter("use_vc", 1.0 if use_vc else 0.0)
		m.set_shader_parameter("rough_mul", rough_mul)
		_mats[key] = m
		return m

	# ------------------------------------------------------------ mesh helpers

	static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		st.set_color(col)
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)

	static func tri3(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
		st.set_color(ca)
		st.add_vertex(a)
		st.set_color(cb)
		st.add_vertex(b)
		st.set_color(cc)
		st.add_vertex(c)

	static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		tri(st, a, b, c, col)
		tri(st, a, c, d, col)

	static func sphere(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, seg: int = 12, rings: int = 7) -> void:
		for j in rings:
			var v0 := PI * float(j) / rings
			var v1 := PI * float(j + 1) / rings
			for i in seg:
				var u0 := TAU * float(i) / seg
				var u1 := TAU * float(i + 1) / seg
				var p00 := c + Vector3(sin(v0) * cos(u0) * r.x, cos(v0) * r.y, sin(v0) * sin(u0) * r.z)
				var p10 := c + Vector3(sin(v0) * cos(u1) * r.x, cos(v0) * r.y, sin(v0) * sin(u1) * r.z)
				var p01 := c + Vector3(sin(v1) * cos(u0) * r.x, cos(v1) * r.y, sin(v1) * sin(u0) * r.z)
				var p11 := c + Vector3(sin(v1) * cos(u1) * r.x, cos(v1) * r.y, sin(v1) * sin(u1) * r.z)
				if j > 0:
					tri(st, p00, p10, p11, col)
				if j < rings - 1:
					tri(st, p00, p11, p01, col)

	## Revolve a (radius, y) profile around Y. cols: one colour per profile point (band from point j to j+1 uses cols[j]).
	static func lathe(st: SurfaceTool, prof: PackedVector2Array, cols: Array, seg: int, off: Vector3 = Vector3.ZERO) -> void:
		for j in prof.size() - 1:
			var a := prof[j]
			var b := prof[j + 1]
			var col: Color = cols[mini(j, cols.size() - 1)]
			for i in seg:
				var u0 := TAU * float(i) / seg
				var u1 := TAU * float(i + 1) / seg
				var p00 := off + Vector3(cos(u0) * a.x, a.y, sin(u0) * a.x)
				var p10 := off + Vector3(cos(u1) * a.x, a.y, sin(u1) * a.x)
				var p01 := off + Vector3(cos(u0) * b.x, b.y, sin(u0) * b.x)
				var p11 := off + Vector3(cos(u1) * b.x, b.y, sin(u1) * b.x)
				tri(st, p00, p10, p11, col)
				tri(st, p00, p11, p01, col)

	static func tube(st: SurfaceTool, pts: PackedVector3Array, r: float, col: Color, sides: int = 5) -> void:
		for k in pts.size() - 1:
			var a := pts[k]
			var b := pts[k + 1]
			var dirv := (b - a).normalized()
			var side := dirv.cross(Vector3.FORWARD)
			if side.length() < 0.01:
				side = dirv.cross(Vector3.RIGHT)
			side = side.normalized()
			var up := side.cross(dirv).normalized()
			for i in sides:
				var a0 := TAU * float(i) / sides
				var a1 := TAU * float(i + 1) / sides
				var o0 := (side * cos(a0) + up * sin(a0)) * r
				var o1 := (side * cos(a1) + up * sin(a1)) * r
				quad(st, a + o0, a + o1, b + o1, b + o0, col)

	static func smooth(st: SurfaceTool) -> ArrayMesh:
		st.index()
		st.generate_normals()
		return st.commit()

	## Box with world-scale UVs on every face (for the textured shader).
	static func box_uv(st: SurfaceTool, c: Vector3, s: Vector3, col: Color = Color.WHITE) -> void:
		var h := s * 0.5
		var faces := [
			[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
			[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
			[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
			[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
			[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
			[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]]
		for f in faces:
			var nrm: Vector3 = f[0]
			var u: Vector3 = f[1]
			var v: Vector3 = f[2]
			var center := c + nrm * h
			var hu := absf(u.dot(h))
			var hv := absf(v.dot(h))
			var corners := [center - u * hu - v * hv, center + u * hu - v * hv, center + u * hu + v * hv, center - u * hu + v * hv]
			var uvs := []
			for p: Vector3 in corners:
				uvs.append(Vector2(p.dot(u), -p.dot(v)))
			var idx := [0, 2, 1, 0, 3, 2]
			for k: int in idx:
				st.set_color(col)
				st.set_normal(nrm)
				st.set_uv(uvs[k])
				st.add_vertex(corners[k])

	static func mi(mesh: Mesh, mat: Material, parent: Node3D, pos: Vector3 = Vector3.ZERO, shadows: bool = true) -> MeshInstance3D:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = mat
		m.position = pos
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(m)
		return m

	# ------------------------------------------------------------ game meshes (built once, cached)

	## Puffy pillow star with a face, outer radius about 1, facing +Z.
	static func mesh_star() -> ArrayMesh:
		if _meshes.has("star"):
			return _meshes["star"]
		var base := Minigames.star_points(0.86, 0.45)
		var outline: PackedVector2Array = Geometry2D.offset_polygon(base, 0.14, Geometry2D.JOIN_ROUND)[0]
		var n := outline.size()
		var rings := 7
		var depth := 0.36
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var gold := Color("#FFB81C")
		var hi := Color("#FFE27A")
		for side: float in [1.0, -1.0]:
			for k in rings:
				var t0 := 1.0 - float(k) / rings
				var t1 := 1.0 - float(k + 1) / rings
				var z0: float = side * depth * sqrt(maxf(0.0, 1.0 - t0 * t0))
				var z1: float = side * depth * sqrt(maxf(0.0, 1.0 - t1 * t1))
				var c0 := gold.lerp(hi, clampf((1.0 - t0) * 1.2, 0.0, 1.0))
				var c1 := gold.lerp(hi, clampf((1.0 - t1) * 1.2, 0.0, 1.0))
				for i in n:
					var a := outline[i]
					var b := outline[(i + 1) % n]
					var p00 := Vector3(a.x * t0, -a.y * t0, z0)
					var p10 := Vector3(b.x * t0, -b.y * t0, z0)
					var p01 := Vector3(a.x * t1, -a.y * t1, z1)
					var p11 := Vector3(b.x * t1, -b.y * t1, z1)
					if side > 0.0:
						tri3(st, p00, p10, p11, c0, c0, c1)
						if k < rings - 1:
							tri3(st, p00, p11, p01, c0, c1, c1)
					else:
						tri3(st, p00, p11, p10, c0, c1, c0)
						if k < rings - 1:
							tri3(st, p00, p01, p11, c0, c1, c1)
		# face (alpha 0 = no glow)
		var ink := Color(0.1, 0.12, 0.24, 0.0)
		var fz := depth * 0.93
		for sx: float in [-1.0, 1.0]:
			sphere(st, Vector3(sx * 0.2, 0.0, fz), Vector3(0.088, 0.105, 0.05), ink, 10, 6)
			sphere(st, Vector3(sx * 0.2 - 0.03, 0.04, fz + 0.04), Vector3(0.03, 0.03, 0.02), Color(1, 1, 1, 0.0), 8, 4)
			sphere(st, Vector3(sx * 0.37, -0.14, depth * 0.72), Vector3(0.08, 0.06, 0.03), Color(1.0, 0.5, 0.55, 0.0), 10, 5)
		var smile := PackedVector3Array()
		for i in 12:
			var a := lerpf(0.35, PI - 0.35, float(i) / 11.0)
			smile.append(Vector3(cos(a) * 0.15, -0.07 - sin(a) * 0.14, fz - 0.005 + sin(a) * 0.01))
		tube(st, smile, 0.03, ink, 6)
		var m := smooth(st)
		_meshes["star"] = m
		return m

	static func mesh_balloon() -> ArrayMesh:
		if _meshes.has("balloon"):
			return _meshes["balloon"]
		var prof := PackedVector2Array()
		for j in 25:
			var a := -PI * 0.5 + PI * float(j) / 24.0
			var s := sin(a)
			var r := cos(a) * 0.84
			if s > 0.0:
				r *= 1.0 - 0.2 * s * s
			prof.append(Vector2(maxf(r, 0.0), -s * (1.0 + 0.08 * maxf(s, 0.0))))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		lathe(st, prof, [Color.WHITE], 28)
		var knot := PackedVector2Array([Vector2(0.0, -1.04), Vector2(0.09, -1.1), Vector2(0.13, -1.17), Vector2(0.07, -1.2), Vector2(0.0, -1.19)])
		lathe(st, knot, [Color(0.78, 0.78, 0.78)], 12)
		var m := smooth(st)
		_meshes["balloon"] = m
		return m

	static func mesh_string() -> ArrayMesh:
		if _meshes.has("string"):
			return _meshes["string"]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := PackedVector3Array()
		for i in 12:
			var t := float(i) / 11.0
			pts.append(Vector3(sin(t * PI * 2.2) * 0.09, -t * 1.35, cos(t * 5.0) * 0.03))
		tube(st, pts, 0.018, Color(1, 1, 1, 0.4), 5)
		var m := smooth(st)
		_meshes["string"] = m
		return m

	## Upside-down toy cup, height 1, base on y = 0, with rim lip, white band and dots.
	static func mesh_cup() -> ArrayMesh:
		if _meshes.has("cup"):
			return _meshes["cup"]
		var red := Color("#E8473A")
		var dark := Color("#D63C31")
		var inner := Color("#6E1A16")
		var white := Color("#FFF8F0")
		var prof := PackedVector2Array([
			Vector2(0.0, 1.0), Vector2(0.24, 1.0), Vector2(0.3, 0.99), Vector2(0.33, 0.965), Vector2(0.34, 0.93),
			Vector2(0.395, 0.5), Vector2(0.405, 0.42), Vector2(0.405, 0.42), Vector2(0.42, 0.3), Vector2(0.42, 0.3),
			Vector2(0.44, 0.12), Vector2(0.455, 0.11), Vector2(0.468, 0.085), Vector2(0.47, 0.05), Vector2(0.46, 0.008),
			Vector2(0.44, 0.0), Vector2(0.42, 0.03), Vector2(0.3, 0.92), Vector2(0.0, 0.93)])
		var cols := [red, red, red, red, red, red, red, white, white, red, dark, dark, dark, dark, dark, inner, inner, inner]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		lathe(st, prof, cols, 40)
		# polka dots sitting on the wall
		for row in 2:
			var y := 0.62 + row * 0.18
			var rr := lerpf(0.405, 0.34, (y - 0.42) / 0.51) + 0.005
			for i in 7:
				var a := TAU * float(i) / 7.0 + row * 0.45
				var dirv := Vector3(cos(a), 0.0, sin(a))
				var c := dirv * rr + Vector3(0, y, 0)
				var bas := Basis.looking_at(dirv, Vector3.UP)
				_disc(st, c, bas, 0.045, white)
		var m := smooth(st)
		_meshes["cup"] = m
		return m

	static func _disc(st: SurfaceTool, c: Vector3, bas: Basis, r: float, col: Color) -> void:
		var nrm := -bas.z
		var u := bas.x
		var v := bas.y
		var center := c + nrm * 0.006
		for i in 12:
			var a0 := TAU * float(i) / 12.0
			var a1 := TAU * float(i + 1) / 12.0
			tri(st, center + nrm * 0.004, center + (u * cos(a0) + v * sin(a0)) * r, center + (u * cos(a1) + v * sin(a1)) * r, col)

	static func mesh_pine() -> ArrayMesh:
		if _meshes.has("pine"):
			return _meshes["pine"]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		lathe(st, PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.12, 0.5), Vector2(0.0, 0.5)]), [Color("#6B4A2E")], 7)
		for i in 3:
			var y := 0.4 + i * 0.55
			var w := 0.85 - i * 0.2
			lathe(st, PackedVector2Array([Vector2(0.0, y - 0.05), Vector2(w, y), Vector2(w * 0.5, y + 0.5), Vector2(0.0, y + 0.95)]), [Color("#2E7D4A"), Color("#3C9A5A"), Color("#4DB06A")], 9)
		var m := smooth(st)
		_meshes["pine"] = m
		return m

	## Small flower: stem, five petals (tinted by the material) and a glowing centre.
	static func mesh_flower() -> ArrayMesh:
		if _meshes.has("flower"):
			return _meshes["flower"]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tube(st, PackedVector3Array([Vector3(0, 0, 0), Vector3(0.04, 0.3, 0), Vector3(0, 0.55, 0.02)]), 0.025, Color(0.35, 0.75, 0.4, 0.0), 4)
		for i in 5:
			var a := TAU * float(i) / 5.0
			sphere(st, Vector3(cos(a) * 0.1, 0.56, sin(a) * 0.1 + 0.03), Vector3(0.085, 0.03, 0.085), Color(1, 1, 1, 0.5), 8, 4)
		sphere(st, Vector3(0, 0.59, 0.03), Vector3(0.055, 0.04, 0.055), Color(1.0, 0.95, 0.6, 1.0), 8, 4)
		var m := smooth(st)
		_meshes["flower"] = m
		return m

	static func mesh_cloud() -> ArrayMesh:
		if _meshes.has("cloud"):
			return _meshes["cloud"]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var puffs := [[Vector3(-1.1, 0.0, 0), 0.75], [Vector3(-0.3, 0.35, 0.1), 1.0], [Vector3(0.6, 0.15, 0), 0.85], [Vector3(1.35, -0.1, 0), 0.6], [Vector3(0.1, -0.25, 0.3), 0.8]]
		for p in puffs:
			var rr: float = p[1]
			sphere(st, p[0], Vector3(rr, rr * 0.85, rr * 0.8), Color.WHITE, 14, 8)
		var m := smooth(st)
		_meshes["cloud"] = m
		return m

	## Rolling hill ridge: heightfield strip with world UVs. f(x) gives the ridge height.
	static func mesh_ridge(x0: float, x1: float, z_back: float, z_front: float, ground: float, heights: PackedFloat32Array) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cols := heights.size()
		var rows := 7
		for i in cols - 1:
			for j in rows:
				var p := []
				for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var ci: int = q[0]
					var rj: int = q[1]
					var u := float(rj) / rows
					var x := lerpf(x0, x1, float(ci) / (cols - 1))
					var y := lerpf(heights[ci], ground, u * u)
					var z := lerpf(z_back, z_front, u)
					p.append(Vector3(x, y, z))
				for k: int in [0, 1, 2, 0, 2, 3]:
					var v: Vector3 = p[k]
					st.set_uv(Vector2(v.x, v.z - v.y))
					st.set_color(Color.WHITE)
					st.add_vertex(v)
		st.index()
		st.generate_normals()
		st.generate_tangents()
		return st.commit()

	# ------------------------------------------------------------ build

	func build(m: String, area_size: Vector2, table_y_px: float) -> void:
		mode = m
		table_px = table_y_px
		size = area_size
		stretch = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		vp = SubViewport.new()
		vp.size = Vector2i(area_size)
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("web") else Viewport.MSAA_2X
		vp.positional_shadow_atlas_size = 0
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		world = Node3D.new()
		vp.add_child(world)
		cam = Camera3D.new()
		cam.fov = 40.0
		cam.near = 0.3
		cam.far = 200.0
		world.add_child(cam)
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = 1.0
		env.tonemap_white = 6.0
		env.glow_enabled = true
		env.glow_intensity = 0.7
		env.glow_strength = 1.0
		env.glow_bloom = 0.03
		env.glow_hdr_threshold = 1.0
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		env.adjustment_enabled = true
		env.adjustment_saturation = 1.12
		env.adjustment_contrast = 1.05
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_depth_begin = 20.0
		env.fog_depth_end = 80.0
		env.fog_depth_curve = 1.2
		env.fog_density = 0.55
		env.fog_sky_affect = 0.0
		cam.environment = env
		match m:
			"result":
				vp.transparent_bg = true
				env.background_mode = Environment.BG_CLEAR_COLOR
				env.glow_enabled = false
				env.fog_enabled = false
				env.ambient_light_color = Color("#b0a8e0")
				env.ambient_light_energy = 0.7
				cam_base = Vector3(0, 0, 14)
				cam_look = Vector3.ZERO
				_light(Vector3(-4, 6, 9), Color("#fff2dc"), 1.4, false)
				_light(Vector3(5, 2, -8), Color("#c8b0ff"), 1.0, false)
			"night":
				_build_night(env)
			"day":
				_build_day(env)
			_:
				_build_party(env)
		cam.position = cam_base
		cam.look_at(cam_look)

	func _light(dir_from: Vector3, col: Color, energy: float, shadows: bool) -> DirectionalLight3D:
		var l := DirectionalLight3D.new()
		l.light_color = col
		l.light_energy = energy
		l.shadow_enabled = shadows
		if shadows:
			l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			l.directional_shadow_max_distance = 40.0
			l.shadow_blur = 1.6
			l.shadow_bias = 0.04
			l.shadow_normal_bias = 1.2
		world.add_child(l)
		l.look_at_from_position(dir_from, Vector3.ZERO, Vector3.UP)
		return l

	func _backdrop(z: float, w: float, h: float, cy: float, top: Color, mid: Color, bottom: Color) -> ShaderMaterial:
		var q := QuadMesh.new()
		q.size = Vector2(w, h)
		var mat := ShaderMaterial.new()
		mat.shader = shader("sky")
		mat.set_shader_parameter("top_col", top)
		mat.set_shader_parameter("mid_col", mid)
		mat.set_shader_parameter("bottom_col", bottom)
		mi(q, mat, world, Vector3(0, cy, z), false)
		return mat

	static func _heights(n: int, base: float, amp: float, seed_v: float, freq: float = 1.0) -> PackedFloat32Array:
		var hs := PackedFloat32Array()
		for i in n:
			var x := float(i) / (n - 1)
			hs.append(base + amp * (0.55 * sin(x * 5.0 * freq + seed_v) + 0.3 * sin(x * 11.0 * freq + seed_v * 2.3) + 0.15 * sin(x * 23.0 * freq + seed_v * 4.1)))
		return hs

	static func _h_at(hs: PackedFloat32Array, x0: float, x1: float, x: float) -> float:
		var f := clampf((x - x0) / (x1 - x0), 0.0, 1.0) * (hs.size() - 1)
		var i := mini(int(f), hs.size() - 2)
		return lerpf(hs[i], hs[i + 1], f - i)

	func _build_night(env: Environment) -> void:
		cam_base = Vector3(0, 0.5, 14.0)
		cam_look = Vector3(0, 0.2, 0)
		plane_depth = 14.0
		env.background_color = Color("#141a4a")
		env.ambient_light_color = Color("#4a4f9a")
		env.ambient_light_energy = 0.65
		env.fog_light_color = Color("#3a3780")
		var sky := _backdrop(-70.0, 230.0, 80.0, 10.0, Color("#0b1240"), Color("#2a2a7a"), Color("#7a4aa8"))
		sky.set_shader_parameter("stars", 1.0)
		_light(Vector3(4, 7, 9), Color("#c9d4ff"), 1.25, true)
		_light(Vector3(-6, 2, -8), Color("#c08cff"), 1.1, false)
		# moon: rock detail, glowing
		var moon := SphereMesh.new()
		moon.radius = 3.2
		moon.height = 6.4
		moon.radial_segments = 32
		moon.rings = 16
		mi(moon, tex("rock", Color("#ffeec4"), 0.7, 0.5, 0.55, 1.3), world, Vector3(19, 14, -48), false)
		var halo := QuadMesh.new()
		halo.size = Vector2(26, 26)
		var hm := ShaderMaterial.new()
		hm.shader = shader("pool")
		hm.set_shader_parameter("col", Color("#ffe9b0"))
		hm.set_shader_parameter("strength", 0.35)
		mi(halo, hm, world, Vector3(19, 14, -49), false)
		# three hill layers + foreground meadow
		var layers := [[-40.0, -30.0, -6.5, 3.2, Color("#2b2d6b"), 0.3, 1.0], [-24.0, -16.0, -5.6, 2.2, Color("#2f4a7a"), 1.7, 1.4], [-11.0, -5.0, -5.2, 1.3, Color("#1f4a56"), 3.1, 1.9]]
		var trees := mesh_pine()
		for L in layers:
			var zb: float = L[0]
			var zf: float = L[1]
			var hs := _heights(48, float(L[2]) + 3.4, float(L[3]), float(L[5]), float(L[6]))
			var w := absf(zb) * 1.25 + 14.0
			mi(mesh_ridge(-w, w, zb, zf, -9.0, hs), tex("grass", L[4], 0.18, 0.8, 0.9), world, Vector3.ZERO, false)
			if zb > -30.0:
				var rng := RandomNumberGenerator.new()
				rng.seed = int(absf(zb) * 13.0)
				for k in 9:
					var x := rng.randf_range(-w * 0.8, w * 0.8)
					var s := rng.randf_range(0.9, 1.6) * (1.0 if zb < -20.0 else 1.2)
					var tr := mi(trees, toy(Color("#7fa0c8") if zb < -20.0 else Color("#a8c8c0"), 0.7, 0.0, 0.25), world, Vector3(x, _h_at(hs, -w, w, x) - 0.3, zb + 0.6), zb > -20.0)
					tr.scale = Vector3.ONE * s
		var hs2 := _heights(60, -4.2, 0.35, 5.0, 2.0)
		mi(mesh_ridge(-18, 18, -2.5, 6.0, -6.0, hs2), tex("grass", Color("#1f5544"), 0.3, 0.8, 0.8, 0.0, false, 1.8), world, Vector3.ZERO, false)
		# little glowing flowers on the meadow
		var fl := mesh_flower()
		var rngf := RandomNumberGenerator.new()
		rngf.seed = 3
		var fcols := [Color("#ff9ad8"), Color("#fff07a"), Color("#9ad8ff"), Color("#ffffff")]
		for i in 26:
			var x := rngf.randf_range(-11.0, 11.0)
			var z := rngf.randf_range(-1.5, 3.5)
			var u := clampf((z + 2.5) / 8.5, 0.0, 1.0)
			var y := lerpf(_h_at(hs2, -18, 18, x), -6.0, u * u)
			var f := mi(fl, toy(fcols[i % fcols.size()], 0.5, 1.2, 0.3, 0.5, 0.0, 0.0), world, Vector3(x, y - 0.05, z), false)
			f.scale = Vector3.ONE * rngf.randf_range(0.7, 1.1)
			f.rotation.y = rngf.randf() * TAU
		# fireflies
		var ff := SphereMesh.new()
		ff.radius = 0.06
		ff.height = 0.12
		ff.radial_segments = 8
		ff.rings = 4
		var fmat := toy(Color("#fff59a"), 0.5, 6.0, 0.0)
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 11
		for i in 14:
			var f := mi(ff, fmat, world, Vector3.ZERO, false)
			var home := Vector3(rng2.randf_range(-9, 9), rng2.randf_range(-3.6, -1.0), rng2.randf_range(-6, 3))
			anims.append({"n": f, "k": "fly", "home": home, "ph": rng2.randf() * TAU})

	func _build_day(env: Environment) -> void:
		cam_base = Vector3(0, 0.5, 14.0)
		cam_look = Vector3(0, 0.2, 0)
		plane_depth = 14.0
		env.background_color = Color("#7cc4f5")
		env.tonemap_exposure = 0.92
		env.ambient_light_color = Color("#a9c9ef")
		env.ambient_light_energy = 0.75
		env.fog_light_color = Color("#bfe2ff")
		env.fog_density = 0.45
		var sky := _backdrop(-70.0, 230.0, 80.0, 10.0, Color("#3d9be9"), Color("#86c8f6"), Color("#e2f3ff"))
		sky.set_shader_parameter("sun_pos", Vector2(0.27, 0.22))
		sky.set_shader_parameter("sun_col", Color("#fff1b8"))
		_light(Vector3(-5, 8, 9), Color("#fff1dc"), 1.45, true)
		_light(Vector3(6, 3, -8), Color("#dff0ff"), 0.8, false)
		# far hills
		var hsf := _heights(48, -2.2, 1.6, 2.0, 1.2)
		mi(mesh_ridge(-60, 60, -42, -34, -9.0, hsf), tex("grass", Color("#7cc48a"), 0.12, 0.6, 0.8), world, Vector3.ZERO, false)
		# ferris wheel (turns slowly)
		var wheel := Node3D.new()
		wheel.position = Vector3(-15, 2.5, -24)
		world.add_child(wheel)
		var torus := TorusMesh.new()
		torus.inner_radius = 5.6
		torus.outer_radius = 6.0
		torus.rings = 48
		torus.ring_segments = 8
		var rim := mi(torus, toy(Color("#f4f0ff"), 0.4, 0.0, 0.3), wheel, Vector3.ZERO, false)
		rim.rotation.x = PI * 0.5
		var spin := Node3D.new()
		wheel.add_child(spin)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cab_cols := [Color("#E8473A"), Color("#3E7FE0"), Color("#FFD23A"), Color("#3DBA5A"), Color("#8E54D8"), Color("#F39A1E"), Color("#FF6FB5"), Color("#3E7FE0")]
		for i in 8:
			var a := TAU * float(i) / 8.0
			tube(st, PackedVector3Array([Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 5.8]), 0.07, Color("#e8e4f8"), 5)
		var spokes := smooth(st)
		mi(spokes, toy(Color.WHITE, 0.5, 0.0, 0.2), spin, Vector3.ZERO, false)
		var hub := SphereMesh.new()
		hub.radius = 0.5
		hub.height = 1.0
		mi(hub, toy(Color("#E8473A"), 0.4), wheel, Vector3.ZERO, false)
		var cab := BoxMesh.new()
		cab.size = Vector3(1.0, 0.9, 0.8)
		var cabins: Array = []
		for i in 8:
			var a := TAU * float(i) / 8.0
			var c := mi(cab, StandardMaterial3D.new(), spin, Vector3(cos(a), sin(a), 0) * 6.0, false)
			var sm := c.material_override as StandardMaterial3D
			sm.albedo_color = cab_cols[i]
			sm.roughness = 0.5
			sm.rim_enabled = true
			sm.rim = 0.3
			cabins.append(c)
		# legs
		var lst := SurfaceTool.new()
		lst.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sx: float in [-1.0, 1.0]:
			tube(lst, PackedVector3Array([Vector3(0, 0, 0.3), Vector3(sx * 3.4, -8.5, 0.6)]), 0.18, Color("#d8d2ee"), 6)
		mi(smooth(lst), toy(Color.WHITE, 0.5), wheel, Vector3.ZERO, false)
		anims.append({"n": spin, "k": "wheel", "cabins": cabins})
		# striped tents
		for tdef in [[Vector3(13, -3.5, -18), 1.0, Color("#E8473A")], [Vector3(20, -3.6, -26), 0.9, Color("#3E7FE0")], [Vector3(-4, -3.4, -30), 0.8, Color("#8E54D8")]]:
			_tent(tdef[0], tdef[1], tdef[2])
		# clouds
		var cm := mesh_cloud()
		var cmat := toy(Color.WHITE, 0.9, 0.35, 0.5, 0.2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in 6:
			var c := mi(cm, cmat, world, Vector3(rng.randf_range(-40, 40), rng.randf_range(9, 15), rng.randf_range(-52, -40)), false)
			c.scale = Vector3.ONE * rng.randf_range(2.0, 3.2)
			anims.append({"n": c, "k": "cloud", "speed": rng.randf_range(0.4, 0.8)})
		# fence + meadow
		var fst := SurfaceTool.new()
		fst.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 33:
			var x := -16.0 + i * 1.0
			box_uv(fst, Vector3(x, -3.0, -4.0), Vector3(0.45, 1.6, 0.12))
			# pointy top
		box_uv(fst, Vector3(0, -2.65, -4.08), Vector3(33.0, 0.22, 0.08))
		box_uv(fst, Vector3(0, -3.35, -4.08), Vector3(33.0, 0.22, 0.08))
		fst.generate_tangents()
		mi(fst.commit(), tex("planks", Color("#fff6ea"), 0.9, 0.7, 0.6), world, Vector3.ZERO, true)
		var hsm := _heights(60, -3.7, 0.3, 1.0, 1.6)
		mi(mesh_ridge(-24, 24, -9.0, 6.0, -5.5, hsm), tex("grass", Color("#55b44a"), 0.3, 1.0, 1.0), world, Vector3.ZERO, false)
		# bunting across the top
		_bunting(Vector3(-12, 6.6, -3.0), Vector3(12, 6.6, -3.0), 1.2, 17)
		_bunting(Vector3(-15, 6.2, -9.0), Vector3(15, 6.4, -9.0), 1.8, 19)

	func _tent(pos: Vector3, s: float, c: Color) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var seg := 16
		for i in seg:
			var u0 := TAU * float(i) / seg
			var u1 := TAU * float(i + 1) / seg
			var col := c if i % 2 == 0 else Color("#FFF8EE")
			var r0 := 2.6
			var b0 := Vector3(cos(u0) * r0, 0, sin(u0) * r0)
			var b1 := Vector3(cos(u1) * r0, 0, sin(u1) * r0)
			quad(st, b0, b1, b1 + Vector3(0, 2.4, 0), b0 + Vector3(0, 2.4, 0), col)
			var e0 := Vector3(cos(u0) * 3.0, 2.3, sin(u0) * 3.0)
			var e1 := Vector3(cos(u1) * 3.0, 2.3, sin(u1) * 3.0)
			tri(st, e0, e1, Vector3(0, 4.6, 0), col)
		var m := smooth(st)
		var n := mi(m, toy(Color.WHITE, 0.6, 0.0, 0.25), world, pos, false)
		n.scale = Vector3.ONE * s
		var fl := SurfaceTool.new()
		fl.begin(Mesh.PRIMITIVE_TRIANGLES)
		tube(fl, PackedVector3Array([Vector3(0, 4.5, 0), Vector3(0, 5.6, 0)]), 0.05, Color("#dddddd"), 4)
		tri(fl, Vector3(0, 5.6, 0), Vector3(1.0, 5.35, 0), Vector3(0, 5.1, 0), Color("#FFD23A"))
		mi(smooth(fl), toy(Color.WHITE, 0.6, 0.0, 0.2, 0.5, 0.0), n, Vector3.ZERO, false)

	func _bunting(a: Vector3, b: Vector3, sag: float, count: int) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := PackedVector3Array()
		for i in 25:
			var t2 := float(i) / 24.0
			pts.append(a.lerp(b, t2) - Vector3(0, sag * 4.0 * t2 * (1.0 - t2), 0))
		tube(st, pts, 0.03, Color("#f4f0e6"), 4)
		var cols := [Color("#E8473A"), Color("#FFD23A"), Color("#3E7FE0"), Color("#3DBA5A"), Color("#FF6FB5"), Color("#8E54D8"), Color("#F39A1E")]
		for i in count:
			var t0 := (float(i) + 0.15) / count
			var t1 := (float(i) + 0.85) / count
			var p0 := a.lerp(b, t0) - Vector3(0, sag * 4.0 * t0 * (1.0 - t0), 0)
			var p1 := a.lerp(b, t1) - Vector3(0, sag * 4.0 * t1 * (1.0 - t1), 0)
			var tip := (p0 + p1) * 0.5 + Vector3(0, -0.85, 0.05)
			var col: Color = cols[i % cols.size()]
			tri(st, p0, p1, tip, col)
		mi(smooth(st), tex("fabric", Color.WHITE, 1.0, 0.6, 0.6, 0.0, true), world, Vector3.ZERO, false)

	func _build_party(env: Environment) -> void:
		cam_base = Vector3(0, 7.6, 15.0)
		cam_look = Vector3(0, 0.6, 0)
		cam.fov = 31.0
		env.background_color = Color("#3a2a7a")
		env.ambient_light_color = Color("#9c8cc4")
		env.ambient_light_energy = 0.6
		env.fog_enabled = false
		var wall := _backdrop(-14.0, 90.0, 40.0, 6.0, Color("#2a1f6e"), Color("#5a3aa8"), Color("#b25ab8"))
		wall.set_shader_parameter("bokeh", 0.6)
		_light(Vector3(3, 10, 7), Color("#fff0dc"), 1.3, true)
		_light(Vector3(-5, 4, -9), Color("#ffb0e0"), 0.8, false)
		# table with plank top and a chunky front edge
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		box_uv(st, Vector3(0, -0.35, -1.0), Vector3(30.0, 0.7, 13.0))
		st.generate_tangents()
		mi(st.commit(), tex("planks", Color("#c7854c"), 0.3, 1.0, 1.1), world, Vector3.ZERO, false)
		var st2 := SurfaceTool.new()
		st2.begin(Mesh.PRIMITIVE_TRIANGLES)
		box_uv(st2, Vector3(0, -0.9, 5.6), Vector3(30.2, 1.2, 0.5))
		st2.generate_tangents()
		mi(st2.commit(), tex("planks", Color("#9c5a2c"), 0.5, 1.0, 1.0), world, Vector3.ZERO, false)
		# warm pool of light on the table
		var pool := PlaneMesh.new()
		pool.size = Vector2(17, 8)
		var pm := ShaderMaterial.new()
		pm.shader = shader("pool")
		pm.set_shader_parameter("col", Color("#ffd8a0"))
		pm.set_shader_parameter("strength", 0.12)
		mi(pool, pm, world, Vector3(0, 0.01, 0.2), false)
		# velvet curtains at the sides and a valance on top
		for sx: float in [-1.0, 1.0]:
			var cst := SurfaceTool.new()
			cst.begin(Mesh.PRIMITIVE_TRIANGLES)
			var cols := 28
			var rows := 6
			for i in cols:
				for j in rows:
					var q := []
					for d in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
						var u := float(d[0]) / cols
						var v := float(d[1]) / rows
						var x := sx * (8.0 + u * 6.0)
						var y := 11.0 - v * 13.0
						var z := -5.0 + sin(u * TAU * 4.0) * 0.35 + v * 0.6
						q.append(Vector3(x, y, z))
					for k: int in [0, 1, 2, 0, 2, 3]:
						var vv: Vector3 = q[k]
						cst.set_uv(Vector2(vv.x * 0.5, -vv.y * 0.5))
						cst.add_vertex(vv)
			cst.index()
			cst.generate_normals()
			cst.generate_tangents()
			mi(cst.commit(), tex("fabric", Color("#a51c36"), 0.22, 0.5, 0.25), world, Vector3.ZERO, false)
		var vst := SurfaceTool.new()
		vst.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 40:
			for j in 2:
				var q := []
				for d in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var u := float(d[0]) / 40.0
					var v := float(d[1]) / 2.0
					var x := -16.0 + u * 32.0
					var y := 9.6 - v * (1.6 + 0.5 * absf(sin(u * PI * 9.0)))
					var z := -4.6 + sin(u * TAU * 9.0) * 0.2
					q.append(Vector3(x, y, z))
				for k: int in [0, 1, 2, 0, 2, 3]:
					var vv: Vector3 = q[k]
					vst.set_uv(Vector2(vv.x * 0.5, -vv.y * 0.5))
					vst.add_vertex(vv)
		vst.index()
		vst.generate_normals()
		vst.generate_tangents()
		mi(vst.commit(), tex("fabric", Color("#b72540"), 0.22, 0.5, 0.25), world, Vector3.ZERO, false)
		_bunting(Vector3(-9, 8.2, -4.2), Vector3(9, 8.2, -4.2), 1.3, 13)

	# ------------------------------------------------------------ binding 2D <-> 3D

	## Give a 2D Gfx a 3D twin. how: "plane" (faces the camera) or "table" (stands on the table).
	func bind(g: Gfx, how: String) -> void:
		var pivot := Node3D.new()
		world.add_child(pivot)
		var mat: ShaderMaterial = null
		var unit := 1.0
		var anchor := 0.0
		var extra: Node3D = null
		match g.kind:
			"star":
				mat = (toy(Color.WHITE, 0.28, 0.12, 0.45, 0.7, 0.0, 0.7)).duplicate() as ShaderMaterial
				mi(mesh_star(), mat, pivot, Vector3.ZERO, mode != "night")
				if how == "table":
					unit = 1.3
			"balloon":
				mat = (toy(g.col, 0.18, 0.0, 0.3, 0.7, 0.0, 1.3)).duplicate() as ShaderMaterial
				mi(mesh_balloon(), mat, pivot)
				var sp := Node3D.new()
				sp.position = Vector3(0, -1.16, 0)
				pivot.add_child(sp)
				mi(mesh_string(), toy(Color.WHITE, 0.8, 0.0, 0.2), sp, Vector3.ZERO, true)
				extra = sp
			"cup":
				mat = (toy(Color.WHITE, 0.25, 0.0, 0.25, 0.7, 0.0, 0.7)).duplicate() as ShaderMaterial
				unit = 2.0
				if how == "table":
					unit = 1.62
					anchor = g.r
					mi(mesh_cup(), mat, pivot)
				else:
					mi(mesh_cup(), mat, pivot, Vector3(0, -0.5, 0))
		g.use3d = true
		g.queue_redraw()
		binds.append({"g": g, "n": pivot, "how": how, "mat": mat, "unit": unit, "anchor": anchor, "extra": extra, "ph": randf() * TAU})

	func _table_hit(px: Vector2) -> Vector3:
		var o := cam.project_ray_origin(px)
		var d := cam.project_ray_normal(px)
		if absf(d.y) < 0.0001:
			return o
		return o + d * (-o.y / d.y)

	func sync(dt: float, area: Control) -> void:
		t += dt
		cam.position = cam_base + Vector3(sin(t * 0.31) * 0.18, sin(t * 0.23) * 0.08, 0)
		cam.look_at(cam_look)
		var vh := float(vp.size.y)
		var tanh := tan(deg_to_rad(cam.fov * 0.5))
		var inv := area.get_global_transform().affine_inverse()
		var cb := cam.global_transform.basis
		var pitch := asin(clampf(-cb.z.y, -1.0, 1.0))
		for i in range(binds.size() - 1, -1, -1):
			var b: Dictionary = binds[i]
			var node: Node3D = b["n"]
			if not is_instance_valid(b["g"]):
				node.queue_free()
				binds.remove_at(i)
				continue
			var g: Gfx = b["g"]
			var vis := g.is_visible_in_tree() and g.modulate.a > (0.9 if g.kind == "balloon" else 0.05)
			node.visible = vis
			if not vis:
				continue
			var p: Vector2 = inv * g.global_position
			var s2 := g.scale * clampf(g.modulate.a * 1.3, 0.0, 1.0)
			var unit: float = b["unit"]
			var roll := Basis(Vector3(0, 0, 1), -g.rotation)
			if b["how"] != "table":
				var dep := plane_depth if b["how"] == "plane" else 9.0
				var w := cam.project_position(p, dep)
				var k := 2.0 * dep * tanh / vh
				var sz := g.r * k * unit
				var yaw := Basis.IDENTITY
				if g.kind == "star":
					yaw = Basis(Vector3.UP, sin(t * 1.7 + float(b["ph"])) * 0.32)
				node.global_transform = Transform3D((cb * roll * yaw).scaled(Vector3(s2.x, s2.y, (s2.x + s2.y) * 0.5) * sz), w)
			else:
				var anchor_px := p + Vector2(0, float(b["anchor"]))
				var hit := _table_hit(Vector2(anchor_px.x, table_px))
				var k := 2.0 * cam.global_position.distance_to(hit) * tanh / vh
				var pos := hit + Vector3(0, (table_px - anchor_px.y) * k / cos(pitch * 0.5), g.depth * 1.4)
				var sz := g.r * k * unit
				var tilt := Basis.IDENTITY
				if g.kind == "star":
					tilt = Basis(Vector3.RIGHT, pitch * 0.55) * Basis(Vector3.UP, sin(t * 1.3) * 0.25)
				node.global_transform = Transform3D((roll * tilt).scaled(Vector3(s2.x, s2.y, (s2.x + s2.y) * 0.5) * sz), pos)
			var mat: ShaderMaterial = b["mat"]
			if mat != null and g.kind == "star":
				mat.set_shader_parameter("glow", g.glow * 1.6)
			var ex: Node3D = b["extra"]
			if ex != null:
				ex.rotation.z = sin(t * 2.1 + float(b["ph"])) * 0.16
				ex.rotation.x = sin(t * 1.5 + float(b["ph"])) * 0.1
		for a: Dictionary in anims:
			var n: Node3D = a["n"]
			match a["k"]:
				"fly":
					var h: Vector3 = a["home"]
					var ph: float = a["ph"]
					n.position = h + Vector3(sin(t * 0.5 + ph) * 1.2, sin(t * 0.8 + ph * 2.0) * 0.5, cos(t * 0.4 + ph) * 0.8)
					n.scale = Vector3.ONE * (0.6 + 0.6 * (0.5 + 0.5 * sin(t * 3.0 + ph * 5.0)))
				"wheel":
					n.rotation.z = t * 0.12
					for c: Node3D in a["cabins"]:
						c.rotation.z = -n.rotation.z
				"cloud":
					n.position.x += dt * float(a["speed"])
					if n.position.x > 48.0:
						n.position.x = -48.0
