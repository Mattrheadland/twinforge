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

# Optional grounding (a film opts in with set_ground; off by default, so other films are as before):
# `ground` maps a world point to the height of the solid surface there (-INF: leave the toy alone).
# Each frame the toy is lifted just enough that no part of its posed body is under that surface:
# its feet sit on a raised mat instead of inside it, and a toy that tips over (spin_x / spin_z,
# a lean) flops onto the floor round its own body instead of swinging through it.
var ground := Callable()
var lift := 0.0            # how far the grounding lifted the toy this frame (read-only)
var _hull := PackedVector3Array()   # a few support points of the toy's body, in the Fighter's space
var _posed_hold := 0.0     # seconds more to ground by the posed body (just after a tip-over)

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

## Turn grounding on: `fn(point: Vector3) -> float` is the surface height under a world point
## (-INF where the toy should be left as it is: inside the box, on the bed).
func set_ground(fn: Callable) -> void:
	ground = fn
	_hull = body_hull(f)
	_apply_position()

## Support points of a toy's body in its Fighter's space: for a rigged toy the vertices furthest
## out along 42 directions (a fine sample of its mesh at rest); for a code-built toy the corners
## of its body box. Cached per model, so twins of a toy share one hull.
static var _hulls := {}
static func body_hull(fi: Fighter) -> PackedVector3Array:
	var out := PackedVector3Array()
	if fi == null or fi.mesh == null or fi.mesh.mesh == null:
		return out
	if fi is ProcFighter:
		var bb: AABB = fi.mesh.get_aabb()
		for c in 8:
			out.append(fi.mesh.transform * bb.get_endpoint(c))
		return out
	var key := str(fi.mesh.mesh.get_rid().get_id())
	if _hulls.has(key):
		return _hulls[key]
	var rel := fi.global_transform.affine_inverse() * fi.mesh.global_transform
	var vs: PackedVector3Array = fi.mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var dirs: Array = []
	var gr := (1.0 + sqrt(5.0)) * 0.5
	for i in 42:   # a Fibonacci sphere of directions, a few more near the bottom
		var y := 1.0 - 2.0 * (float(i) + 0.5) / 42.0
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		var a := TAU * float(i) / gr
		dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
	var best: Array = []
	var bd: Array = []
	for d in dirs:
		best.append(Vector3.ZERO)
		bd.append(-INF)
	var step := maxi(1, vs.size() / 4000)
	var lowest := Vector3(0, INF, 0)
	for i in range(0, vs.size(), step):
		var v: Vector3 = rel * vs[i]
		if v.y < lowest.y:
			lowest = v
		for j in dirs.size():
			var dd: float = v.dot(dirs[j])
			if dd > bd[j]:
				bd[j] = dd
				best[j] = v
	for v in best:
		if not out.has(v):
			out.append(v)
	if lowest.y < INF:
		out.append(lowest)
	_hulls[key] = out
	return out

## A rigged toy's body as it is posed now, in world space: a sample of its skinned vertices,
## each carried by its heaviest bone (empty for a code-built toy). The sample is picked once
## per model.
static var _skin_sets := {}
func _posed_points() -> PackedVector3Array:
	var out := PackedVector3Array()
	var mi: MeshInstance3D = f.mesh
	var sk: Skeleton3D = f.skel
	if f is ProcFighter or mi == null or mi.mesh == null or sk == null or mi.skin == null:
		return out
	var key := str(mi.mesh.get_rid().get_id())
	if not _skin_sets.has(key):
		var sv := PackedVector3Array()
		var sb := PackedInt32Array()
		var arrs: Array = mi.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var bones = arrs[Mesh.ARRAY_BONES]
		var wts = arrs[Mesh.ARRAY_WEIGHTS]
		if bones != null and wts != null and not vs.is_empty():
			var per: int = bones.size() / vs.size()
			for i in range(0, vs.size(), maxi(1, vs.size() / 1200)):
				var bw := -1.0
				var bb := 0
				for j in per:
					if wts[i * per + j] > bw:
						bw = wts[i * per + j]
						bb = bones[i * per + j]
				sv.append(vs[i])
				sb.append(bb)
		_skin_sets[key] = [sv, sb]
	var sv: PackedVector3Array = _skin_sets[key][0]
	var sb: PackedInt32Array = _skin_sets[key][1]
	if sv.is_empty():
		return out
	var skin: Skin = mi.skin
	var sg := sk.global_transform
	var mats: Array[Transform3D] = []
	for b in skin.get_bind_count():
		var bi := skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(skin.get_bind_name(b))
		mats.append(sg * sk.get_bone_global_pose(maxi(0, bi)) * skin.get_bind_pose(b))
	out.resize(sv.size())
	for i in sv.size():
		out[i] = mats[mini(sb[i], mats.size() - 1)] * sv[i]
	return out

## How far to lift the pivot so the posed body clears the surface (0 if it already does); also
## puts the soft contact blob on that surface.
func _ground_lift() -> float:
	if not ground.is_valid() or f == null or _hull.is_empty() or not visible:
		return 0.0
	var par := get_parent() as Node3D
	var m := (par.global_transform if par else Transform3D.IDENTITY) * transform * f.transform
	var pts := PackedVector3Array()
	pts.resize(_hull.size())
	var low := INF
	for i in _hull.size():
		pts[i] = m * _hull[i]
		low = minf(low, pts[i].y)
	# tipped over (a flop, a tumble) and near the ground, a rigged toy's posed limbs, not its
	# rest shape, decide what touches it (in the air, as in 27's flips, there's nothing to do)
	# (and for a moment after, while it gets up out of the pose it fell in)
	if absf(spin_x) > 0.15 or absf(spin_z) > 0.15:
		_posed_hold = 0.8
	if _posed_hold > 0.0:
		var s0: float = ground.call(m.origin)
		if s0 != -INF and low < s0 + 0.35:
			var pp := _posed_points()
			if not pp.is_empty():
				pts = pp
				low = INF
				for q in pts:
					low = minf(low, q.y)
	var piv := m.origin
	var surf: float = ground.call(piv)
	var need := 0.0
	var found := surf != -INF
	if found:
		need = surf + 0.003 - low
	# every low point of the body against the surface right under it (a foot or a tail over a
	# raised marker, the mat's edge or the rim while the toy's pivot is beside it)
	var near := 0.12 if pts.size() < 100 else 0.05
	for q in pts:
		if q.y > low + near:
			continue
		var s2: float = ground.call(q)
		if s2 != -INF:
			need = maxf(need, s2 + 0.003 - q.y)
			found = true
	if not found:
		return 0.0
	if f.blob and surf != -INF:
		f.blob.global_position.y = surf + 0.025
	return maxf(0.0, need)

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
	_posed_hold = maxf(0.0, _posed_hold - dt)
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
	_apply_position(false)   # (grounded toys are lifted once the pose is in, below)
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
	if ground.is_valid():
		_apply_position()

func _apply_position(grounded := true) -> void:
	var fwd := Vector3(cos(yaw), 0.0, -sin(yaw))
	if walk_anim:
		# the Fighter adds the odometer along its facing; the pivot takes it back off
		position = at - fwd * _odo
	else:
		position = at
	if grounded and ground.is_valid():
		# the turn as it is now (a cut's place() comes between frames; the lift needs the pose
		# the frame will draw, not last frame's tumble)
		rotation = Vector3(spin_x, yaw, spin_z)
		lift = _ground_lift()
		position.y += lift
