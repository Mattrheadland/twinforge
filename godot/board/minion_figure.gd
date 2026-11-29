## One minion figurine on the board. Built by Minions.build(); this script only moves
## the parts it was given. Every frame each part goes back to its rest pose, then the
## personality idle and any one-shot reaction (cheer, hit, poof) are layered on top.
## Parts live under `rig` (whole-body bob and squash, pivot at the feet); `face()`
## turns the figure itself, so idles and turning never fight.
class_name MinionFigure
extends Node3D

signal gone

const CHEER_TIME := 0.8
const HIT_TIME := 0.4
const POOF_TIME := 0.55

var id := ""
var idle := ""
var giant := false
var parts := {}            # name -> Node3D ("rig" plus every moving part)
var rest := {}             # name -> Transform3D
var crown_part := "head"
var crown_pos := Vector3.ZERO
var crown_size := 1.0
var aura: Node3D
var t := 0.0
var _cheer := -1.0
var _hit := -1.0
var _poof := -1.0
var _yaw_target := 0.0
var _turning := false
var _flash: StandardMaterial3D
var _puff: MeshInstance3D
var _puff_mat: StandardMaterial3D
var _box := AABB()        # this figure's meshes in its own space, for the in-view check

const TOY_FIGURE := preload("res://board/toy_figure.gd")

func _ready() -> void:
	t = randf() * 6.0

## Remember every part's pose; called once by the builder after all parts exist.
func set_rest() -> void:
	rest.clear()
	for n in parts:
		var nd: Node3D = parts[n]
		rest[n] = nd.transform

## Happy 0.8 s jump with a spin and arms up.
func cheer() -> void:
	if _poof < 0.0:
		_cheer = CHEER_TIME

## Quick squash and a white flash.
func hit() -> void:
	if _poof >= 0.0:
		return
	_hit = HIT_TIME
	if _flash == null:
		_flash = StandardMaterial3D.new()
		_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_flash.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flash.albedo_color = Color(1, 1, 1, 0)
	_set_overlay(_flash)

## Shrink and spin away in a little cloud, then free; emits `gone` first.
func poof() -> void:
	if _poof >= 0.0:
		return
	_poof = 0.0
	_cheer = -1.0
	_puff_mat = StandardMaterial3D.new()
	_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puff_mat.albedo_color = Color(1, 0.98, 0.94, 0.9)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a := TAU * i / 7.0
		var p := Vector3(cos(a) * 0.28, 0.25 + 0.12 * sin(a * 3.0), sin(a) * 0.28)
		Art.add_ball(st, p, Vector3.ONE * (0.13 + 0.04 * (i % 3)), Color.WHITE, 6, 4)
	_puff = Art.mesh_instance(st.commit(), _puff_mat, self, Vector3.ZERO, false)
	_puff.scale = Vector3.ONE * 0.3

## Turn smoothly toward a world-space point (only the yaw changes).
func face(dir: Vector3) -> void:
	var here := global_position if is_inside_tree() else position
	var d := dir - here
	if Vector2(d.x, d.z).length() < 0.0001:
		return
	_yaw_target = atan2(d.x, d.z)
	_turning = true

func _set_overlay(m: Material) -> void:
	for n in parts:
		var nd: Node3D = parts[n]
		if nd is GeometryInstance3D:
			(nd as GeometryInstance3D).material_overlay = m

# ------------------------------------------------------------------ helpers

func _r(n: String, x: float, y: float, z: float) -> void:
	var p: Node3D = parts.get(n)
	if p == null:
		return
	if y != 0.0:
		p.rotate_object_local(Vector3.UP, y)
	if x != 0.0:
		p.rotate_object_local(Vector3.RIGHT, x)
	if z != 0.0:
		p.rotate_object_local(Vector3.BACK, z)

func _m(n: String, v: Vector3) -> void:
	var p: Node3D = parts.get(n)
	if p != null:
		p.position += v

func _s(n: String, v: Vector3) -> void:
	var p: Node3D = parts.get(n)
	if p != null:
		p.scale *= v

static func _ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)

# ------------------------------------------------------------------ frame

func _process(dt: float) -> void:
	# out of view (or hidden) with no reaction playing: keep the last pose (board/toy_figure.gd
	# in_view). Only when the engine runs this: a fight's MinionFighter calls it itself.
	if is_processing() and _cheer < 0.0 and _hit < 0.0 and _poof < 0.0 and not _turning:
		if not is_visible_in_tree():
			return
		if _box.size == Vector3.ZERO:
			_box = Figures._aabb(self, transform.affine_inverse())
		if not TOY_FIGURE.in_view(self, _box):
			return
	t += dt
	for n in rest:
		var nd: Node3D = parts[n]
		nd.transform = rest[n]
	match idle:
		"stomp": _stomp()
		"peek": _peek()
		"march": _march()
		"bounce": _bounce()
		"scuttle": _scuttle()
		"hop": _hop()
		"waddle": _waddle()
		"dance": _dance()
		"jitter": _jitter()
	if aura != null:
		aura.rotation.y = t * 0.6
		var pz := 1.0 + 0.06 * sin(t * 3.0)
		aura.scale = Vector3(pz, 1.0, pz)
	_reactions(dt)
	if _turning:
		rotation.y = lerp_angle(rotation.y, _yaw_target, 1.0 - exp(-dt * 9.0))
		if absf(angle_difference(rotation.y, _yaw_target)) < 0.005:
			rotation.y = _yaw_target
			_turning = false

func _reactions(dt: float) -> void:
	if _cheer >= 0.0:
		var u := 1.0 - _cheer / CHEER_TIME
		var j := sin(u * PI)
		var pre := sin(clampf(u * 5.0, 0.0, 1.0) * PI) * (1.0 - _ss(0.0, 0.2, u))
		_m("rig", Vector3(0, j * 0.38, 0))
		_s("rig", Vector3(1.0 - j * 0.08 + pre * 0.12, 1.0 + j * 0.14 - pre * 0.18, 1.0 - j * 0.08 + pre * 0.12))
		_r("rig", 0, _ss(0.1, 0.9, u) * TAU, 0)
		for side in [["arm_l", -1.0], ["arm_r", 1.0], ["fin_l", -1.0], ["fin_r", 1.0]]:
			var nm: String = side[0]
			var sg: float = side[1]
			_r(nm, 0, 0, sg * j * 2.2)
		_r("claw_l", 0, 0, -j * 0.5)
		_r("claw_r", 0, 0, j * 0.5)
		_r("hat", -j * 0.3, 0, 0)
		_cheer -= dt
	if _hit >= 0.0:
		var u := 1.0 - _hit / HIT_TIME
		var e := (1.0 - u) * (1.0 - u)
		var w := sin(u * 22.0) * e
		_s("rig", Vector3(1.0 + e * 0.28, 1.0 - e * 0.32, 1.0 + e * 0.28))
		_r("rig", -e * 0.25, 0, w * 0.12)
		if _flash != null:
			_flash.albedo_color = Color(1, 1, 1, e * (0.55 + 0.45 * cos(u * 28.0)))
		_hit -= dt
		if _hit < 0.0:
			_set_overlay(null)
	if _poof >= 0.0:
		_poof += dt
		var u := clampf(_poof / POOF_TIME, 0.0, 1.0)
		var sc := (1.0 + sin(clampf(u * 2.5, 0.0, 1.0) * PI) * 0.18) * (1.0 - _ss(0.15, 1.0, u))
		_s("rig", Vector3.ONE * maxf(sc, 0.001))
		_r("rig", 0, u * u * TAU * 3.0, 0)
		_m("rig", Vector3(0, u * 0.35, 0))
		if _puff != null:
			_puff.scale = Vector3.ONE * (0.3 + 1.3 * _ss(0.0, 0.7, u))
			_puff.rotation.y = u * 1.5
			_puff_mat.albedo_color.a = 0.9 * (1.0 - _ss(0.35, 1.0, u))
		if u >= 1.0:
			_poof = -2.0
			set_process(false)
			gone.emit()
			queue_free()

# ------------------------------------------------------------------ idles
# Sign notes: rotating an arm about local Z by (side * a) raises it outward
# (side -1 left, +1 right); a negative X rotation swings a limb forward.

## Rexlet: heavy side-to-side stomps, a squash on every footfall, tail swinging.
func _stomp() -> void:
	var p := t * TAU / 0.95
	var s := sin(p)
	var ll := pow(maxf(0.0, s), 0.6) * 0.08
	var lr := pow(maxf(0.0, -s), 0.6) * 0.08
	_m("leg_l", Vector3(0, ll, ll * 0.4))
	_r("leg_l", -ll * 3.0, 0, 0)
	_m("leg_r", Vector3(0, lr, lr * 0.4))
	_r("leg_r", -lr * 3.0, 0, 0)
	var imp := pow(1.0 - absf(s), 10.0)
	_s("rig", Vector3(1.0 + imp * 0.07, 1.0 - imp * 0.1, 1.0 + imp * 0.07))
	_r("rig", 0, s * 0.08, -s * 0.11)
	_r("tail", 0, s * 0.4, 0)
	_r("head", -imp * 0.12, -s * 0.1, s * 0.09)
	_r("arm_l", -0.3 + sin(p * 2.0) * 0.35, 0, 0)
	_r("arm_r", -0.3 - sin(p * 2.0) * 0.35, 0, 0)

## Squirrel: ducks low behind its tail, pops up, peeks left then right.
func _peek() -> void:
	var c := fmod(t, 3.4)
	var down := _ss(0.0, 0.3, c) * (1.0 - _ss(0.9, 1.05, c))
	var pop := 0.0
	if c > 0.95 and c < 1.35:
		pop = sin((c - 0.95) / 0.4 * PI) * 0.07
	_m("rig", Vector3(0, pop, 0))
	_s("rig", Vector3(1.0 + down * 0.08, 1.0 - down * 0.3, 1.0 + down * 0.08))
	_r("rig", 0, 0, sin(t * 34.0) * 0.025 * down)
	var look := 0.75 * (_ss(1.3, 1.5, c) - _ss(2.0, 2.2, c)) - 0.75 * (_ss(2.2, 2.4, c) - _ss(2.9, 3.1, c))
	_r("head", down * 0.35, look, -look * 0.15)
	_s("tail", Vector3.ONE * (1.0 + down * 0.1))
	_r("tail", 0, sin(t * 2.0) * 0.06, sin(t * 3.1) * 0.06)
	_r("arm_l", -down * 0.3, 0, 0)
	_r("arm_r", -down * 0.3, 0, 0)

## Tin Squire: wind-up march in place, stiff arm swing, key turning on its back.
func _march() -> void:
	var p := t * TAU / 0.8
	var s := sin(p)
	_r("leg_l", -s * 0.5, 0, 0)
	_r("leg_r", s * 0.5, 0, 0)
	_r("arm_l", s * 0.55, 0, 0)
	_r("arm_r", -s * 0.12, 0, 0)
	_m("rig", Vector3(0, absf(s) * 0.025, 0))
	_r("rig", 0, s * 0.06, 0)
	_r("head", 0, 0, sin(p * 0.5) * 0.05)
	_r("key", 0, 0, -(t * 3.2 + 0.25 * sin(t * 25.0)))

## Rock Minnow: pogo-bounces on its tail, squashing on each landing, fins flapping.
func _bounce() -> void:
	var u := fmod(t, 0.64) / 0.64
	var h := sin(u * PI)
	var sq := pow(1.0 - h, 6.0) * 0.17
	_m("rig", Vector3(0, h * 0.13, 0))
	_s("rig", Vector3(1.0 + sq * 0.55, 1.0 - sq, 1.0 + sq * 0.55))
	_r("rig", 0, sin(t * 1.3) * 0.25, sin(t * 2.1) * 0.06)
	_r("tail", h * 0.12, 0, 0)
	var f := 0.25 + h * 0.6
	_r("fin_l", 0, 0, -f)
	_r("fin_r", 0, 0, f)

## Bubble Crab: side-steps left and right on scurrying legs, claws snapping, bubbles.
func _scuttle() -> void:
	var w := t * TAU / 1.9
	_m("rig", Vector3(sin(w) * 0.1, absf(sin(t * 15.0)) * 0.012, 0))
	_r("rig", 0, 0, cos(w) * 0.07)
	_r("legs_l", 0, 0, sin(t * 15.0) * 0.2)
	_r("legs_r", 0, 0, sin(t * 15.0 + PI) * 0.2)
	_r("claw_l", 0, 0, -sin(t * 2.3) * 0.15)
	_r("claw_r", 0, 0, sin(t * 2.3 + 1.0) * 0.15)
	var snap := maxf(0.0, sin(t * 7.0))
	var snap2 := maxf(0.0, sin(t * 7.0 + 2.0))
	_r("pincer_l", 0, 0, snap * 0.6)
	_r("pincer_r", 0, 0, -snap2 * 0.6)
	var b := fmod(t * 0.5, 1.0)
	_m("bubbles", Vector3(b * 0.22 + sin(b * 9.0) * 0.015, b * 0.34, 0))
	_s("bubbles", Vector3.ONE * maxf(0.001, _ss(0.0, 0.15, b) * (1.0 - _ss(0.85, 1.0, b)) * (0.8 + b * 0.5)))

## Bog Frog: crouch, hop, land; the lily-pad hat lags behind.
func _hop() -> void:
	var c := fmod(t, 1.6)
	var crouch := _ss(0.0, 0.35, c) * (1.0 - _ss(0.35, 0.42, c))
	var u := clampf((c - 0.4) / 0.5, 0.0, 1.0)
	var air := sin(u * PI) if c >= 0.4 and c < 0.9 else 0.0
	var land := 0.0
	if c >= 0.9 and c < 1.15:
		land = sin((c - 0.9) / 0.25 * PI)
	_m("rig", Vector3(0, air * 0.24, 0))
	var sy := 1.0 - crouch * 0.16 - land * 0.14 + air * 0.1
	var sx := 1.0 + crouch * 0.07 + land * 0.08 - air * 0.04
	_s("rig", Vector3(sx, sy, sx))
	_r("rig", -air * 0.15, 0, 0)
	_r("leg_l", air * 0.9 - crouch * 0.2, 0, 0)
	_r("leg_r", air * 0.9 - crouch * 0.2, 0, 0)
	_r("hat", -cos(u * PI) * air * 0.25 + land * 0.2, 0, sin(t * 1.5) * 0.05)
	_m("hat", Vector3(0, -air * 0.03 * cos(u * PI) + land * 0.03, 0))
	if c > 1.15:
		_s("body", Vector3(1.0, 1.0 + sin((c - 1.15) * 14.0) * 0.015, 1.0))

## Spooky Sprout: side-to-side waddle, twig arms swinging, sprout bobbing.
func _waddle() -> void:
	var p := t * TAU / 1.05
	var s := sin(p)
	_r("rig", 0, s * 0.1, s * 0.14)
	_m("rig", Vector3(0, absf(s) * 0.015, 0))
	_m("leg_r", Vector3(0, maxf(0.0, s) * 0.05, 0))
	_m("leg_l", Vector3(0, maxf(0.0, -s) * 0.05, 0))
	_r("arm_l", s * 0.45, 0, 0)
	_r("arm_r", -s * 0.45, 0, 0)
	_r("sprout", 0, 0, -sin(p - 0.9) * 0.3)

## Shadow Imp: bouncy dance with arm pumps and a spin every few beats.
func _dance() -> void:
	var beat := t * TAU / 0.5
	var c := fmod(t, 3.0)
	var spin := _ss(2.2, 2.8, c) * TAU
	_r("rig", 0, spin + sin(beat * 0.5) * 0.2, sin(beat * 0.5) * 0.12)
	_m("rig", Vector3(0, absf(sin(beat * 0.5)) * 0.06, 0))
	_r("arm_l", -0.4 - sin(beat) * 0.6, 0, -(0.7 + 0.6 * sin(beat)))
	_r("arm_r", -0.4 + sin(beat) * 0.6, 0, 0.7 - 0.6 * sin(beat))
	_m("leg_l", Vector3(0, maxf(0.0, sin(beat * 0.5)) * 0.04, 0))
	_m("leg_r", Vector3(0, maxf(0.0, -sin(beat * 0.5)) * 0.04, 0))
	_r("tail", 0, sin(beat) * 0.4, 0)
	_r("head", 0, 0, -sin(beat * 0.5) * 0.15)

## Jitterbones: rattly shake, wobbly knees, chattering jaw, head bob.
func _jitter() -> void:
	_m("rig", Vector3(sin(t * 31.0) * 0.007 + sin(t * 47.0) * 0.004, absf(sin(t * 5.0)) * 0.03, 0))
	_r("rig", 0, sin(t * 2.1) * 0.25, sin(t * 3.0) * 0.06 + sin(t * 41.0) * 0.015)
	_m("head", Vector3(0, absf(sin(t * 5.0)) * 0.025, 0))
	_r("head", sin(t * 7.0) * 0.08, sin(t * 3.3) * 0.2, sin(t * 5.0) * 0.14 + sin(t * 39.0) * 0.03)
	_r("jaw", (0.5 + 0.5 * sin(t * 24.0)) * 0.3, 0, 0)
	_r("arm_l", sin(t * 13.0) * 0.25, 0, -(0.25 + sin(t * 9.0) * 0.25))
	_r("arm_r", sin(t * 11.0 + 1.0) * 0.25, 0, 0.25 + sin(t * 10.0 + 2.0) * 0.25)
	_r("leg_l", 0, 0, sin(t * 17.0) * 0.08)
	_r("leg_r", 0, 0, sin(t * 19.0 + 1.0) * 0.08)
	_r("torso", 0, 0, sin(t * 23.0) * 0.03)
