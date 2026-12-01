## Pip, the last spark of the Forge Star: a little living star with a face, drawn in code
## (no model, no texture). Bobs, blinks, glows and talks. Used on story cards and the
## Gloom Zoo. Set `talking` while Pip's line plays and the mouth moves.
class_name Pip
extends Control

const CORE := Color("#FFF4B8")
const GOLD := Color("#FFC640")
const EDGE := Color("#FF9A1F")
const GLOW := Color(1.0, 0.82, 0.3, 0.22)

var talking := false
var face := true        # false: just the glowing Forge Star (the storyteller's mark)
var mood := "happy"     # happy | wow
var _t := 0.0
var _blink := 0.0
var _next_blink := 2.0
var _sparks: Array = []   # {a, r, life, spd}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(220, 220)

func _ready() -> void:
	set_process(true)

func _process(dt: float) -> void:
	_t += dt
	_next_blink -= dt
	if _next_blink <= 0.0:
		_blink = 0.14
		_next_blink = randf_range(2.2, 4.2)
	_blink = maxf(0.0, _blink - dt)
	if randf() < dt * 6.0:
		_sparks.append({"a": randf() * TAU, "r": 0.55, "life": 1.0, "spd": randf_range(0.5, 0.9)})
	for s in _sparks:
		s.life -= dt * 1.4
		s.r += dt * s.spd
	_sparks = _sparks.filter(func(s): return s.life > 0.0)
	queue_redraw()

func _star(c: Vector2, r_out: float, r_in: float, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := rot - PI / 2 + TAU * i / 10.0
		# soft points: the inner radius breathes a little so Pip looks alive
		var rr := r_out if i % 2 == 0 else r_in
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts

func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5 + Vector2(0, sin(_t * 2.2) * s * 0.035)
	var r := s * 0.36
	var rot := sin(_t * 1.3) * 0.08
	# glow halo, a few soft rings
	for i in 4:
		draw_circle(c, r * (1.25 + i * 0.16), Color(GLOW.r, GLOW.g, GLOW.b, GLOW.a * (1.0 - i * 0.22)))
	for sp in _sparks:
		var p: Vector2 = c + Vector2(cos(sp.a), sin(sp.a)) * r * float(sp.r) * 2.0
		draw_circle(p, s * 0.018 * float(sp.life), Color(1.0, 0.95, 0.6, float(sp.life)))
	var breathe := 1.0 + sin(_t * 3.0) * 0.03
	var body := _star(c, r * breathe, r * 0.56 * breathe, rot)
	draw_colored_polygon(body, GOLD)
	draw_colored_polygon(_star(c + Vector2(-r * 0.06, -r * 0.08), r * 0.78, r * 0.44, rot), CORE)
	var line := body.duplicate()
	line.append(body[0])
	draw_polyline(line, EDGE, maxf(3.0, s * 0.02), true)
	if not face:
		return
	# face
	var eye_y := c.y - r * 0.08
	var eye_dx := r * 0.24
	var eye_h := r * (0.02 if _blink > 0.0 else 0.15)
	for sx in [-1.0, 1.0]:
		var e := Vector2(c.x + sx * eye_dx, eye_y)
		draw_set_transform(e, 0.0, Vector2(1.0, eye_h / (r * 0.11)))
		draw_circle(Vector2.ZERO, r * 0.11, Color("#3A2340"))
		draw_set_transform(Vector2.ZERO)
		if _blink <= 0.0:
			draw_circle(e + Vector2(-r * 0.035, -r * 0.05), r * 0.04, Color.WHITE)
	# cheeks
	for sx in [-1.0, 1.0]:
		draw_circle(Vector2(c.x + sx * r * 0.42, c.y + r * 0.12), r * 0.09, Color(1.0, 0.55, 0.45, 0.55))
	# mouth: a smile, opening and closing while Pip talks
	var open := 0.0
	if talking:
		open = 0.5 + 0.5 * sin(_t * 17.0)
	if mood == "wow":
		open = maxf(open, 0.8)
	var m := Vector2(c.x, c.y + r * 0.2)
	if open > 0.08:
		draw_set_transform(m, 0.0, Vector2(1.0, 0.35 + open * 0.75))
		draw_circle(Vector2.ZERO, r * 0.14, Color("#7A2E3A"))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_arc(m + Vector2(0, -r * 0.08), r * 0.17, 0.35, PI - 0.35, 16, Color("#3A2340"), maxf(3.0, s * 0.018), true)
