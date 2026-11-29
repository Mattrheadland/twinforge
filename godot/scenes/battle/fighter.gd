# One TwinForge toy in the Godot sample: loads the rigged GLB, paints it with
# the toy shader + ink line, and poses its bones every frame from simple
# values the director sets (the same idea as the three.js rigs), plus spring
# follow-through on the tail and arms.
class_name Fighter
extends Node3D

var skel: Skeleton3D
var mesh: MeshInstance3D
var mat: ShaderMaterial
var bones := {}
var facing := 1.0

# pose values, set by the director each frame
var lean := 0.0        # whole-body pitch forward (+) / back (-), radians
var squash := 0.0      # +stretch / -squash
var jaw := 0.08        # jaw open, radians
var head := 0.0        # head nod
var arm_f := 0.0
var arm_b := 0.0
var tail := 0.0
var sway := 1.0        # idle breathing amount
var offset := Vector3.ZERO
var tilt := 0.0        # roll for KO topple
var flash := 0.0
var hit_kick := 0.0    # quick recoil impulse

var _spring := {}
var _t := 0.0

func setup(path: String, albedo: Texture2D, normal: Texture2D, emit: Texture2D, opts := {}) -> void:
	var scene: PackedScene = load(path)
	var inst := scene.instantiate()
	add_child(inst)
	skel = _find(inst, "Skeleton3D")
	mesh = _find(inst, "MeshInstance3D")
	for i in skel.get_bone_count():
		bones[skel.get_bone_name(i)] = i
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
	for b in ["tail", "arm_front", "arm_back", "head", "lean"]:
		_spring[b] = {"x": 0.0, "v": 0.0}
	for k in POSE_KEYS:
		_home[k] = get(k)
	_home["children"] = get_children()

# Toys are kept between fights (battle.gd), so each one goes back to how it
# was first built: its starting pose, settled springs, no flash, and nothing
# left attached that a fight added.
const POSE_KEYS := ["lean", "squash", "jaw", "head", "arm_f", "arm_b", "tail", "sway", "offset", "tilt", "flash", "hit_kick"]
var _home := {}

func reset() -> void:
	for k in POSE_KEYS:
		set(k, _home[k])
	for b in _spring:
		_spring[b] = {"x": 0.0, "v": 0.0}
	_t = 0.0
	scale = Vector3.ONE
	rotation = Vector3.ZERO
	mat.set_shader_parameter("flash", 0.0)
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

func _spr(name: String, target: float, k: float, d: float, dt: float) -> float:
	# semi-implicit spring, sub-stepped so it stays stable at any frame rate
	var s = _spring[name]
	var steps := int(ceil(dt / (1.0 / 240.0)))
	var h: float = dt / float(max(1, steps))
	for i in steps:
		var a: float = (target - s.x) * k - s.v * d
		s.v += a * h
		s.x += s.v * h
	return s.x

func _rot(name: String, axis: Vector3, angle: float) -> void:
	if bones.has(name):
		skel.set_bone_pose_rotation(bones[name], Quaternion(axis, angle))

func pose(dt: float) -> void:
	_t += dt
	var breathe := sin(_t * 2.2) * 0.018 * sway
	hit_kick = move_toward(hit_kick, 0.0, dt * 3.5)
	var lean_total := lean - hit_kick * 0.35
	var sq := squash + breathe
	scale = Vector3(1.0 - sq * 0.45, 1.0 + sq, 1.0 - sq * 0.45)
	# body lean rides a stiff spring so swings carry weight and settle
	var lean_s := _spr("lean", lean_total, 220.0, 20.0, dt)
	rotation = Vector3(0.0, (0.0 if facing > 0 else PI), -lean_s + tilt)
	position = Vector3(base_x + offset.x - hit_kick * 0.25 * facing, offset.y, offset.z)
	var z := Vector3(0, 0, 1)
	var y := Vector3(0, 1, 0)
	var dhead := _spr("head", head + sin(_t * 2.2 + 0.6) * 0.03 * sway, 90.0, 12.0, dt)
	_rot("head", z, dhead)
	_rot("jaw", z, -jaw)
	_rot("arm_front", z, -_spr("arm_front", arm_f + sin(_t * 2.2) * 0.06 * sway, 70.0, 9.0, dt))
	_rot("arm_back", z, -_spr("arm_back", arm_b + sin(_t * 2.2 + 1.0) * 0.06 * sway, 70.0, 9.0, dt))
	_rot("tail", y, _spr("tail", tail + sin(_t * 1.7) * 0.10 * sway, 40.0, 5.0, dt))
	flash = move_toward(flash, 0.0, dt * 4.0)
	if blob:
		blob.global_position = Vector3(global_position.x, 0.025, global_position.z)
		blob.transparency = clamp(abs(tilt) * 0.8 + max(offset.y, 0.0) * 0.6, 0.0, 0.9)
	mat.set_shader_parameter("flash", flash)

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
