## One toy in a cutscene: the game's own Fighter (rigged toy, or the code-built Hunter),
## wrapped in a pivot that a shot can place, walk, hop, turn and tumble, while the
## Fighter's springs, idle life and hop-steps do the acting underneath.
##
## Everything a shot asks for is a property a Tween can drive (at, yaw, hop_y, the
## pose values), so a shot is just tweens and callbacks on actors.
extends Node3D

var id := ""
var f: Fighter
var size := 1.0
var proc := false
var walk_anim := true      # moving `at` turns into hop-steps (rigged toys)

# where the toy stands (feet), and which way it faces (radians, +X of the toy = forward)
var at := Vector3.ZERO
var yaw := 0.0
var hop_y := 0.0           # extra height on top of `at` (hops, leaps)
var spin_x := 0.0          # tumbles (radians), round the toy's own axes
var spin_z := 0.0
var shrink := 1.0          # vanish into a portal

# pose targets, eased into the Fighter each frame (0 = rest)
var p_lean := 0.0
var p_squash := 0.0
var p_jaw := 0.0
var p_head := 0.0
var p_arm_f := 0.0
var p_arm_b := 0.0
var p_arm_out := 0.0
var p_twist := 0.0
var p_tail := 0.0
var p_look := 0.0
var p_excite := 0.0
var p_tremble := 0.0
var p_dizzy := 0.0
var talking := 0.0         # 0..1: jaw flaps (a line is being said)
var laughing := 0.0        # 0..1: shoulders shake, jaw open, little bounces

var _odo := 0.0
var _prev_at := Vector3.ZERO
var _t := 0.0
var _bob_ph := 0.0

static func make(toy_id: String, sz: float, blob_tex: Texture2D = null) -> Node3D:
	var a = load("res://cine/cine_actor.gd").new()
	a.id = toy_id
	a.size = sz
	a.f = ProcFighter.make_toy(toy_id)
	a.proc = a.f is ProcFighter
	a.walk_anim = not a.proc
	a.add_child(a.f)
	a.f.facing = 1.0
	a.f.base_x = 0.0
	if blob_tex:
		var aabb: AABB = a.f.mesh.get_aabb() if a.f.mesh else AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1.9, 1))
		a.f.add_blob(clampf(aabb.size.x * 0.55, 0.6, 1.3) * sz, blob_tex)
	return a

func height() -> float:
	var top := 1.9
	if f and f.mesh:
		top = maxf(0.5, f.mesh.get_aabb().end.y)
	return top * size

## Put the toy somewhere at once (a cut): no walk, no spring carry-over.
func place(pos: Vector3, face_yaw := INF) -> void:
	at = pos
	_prev_at = pos
	if face_yaw != INF:
		yaw = face_yaw
	hop_y = 0.0
	spin_x = 0.0
	spin_z = 0.0
	shrink = 1.0
	visible = true
	_apply_position()

static func yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.z, d.x)

func face(point: Vector3) -> void:
	yaw = yaw_to(at, point)

# ------------------------------------------------------------------ acting helpers
# Each returns the Tween, so a shot can chain or wait on it.

func walk_to(pos: Vector3, dur: float, turn := true) -> Tween:
	if turn:
		var ty := yaw_to(at, pos)
		var tw0: Tween = create_tween()
		tw0.tween_property(self, "yaw", _near(ty), minf(0.35, dur * 0.4)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var tw: Tween = create_tween()
	tw.tween_property(self, "at", pos, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw

func turn_to(target_yaw: float, dur := 0.4) -> Tween:
	var tw: Tween = create_tween()
	tw.tween_property(self, "yaw", _near(target_yaw), dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw

func turn_toward(point: Vector3, dur := 0.4) -> Tween:
	return turn_to(yaw_to(at, point), dur)

## the nearest equivalent of `y` to the current yaw, so a turn never goes the long way
func _near(y: float) -> float:
	return yaw + wrapf(y - yaw, -PI, PI)

## A hop: anticipation squash, up, land squash. `to` moves the toy as it hops.
func hop(h := 0.6, dur := 0.5, to := Vector3.INF) -> Tween:
	var tw: Tween = create_tween()
	tw.tween_property(self, "p_squash", -0.12, 0.08).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "p_squash", 0.1, 0.08)
	tw.parallel().tween_property(self, "hop_y", h, dur * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "hop_y", 0.0, dur * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "p_squash", 0.0, dur * 0.5)
	if to != Vector3.INF:
		var tm: Tween = create_tween()
		tm.tween_interval(0.16)
		tm.tween_property(self, "at", to, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw

## Set pose values and ease back to rest after `hold` seconds (-1: stay).
func pose_to(vals: Dictionary, dur := 0.3, hold := -1.0, back := 0.4) -> Tween:
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	for k in vals:
		tw.tween_property(self, k, float(vals[k]), dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if hold >= 0.0:
		for k in vals:
			tw.tween_property(self, k, 0.0, back).set_delay(dur + hold).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw

## Stop turning travel into steps (a tumble or a flight), without a jump in the pose.
func no_steps() -> void:
	walk_anim = false
	_odo = 0.0
	if f:
		f.offset.x = 0.0
		f.set("_last", Vector2(0.0, f.offset.y))
	_apply_position()

## Big happy reaction: arms up, jaw open, a bounce.
func cheer(dur := 1.0) -> void:
	pose_to({"p_arm_f": 1.2, "p_arm_b": 1.0, "p_arm_out": 0.5, "p_jaw": 0.5, "p_head": 0.25, "p_excite": 1.0}, 0.25, dur, 0.5)
	hop(0.35, 0.42)

## Laugh for a while (shake, jaw, bounces).
func laugh(dur := 1.6) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(self, "laughing", 1.0, 0.2)
	tw.tween_interval(dur)
	tw.tween_property(self, "laughing", 0.0, 0.4)

## Surprise take: a jolt up and back, head up, arms out.
func gasp(hold := 0.9) -> void:
	hop(0.22, 0.3)
	pose_to({"p_lean": -0.35, "p_head": 0.35, "p_arm_out": 0.8, "p_arm_f": 0.6, "p_arm_b": 0.5, "p_jaw": 0.6, "p_tremble": 0.25}, 0.18, hold, 0.6)

## A big leap along an arc to `to`: a crouch to wind up (anticipation), a stretch on take-off,
## the arc, then a squash on landing that overshoots and settles (follow-through). `on_land` is
## called the moment the feet touch down. Returns the tween; the whole leap takes
## `windup + dur + 0.35` seconds.
func leap_to(to: Vector3, h := 1.2, dur := 0.7, windup := 0.3, on_land := Callable()) -> Tween:
	var from := at
	var tw: Tween = create_tween()
	tw.tween_property(self, "p_squash", -0.16, windup).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "p_lean", 0.18, windup)
	tw.tween_property(self, "p_squash", 0.14, 0.08)
	tw.tween_method(func(k: float):
		var q := from.lerp(to, k)
		at = q
		hop_y = h * 4.0 * k * (1.0 - k), 0.0, 1.0, dur).set_trans(Tween.TRANS_LINEAR)
	tw.parallel().tween_property(self, "p_squash", 0.0, dur * 0.6)
	tw.parallel().tween_property(self, "p_lean", -0.1, dur)
	tw.tween_callback(func():
		at = to
		hop_y = 0.0
		if on_land.is_valid():
			on_land.call())
	tw.tween_property(self, "p_squash", -0.18, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "p_lean", 0.12, 0.07)
	tw.tween_property(self, "p_squash", 0.05, 0.14).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(self, "p_lean", 0.0, 0.2)
	tw.tween_property(self, "p_squash", 0.0, 0.14).set_trans(Tween.TRANS_SINE)
	return tw

## Heavy, deliberate steps to `to` (a machine's stride): each step lifts a little, plants with
## a jolt, and calls `on_step` as the foot lands. Returns the tween.
func stride(to: Vector3, steps: int, step_dur := 0.7, on_step := Callable()) -> Tween:
	var from := at
	var tw: Tween = create_tween()
	for i in steps:
		var a := from.lerp(to, float(i) / steps)
		var b := from.lerp(to, float(i + 1) / steps)
		tw.tween_property(self, "p_lean", 0.1, step_dur * 0.3).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_method(func(k: float):
			at = a.lerp(b, k)
			hop_y = sin(k * PI) * 0.07, 0.0, 1.0, step_dur * 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func():
			hop_y = 0.0
			if on_step.is_valid():
				on_step.call(i))
		tw.tween_property(self, "p_squash", -0.06, 0.06)
		tw.parallel().tween_property(self, "p_lean", -0.04, 0.08)
		tw.tween_property(self, "p_squash", 0.0, step_dur * 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "p_lean", 0.0, 0.3)
	return tw

## Shrink down in fear: crouch, lean away, arms up in front, head ducked, a tremble.
func cower(hold := 1.4) -> void:
	pose_to({"p_squash": -0.12, "p_lean": -0.3, "p_head": -0.3, "p_arm_f": 1.3, "p_arm_b": 1.1, "p_arm_out": 0.15, "p_jaw": 0.35}, 0.2, hold, 0.7)
	var tw: Tween = create_tween()
	tw.tween_property(self, "p_tremble", 0.55, 0.15)
	tw.tween_interval(hold)
	tw.tween_property(self, "p_tremble", 0.12, 0.6)

## Stop dead: the laugh, the bounce and any excitement drop out at once (a freeze take).
func freeze() -> void:
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "laughing", 0.0, 0.12)
	tw.tween_property(self, "p_excite", 0.0, 0.12)
	tw.tween_property(self, "p_jaw", 0.15, 0.12)
	tw.tween_property(self, "p_squash", -0.04, 0.1)

## A hit lands on the toy (the Fighter's own spring kick).
func bonk(power := 0.9) -> void:
	f.hit(power)
	f.flash = 0.6

func say(dur: float) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(self, "talking", 1.0, 0.1)
	tw.tween_interval(maxf(0.0, dur - 0.2))
	tw.tween_property(self, "talking", 0.0, 0.15)

# ------------------------------------------------------------------ per frame

func _process(dt: float) -> void:
	if f == null:
		return
	_t += dt
	# travel: a rigged toy turns distance moved along its facing into hop-steps
	var fwd := Vector3(cos(yaw), 0.0, -sin(yaw))
	var moved := Vector3(at.x - _prev_at.x, 0.0, at.z - _prev_at.z)
	_prev_at = at
	var bob := 0.0
	if walk_anim:
		_odo += moved.dot(fwd)
	elif moved.length() > 0.0001 and hop_y < 0.01:
		# the Hunter is a machine on hover-pads: a small mechanical bob while it moves
		_bob_ph += moved.length() * 5.0
		bob = absf(sin(_bob_ph)) * 0.05
	rotation = Vector3(spin_x, yaw, spin_z)
	_apply_position()
	# pose values into the Fighter
	var flap := 0.0
	if talking > 0.0:
		flap = (0.5 + 0.5 * sin(_t * 15.0 + sin(_t * 5.3) * 2.0)) * 0.35 * talking
	var lg := laughing * (0.5 + 0.5 * sin(_t * 22.0))
	f.lean = p_lean - laughing * 0.18
	f.squash = p_squash + lg * 0.05
	f.jaw = 0.08 + p_jaw + flap + laughing * 0.45
	f.head = p_head + laughing * 0.25 + lg * 0.08
	f.arm_f = p_arm_f + laughing * 0.5
	f.arm_b = p_arm_b + laughing * 0.4
	f.arm_out = p_arm_out + laughing * 0.3
	f.twist = p_twist + sin(_t * 9.0) * laughing * 0.25
	f.tail = p_tail
	f.look = p_look
	f.excite = p_excite + laughing
	f.tremble = p_tremble
	f.dizzy = p_dizzy
	f.offset = Vector3(_odo if walk_anim else 0.0, hop_y + bob + lg * 0.06, 0.0)
	f.pose(dt)
	f.scale *= size * shrink

func _apply_position() -> void:
	var fwd := Vector3(cos(yaw), 0.0, -sin(yaw))
	if walk_anim:
		# the Fighter adds the odometer along its facing; the pivot takes it back off
		position = at - fwd * _odo
	else:
		position = at
