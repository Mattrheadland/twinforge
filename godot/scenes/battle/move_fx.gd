# Per-move effects (graphics thread). battle.gd calls MoveFx.play on every
# landed hit, just before its own signature switch, so each special move gets
# a shape of its own on top of the shared sparks: crescent slashes, snapping
# jaws, glowing ground cracks with flying rocks, an energy nova with rays,
# falling light streaks, crystal spikes, a rising spiral ribbon.
# Everything is unshaded additive ribbons and simple meshes: no extra lights,
# no new particle programs, so it runs the same on the web build.
class_name MoveFx

const SWOOSH := preload("res://shaders/movefx/swoosh.gdshader")
const CRACK := preload("res://shaders/movefx/crack.gdshader")
static var _meshes := {}

static func play(b: Node, side: String, at: Vector3, col: Color, power: float, move: Dictionary) -> void:
	var fx: Fx = b.fx
	if fx == null:
		return
	var foot: Vector3 = b.F[side].global_position
	var facing: float = b.F[side].facing
	var cam: Camera3D = b.cam
	var s := clampf(0.8 + power * 0.3, 0.8, 1.6)
	match String(move.get("sig", "")):
		"slash": _slash(fx, cam, at, col, s, 3)
		"bite": _bite(fx, cam, at, col, s)
		"quake": _quake(fx, foot, at, col, s)
		"nova": _nova(fx, cam, at, col, s)
		"rain": _rain(fx, cam, at, col, s)
		"spikes": _spikes(fx, foot, facing, col, s)
		"spiral": _spiral(fx, foot, col, s)
		"":
			pass
		_:
			_slash(fx, cam, at, col, s * 0.8, 1)

## Compile everything once behind the battle's warm-up cover.
static func warm(b: Node) -> void:
	var fx: Fx = b.fx
	var cam: Camera3D = b.cam
	var at := Vector3(0, 1.2, 0.5)
	var col := Color(1.0, 0.55, 0.15)
	_slash(fx, cam, at, col, 1.0, 1)
	_bite(fx, cam, at, col, 1.0)
	_quake(fx, Vector3(0, 0, 0.5), at, col, 1.0)
	_nova(fx, cam, at, col, 1.0)
	_rain(fx, cam, at, col, 1.0)
	_spikes(fx, Vector3(0, 0, 0.5), 1.0, col, 1.0)
	_spiral(fx, Vector3(0, 0, 0.5), col, 1.0)

# ---------------------------------------------------------------- pieces
static func _swoosh_mat(fx: Fx, col: Color, energy := 4.0, tail := 0.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SWOOSH
	m.set_shader_parameter("noise_tex", fx.noise_tex)
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("tail", tail)
	return m

static func _node(fx: Fx, mesh: Mesh, m: Material, pos: Vector3, life: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(mi)
	mi.global_position = pos
	fx._free_later(mi, life)
	return mi

static func _face(mi: Node3D, cam: Camera3D, roll := 0.0) -> void:
	var to := cam.global_position - mi.global_position
	mi.basis = Basis.looking_at(-to, Vector3.UP) * Basis(Vector3.BACK, roll)

## Sweep a swoosh material's head along the ribbon, then fade it out.
static func _sweep(owner: Node, m: ShaderMaterial, dur: float, delay := 0.0, hold := 0.05, fade := 0.18) -> void:
	var tw := owner.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_method(func(v): m.set_shader_parameter("head", v), 0.0, 1.0 + float(m.get_shader_parameter("tail")), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, fade)

## Ribbon along an arc in the XY plane (radius r, angles a0..a1, width w).
static func _arc(r: float, a0: float, a1: float, w: float, seg := 28) -> ArrayMesh:
	var key := "arc%.2f_%.2f_%.2f_%.2f" % [r, a0, a1, w]
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in seg:
		var t0 := float(i) / seg
		var t1 := float(i + 1) / seg
		var quad := []
		for t in [t0, t1]:
			var a := lerpf(a0, a1, t)
			var ww := w * sin(PI * clampf(t, 0.0, 1.0)) * 0.9 + w * 0.1
			var d := Vector3(cos(a), sin(a), 0)
			quad.append([d * (r - ww * 0.5), Vector2(t, 0.0)])
			quad.append([d * (r + ww * 0.5), Vector2(t, 1.0)])
		for k in [0, 1, 3, 0, 3, 2]:
			st.set_uv(quad[k][1])
			st.set_normal(Vector3.BACK)
			st.add_vertex(quad[k][0])
	_meshes[key] = st.commit()
	return _meshes[key]

## Ribbon winding up around the Y axis.
static func _helix(r: float, h: float, turns: float, w: float, seg := 72) -> ArrayMesh:
	var key := "helix%.2f_%.2f_%.2f_%.2f" % [r, h, turns, w]
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in seg:
		var quad := []
		for t in [float(i) / seg, float(i + 1) / seg]:
			var a: float = t * turns * TAU
			var rr: float = r * (1.0 - t * 0.35)
			var c: Vector3 = Vector3(cos(a) * rr, t * h, sin(a) * rr)
			quad.append([c - Vector3(0, w * 0.5, 0), Vector2(t, 0.0)])
			quad.append([c + Vector3(0, w * 0.5, 0), Vector2(t, 1.0)])
		for k in [0, 1, 3, 0, 3, 2]:
			st.set_uv(quad[k][1])
			st.set_normal(Vector3.UP)
			st.add_vertex(quad[k][0])
	_meshes[key] = st.commit()
	return _meshes[key]

## Straight ribbon from (0, len) down to the origin.
static func _streak(ln: float, w: float) -> ArrayMesh:
	var key := "streak%.2f_%.2f" % [ln, w]
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := [[Vector3(-w * 0.5, ln, 0), Vector2(0, 0)], [Vector3(w * 0.5, ln, 0), Vector2(0, 1)],
		[Vector3(-w * 0.5, 0, 0), Vector2(1, 0)], [Vector3(w * 0.5, 0, 0), Vector2(1, 1)]]
	for k in [0, 1, 3, 0, 3, 2]:
		st.set_uv(v[k][1])
		st.set_normal(Vector3.BACK)
		st.add_vertex(v[k][0])
	_meshes[key] = st.commit()
	return _meshes[key]

static func _prism() -> Mesh:
	if not _meshes.has("prism"):
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.22
		c.height = 1.0
		c.radial_segments = 5
		c.rings = 1
		_meshes["prism"] = c
	return _meshes["prism"]

static func _rock() -> Mesh:
	if not _meshes.has("rock"):
		var sp := SphereMesh.new()
		sp.radius = 0.16
		sp.height = 0.26
		sp.radial_segments = 6
		sp.rings = 3
		_meshes["rock"] = sp
	return _meshes["rock"]

# ---------------------------------------------------------------- moves
static func _slash(fx: Fx, cam: Camera3D, at: Vector3, col: Color, s: float, n: int) -> void:
	for i in n:
		var m := _swoosh_mat(fx, col, 5.0, 0.5)
		var mi := _node(fx, _arc(1.15 * s, 2.4, -0.7, 0.46 * s), m, at + Vector3(0, 0.1 * i, 0.15), 0.6)
		_face(mi, cam, randf_range(-0.6, 0.6) + i * 0.5)
		_sweep(mi, m, 0.16, 0.035 * i, 0.06, 0.22)

static func _bite(fx: Fx, cam: Camera3D, at: Vector3, col: Color, s: float) -> void:
	var root := Node3D.new()
	fx.add_child(root)
	root.global_position = at
	_face(root, cam)
	root.scale = Vector3.ONE * 1.3
	fx._free_later(root, 0.6)
	var white := Color(1.0, 0.95, 0.9)
	for k in 2:
		var up := k == 0
		var jaw := Node3D.new()
		root.add_child(jaw)
		jaw.position = Vector3(0, 0.75 * s if up else -0.75 * s, 0.1)
		var m := _swoosh_mat(fx, col, 4.5, 3.0)
		m.set_shader_parameter("head", 1.2)
		var arc := MeshInstance3D.new()
		arc.mesh = _arc(0.8 * s, PI + 0.35 if up else 0.35, TAU - 0.35 if up else PI - 0.35, 0.22 * s)
		arc.material_override = m
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jaw.add_child(arc)
		var tm := fx.beam_mat(white, 4.0)
		for t in 5:
			var a := lerpf(PI + 0.7, TAU - 0.7, t / 4.0) if up else lerpf(0.7, PI - 0.7, t / 4.0)
			var d := Vector3(cos(a), sin(a), 0)
			var tooth := MeshInstance3D.new()
			tooth.mesh = _prism()
			tooth.material_override = tm
			tooth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tooth.position = d * 0.8 * s
			tooth.basis = Basis(Quaternion(Vector3.UP, -d)).scaled(Vector3(0.7, 0.45 * s, 0.7))
			jaw.add_child(tooth)
		var tw := jaw.create_tween()
		tw.tween_property(jaw, "position:y", 0.1 * s if up else -0.1 * s, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.12)
		tw.tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.22)
		tw.parallel().tween_property(jaw, "scale", Vector3.ONE * 1.25, 0.22)

static func _quake(fx: Fx, foot: Vector3, at: Vector3, col: Color, s: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(8.0, 8.0) * s
	q.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new()
	m.shader = CRACK
	m.set_shader_parameter("noise_tex", fx.noise_tex)
	m.set_shader_parameter("col", col)
	var mi := _node(fx, q, m, Vector3(foot.x, 0.04, foot.z + 0.2), 1.6)
	mi.rotation.y = randf() * TAU
	var tw := mi.create_tween()
	tw.tween_method(func(v): m.set_shader_parameter("grow", v), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.6)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.32, 0.26, 0.22)
	rm.roughness = 0.9
	rm.emission_enabled = true
	rm.emission = col * 0.4
	# the nine rocks share one MultiMesh: one draw call instead of nine
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _rock()
	mm.instance_count = 9
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = rm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(mmi)
	mmi.global_transform = Transform3D(Basis(), Vector3(foot.x, 0.05, foot.z))
	fx._free_later(mmi, 1.0)
	var rocks := []
	for i in 9:
		rocks.append({"pos": Vector3(randf_range(-1.8, 1.8) * s, 0.0, randf_range(-0.8, 0.9)),
			"rot0": Vector3(randf() * TAU, randf() * TAU, randf() * TAU), "sc": randf_range(0.7, 1.6) * s,
			"up": randf_range(1.0, 2.2) * s, "dur": randf_range(0.45, 0.65), "wait": randf_range(0.0, 0.12),
			"spin": Vector3(randf_range(-8, 8), randf_range(-8, 8), 0)})
	var place := func(time: float):
		if not is_instance_valid(mmi): return
		for i in 9:
			var r: Dictionary = rocks[i]
			var t := clampf((time - float(r.wait)) / float(r.dur), 0.0, 1.0)
			var rot: Vector3 = r.rot0 + r.spin * t
			var pos: Vector3 = r.pos + Vector3(0, float(r.up) * 4.0 * t * (1.0 - t), 0)
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(rot).scaled_local(Vector3.ONE * float(r.sc)), pos))
	place.call(0.0)
	mmi.create_tween().tween_method(place, 0.0, 0.77, 0.77)

static func _nova(fx: Fx, cam: Camera3D, at: Vector3, col: Color, s: float) -> void:
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	sp.radial_segments = 24
	sp.rings = 12
	var bm := fx.beam_mat(col, 1.3)
	bm.set_shader_parameter("alpha", 0.8)
	var ball := _node(fx, sp, bm, at, 0.7)
	ball.scale = Vector3.ONE * 0.2
	var tw := ball.create_tween().set_parallel(true)
	tw.tween_property(ball, "scale", Vector3.ONE * 1.5 * s, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v): bm.set_shader_parameter("alpha", v), 0.8, 0.0, 0.45)
	var hm := _swoosh_mat(fx, col.lightened(0.3), 4.0, 2.0)
	var halo := _node(fx, _arc(1.0, 0.0, TAU, 0.18, 48), hm, at, 0.7)
	_face(halo, cam)
	halo.scale = Vector3.ONE * 0.4
	halo.create_tween().tween_property(halo, "scale", Vector3.ONE * 2.6 * s, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_sweep(halo, hm, 0.12, 0.0, 0.1, 0.3)
	for i in 10:
		var rm := _swoosh_mat(fx, Color(1, 1, 1).lerp(col, 0.4), 5.0, 0.7)
		var ray := _node(fx, _streak(2.6 * s, 0.14), rm, at, 0.6)
		_face(ray, cam, TAU * i / 10.0 + randf_range(-0.15, 0.15))
		ray.basis = ray.basis * Basis(Vector3.BACK, PI)
		_sweep(ray, rm, 0.22, 0.0, 0.02, 0.2)

static func _rain(fx: Fx, cam: Camera3D, at: Vector3, col: Color, s: float) -> void:
	for i in 8:
		var m := _swoosh_mat(fx, col.lightened(0.25), 7.0, 1.2)
		var p := at + Vector3(randf_range(-1.3, 1.3) * s, -at.y + 0.05, randf_range(-0.4, 0.4))
		var mi := _node(fx, _streak(4.5, 0.2 * s), m, p, 0.7)
		var to := cam.global_position - p
		mi.basis = Basis.looking_at(Vector3(-to.x, 0, -to.z), Vector3.UP)
		_sweep(mi, m, 0.2, 0.04 * i, 0.02, 0.18)

static func _spikes(fx: Fx, foot: Vector3, facing: float, col: Color, s: float) -> void:
	# seven thorns in one MultiMesh: one draw call instead of seven
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _prism()
	mm.instance_count = 7
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = fx.beam_mat(col, 1.7)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(mmi)
	mmi.global_transform = Transform3D()
	fx._free_later(mmi, 1.1)
	var sp := []
	for i in 7:
		var x := foot.x + (-1.5 + i * 0.5) * s
		sp.append({"x": x, "z": foot.z + randf_range(-0.5, 0.4), "h": randf_range(1.1, 2.0) * s * (1.0 - absf(i - 3) * 0.12),
			"tilt": Vector3(randf_range(-0.2, 0.2), randf() * TAU, (x - foot.x) * -0.18), "wait": 0.025 * absf(i - 3)})
	var place := func(time: float):
		if not is_instance_valid(mmi): return
		for i in 7:
			var d: Dictionary = sp[i]
			var t := time - float(d.wait)
			var h: float = d.h
			var sc := Vector3(1.0, 0.01, 1.0) * s
			var y := 0.0
			if t >= 0.0 and t < 0.1:   # shoot up (back ease out, as the old tween)
				var u := t / 0.1 - 1.0
				var e := 1.0 + 2.70158 * u * u * u + 1.70158 * u * u
				sc = sc.lerp(Vector3(s, h, s), e)
				y = h * 0.5 * clampf(t / 0.1, 0.0, 1.0)
			elif t >= 0.1 and t < 0.5:
				sc = Vector3(s, h, s)
				y = h * 0.5
			elif t >= 0.5:   # sink back (quad ease in)
				var q := clampf((t - 0.5) / 0.25, 0.0, 1.0)
				q *= q
				sc = Vector3(s, h, s).lerp(Vector3(s * 0.3, 0.01, s * 0.3), q)
				y = h * 0.5 * (1.0 - q)
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(d.tilt).scaled_local(sc), Vector3(d.x, y, d.z)))
	place.call(0.0)
	mmi.create_tween().tween_method(place, 0.0, 0.85, 0.85)

static func _spiral(fx: Fx, foot: Vector3, col: Color, s: float) -> void:
	for k in 2:
		var m := _swoosh_mat(fx, col if k == 0 else col.lightened(0.35), 4.5, 0.5)
		var mi := _node(fx, _helix(1.0 * s, 3.2 * s, 2.25, 0.3 * s), m, Vector3(foot.x, 0.05, foot.z), 1.0)
		mi.rotation.y = PI * k
		var tw := mi.create_tween().set_parallel(true)
		tw.tween_property(mi, "rotation:y", mi.rotation.y + TAU * 0.6, 0.8)
		_sweep(mi, m, 0.5, 0.06 * k, 0.05, 0.25)
