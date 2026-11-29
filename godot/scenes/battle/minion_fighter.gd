# A board minion as a fight foe. Builds the board's procedural figure
# (board/minions.gd, from src/render3d/minion-rigs.js) and drives it with the
# same pose values battle.gd sets on every Fighter: the body squash, lean
# spring, hop, recoil and KO topple ride this node, and the arm, head, jaw and
# tail values swing the figure's own parts on top of its idle personality.
# There is no skeleton or toy shader, so every Fighter call that touched
# those is replaced here; battle.gd uses it exactly like a toy.
class_name MinionFighter
extends Fighter

const INK_WIDTH := 0.009   # the toys' ink line (Fighter.setup), kept the same on screen

var fig: MinionFigure
var holder: Node3D
var _flash_was := 0.0
var home_z := 0.0   # a pack member's place behind the front one (scenes/battle/minion_pack.gd)

func setup_minion(id: String) -> void:
	holder = Node3D.new()
	holder.name = "minion"
	holder.rotation.y = PI * 0.5   # figures face +Z, fighters face +X
	add_child(holder)
	fig = Minions.build(id) as MinionFigure
	# 50-70% of a fight toy's height, per minion (board/minion_size.gd), measured
	# against its own boss when the boss is smaller than a standard toy, so no
	# minion outgrows its boss (Remy's squirrels, Bassford's crabs)
	var stand := MinionSize.scale_for(id, fig, MinionSize.FIGHT_TOY * minf(1.0, _boss_size(id)))
	holder.scale = Vector3.ONE * stand
	holder.add_child(fig)
	fig.set_process(false)   # posed from pose() so the fight's swings land after its idle
	_ink(fig, INK_WIDTH / stand)
	# battle.gd reads the fighter's height, front and muzzle from mesh's box;
	# an empty, invisible stand-in carries the figure's box in this node's space.
	var box := _box(fig, holder.transform * fig.transform)
	mesh = MeshInstance3D.new()
	mesh.name = "box"
	mesh.mesh = _AabbMesh.make(box)
	mesh.visible = false
	add_child(mesh)
	for b in ["tail", "arm_front", "arm_back", "head", "lean"]:
		_spring[b] = {"x": 0.0, "v": 0.0}
	for k in POSE_KEYS:
		_home[k] = get(k)
	_home["children"] = get_children()

## The size of the toy whose minion this is (Data.minion_of: boss -> minion); 1.0 if none.
static func _boss_size(id: String) -> float:
	for boss in Data.minion_of:
		if String(Data.minion_of[boss]) == id:
			return TFLook.size(String(boss))
	return 1.0

func reset() -> void:
	for k in POSE_KEYS:
		set(k, _home[k])
	for b in _spring:
		_spring[b] = {"x": 0.0, "v": 0.0}
	_t = 0.0
	_flash_was = 0.0
	home_z = 0.0
	visible = true
	if blob:
		blob.visible = true
	scale = Vector3.ONE
	rotation = Vector3.ZERO
	var keep: Array = _home.get("children", [])
	for c in get_children():
		if c != blob and not keep.has(c):
			c.queue_free()

func pose(dt: float) -> void:
	_t += dt
	var breathe := sin(_t * 2.2) * 0.018 * sway
	hit_kick = move_toward(hit_kick, 0.0, dt * 3.5)
	var lean_total := lean - hit_kick * 0.35
	var sq := squash + breathe
	scale = Vector3(1.0 - sq * 0.45, 1.0 + sq, 1.0 - sq * 0.45)
	var lean_s := _spr("lean", lean_total, 220.0, 20.0, dt)
	rotation = Vector3(0.0, (0.0 if facing > 0 else PI), -lean_s + tilt)
	position = Vector3(base_x + offset.x - hit_kick * 0.25 * facing, offset.y, offset.z + home_z)
	# the figure's own idle and reactions first, then the fight's swings on top
	fig._process(dt)
	var af := _spr("arm_front", arm_f + sin(_t * 2.2) * 0.06 * sway, 70.0, 9.0, dt)
	var ab := _spr("arm_back", arm_b + sin(_t * 2.2 + 1.0) * 0.06 * sway, 70.0, 9.0, dt)
	var dh := _spr("head", head + sin(_t * 2.2 + 0.6) * 0.03 * sway, 90.0, 12.0, dt)
	var tl := _spr("tail", tail + sin(_t * 1.7) * 0.10 * sway, 40.0, 5.0, dt)
	# a negative X turn swings a limb forward (minion_figure.gd); right side is the near one
	for n in ["arm_r", "fin_r", "claw_r"]:
		fig._r(n, -af * 0.9, 0, 0)
	for n in ["arm_l", "fin_l", "claw_l"]:
		fig._r(n, -ab * 0.9, 0, 0)
	fig._r("pincer_r", 0, 0, af * 0.4)
	fig._r("pincer_l", 0, 0, -ab * 0.4)
	fig._r("head", dh * 0.8, 0, 0)
	fig._r("jaw", jaw * 0.9, 0, 0)
	fig._r("hat", -dh * 0.5, 0, 0)
	fig._r("tail", 0, tl * 0.8, 0)
	# a fresh hit lights the figure's white flash (battle.gd sets flash on impact)
	if flash > _flash_was + 0.2:
		fig.hit()
	flash = move_toward(flash, 0.0, dt * 4.0)
	_flash_was = flash
	if blob:
		blob.global_position = Vector3(global_position.x, 0.025, global_position.z)
		blob.transparency = clamp(abs(tilt) * 0.8 + max(offset.y, 0.0) * 0.6, 0.0, 0.9)

# The toys' inverted-hull ink line on each part's painted surface, on copies so
# the board's shared materials stay as they are.
static func _ink(n: Node, width: float) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var base: Material = mi.mesh.surface_get_material(0)
			if base != null:
				var m: Material = base.duplicate()
				var ink := ShaderMaterial.new()
				ink.shader = load("res://shaders/ink.gdshader")
				ink.set_shader_parameter("width", width)
				m.next_pass = ink
				mi.set_surface_override_material(0, m)
	for c in n.get_children():
		_ink(c, width)

# Combined box of every mesh under n, in the space that `xf` maps n into.
static func _box(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out = xf * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for c in n.get_children():
		if c is Node3D:
			var b := _box(c, xf * (c as Node3D).transform)
			if b.size == Vector3.ZERO:
				continue
			out = b if first else out.merge(b)
			first = false
	return out

# A never-drawn mesh whose get_aabb() is exactly the given box.
class _AabbMesh:
	static func make(box: AABB) -> ArrayMesh:
		var m := ArrayMesh.new()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([box.position, box.end, box.position])
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m
