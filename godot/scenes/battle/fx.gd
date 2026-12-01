# Effects for the sample fight: particle bursts with trails and bounces,
# energy orb and beam, shockwave distortion, scorch decal, 3D impact words,
# crystal answer gems, haunted roots, ghost wisps, falling leaves, confetti.
class_name Fx
extends Node3D

var arena: Arena
var noise_tex: ImageTexture
var star_tex: ImageTexture
var font: FontVariation

var lite := false  # Compatibility renderer (web): no particle trails

func setup(a: Arena) -> void:
	arena = a
	lite = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	noise_tex = a.noise_tex
	if _star_cache == null:
		_star_cache = _star_texture()  # baked pixel by pixel, so once per page load
	star_tex = _star_cache
	font = FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9

func _star_texture() -> ImageTexture:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (x + 0.5) / n * 2.0 - 1.0
			var v := (y + 0.5) / n * 2.0 - 1.0
			var r := sqrt(u * u + v * v)
			var spikes := exp(-abs(u) * 30.0) * exp(-abs(v) * 3.5) + exp(-abs(v) * 30.0) * exp(-abs(u) * 3.5)
			var glow := exp(-r * 6.0)
			var a: float = clamp(spikes + glow, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

static var _star_cache: ImageTexture
static var _ramps := {}
static var _curves := {}
static var _meshes := {}
static var _pool: FxPool

func pool() -> FxPool:
	if not is_instance_valid(_pool):
		_pool = FxPool.new()
		_pool.name = "FxPool"
		get_tree().root.add_child.call_deferred(_pool)
	return _pool

func _ramp(cols: Array, offs: Array) -> GradientTexture1D:
	var rk := str(cols) + str(offs)
	if _ramps.has(rk):
		return _ramps[rk]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	g.colors = PackedColorArray(cols)
	var t := GradientTexture1D.new()
	t.gradient = g
	_ramps[rk] = t
	return t

func _curve(points: Array) -> CurveTexture:
	var ck := str(points)
	if _curves.has(ck):
		return _curves[ck]
	var c := Curve.new()
	for p in points:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	_curves[ck] = t
	return t

func _free_later(n: Node, sec: float) -> void:
	if n.has_meta("pooled"):
		get_tree().create_timer(sec, true, false, false).timeout.connect(n.hide)
	else:
		get_tree().create_timer(sec, true, false, false).timeout.connect(n.queue_free)

# ---------- reused effect nodes ----------
# The fight is the same every loop, so each effect that builds meshes, lights
# or materials (orb, beam, shockwave, rings, scorch, gems, roots, shield) keeps
# the nodes it built the first time and reuses them in the same order on every
# later loop. Nothing new is made after the warm-up rehearsal.
var _slots := {}
var _slot_next := {}

func _slot(key: String, make: Callable) -> Node:
	var list: Array = _slots.get(key, [])
	var i: int = _slot_next.get(key, 0)
	_slot_next[key] = i + 1
	if i < list.size() and is_instance_valid(list[i]):
		var n: Node = list[i]
		n.visible = true
		return n
	var made: Node = make.call()
	made.set_meta("pooled", true)
	add_child(made)
	if i < list.size():
		list[i] = made
	else:
		list.append(made)
	_slots[key] = list
	return made

func reset_slots() -> void:
	for key in _slots:
		for n in _slots[key]:
			if is_instance_valid(n):
				n.visible = false
	_slot_next.clear()

# Generic one-shot burst. opts: amount, life, speed, spread, gravity, size, color(s), trail, bounce, star, dir, damp, shape_r
func burst(at: Vector3, o := {}) -> GPUParticles3D:
	var key := str(o)
	var pl := pool()
	var reused := pl.take(key)
	var loop: bool = o.get("loop", false)
	if reused:
		reused.one_shot = not loop
		reused.position = at
		reused.visible = true
		reused.restart()
		if not loop:
			get_tree().create_timer(reused.lifetime + 1.0, true, false, false).timeout.connect(pl.release.bind(key, reused))
		return reused
	var p := GPUParticles3D.new()
	p.amount = o.get("amount", 60)
	p.lifetime = o.get("life", 1.0)
	p.one_shot = not loop
	p.explosiveness = o.get("explode", 1.0)
	p.randomness = 0.5
	p.fixed_fps = 0
	p.visibility_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 12, 16))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = o.get("shape_r", 0.1)
	if o.has("box"):
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = o["box"]
	pm.direction = o.get("dir", Vector3.UP)
	pm.spread = o.get("spread", 180.0)
	pm.initial_velocity_min = o.get("speed", 4.0) * 0.4
	pm.initial_velocity_max = o.get("speed", 4.0)
	pm.gravity = o.get("gravity", Vector3(0, -9.0, 0))
	pm.damping_min = o.get("damp", 0.0)
	pm.damping_max = o.get("damp", 0.0) * 1.5
	pm.scale_min = o.get("size", 1.0) * 0.5
	pm.scale_max = o.get("size", 1.0)
	pm.scale_curve = _curve([Vector2(0, 1), Vector2(0.7, 0.8), Vector2(1, 0)])
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.angular_velocity_min = o.get("spin", 0.0) * -1.0
	pm.angular_velocity_max = o.get("spin", 0.0)
	pm.color_ramp = _ramp(o.get("cols", [Color(1, 0.95, 0.7, 1), Color(1, 0.5, 0.1, 1), Color(0.6, 0.1, 0.0, 0)]), o.get("offs", [0.0, 0.4, 1.0]))
	if o.has("initial_cols"):
		pm.color_initial_ramp = _ramp(o["initial_cols"], o.get("initial_offs", [0.0, 0.5, 1.0]))
	if o.get("turb", 0.0) > 0.0:
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = o["turb"]
		pm.turbulence_influence_min = 0.1
		pm.turbulence_influence_max = 0.3
	if o.get("bounce", false):
		pm.collision_mode = ParticleProcessMaterial.COLLISION_RIGID
		pm.collision_bounce = 0.35
		pm.collision_friction = 0.3
		pm.collision_use_scale = true
	p.process_material = pm
	var energy: float = o.get("energy", 4.0)
	if o.get("trail", false) and lite:
		# web look: stretched streaks aligned to their velocity stand in for trails
		pm.particle_flag_align_y = true
		pm.angle_min = 0.0
		pm.angle_max = 0.0
		var sq := QuadMesh.new()
		var sz: float = o.get("size", 1.0)
		sq.size = Vector2(0.05 * sz, o.get("speed", 4.0) * o.get("trail_life", 0.12) * 0.9 + 0.08)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sm.vertex_color_use_as_albedo = true
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sm.albedo_texture = arena.soft_dot()
		sm.albedo_color = Color(energy, energy, energy, 1)
		sq.material = sm
		p.draw_pass_1 = sq
	elif o.get("trail", false):
		p.trail_enabled = true
		p.trail_lifetime = o.get("trail_life", 0.12)
		var rm := RibbonTrailMesh.new()
		rm.shape = RibbonTrailMesh.SHAPE_CROSS
		rm.size = o.get("size", 1.0) * 0.05
		rm.sections = 4
		rm.section_length = 0.1
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.use_particle_trails = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(energy, energy, energy, 1)
		rm.material = m
		p.draw_pass_1 = rm
	elif o.has("mesh"):
		var mesh: Mesh = o["mesh"]
		p.draw_pass_1 = mesh
	else:
		var q := QuadMesh.new()
		var s: float = o.get("quad", 0.25)
		q.size = Vector2(s, s)
		var tex: Texture2D = star_tex if o.get("star", false) else arena.soft_dot()
		q.material = arena.billboard_mat(Color(1, 1, 1, 1), energy, o.get("add", true), tex)
		p.draw_pass_1 = q
	p.position = at
	if pl.is_inside_tree():
		pl.add_child(p)
	else:
		pl.add_child.call_deferred(p)
	p.emitting = true
	if not loop:
		get_tree().create_timer(p.lifetime + 1.0, true, false, false).timeout.connect(pl.release.bind(key, p))
	return p

## A trail behind a flying prop: one emitter that follows it for the whole
## flight (one draw call) instead of a fresh little burst every few frames.
## o must carry "loop": true. Stop it with end_trail(p, o) on arrival.
func trail(at: Vector3, o: Dictionary) -> GPUParticles3D:
	return burst(at, o)

func end_trail(p: GPUParticles3D, o: Dictionary) -> void:
	if not is_instance_valid(p) or not p.emitting:
		return
	p.emitting = false
	get_tree().create_timer(p.lifetime + 0.2, true, false, false).timeout.connect(pool().release.bind(str(o), p))

func sparks(at: Vector3, col := Color(1.0, 0.55, 0.15), amount := 90) -> void:
	burst(at, {"amount": amount, "life": 0.9, "speed": 9.0, "size": 1.0, "trail": true, "trail_life": 0.1, "bounce": true, "energy": 6.0,
		"cols": [Color(1, 1, 0.9, 1), col, Color(col.r * 0.6, col.g * 0.3, 0, 0)], "offs": [0.0, 0.3, 1.0]})
	burst(at, {"amount": 14, "life": 0.35, "speed": 0.5, "size": 1.0, "quad": 0.7, "star": true, "energy": 3.0, "gravity": Vector3.ZERO,
		"cols": [Color(1, 1, 1, 1), col, Color(col.r, col.g, col.b, 0)], "offs": [0.0, 0.3, 1.0]})

func smoke(at: Vector3, col := Color(0.25, 0.22, 0.32), amount := 26, size := 2.2) -> void:
	burst(at, {"amount": amount, "life": 2.2, "speed": 2.2, "size": size, "quad": 1.0, "add": false, "energy": 1.0, "damp": 2.0, "gravity": Vector3(0, 0.6, 0), "turb": 0.6, "spin": 40.0,
		"cols": [Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.75), Color(col.r, col.g, col.b, 0.0)], "offs": [0.0, 0.15, 1.0]})

func dust(at: Vector3, amount := 30) -> void:
	burst(at, {"amount": amount, "life": 1.6, "speed": 3.0, "dir": Vector3.UP, "spread": 70.0, "size": 1.6, "quad": 0.9, "add": false, "energy": 1.0, "damp": 2.5, "gravity": Vector3(0, -0.5, 0),
		"cols": [Color(0.5, 0.38, 0.4, 0.0), Color(0.5, 0.38, 0.4, 0.7), Color(0.4, 0.3, 0.35, 0.0)], "offs": [0.0, 0.1, 1.0]})

func debris(at: Vector3, amount := 24, extra := {}) -> void:
	var bm: BoxMesh = _meshes.get("debris")
	if bm == null:
		bm = BoxMesh.new()
		bm.size = Vector3(0.06, 0.045, 0.05)
		bm.material = arena.carved(Color(0.3, 0.2, 0.25), Color(0.45, 0.3, 0.35))
		_meshes["debris"] = bm
	var o := {"amount": amount, "life": 1.6, "speed": 6.0, "dir": Vector3.UP, "spread": 55.0, "size": 1.4, "mesh": bm, "bounce": true, "spin": 300.0,
		"cols": [Color.WHITE, Color.WHITE, Color.WHITE], "offs": [0.0, 0.5, 1.0]}
	o.merge(extra, true)
	burst(at, o)

## Dust and chips along a floor crack from a to b, as one emitter each that
## spreads its puffs over the first `spread` seconds (two draw calls, not ten).
func crack_dust(a: Vector3, b: Vector3, dust_n := 50, debris_n := 20, spread := 0.25) -> void:
	var mid := (a + b) * 0.5
	var half := Vector3(snappedf(absf(b.x - a.x) * 0.5, 0.25), 0.05, 0.1)   # snapped so the pool reuses them
	var ex := 1.0 - spread / 1.6
	burst(mid, {"amount": dust_n, "life": 1.6, "explode": ex, "box": half, "speed": 3.0, "dir": Vector3.UP, "spread": 70.0, "size": 1.6, "quad": 0.9, "add": false, "energy": 1.0, "damp": 2.5, "gravity": Vector3(0, -0.5, 0),
		"cols": [Color(0.5, 0.38, 0.4, 0.0), Color(0.5, 0.38, 0.4, 0.7), Color(0.4, 0.3, 0.35, 0.0)], "offs": [0.0, 0.1, 1.0]})
	debris(mid + Vector3(0, 0.1, 0), debris_n, {"explode": ex, "box": half})

func leaves(at: Vector3, amount := 40) -> void:
	var q: QuadMesh = _meshes.get("leaf")
	if q == null:
		q = QuadMesh.new()
		q.size = Vector2(0.1, 0.065)
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.7
		q.material = m
		_meshes["leaf"] = q
	burst(at, {"amount": amount, "life": 3.0, "speed": 3.0, "dir": Vector3.UP, "spread": 80.0, "size": 1.0, "mesh": q, "gravity": Vector3(0, -1.6, 0), "damp": 1.5, "turb": 1.5, "spin": 400.0,
		"cols": [Color.WHITE, Color.WHITE, Color(1, 1, 1, 1)], "offs": [0.0, 0.5, 1.0],
		"initial_cols": [Color(1.0, 0.5, 0.1), Color(0.55, 0.2, 0.6), Color(0.15, 0.6, 0.6)]})

func confetti(at: Vector3) -> void:
	var q: QuadMesh = _meshes.get("confetti")
	if q == null:
		q = QuadMesh.new()
		q.size = Vector2(0.075, 0.045)
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.metallic = 0.6
		m.roughness = 0.25
		m.emission_enabled = true
		m.emission = Color(0.2, 0.2, 0.2)
		q.material = m
		_meshes["confetti"] = q
	burst(at, {"amount": 220, "life": 4.0, "speed": 9.0, "dir": Vector3.UP, "spread": 40.0, "size": 1.0, "mesh": q, "gravity": Vector3(0, -3.0, 0), "damp": 2.2, "turb": 1.2, "spin": 720.0,
		"cols": [Color.WHITE, Color.WHITE, Color.WHITE], "offs": [0.0, 0.5, 1.0], "shape_r": 0.3,
		"initial_cols": [Color(0.84, 0.15, 0.24), Color(1.0, 0.79, 0.08), Color(0.11, 0.31, 0.85), Color(0.18, 0.62, 0.27), Color(0.42, 0.25, 0.63)], "initial_offs": [0.0, 0.25, 0.5, 0.75, 1.0]})

func stars(at: Vector3, amount := 40) -> void:
	burst(at, {"amount": amount, "life": 1.6, "speed": 5.0, "size": 1.0, "quad": 0.35, "star": true, "energy": 4.0, "gravity": Vector3(0, -2.0, 0), "damp": 1.5, "spin": 180.0,
		"cols": [Color(1, 1, 0.8, 1), Color(1, 0.8, 0.1, 1), Color(1, 0.5, 0.0, 0)], "offs": [0.0, 0.5, 1.0]})

# ---------- energy ----------
func beam_mat(col: Color, energy: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/beam.gdshader")
	m.set_shader_parameter("noise_tex", noise_tex)
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("energy", energy)
	return m

func orb(at: Vector3, col: Color, r := 0.3) -> MeshInstance3D:
	var mi: MeshInstance3D = _slot("orb%s" % r, func():
		var n := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = r
		sp.height = r * 2.0
		n.mesh = sp
		n.material_override = beam_mat(col, 5.0)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return n)
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("energy", 5.0)
	m.set_shader_parameter("alpha", 1.0)
	mi.scale = Vector3.ONE
	mi.position = at
	return mi

func beam(from: Vector3, to: Vector3, col: Color, r := 0.18) -> MeshInstance3D:
	var blen := from.distance_to(to)
	var mi: MeshInstance3D = _slot("beam%s" % r, func():
		var n := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = blen
		c.radial_segments = 16
		c.rings = 8
		n.mesh = c
		n.material_override = beam_mat(col, 6.0)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return n)
	var cy: CylinderMesh = mi.mesh
	if abs(cy.height - blen) > 0.001:
		cy.height = blen
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("energy", 6.0)
	m.set_shader_parameter("alpha", 1.0)
	m.set_shader_parameter("speed", -8.0)
	mi.scale = Vector3.ONE
	mi.global_position = (from + to) * 0.5
	var dir := (to - from).normalized()
	mi.basis = Basis(Quaternion(Vector3.UP, dir))
	return mi

func light(at: Vector3, col: Color, energy: float, rng := 6.0, shadow := false) -> OmniLight3D:
	var l: OmniLight3D = _slot("light%s" % shadow, func(): return OmniLight3D.new())
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadow
	l.light_volumetric_fog_energy = 2.5
	l.position = at
	return l

func shockwave(at: Vector3, face_cam: Camera3D, size := 5.0, life := 0.6) -> void:
	var mi: MeshInstance3D = _slot("shock", func():
		var n := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		n.mesh = q
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://shaders/shockwave_lite.gdshader") if lite else preload("res://shaders/shockwave.gdshader")
		n.material_override = sm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return n)
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("alpha", 1.0)
	mi.global_position = at
	mi.look_at(face_cam.global_position, Vector3.UP)
	mi.rotate_object_local(Vector3.UP, PI)
	mi.scale = Vector3.ONE * 0.2
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * size, life).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, life)
	_free_later(mi, life + 0.1)

func ground_ring(at: Vector3, col: Color, size := 4.0, life := 0.7) -> void:
	var mi: MeshInstance3D = _slot("ring", func():
		var n := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.42
		tm.outer_radius = 0.5
		tm.rings = 48
		n.mesh = tm
		n.material_override = beam_mat(col, 5.0)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return n)
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("energy", 5.0)
	m.set_shader_parameter("alpha", 1.0)
	mi.position = at + Vector3(0, 0.05, 0)
	mi.scale = Vector3(0.3, 0.15, 0.3)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(size, 0.4, size), life).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v): m.set_shader_parameter("alpha", v), 1.0, 0.0, life)
	_free_later(mi, life + 0.1)

func scorch(at: Vector3, size := 2.4) -> Node3D:
	if lite:
		return _scorch_lite(at, size)
	var d := Decal.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(0.05, 0.03, 0.04, 0.95), Color(0.1, 0.05, 0.05, 0.6), Color(0, 0, 0, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	d.texture_albedo = t
	var ge := Gradient.new()
	ge.offsets = PackedFloat32Array([0.0, 0.35, 0.6])
	ge.colors = PackedColorArray([Color(1, 0.4, 0.05, 1), Color(0.6, 0.1, 0.0, 1), Color(0, 0, 0, 1)])
	var te := GradientTexture2D.new()
	te.gradient = ge
	te.fill = GradientTexture2D.FILL_RADIAL
	te.fill_from = Vector2(0.5, 0.5)
	te.fill_to = Vector2(1.0, 0.5)
	d.texture_emission = te
	d.emission_energy = 3.0
	d.size = Vector3(size, 1.0, size)
	d.position = at
	add_child(d)
	var tw := create_tween()
	tw.tween_property(d, "emission_energy", 0.0, 3.0)
	return d

func _scorch_lite(at: Vector3, size: float) -> Node3D:
	# web look has no decals: a dark ground disc plus a glowing ember disc that cools
	var root: Node3D = _slot("scorch%s" % size, func(): return _scorch_lite_build(size))
	root.position = at + Vector3(0, 0.03, 0)
	var ember: StandardMaterial3D = root.get_meta("ember")
	ember.albedo_color = Color(3.0, 1.0, 0.15, 1.0)
	create_tween().tween_property(ember, "albedo_color", Color(0, 0, 0, 1), 3.0)
	return root

func _scorch_lite_build(size: float) -> Node3D:
	var root := Node3D.new()
	for k in 2:
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(size, size) * (1.0 if k == 0 else 0.75)
		mi.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = arena.soft_dot(128)
		if k == 0:
			m.albedo_color = Color(0.03, 0.02, 0.03, 0.9)
		else:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.albedo_color = Color(3.0, 1.0, 0.15, 1.0)
			root.set_meta("ember", m)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = 0.005 * k
		root.add_child(mi)
	return root

# ---------- words ----------
func word(text: String, at: Vector3, col: Color, size := 1.0, life := 1.1) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 200
	l.fixed_size = true
	l.pixel_size = 0.00055 * size
	l.outline_size = 56
	l.outline_modulate = Color(0.078, 0.067, 0.102)
	l.modulate = col
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	l.position = at
	l.scale = Vector3.ONE * 0.1
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * 1.25, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector3.ONE, 0.1)
	tw.parallel().tween_property(l, "position", at + Vector3(0, 0.5, 0), life)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.25)
	_free_later(l, life + 0.6)
	return l

# ---------- crystal answer gems ----------
func gem_mesh() -> ArrayMesh:
	if _meshes.has("gem"):
		return _meshes["gem"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0, 0.42, 0)
	var bot := Vector3(0, -0.5, 0)
	var ring := []
	for i in 6:
		var a := TAU * i / 6.0
		ring.append(Vector3(cos(a) * 0.3, 0.08, sin(a) * 0.3))
	var crown := []
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		crown.append(Vector3(cos(a) * 0.18, 0.3, sin(a) * 0.18))
	for i in 6:
		var j := (i + 1) % 6
		for tri in [[ring[i], crown[i], ring[j]], [crown[i], top, crown[(i + 1) % 6]], [ring[j], crown[i], crown[(i + 1) % 6]], [ring[i], ring[j], bot]]:
			st.add_vertex(tri[0]); st.add_vertex(tri[1]); st.add_vertex(tri[2])
	st.generate_normals()
	_meshes["gem"] = st.commit()
	return _meshes["gem"]

func gem(at: Vector3, label: String, col: Color) -> Node3D:
	var root: Node3D = _slot("gem", func(): return _gem_build(col))
	root.position = at
	root.scale = Vector3.ONE
	var m: StandardMaterial3D = root.get_meta("mat")
	m.albedo_color = Color(col.r, col.g, col.b, 0.55)
	m.emission = col
	m.emission_energy_multiplier = 1.15 if lite else 0.9
	var l: Label3D = root.get_meta("label")
	l.text = label
	var gl: OmniLight3D = root.get_meta("light")
	gl.light_color = col
	gl.light_energy = 1.0
	return root

func _gem_build(col: Color) -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = gem_mesh()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.2
	m.metallic_specular = 1.0
	m.roughness = 0.04
	# refraction reads the screen back every frame; the web build leans on rim and glow instead
	m.refraction_enabled = not lite
	m.refraction_scale = 0.08
	m.rim_enabled = true
	m.rim = 1.0
	m.rim_tint = 0.2
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.15 if lite else 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.scale = Vector3.ONE * 0.9
	root.add_child(mi)
	var l := Label3D.new()
	l.font = font
	l.font_size = 160
	l.pixel_size = 0.0035
	l.outline_size = 40
	l.outline_modulate = Color(0.078, 0.067, 0.102)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	# draw the number after the see-through crystal so it always reads clearly
	l.render_priority = 2
	l.outline_render_priority = 1
	l.position = Vector3(0, 0.0, 0)
	root.add_child(l)
	var gl := OmniLight3D.new()
	gl.light_color = col
	gl.light_energy = 1.0
	gl.omni_range = 2.0
	root.add_child(gl)
	root.set_meta("mat", m)
	root.set_meta("light", gl)
	root.set_meta("mesh", mi)
	root.set_meta("label", l)
	return root

# ---------- haunted roots ----------
func roots(center: Vector3, count := 7) -> Array:
	# All roots of one burst are one mesh (one draw call), built once per count
	# around the origin and moved into place. They grow up out of the floor,
	# hold, then sink back (the shader's grow was never animated, so before this
	# they were drawn but every pixel was discarded).
	var mk := "roots_%d" % count
	if not _meshes.has(mk):
		var rng := RandomNumberGenerator.new()
		rng.seed = 42
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in count:
			var a := TAU * i / count + rng.randf_range(-0.3, 0.3)
			var r0 := rng.randf_range(1.0, 1.5)
			var base := Vector3(cos(a) * r0, -0.3, sin(a) * r0 * 0.8)
			var pts := PackedVector3Array()
			var rad := PackedFloat32Array()
			var h := rng.randf_range(1.6, 2.6)
			for k in 9:
				var t := k / 8.0
				var inward := -base * Vector3(1, 0, 1) * t * 0.75
				pts.append(base + inward + Vector3(sin(t * 5.0 + i) * 0.15, t * h, cos(t * 4.0 + i) * 0.12))
				rad.append(lerp(0.2, 0.025, t))
			st.append_from(arena._tube(pts, rad, 7), 0, Transform3D())
		_meshes[mk] = st.commit()
	var mi: MeshInstance3D = _slot(mk, func():
		var n := MeshInstance3D.new()
		n.mesh = _meshes[mk]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rm := ShaderMaterial.new()
		rm.shader = preload("res://shaders/root.gdshader")
		n.material_override = rm
		return n)
	mi.position = center
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("grow", 0.0)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("grow", v), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.45)
	tw.tween_method(func(v: float): m.set_shader_parameter("grow", v), 1.0, 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return [mi]

func ghosts(center: Vector3, life := 3.0) -> GPUParticles3D:
	var pl := pool()
	var key := "ghosts"
	var p := pl.take(key)
	if p:
		p.position = center
		p.visible = true
		p.restart()
		get_tree().create_timer(life, true, false, false).timeout.connect(func(): p.emitting = false)
		get_tree().create_timer(life + 3.0, true, false, false).timeout.connect(pl.release.bind(key, p))
		return p
	p = GPUParticles3D.new()
	p.amount = 46
	p.lifetime = 2.2
	p.visibility_aabb = AABB(Vector3(-10, -2, -10), Vector3(20, 10, 20))
	if lite:
		p.amount = 90
	else:
		p.trail_enabled = true
		p.trail_lifetime = 0.45
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 3.2
	pm.emission_ring_inner_radius = 2.4
	pm.emission_ring_height = 0.6
	pm.gravity = Vector3(0, 0.8, 0)
	pm.orbit_velocity_min = 0.25
	pm.orbit_velocity_max = 0.45
	pm.radial_velocity_min = -0.6
	pm.radial_velocity_max = -0.2
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.color_ramp = _ramp([Color(0.7, 0.4, 1, 0), Color(0.75, 0.5, 1, 1), Color(0.4, 0.2, 0.9, 0)], [0.0, 0.3, 1.0])
	p.process_material = pm
	if not lite:
		var tm := TubeTrailMesh.new()
		tm.radius = 0.07
		tm.radial_steps = 6
		tm.sections = 6
		tm.section_length = 0.12
		tm.curve = _curve([Vector2(0, 0), Vector2(0.8, 1), Vector2(1, 0.6)]).curve
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.use_particle_trails = true
		m.albedo_color = Color(1.8, 0.9, 3.6, 1)
		tm.material = m
		p.draw_pass_1 = tm
	if lite:
		var gq := QuadMesh.new()
		gq.size = Vector2(0.22, 0.22)
		gq.material = arena.billboard_mat(Color(0.8, 0.5, 1.0), 3.2, true)
		p.draw_pass_1 = gq
	p.position = center
	if pl.is_inside_tree():
		pl.add_child(p)
	else:
		pl.add_child.call_deferred(p)
	p.emitting = true
	get_tree().create_timer(life, true, false, false).timeout.connect(func(): p.emitting = false)
	get_tree().create_timer(life + 3.0, true, false, false).timeout.connect(pl.release.bind(key, p))
	return p

func shield(at: Vector3, r := 1.6) -> MeshInstance3D:
	var mi: MeshInstance3D = _slot("shield%s" % r, func():
		var n := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = r
		sp.height = r * 2.0
		sp.radial_segments = 48
		sp.rings = 24
		n.mesh = sp
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://shaders/shield.gdshader")
		n.material_override = sm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return n)
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("alpha", 0.0)
	m.set_shader_parameter("ripple", 0.0)
	m.set_shader_parameter("hit_dir", Vector3(1.0, 0.0, 0.0))
	mi.scale = Vector3.ONE
	mi.position = at
	return mi
