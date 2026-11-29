# A code-built toy as a fighter: Capt'n Crookhook, Jack-Knife, Big Bad Wolfgang
# and Galactic Hunter. The live game builds them in code (src/render3d/
# villain-rigs.js); scratch/procx/export.js runs that same code and saves each
# toy as it looks there (models/proc/<id>.glb, faces as PNGs per expression),
# so nothing about their look is redrawn here.
#
# There is no skeleton: the body squash, lean spring, hop, recoil and KO topple
# ride this node like any Fighter, and each toy's own parts are posed by a
# port of its rig.apply(): the idle sways, Jack-Knife's loose legs, Wolfgang's
# heaving chest and jaw, the Hunter's stepping servos and spinning reactor. The
# fight's arm, head and jaw values swing the same parts the live game swings.
class_name ProcFighter
extends Fighter

const FACE_STATES := ["idle", "attack", "hurt", "ko", "win"]

var toy_id := ""
var model: Node3D
var P := {}      # part name -> Node3D (names set by the export)
var R := {}      # part name -> {"r": rotation, "p": position, "s": scale} as built
var faces := []  # [{"mat": StandardMaterial3D, "tex": {state: Texture2D}}]
var face := ""   # set to force an expression; "" picks one from the pose values
var face_now := "idle"
var fit := 1.0    # extra scale for a close-up stage (the Hunter stands taller than a toy)

static var _ink: ShaderMaterial

# the Data autoload, looked up so this class also compiles in headless test runs
static func _data() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Data")

static func is_proc(id: String) -> bool:
	return _data().toy_model(id).get("proc", false)

## The fighter for any toy: a ProcFighter for the code-built four, else the
## rigged-model Fighter. Not yet in the tree; the caller adds it.
static func make_toy(id: String) -> Fighter:
	var m: Dictionary = _data().toy_model(id)
	if m.get("proc", false):
		var p := ProcFighter.new()
		p.setup_proc(id, TFLook.opts(id))
		return p
	var f := Fighter.new()
	f.setup(m.glb, load(m.albedo), load(m.normal), load(m.emit), TFLook.opts(id))
	return f

func setup_proc(id: String, opts := {}) -> void:
	toy_id = id
	var m: Dictionary = _data().toy_model(id)
	var sc: PackedScene = load(m.glb)
	model = sc.instantiate()
	model.name = "model"
	add_child(model)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/proc_toy.gdshader")
	for k in opts:
		mat.set_shader_parameter(k, opts[k])
	if _ink == null:
		# the outline is already in the model (the live game's baked ink hulls)
		_ink = ShaderMaterial.new()
		_ink.shader = load("res://shaders/ink.gdshader")
		_ink.set_shader_parameter("width", 0.0)
	_walk(model)
	# battle.gd reads height, front and muzzle from mesh's box: an invisible
	# stand-in carries the toy's box in this node's space (as MinionFighter does)
	# (the Hunter's halberd stands far over his helmet; it isn't his height)
	var box := _body_box(model, model.transform)
	mesh = MeshInstance3D.new()
	mesh.name = "box"
	mesh.mesh = MinionFighter._AabbMesh.make(box)
	mesh.visible = false
	add_child(mesh)
	for b in ["tail", "arm_front", "arm_back", "head", "lean"]:
		_spring[b] = {"x": 0.0, "v": 0.0}
	for k in POSE_KEYS:
		_home[k] = get(k)
	_home["children"] = get_children()

# Combined box of the toy's meshes in this node's space, leaving out a held
# weapon (Galactic Hunter's halberd) so the fight's height is the body's.
static func _body_box(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out = xf * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for c in n.get_children():
		if c is Node3D and String(c.name) != "hal":
			var b := _body_box(c, xf * (c as Node3D).transform)
			if b.size == Vector3.ZERO:
				continue
			out = b if first else out.merge(b)
			first = false
	return out

func _walk(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var base: Material = mi.mesh.surface_get_material(0) if mi.mesh.get_surface_count() > 0 else null
		var kind: String = base.resource_name if base else ""
		if kind == "PAINT":
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		elif kind == "INK":
			mi.material_override = _ink
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif String(mi.name).begins_with("face") and base is StandardMaterial3D:
			var fm: StandardMaterial3D = (base as StandardMaterial3D).duplicate()
			fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			fm.alpha_scissor_threshold = 0.4
			fm.render_priority = 1
			mi.material_override = fm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tex := {}
			for s in FACE_STATES:
				var path := "res://models/proc/%s/%s_%s.png" % [toy_id, mi.name, s]
				if ResourceLoader.exists(path):
					tex[s] = load(path)
			faces.append({"mat": fm, "tex": tex})
		else:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # glows
	elif n is Node3D and n != model:
		var nm := String(n.name)
		if not nm.begins_with("Node") and not nm.begins_with("anchor"):
			var p := n as Node3D
			p.rotation_order = EULER_ORDER_XYZ   # three.js order, so the ported angles read the same
			P[nm] = p
			R[nm] = {"r": p.rotation, "p": p.position, "s": p.scale}
	if n is MeshInstance3D and (String(n.name) in ["reactor", "flameG"]):
		var p := n as Node3D
		p.rotation_order = EULER_ORDER_XYZ
		P[String(n.name)] = p
		R[String(n.name)] = {"r": p.rotation, "p": p.position, "s": p.scale}
	for c in n.get_children():
		_walk(c)

func reset() -> void:
	for k in POSE_KEYS:
		set(k, _home[k])
	for b in _spring:
		_spring[b] = {"x": 0.0, "v": 0.0}
	_t = 0.0
	face = ""
	scale = Vector3.ONE
	rotation = Vector3.ZERO
	mat.set_shader_parameter("flash", 0.0)
	_flash_sent = 0.0
	for nm in P:
		var p: Node3D = P[nm]
		p.rotation = R[nm].r
		p.position = R[nm].p
		p.scale = R[nm].s
	_face("idle")
	var keep: Array = _home.get("children", [])
	for c in get_children():
		if c != blob and not keep.has(c):
			c.queue_free()

# ---- part helpers: set one component, everything else stays as built
func _rot(_nm: String, _axis: Vector3, _angle: float) -> void:
	pass   # no bones (Fighter's bone call is replaced by the per-toy poses below)

func _rx(nm: String, v: float) -> void:
	if P.has(nm): P[nm].rotation.x = v
func _ry(nm: String, v: float) -> void:
	if P.has(nm): P[nm].rotation.y = v
func _rz(nm: String, v: float) -> void:
	if P.has(nm): P[nm].rotation.z = v
func _py(nm: String, v: float) -> void:
	if P.has(nm): P[nm].position.y = v
func _sc(nm: String, k: Vector3) -> void:
	if P.has(nm): P[nm].scale = R[nm].s * k
func r0(nm: String) -> Vector3:
	return R[nm].r if R.has(nm) else Vector3.ZERO
func p0(nm: String) -> Vector3:
	return R[nm].p if R.has(nm) else Vector3.ZERO

func pose(dt: float) -> void:
	_t += dt
	var breathe := sin(_t * 2.2) * 0.018 * sway
	hit_kick = move_toward(hit_kick, 0.0, dt * 3.5)
	var lean_total := lean - hit_kick * 0.35
	var sq := squash + breathe
	scale = Vector3(1.0 - sq * 0.45, 1.0 + sq, 1.0 - sq * 0.45) * fit
	var lean_s := _spr("lean", lean_total, 220.0, 20.0, dt)
	rotation = Vector3(0.0, (0.0 if facing > 0 else PI), -lean_s + tilt)
	position = Vector3(base_x + offset.x - hit_kick * 0.25 * facing, offset.y, offset.z)
	var af := _spr("arm_front", arm_f + sin(_t * 2.2) * 0.06 * sway, 70.0, 9.0, dt)
	var ab := _spr("arm_back", arm_b + sin(_t * 2.2 + 1.0) * 0.06 * sway, 70.0, 9.0, dt)
	var dh := _spr("head", head + sin(_t * 2.2 + 0.6) * 0.03 * sway, 90.0, 12.0, dt)
	var tl := _spr("tail", tail + sin(_t * 1.7) * 0.10 * sway, 40.0, 5.0, dt)
	# the live rig's pose values, from this fighter's (rig.apply's p)
	var t := _t * 1000.0
	var hurt := clampf(flash, 0.0, 1.0)
	var lunge := clampf(absf(offset.x) * 100.0, 0.0, 90.0)
	var fly := 1.0 if offset.y > 0.35 else 0.0
	match toy_id:
		"crookhook": _crookhook(t, hurt, fly, lunge)
		"jackknife": _jackknife(t, hurt, fly, lunge)
		"wolfgang": _wolfgang(t, hurt, fly, lunge, tl)
		"payne": _payne(t, fly, af)
	# baseApply: armF.rotation.z = -armF + rest (the rest was built at armF -0.2, armB 0.25)
	_rz("armF", r0("armF").z - (af + 0.2))
	_rz("armB", r0("armB").z - (ab - 0.25))
	if P.has("head"):
		P.head.rotation.z += dh
	_face(_pick_face())
	flash = move_toward(flash, 0.0, dt * 4.0)
	if flash != _flash_sent:   # the material is only touched when the flash changes
		_flash_sent = flash
		mat.set_shader_parameter("flash", flash)
	if blob:
		blob.global_position = Vector3(global_position.x, 0.025, global_position.z)
		blob.transparency = clamp(abs(tilt) * 0.8 + max(offset.y, 0.0) * 0.6, 0.0, 0.9)

func _pick_face() -> String:
	if face != "":
		return face
	if absf(tilt) > 0.6:
		return "ko"
	if flash > 0.5:
		return "hurt"
	if jaw > 0.4 and offset.y > 0.15 and arm_b > 0.9:
		return "win"
	if lean > 0.2 or jaw > 0.4:
		return "attack"
	return "idle"

func _face(s: String) -> void:
	if s == face_now:
		return
	face_now = s
	for f in faces:
		var tex: Texture2D = f.tex.get(s, f.tex.get("idle"))
		if tex:
			f.mat.albedo_texture = tex

# ---- ports of each rig.apply() (villain-rigs.js); t in ms, angles and units as there
func _crookhook(t: float, hurt: float, fly: float, lunge: float) -> void:
	var hz := sin(t / 30.0) * 0.05 * hurt
	_rx("upper", sin(t / 800.0) * 0.025)   # weight from boot to boot
	_rz("upper", r0("upper").z + hz)
	_py("upper", p0("upper").y + sin(t / 400.0) * 0.8)
	_sc("chest", Vector3(1.0 + sin(t / 420.0) * 0.012, 1.0, 1.0 + sin(t / 420.0) * 0.018))
	_rz("beard", sin(t / 420.0) * 0.06 - fly * 0.25)
	_rz("plume", 0.5 + sin(t / 360.0) * 0.08)
	_rz("skirt", sin(t / 380.0) * 0.03 - fly * 0.25 - minf(0.3, lunge / 250.0))

const JK_HIP := 114.0
const JK_LEG := 108.0   # THIGH + SHIN
const JK_REST := 0.06
const JK_STOOP := -0.12

func _jackknife(t: float, hurt_k: float, fly: float, lunge: float) -> void:
	var hurt := sin(t / 22.0) * 0.14 * hurt_k
	var a := JK_REST + sin(t / 300.0) * 0.02
	var kick := clampf((lunge - 15.0) / 60.0, 0.0, 1.0)
	var body_y := JK_HIP - JK_LEG * (1.0 - cos(a))
	for i in 2:
		var s := "%d%s" % [i, "b" if P.has("hip%db" % i) else "f"]
		var k := kick if s.ends_with("f") else 0.0
		_rz("hip" + s, a + k * 1.3)
		_rz("knee" + s, -2.0 * a + k * (2.0 * a + 0.1))
		_rz("boot" + s, a - k * 0.3)
		_py("hip" + s, body_y)
	_py("body", body_y)
	_rz("chest", JK_STOOP + sin(t / 650.0) * 0.03 + hurt * 0.5)
	_rz("head", -JK_STOOP * 1.4 + sin(t / 520.0) * 0.05)
	_rx("head", sin(t / 410.0) * 0.07 + hurt)
	# long arms hang a little out from the body and swing loose
	for side in [["armF", "elbowF", 0.0, 1.0], ["armB", "elbowB", 2.1, -1.0]]:
		var ph: float = side[2]
		var sg: float = side[3]
		_rx(side[0], -0.2 * sg + sin(t / 470.0 + ph) * 0.06 + hurt * sg)
		_rz(side[1], 0.1 + sin(t / 470.0 + ph - 0.7) * 0.08)
	_rz("cape", sin(t / 460.0) * 0.04 + fly * 0.35 - JK_STOOP)

const WG_LEAN := -0.18

func _wolfgang(t: float, hurt: float, fly: float, lunge: float, tl: float) -> void:
	var heave := sin(t / 520.0)
	_rz("torso", WG_LEAN + heave * 0.02)
	_py("torso", p0("torso").y + heave)
	_sc("chest", Vector3(1.0 + heave * 0.012, 1.0, 1.0 + heave * 0.012))
	var ph := fmod(t, 4200.0)
	var sniff := sin(ph / 500.0 * PI * 4.0) * 0.05 if ph < 500.0 else 0.0
	_rz("head", -WG_LEAN * 0.8 + sniff)
	for i in 2:
		_rz("ear%d" % i, (0.5 if hurt > 0.3 else 0.0) + sin(t / 900.0 + i) * 0.05)
	_rz("tail", sin(t / 300.0) * 0.14 + tl * 0.6 + (-0.4 if hurt > 0.3 else 0.0))
	_rx("tail", sin(t / 450.0) * 0.15)
	_rz("jaw", -clampf((jaw - 0.08) * 0.8, 0.0, 0.45))   # open mouth is -0.4 there
	_rz("skirt", -fly * 0.3 - minf(0.3, lunge / 250.0))
	var spring := clampf(lunge / 70.0, 0.0, 1.0)
	_rz("hip0b", -spring * 0.5)
	_rz("hip1f", spring * 0.35)

const PY_HEADY := 171.0
const PY_BOB := [0.0, 0.8, 1.2, 0.8, 0.0, -0.4]
const PY_SCAN := [0.0, 0.0, 0.22, 0.22, 0.0, -0.18, -0.18, 0.0]

func _payne(t: float, fly: float, af: float) -> void:
	# a machine: motion in steps, the helmet snaps between scan angles
	var step := int(t / 450.0)
	var bob: float = PY_BOB[step % 6]
	_py("hull", bob)
	_py("head", PY_HEADY + bob * 0.3)
	_ry("head", PY_SCAN[int(t / 700.0) % 8])
	_py("pdF", 158.0 + bob * 0.6)
	_py("pdB", 158.0 + bob * 0.6)
	_rz("hal", -0.1 + (af + 0.2) * 0.4)   # near upright at rest, still swings on attacks
	_sc("flameG", Vector3(1.0, 1.0 + sin(t / 60.0) * 0.12 + fly * 0.8, 1.0))
	_sc("reactor", Vector3.ONE * (1.0 + (0.1 if step % 2 == 1 else 0.0)))
	_rx("reactor", t / 260.0)   # the turbine spins face-on
	_rz("cape", sin(t / 520.0) * 0.03 + fly * 0.35)
