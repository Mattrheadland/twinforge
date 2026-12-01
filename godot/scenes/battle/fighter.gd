# One TwinForge toy: loads the rigged GLB, paints it with the toy shader + ink
# line, and poses its bones every frame from simple values the director sets.
#
# Motion is all procedural and layered (nothing here changes how a toy looks):
# - a per-toy motion profile (scenes/battle/motion.gd): tempo, weight, style
# - the upper body bends at a chest bone over planted hips; the whole toy only
#   tips for the part of a lean the hips would really take
# - springs on every joint, so swings carry weight, lag and settle, and a hit
#   kicks the springs instead of snapping a pose
# - travel is read from the offset each frame, so any move across the floor
#   (walk-in, dash, recoil) becomes hop-steps with arm swing and landing squash
# - idle life: breathing in the chest, weight shifts, glances, tail/wing/fin
#   personality, all on per-toy rhythms so two toys never move in lockstep
class_name Fighter
extends Node3D

var skel: Skeleton3D
var mesh: MeshInstance3D
var mat: ShaderMaterial
var bones := {}
var facing := 1.0
var prof := {}         # TFMotion profile for this toy's model

# pose values, set by the director each frame (or by drive())
var lean := 0.0        # pitch forward (+) / back (-), radians; split between chest and hips
var squash := 0.0      # +stretch / -squash
var jaw := 0.08        # jaw open, radians
var head := 0.0        # head nod
var arm_f := 0.0
var arm_b := 0.0
var tail := 0.0
var sway := 1.0        # idle amount (0 while dashing or knocked out)
var offset := Vector3.ZERO
var tilt := 0.0        # roll for KO topple
var flash := 0.0
var hit_kick := 0.0    # quick recoil impulse
# richer drivers (all default to rest, so menus and the board get idle only)
var twist := 0.0       # chest twist (+ turns the chest toward the foe)
var arm_out := 0.0     # arms swing out to the sides (cheer, hits)
var tremble := 0.0     # charging shake
var dizzy := 0.0       # wobbling circles
var excite := 0.0      # tail wag / wing flare / fin flutter boost
var ko := 0.0          # 0 standing .. 1 down (limbs go slack)
var look := 0.0        # head turn (+ toward the camera)

var _spring := {}
var _t := 0.0
var _vx := 0.0
var _vy := 0.0
var _last := Vector2.ZERO
var _step_ph := 0.0
var _step_amt := 0.0
var _airborne := false
var _glance_t := 2.0
var _glance := 0.0
var _hit_side := 1.0
var _flash_sent := -1.0   # the flash the material last got (pose skips a repeat)

const SPRINGS := ["tail", "arm_front", "arm_back", "head", "lean", "chest", "twist", "head_yaw", "roll", "sq", "jaw", "out_f", "out_b", "wing"]

func setup(path: String, albedo: Texture2D, normal: Texture2D, emit: Texture2D, opts := {}) -> void:
	var scene: PackedScene = load(path)
	var inst := scene.instantiate()
	add_child(inst)
	skel = _find(inst, "Skeleton3D")
	mesh = _find(inst, "MeshInstance3D")
	for i in skel.get_bone_count():
		bones[skel.get_bone_name(i)] = i
	prof = TFMotion.for_model(TFMotion.model_of(path))
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/toy.gdshader")
	mat.set_shader_parameter("albedo_tex", albedo)
	mat.set_shader_parameter("normal_tex", normal)
	mat.set_shader_parameter("emit_tex", emit)
	for k in opts:
		mat.set_shader_parameter(k, opts[k])
	var ink := ShaderMaterial.new()
	ink.shader = load("res://shaders/ink.gdshader")
	ink.set_shader_parameter("width", opts.get("ink_width", 0.009))
	mat.next_pass = ink
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for b in SPRINGS:
		_spring[b] = {"x": 0.0, "v": 0.0}
	for k in POSE_KEYS:
		_home[k] = get(k)
	_home["children"] = get_children()

# Toys are kept between fights (battle.gd), so each one goes back to how it
# was first built: its starting pose, settled springs, no flash, and nothing
# left attached that a fight added.
const POSE_KEYS := ["lean", "squash", "jaw", "head", "arm_f", "arm_b", "tail", "sway", "offset", "tilt", "flash", "hit_kick",
	"twist", "arm_out", "tremble", "dizzy", "excite", "ko", "look"]
var _home := {}

func reset() -> void:
	for k in POSE_KEYS:
		set(k, _home[k])
	for b in _spring:
		_spring[b] = {"x": 0.0, "v": 0.0}
	_t = 0.0
	_vx = 0.0
	_vy = 0.0
	_last = Vector2(offset.x, offset.y)
	_step_ph = 0.0
	_step_amt = 0.0
	_airborne = false
	_glance = 0.0
	scale = Vector3.ONE
	rotation = Vector3.ZERO
	mat.set_shader_parameter("flash", 0.0)
	_flash_sent = 0.0
	var keep: Array = _home.get("children", [])
	for c in get_children():
		if c != blob and not keep.has(c):
			c.queue_free()

func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var r = _find(c, cls)
		if r:
			return r
	return null

func _p(key: String) -> Variant:
	# same as prof.get(key, DEFAULT.get(key)), without the default's lookup on a hit
	if prof.has(key):
		return prof[key]
	return TFMotion.DEFAULT.get(key)

func _spr(name: String, target: float, k: float, d: float, dt: float) -> float:
	# semi-implicit spring, sub-stepped so it stays stable at any frame rate
	if not _spring.has(name):
		_spring[name] = {"x": 0.0, "v": 0.0}
	var s: Dictionary = _spring[name]
	var steps := int(ceil(dt / (1.0 / 240.0)))
	var h: float = dt / float(max(1, steps))
	# the sub-steps run on locals and are stored once (same maths, same order;
	# the per-step dictionary reads and writes were most of a pose's cost)
	var x: float = s.x
	var v: float = s.v
	for i in steps:
		var a: float = (target - x) * k - v * d
		v += a * h
		x += v * h
	s.v = v
	s.x = x
	return x

func _kick(name: String, v: float) -> void:
	if _spring.has(name):
		_spring[name].v += v

func _rot(name: String, axis: Vector3, angle: float) -> void:
	if bones.has(name):
		skel.set_bone_pose_rotation(bones[name], Quaternion(axis, angle))

# pitch about Z (the toys face +X), yaw about Y, roll about X
func _rot3(name: String, pitch: float, yaw: float, roll: float) -> void:
	if bones.has(name):
		var q := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.BACK, pitch) * Quaternion(Vector3.RIGHT, roll)
		skel.set_bone_pose_rotation(bones[name], q)

# A hit lands: kick the springs so the toy reels back and wobbles back to stance.
# power ~0.5 (light) .. 2 (super move). Heavier toys reel less.
func hit(power: float) -> void:
	var heavy: float = _p("heavy")
	var k := clampf(power, 0.3, 2.0) * (1.0 - heavy * 0.45)
	hit_kick = clampf(power, 0.3, 1.4)
	_hit_side = -_hit_side
	_kick("chest", -9.0 * k)
	_kick("lean", -3.0 * k)
	_kick("head", 10.0 * k)
	_kick("head_yaw", 5.0 * k * _hit_side)
	_kick("twist", -6.0 * k)
	_kick("roll", 3.0 * k * _hit_side)
	_kick("arm_front", -9.0 * k)
	_kick("arm_back", -7.0 * k)
	_kick("out_f", 7.0 * k)
	_kick("out_b", 7.0 * k)
	_kick("jaw", 8.0 * k)
	_kick("sq", -2.2 * k)
	_kick("wing", 6.0 * k)
	_kick("tail", 6.0 * k * _hit_side)

func pose(dt: float) -> void:
	if dt <= 0.0:
		dt = 0.0001
	_t += dt
	var heavy: float = _p("heavy")
	var tempo: float = _p("tempo")
	var tt := _t * tempo + float(prof.get("seed", 0.0))
	var idle := sway * (1.0 - ko)
	# spring stiffness by weight: heavy toys lag and settle slower
	var soft := 1.0 - heavy * 0.35
	var slack := 1.0 - ko * 0.75   # a knocked-out toy goes limp

	# ---- travel: read speed from the offset, turn it into hop-steps
	var vx := (offset.x - _last.x) / dt
	var vy := (offset.y - _last.y) / dt
	_last = Vector2(offset.x, offset.y)
	_vx = lerpf(_vx, vx, clampf(dt * 14.0, 0.0, 1.0))
	var speed := absf(_vx)
	var step_len: float = _p("step")
	_step_amt = lerpf(_step_amt, clampf(speed / 1.4, 0.0, 1.0) * (1.0 - ko), clampf(dt * 10.0, 0.0, 1.0))
	var prev_s := sin(_step_ph)
	_step_ph += dt * minf(speed / step_len, 4.5 - heavy * 2.0) * PI
	var s_now := sin(_step_ph)
	if _step_amt > 0.25 and signf(prev_s) != signf(s_now):
		_kick("sq", -1.6 * (0.4 + heavy) * _step_amt)   # footfall
	var step_bob := absf(s_now) * float(_p("hop")) * _step_amt
	var waddle := s_now * 0.07 * _step_amt
	var run_lean := clampf(_vx * facing * 0.05, -0.22, 0.22)
	# landing from a hop or jump: squash sized to the fall speed
	if offset.y > 0.06:
		_airborne = true
	elif _airborne and vy <= 0.0:
		_airborne = false
		_kick("sq", -clampf(absf(_vy), 0.5, 6.0) * (0.5 + heavy * 0.6))
	_vy = vy

	# ---- idle rhythms
	var breath := sin(tt * 2.2)
	var shift := sin(tt * 0.62) * idle            # slow weight shift
	var bounce_hz: float = _p("bounce_hz")
	var ready := (0.5 - 0.5 * cos(tt * bounce_hz * TAU)) * float(_p("bounce")) * idle
	var hover := sin(tt * 1.25) * float(_p("float")) * (1.0 - ko)
	_glance_t -= dt
	if _glance_t <= 0.0:
		var g: float = _p("glance")
		_glance = 0.0 if absf(_glance) > 0.01 else randf_range(-1.0, 1.0) * g
		_glance_t = randf_range(1.2, 2.2) if _glance != 0.0 else randf_range(2.5, 5.0)
	var swim: float = float(_p("swim")) * idle
	var swim_s := sin(tt * 2.6)

	# ---- whole body (hips): squash, lean share, roll
	hit_kick = move_toward(hit_kick, 0.0, dt * 3.5)
	var share: float = _p("share")
	var lean_total := lean + run_lean - hit_kick * 0.25
	var sq_s := _spr("sq", 0.0, 140.0 * soft, 11.0, dt)
	var sq := squash + breath * 0.006 * idle + sq_s * 0.06 - step_bob * 0.15
	scale = Vector3(1.0 - sq * 0.45, 1.0 + sq, 1.0 - sq * 0.45)
	var hips := _spr("lean", lean_total * (1.0 - share), 220.0 * soft, 20.0, dt)
	var roll := _spr("roll", shift * 0.025 + waddle * 0.5, 80.0 * soft, 9.0, dt)
	var dz := dizzy * cos(_t * 4.5) * 0.06
	rotation = Vector3(roll + dz, (0.0 if facing > 0 else PI), -hips + tilt)
	position = Vector3(base_x + offset.x - hit_kick * 0.22 * facing, offset.y + step_bob + ready + hover, offset.z)

	# ---- chest: most of the lean, breathing, twist, swim flex, tremble
	var jit := tremble * (sin(_t * 47.0) * 0.6 + sin(_t * 31.0) * 0.4)
	var chest_target := lean_total * share - ready * 1.2 + breath * 0.012 * idle
	var chest := _spr("chest", chest_target, 120.0 * soft * slack, 11.0 * slack, dt)
	var tw := _spr("twist", twist * float(_p("twist")) + swim * swim_s + jit * 0.04, 110.0 * soft, 10.0, dt)
	var c_roll := -roll * 0.6 + waddle * -0.4 + jit * 0.03 + dizzy * sin(_t * 4.5) * 0.1
	if bones.has("chest"):
		_rot3("chest", -chest, tw, c_roll)
		var b := breath * float(_p("breathe")) * idle
		skel.set_bone_pose_scale(bones["chest"], Vector3(1.0 + b * 0.6, 1.0 + b * 0.35, 1.0 + b * 0.6))
	else:
		# a toy without the chest joint takes the whole lean at the hips
		rotation.z -= chest
		rotation.y += tw

	# ---- head: nod, look around, keep the eyes level through a bend
	var head_t := head + breath * 0.025 * idle + chest * 0.45 + jit * 0.04 - ko * 0.35
	var dhead := _spr("head", head_t, 90.0 * soft * slack, 12.0 * slack, dt)
	var hy := _spr("head_yaw", (look + _glance) * (1.0 - ko) - tw * 0.6 + dizzy * sin(_t * 4.5 + 1.2) * 0.25, 60.0, 9.0, dt)
	_rot3("head", dhead, hy, -c_roll * 0.5 + dizzy * cos(_t * 4.5 + 1.2) * 0.15)
	var gulp: float = float(prof.get("gulp", 0.0)) * (0.5 + 0.5 * sin(tt * 1.1)) * idle
	var dj := _spr("jaw", jaw + gulp + ko * 0.25, 160.0, 14.0, dt)
	_rot("jaw", Vector3.BACK, -clampf(dj, 0.0, float(prof.get("jaw_max", 9.0))))

	# ---- arms: swing, walk swing, out to the sides
	var arm_k: float = _p("arm_k")
	var walk_sw := s_now * 0.45 * _step_amt
	var af := _spr("arm_front", (arm_f + sin(tt * 2.2) * 0.06 * idle + walk_sw) * arm_k - ko * 0.5, 70.0 * soft * slack, 9.0 * slack, dt)
	var ab := _spr("arm_back", (arm_b + sin(tt * 2.2 + 1.0) * 0.06 * idle - walk_sw) * arm_k - ko * 0.5, 70.0 * soft * slack, 9.0 * slack, dt)
	var out_max: float = _p("arm_out")
	var of := _spr("out_f", (arm_out + ko * 0.4) * out_max, 60.0 * slack, 8.0 * slack, dt)
	var ob := _spr("out_b", (arm_out + ko * 0.4) * out_max, 60.0 * slack, 8.0 * slack, dt)
	_rot3("arm_front", -af, 0.0, of)
	_rot3("arm_back", -ab, 0.0, -ob)

	# ---- tail / wings / fish tail
	match String(_p("tail")):
		"wag":
			var wag := sin(_t * (9.0 + excite * 6.0)) * (0.22 + excite * 0.3 + _step_amt * 0.15) * (1.0 - ko)
			_rot3("tail", 0.12 + excite * 0.25 - ko * 0.5, _spr("tail", tail + wag, 120.0, 8.0, dt), 0.0)
		"fish":
			var sw := sin(tt * 2.6 + 0.9) * (0.18 + excite * 0.35) * idle - swim * swim_s * 2.2
			_rot("tail", Vector3.UP, _spr("tail", tail + sw, 60.0, 6.0, dt))
		"wings":
			var flare := sin(tt * 1.3) * 0.05 * idle + excite * 0.22 + tremble * 0.1
			var wg := _spr("wing", flare, 50.0, 5.0, dt)
			_rot3("tail", wg * 0.4 - ko * 0.3, 0.0, 0.0)
			if bones.has("tail"):
				skel.set_bone_pose_scale(bones["tail"], Vector3(1.0, 1.0 + wg * 0.25, 1.0 + wg))
		"sway":
			_rot("tail", Vector3.UP, _spr("tail", tail + sin(tt * 1.7) * 0.10 * idle - waddle * 1.5 - tw * 0.5, 40.0, 5.0, dt))
		_:
			_rot("tail", Vector3.UP, _spr("tail", tail, 40.0, 5.0, dt))

	flash = move_toward(flash, 0.0, dt * 4.0)
	if blob:
		blob.global_position = Vector3(global_position.x, 0.025, global_position.z)
		blob.transparency = clamp(abs(tilt) * 0.8 + max(offset.y + step_bob + hover, 0.0) * 0.6, 0.0, 0.9)
	if flash != _flash_sent:   # the material is only touched when the flash changes
		_flash_sent = flash
		mat.set_shader_parameter("flash", flash)

# The fight's pose drivers (battle.gd D[side], floats the director tweens) become
# this toy's pose, styled by its motion profile, then the frame is posed.
func drive(d: Dictionary, dt: float) -> void:
	var st: float = d.strike
	var strike_pos: float = max(st, 0.0)
	var wind: float = min(st, 0.0)
	var cheer: float = d.cheer
	var roar: float = d.roar
	var charge: float = d.charge
	var guard: float = d.guard
	var recoil: float = d.recoil
	var k_o: float = d.ko
	var style := String(prof.get("cheer", TFMotion.DEFAULT.cheer))
	var heavy: float = prof.get("heavy", TFMotion.DEFAULT.heavy)
	# the knees buckle first, then the toy topples
	var buckle := smoothstep(0.0, 0.35, k_o)
	var fall := smoothstep(0.15, 1.0, k_o)
	jaw = 0.08 + roar * 0.6 + strike_pos * 0.55 + charge * 0.15 + cheer * 0.5
	head = max(roar, 0.0) * 0.38 - charge * 0.18 + strike_pos * 0.12 + cheer * 0.3 - guard * 0.1
	lean = strike_pos * 0.5 + wind * 0.22 + charge * 0.22 - recoil * 0.4 - roar * 0.2 + guard * 0.14 + buckle * 0.3 * (1.0 - fall)
	squash = wind * 0.22 + recoil * 0.08 - charge * 0.1 + strike_pos * 0.07 - guard * 0.06 - buckle * 0.12 * (1.0 - fall)
	arm_f = -0.2 + roar * 0.9 + strike_pos * 0.7 - wind * 0.55 + guard * 1.1 - charge * 0.45
	arm_b = 0.25 + roar * 0.8 + strike_pos * 0.45 - wind * 0.2 + guard * 0.9 - charge * 0.3
	arm_out = roar * 0.7 - guard * 0.35 + charge * 0.25
	twist = -wind * 1.0 + strike_pos * 0.8
	tail = -strike_pos * 1.1 + charge * 0.3
	tremble = charge * (0.6 + 0.4 * sin(_t * 3.0))
	excite = maxf(cheer, roar * 0.7) + charge * 0.5
	dizzy = d.dizzy
	ko = fall
	var hop_y: float = d.hop
	match style:
		"flex":   # big bruisers plant their feet: chest back, arms up and out, roar
			lean -= cheer * 0.35
			arm_f += cheer * 1.3
			arm_b += cheer * 1.1
			arm_out += cheer * 1.0
			head += cheer * 0.2
			jaw += cheer * 0.3
			squash -= cheer * 0.06
			hop_y += cheer * (0.12 - heavy * 0.08)
		"wag":    # an excited dog: rears up and bounces, tail going
			lean -= cheer * 0.45
			hop_y += cheer * 0.32
			head += cheer * 0.25
		"flop":   # a fish jumps and wiggles
			hop_y += cheer * 0.4
			twist += cheer * sin(_t * 13.0) * 1.4
			lean -= cheer * 0.2
			arm_out += cheer * 0.8
		"sway":   # the tree swings its crown side to side, branches up
			arm_f += cheer * 1.0
			arm_b += cheer * 1.0
			twist += cheer * sin(_t * 7.0) * 1.2
			hop_y += cheer * 0.1
		_:        # hop for joy, arms up
			arm_f += cheer * 1.2
			arm_b += cheer * 1.0
			arm_out += cheer * 0.5
			hop_y += cheer * 0.45
	# an attack's own body motion (scenes/battle/attack_kit.gd): offsets on top
	# of everything above, keyed by channel, so each move can bite, whip, stomp,
	# flip or throw in its own way while the springs keep the weight
	var px: Dictionary = d.get("px", {})
	var fwd := 0.0
	if not px.is_empty():
		jaw += float(px.get("jaw", 0.0))
		head += float(px.get("head", 0.0))
		lean += float(px.get("lean", 0.0))
		squash += float(px.get("squash", 0.0))
		arm_f += float(px.get("arm_f", 0.0))
		arm_b += float(px.get("arm_b", 0.0))
		arm_out += float(px.get("arm_out", 0.0))
		twist += float(px.get("twist", 0.0))
		tail += float(px.get("tail", 0.0))
		hop_y += float(px.get("hop", 0.0))
		fwd = float(px.get("fwd", 0.0))
	offset = Vector3(facing * d.dash * d.dash_to - facing * recoil * 0.3 - facing * float(d.get("walk", 0.0)) * 3.0 + facing * fwd, hop_y, 0)
	tilt = fall * 1.42 + float(d.get("bounce", 0.0)) + float(px.get("pitch", 0.0))
	sway = clamp(1.0 - d.dash * 0.7 - k_o, 0.0, 1.0)
	look = -facing * 0.35 * float(d.get("look", 0.0))   # + yaw turns a toy away from the camera
	look += float(px.get("look", 0.0))
	pose(dt)
	if prof.is_empty() and dizzy > 0.0:
		rotate_y(sin(_t * 5.0) * 0.08 * dizzy)   # minion figures have no chest to wobble
	if d.spin > 0.0 and d.spin < 1.0:
		rotate_y(d.spin * TAU)
	if px.has("yaw"):
		rotate_y(float(px.yaw))
	if px.has("roll"):
		rotate_object_local(Vector3.RIGHT, float(px.roll))
	if has_meta("base_scale"):
		scale *= float(get_meta("base_scale"))

var base_x := 0.0
var blob: MeshInstance3D

func add_blob(radius: float, tex: Texture2D) -> void:
	# soft contact shadow for renderers without SSAO (Mobile, web)
	blob = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(radius * 2.0, radius * 1.3)
	blob.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	m.albedo_color = Color(0.02, 0.01, 0.04, 0.7)
	blob.material_override = m
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.top_level = true
	add_child(blob)

func world_point(local: Vector3) -> Vector3:
	return global_transform * local
