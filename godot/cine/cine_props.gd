## Set pieces for the cutscene previews, built in code (no new art files): the toy box
## with the TwinForge and the Forge Star, the Star Bridge door, the board-night game
## (mat, giant die, coins), the Hunter's gloom jar, the gloom storm with lightning, the
## world doors the toys tumble through, and Forge Star shards.
## Materials reuse the arenas' carved shader so the props sit in the same look.
extends RefCounted

const CARVED := preload("res://shaders/carved.gdshader")
const STORM := preload("res://cine/shaders/storm.gdshader")
const SWIRL := preload("res://cine/shaders/swirl.gdshader")
const HALO := preload("res://cine/shaders/halo.gdshader")

static var _noise: ImageTexture

static var _dot: GradientTexture2D

## A soft round dot for spark and dust particles (plain quads read as little squares).
static func soft_dot() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.add_point(0.35, Color(1, 1, 1, 0.75))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 64
		_dot.height = 64
	return _dot

static func noise() -> ImageTexture:
	if _noise == null:
		var fn := FastNoiseLite.new()
		fn.frequency = 0.012
		fn.fractal_octaves = 4
		var img := fn.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise

static func mat(base: Color, top := Color(-1, 0, 0), y0 := 0.0, y1 := 3.0, rough := 0.7, glow := Color.BLACK, glow_e := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CARVED
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("top", base.lightened(0.15) if top.r < 0.0 else top)
	m.set_shader_parameter("y0", y0)
	m.set_shader_parameter("y1", y1)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("facet", 0.35)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("glow_energy", glow_e)
	return m

static func glow_mat(col: Color, e := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r * e, col.g * e, col.b * e)
	return m

static func shiny(col: Color, metal := 0.6, rough := 0.25, emit := Color.BLACK, emit_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.35
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m

static func add_box(parent: Node3D, pos: Vector3, size: Vector3, m: Material, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func add_cyl(parent: Node3D, pos: Vector3, rt: float, rb: float, h: float, m: Material, seg := 20, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func add_ball(parent: Node3D, pos: Vector3, r: float, m: Material, seg := 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = maxi(4, seg / 2)
	mi.mesh = s
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi

static func halo(parent: Node3D, pos: Vector3, size: float, col: Color, energy := 1.0, rays := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = HALO
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("rays", rays)
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## A flat five-point star, extruded, with bevelled faces (the Forge Star, emblems).
static func star_mesh(r_out: float, r_in: float, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	for i in 10:
		var a := PI * 0.5 + TAU * i / 10.0
		var rr := r_out if i % 2 == 0 else r_in
		pts.append(Vector3(cos(a) * rr, sin(a) * rr, 0.0))
	var f := Vector3(0, 0, depth * 0.5)
	for side: float in [1.0, -1.0]:
		var apex := f * side * 1.6   # a raised centre: the faces catch light
		for i in 10:
			var a: Vector3 = pts[i] + f * side * 0.35
			var b: Vector3 = pts[(i + 1) % 10] + f * side * 0.35
			if side > 0:
				st.add_vertex(apex); st.add_vertex(a); st.add_vertex(b)
			else:
				st.add_vertex(apex); st.add_vertex(b); st.add_vertex(a)
	for i in 10:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % 10]
		var a1 := a + f * 0.35; var a2 := a - f * 0.35
		var b1 := b + f * 0.35; var b2 := b - f * 0.35
		st.add_vertex(a1); st.add_vertex(a2); st.add_vertex(b1)
		st.add_vertex(b1); st.add_vertex(a2); st.add_vertex(b2)
	st.generate_normals()
	return st.commit()

static func storm_mat(alpha := 1.0, seed := 0.0, puff := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STORM
	m.set_shader_parameter("noise", noise())
	m.set_shader_parameter("alpha", alpha)
	m.set_shader_parameter("seed", seed)
	m.set_shader_parameter("puff", 1.0 if puff else 0.0)
	m.set_shader_parameter("billboard", puff)
	return m

# =================================================================== the Forge Star

class ForgeStar extends Node3D:
	var body: MeshInstance3D
	var core: MeshInstance3D
	var glow: MeshInstance3D
	var light: OmniLight3D
	var halves: Array = []
	var bright := 1.0:
		set(v):
			bright = v
			_paint()
	var cracked := false
	var _t := 0.0
	var spin := 0.5
	var base_energy := 2.2

	func _init() -> void:
		var P = load("res://cine/cine_props.gd")
		body = MeshInstance3D.new()
		body.mesh = P.star_mesh(0.55, 0.24, 0.22)
		body.material_override = P.shiny(Color("#FFC640"), 0.55, 0.2, Color("#FFB020"), 2.4)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(body)
		core = MeshInstance3D.new()
		core.mesh = P.star_mesh(0.3, 0.13, 0.3)
		core.material_override = P.glow_mat(Color("#FFF4C8"), 2.6)
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(core)
		glow = P.halo(self, Vector3.ZERO, 3.2, Color(1.0, 0.74, 0.3), 1.1, 1.0)
		light = OmniLight3D.new()
		light.light_color = Color(1.0, 0.78, 0.45)
		light.light_energy = base_energy
		light.omni_range = 9.0
		light.omni_attenuation = 1.4
		light.shadow_enabled = false
		add_child(light)

	func _paint() -> void:
		if light:
			light.light_energy = base_energy * bright
		if glow:
			(glow.material_override as ShaderMaterial).set_shader_parameter("energy", 1.1 * bright)
		if core:
			core.visible = bright > 0.05

	func _process(dt: float) -> void:
		_t += dt
		body.rotation.y = sin(_t * spin) * 0.5
		core.rotation.y = body.rotation.y
		body.position.y = sin(_t * 1.6) * 0.05
		core.position.y = body.position.y
		if not cracked:
			var pulse := 1.0 + sin(_t * 2.4) * 0.06
			body.scale = Vector3.ONE * pulse
			core.scale = body.scale

	## The star as it is after the Boom: two dim halves, no burst (a shot that starts later).
	func set_cracked() -> void:
		if cracked:
			return
		cracked = true
		var P = load("res://cine/cine_props.gd")
		body.visible = false
		core.visible = false
		for s: float in [-1.0, 1.0]:
			var h := MeshInstance3D.new()
			h.mesh = P.half_star_mesh(0.55, 0.24, 0.22, s)
			h.material_override = P.shiny(Color("#B8913A"), 0.6, 0.35, Color("#FF9A20"), 0.5)
			h.position = Vector3(s * 0.22, -0.08, 0)
			h.rotation = Vector3(0, 0, -s * 0.35)
			add_child(h)
			halves.append(h)
		bright = 0.22

	## The thunderclap cracks the star: it splits in two dim halves and its shards fly.
	func crack(shard_parent: Node3D, targets: Array, cam: Camera3D) -> void:
		cracked = true
		var P = load("res://cine/cine_props.gd")
		body.visible = false
		core.visible = false
		for s: float in [-1.0, 1.0]:
			var h := MeshInstance3D.new()
			h.mesh = P.half_star_mesh(0.55, 0.24, 0.22, s)
			h.material_override = P.shiny(Color("#B8913A"), 0.6, 0.35, Color("#FF9A20"), 0.5)
			add_child(h)
			halves.append(h)
			var tw: Tween = h.create_tween()
			tw.tween_property(h, "position", Vector3(s * 0.22, -0.08, 0), 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(h, "rotation", Vector3(0, 0, -s * 0.35), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var tb: Tween = create_tween()
		tb.tween_property(self, "bright", 2.6, 0.06)
		tb.tween_property(self, "bright", 0.22, 1.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		for i in targets.size():
			var sh = P.Shard.new()
			shard_parent.add_child(sh)
			sh.global_position = global_position
			sh.fly(targets[i], 1.1 + (i % 3) * 0.25, i)

static func half_star_mesh(r_out: float, r_in: float, depth: float, side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	for i in 10:
		var a := PI * 0.5 + TAU * i / 10.0
		var rr := r_out if i % 2 == 0 else r_in
		var p := Vector3(cos(a) * rr, sin(a) * rr, 0.0)
		# a jagged crack down the middle: points on the far side fold to the seam
		if p.x * side < 0.0:
			p.x = side * 0.02 * (1.0 + float(i % 3))
		pts.append(p)
	var f := Vector3(0, 0, depth * 0.5)
	for sd: float in [1.0, -1.0]:
		var apex := f * sd * 1.4 + Vector3(side * 0.08, 0, 0)
		for i in 10:
			var a: Vector3 = pts[i] + f * sd * 0.35
			var b: Vector3 = pts[(i + 1) % 10] + f * sd * 0.35
			if sd > 0:
				st.add_vertex(apex); st.add_vertex(a); st.add_vertex(b)
			else:
				st.add_vertex(apex); st.add_vertex(b); st.add_vertex(a)
	st.generate_normals()
	return st.commit()

## One Forge Star shard: a glowing gem that flies on an arc, a spark trail behind it.
class Shard extends Node3D:
	var gem: MeshInstance3D
	var trail: CPUParticles3D
	func _init() -> void:
		var P = load("res://cine/cine_props.gd")
		gem = MeshInstance3D.new()
		gem.mesh = P.gem_mesh()
		gem.material_override = P.shiny(Color("#FFD27A"), 0.3, 0.1, Color("#FFB838"), 3.0)
		gem.scale = Vector3.ONE * 0.32
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(gem)
		P.halo(self, Vector3.ZERO, 1.1, Color(1.0, 0.75, 0.3), 1.2)
		trail = CPUParticles3D.new()
		trail.amount = 28
		trail.lifetime = 0.45
		trail.local_coords = false
		trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		trail.emission_sphere_radius = 0.05
		trail.direction = Vector3.UP
		trail.spread = 180.0
		trail.initial_velocity_min = 0.1
		trail.initial_velocity_max = 0.5
		trail.gravity = Vector3(0, -1.0, 0)
		trail.scale_amount_min = 0.5
		trail.scale_amount_max = 1.0
		var curve := Curve.new()
		curve.add_point(Vector2(0, 1)); curve.add_point(Vector2(1, 0))
		trail.scale_amount_curve = curve
		var q := QuadMesh.new()
		q.size = Vector2(0.13, 0.13)
		var qm := StandardMaterial3D.new()
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.albedo_color = Color(2.4, 1.8, 0.8)
		qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA   # use the dot's alpha (else it draws as a square)
		qm.albedo_texture = load("res://cine/cine_props.gd").soft_dot()
		q.material = qm
		trail.mesh = q
		add_child(trail)

	func fly(to: Vector3, dur: float, i: int) -> void:
		var from := global_position
		var peak := maxf(from.y, to.y) + 2.0 + float(i % 4) * 0.6
		var tw: Tween = create_tween()
		tw.tween_method(func(k: float):
			var p := from.lerp(to, k)
			p.y = lerpf(from.y, to.y, k) + (peak - maxf(from.y, to.y)) * 4.0 * k * (1.0 - k)
			global_position = p
			gem.rotation = Vector3(k * 9.0, k * 13.0 + i, 0), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)

static var _gem: ArrayMesh
static func gem_mesh() -> ArrayMesh:
	if _gem:
		return _gem
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0, 0.42, 0)
	var bot := Vector3(0, -0.5, 0)
	var ring := []
	var crown := []
	for i in 6:
		var a := TAU * i / 6.0
		ring.append(Vector3(cos(a) * 0.3, 0.08, sin(a) * 0.3))
		var b := TAU * (i + 0.5) / 6.0
		crown.append(Vector3(cos(b) * 0.18, 0.3, sin(b) * 0.18))
	for i in 6:
		var j := (i + 1) % 6
		for tri in [[ring[i], crown[i], ring[j]], [crown[i], top, crown[j]], [ring[j], crown[i], crown[j]], [ring[i], ring[j], bot]]:
			st.add_vertex(tri[0]); st.add_vertex(tri[1]); st.add_vertex(tri[2])
	st.generate_normals()
	_gem = st.commit()
	return _gem

# =================================================================== the toy box

## The toy box at the foot of the bed: a painted chest the size of a stage for the toys,
## its lid hinged at the back. Inside: the TwinForge (two little anvils on a plinth) with
## the Forge Star floating over it, and in the tall back wall the small Star Bridge door.
## Node names: "lid" (pivot), "door_l"/"door_r" (pivots), "door_glow", "crack" (the glow
## that leaks under a closed lid), "star" (ForgeStar), "forge".
class ToyBox extends Node3D:
	var lid: Node3D
	var door_l: Node3D
	var door_r: Node3D
	var door_glow: MeshInstance3D
	var door_light: OmniLight3D
	var crack: MeshInstance3D
	var crack_light: OmniLight3D
	var star: Node3D
	var forge: Node3D
	const W := 9.0
	const D := 4.6
	const FRONT_H := 1.4
	const BACK_H := 3.3
	var door_x := 2.4
	var lid_open := 0.0:   # 0 shut .. 1 wide open
		set(v):
			lid_open = v
			if lid:
				lid.rotation.x = lerpf(_shut_angle, deg_to_rad(-104.0), v)
	var door_open := 0.0:
		set(v):
			door_open = v
			if door_l:
				door_l.rotation.y = -v * 1.75
				door_r.rotation.y = v * 1.75
				door_glow.visible = v > 0.01 and pocket == null
				door_light.light_energy = v * 3.0 * door_light_k
	var _shut_angle := 0.0
	var pocket          # CineWorlds.WorldPocket behind a real hole (build(..., hole = true))
	var door_light_k := 1.0

	func build(lite := true, hole := false) -> void:
		var P = load("res://cine/cine_props.gd")
		var red = P.mat(Color("#8E2A2A"), Color("#B8443A"), 0.0, BACK_H, 0.55)
		var trim = P.mat(Color("#C8963A"), Color("#F0C468"), 0.0, BACK_H, 0.35)
		var wood = P.mat(Color("#7A5232"), Color("#9A6C44"), 0.0, 1.0, 0.7)
		var inner = P.mat(Color("#3A2A4E"), Color("#5A447A"), 0.0, BACK_H, 0.8)
		var hz := D * 0.5
		var t := 0.22
		# floor inside
		P.add_box(self, Vector3(0, 0.12, 0), Vector3(W, 0.24, D), wood)
		# front wall (low, so the toys and the forge are seen over it)
		P.add_box(self, Vector3(0, FRONT_H * 0.5, hz - t * 0.5), Vector3(W, FRONT_H, t), red)
		P.add_box(self, Vector3(0, FRONT_H + 0.05, hz - t * 0.5), Vector3(W + 0.12, 0.12, t + 0.12), trim)
		P.add_box(self, Vector3(0, 0.1, hz - t * 0.5), Vector3(W + 0.12, 0.2, t + 0.14), trim)
		# back wall: inside face darker. Without `hole` the door cut is faked with the door leaves
		# over it; with it the wall is built round a real opening and another world shows through
		if hole:
			var dx0 := door_x - 0.75
			var dx1 := door_x + 0.75
			var dy1 := 0.24 + 2.75
			var x0 := -W * 0.5
			var x1 := W * 0.5
			for seg in [[x0, dx0, 0.0, BACK_H], [dx1, x1, 0.0, BACK_H], [dx0, dx1, dy1, BACK_H]]:
				var cx: float = (seg[0] + seg[1]) * 0.5
				var cy: float = (seg[2] + seg[3]) * 0.5
				var sx: float = seg[1] - seg[0]
				var sy: float = seg[3] - seg[2]
				P.add_box(self, Vector3(cx, cy, -hz + t * 0.5), Vector3(sx, sy, t), red)
				var ix0 := maxf(seg[0], x0 + 0.15)
				var ix1 := minf(seg[1], x1 - 0.15)
				var iy0 := maxf(seg[2], 0.15)
				var iy1 := minf(seg[3], BACK_H - 0.15)
				P.add_box(self, Vector3((ix0 + ix1) * 0.5, (iy0 + iy1) * 0.5, -hz + t + 0.01), Vector3(ix1 - ix0, iy1 - iy0, 0.02), inner, Vector3.ZERO, false)
		else:
			P.add_box(self, Vector3(0, BACK_H * 0.5, -hz + t * 0.5), Vector3(W, BACK_H, t), red)
			P.add_box(self, Vector3(0, BACK_H * 0.5, -hz + t + 0.01), Vector3(W - 0.3, BACK_H - 0.3, 0.02), inner, Vector3.ZERO, false)
		P.add_box(self, Vector3(0, BACK_H + 0.05, -hz + t * 0.5), Vector3(W + 0.12, 0.12, t + 0.12), trim)
		# sides slope from the front height up to the back
		for sx: float in [-1.0, 1.0]:
			var side := MeshInstance3D.new()
			side.mesh = P.slope_wall(D, FRONT_H, BACK_H, t)
			side.material_override = red
			side.position = Vector3(sx * (W * 0.5 - t * 0.5), 0, 0)
			add_child(side)
			# gold corner posts
			for sz: float in [-1.0, 1.0]:
				var h := FRONT_H if sz > 0 else BACK_H
				P.add_box(self, Vector3(sx * W * 0.5, h * 0.5, sz * hz), Vector3(0.3, h + 0.1, 0.3), trim)
		# painted stars on the front
		for i in 5:
			var s := MeshInstance3D.new()
			s.mesh = P.star_mesh(0.28 if i != 2 else 0.42, 0.12 if i != 2 else 0.18, 0.05)
			s.material_override = P.shiny(Color("#F2C230"), 0.5, 0.3)
			s.position = Vector3(-3.4 + i * 1.7, FRONT_H * 0.52, hz + 0.02)
			add_child(s)
		# lid: hinged along the back top edge; shut, it follows the slope down to the front
		lid = Node3D.new()
		lid.position = Vector3(0, BACK_H + 0.1, -hz)
		add_child(lid)
		var run := D
		var drop := BACK_H - FRONT_H
		var lid_len := sqrt(run * run + drop * drop) + 0.15
		_shut_angle = atan2(drop, run)   # tilt down toward +Z
		var lid_body = P.add_box(lid, Vector3(0, 0.1, lid_len * 0.5), Vector3(W + 0.2, 0.22, lid_len), red)
		P.add_box(lid, Vector3(0, 0.1, lid_len - 0.05), Vector3(W + 0.3, 0.26, 0.14), trim)
		# the lid's underside: the Toy Box Map's doors, glowing softly (seen when it's open)
		var under = P.add_box(lid, Vector3(0, -0.02, lid_len * 0.5), Vector3(W - 0.4, 0.02, lid_len - 0.4), inner, Vector3.ZERO, false)
		var cols := [Color("#FFC640"), Color("#5AD07A"), Color("#4FA8FF"), Color("#C07AFF"), Color("#FF8A3A")]
		for i in 5:
			var dot := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.32; cm.bottom_radius = 0.32; cm.height = 0.02; cm.radial_segments = 16
			dot.mesh = cm
			dot.material_override = P.glow_mat(cols[i], 1.4)
			dot.position = Vector3(-3.0 + i * 1.5, -0.05, 1.0 + (i % 2) * 1.6)
			lid.add_child(dot)
		lid_open = 0.0
		# the TwinForge: two little anvils on a round plinth, left of centre
		forge = Node3D.new()
		forge.position = Vector3(-1.7, 0.24, -0.4)
		add_child(forge)
		var stone = P.mat(Color("#4A4458"), Color("#6A6478"), 0.0, 1.0, 0.6)
		var iron = P.shiny(Color("#7A7890"), 0.2, 0.35, Color("#FF9A40"), 0.18)   # not metal: no sky to reflect on the web renderer
		P.add_cyl(forge, Vector3(0, 0.22, 0), 1.25, 1.4, 0.44, stone, 28)
		P.add_cyl(forge, Vector3(0, 0.46, 0), 1.3, 1.3, 0.06, trim, 28)
		for sx: float in [-1.0, 1.0]:
			var anv := Node3D.new()
			anv.position = Vector3(sx * 0.62, 0.5, 0)
			forge.add_child(anv)
			P.add_box(anv, Vector3(0, 0.12, 0), Vector3(0.36, 0.24, 0.3), iron)
			P.add_box(anv, Vector3(0, 0.3, 0), Vector3(0.2, 0.14, 0.18), iron)
			P.add_box(anv, Vector3(0.02, 0.44, 0), Vector3(0.62, 0.14, 0.26), iron)
			var horn = P.add_cyl(anv, Vector3(sx * 0.42, 0.44, 0), 0.0, 0.07, 0.3, iron, 10, Vector3(0, 0, -sx * PI * 0.5))
		star = P.ForgeStar.new()
		star.position = forge.position + Vector3(0, 2.25, 0)
		add_child(star)
		# the warm crack of light under a shut lid
		crack = MeshInstance3D.new()
		var cq := BoxMesh.new()
		cq.size = Vector3(W - 0.6, 0.05, 0.05)
		crack.mesh = cq
		crack.material_override = P.glow_mat(Color(1.0, 0.75, 0.35), 3.0)
		crack.position = Vector3(0, FRONT_H + 0.14, hz + 0.02)
		add_child(crack)
		crack_light = OmniLight3D.new()
		crack_light.light_color = Color(1.0, 0.72, 0.4)
		crack_light.light_energy = 1.2
		crack_light.omni_range = 5.0
		crack_light.position = Vector3(0, FRONT_H + 0.4, hz + 0.6)
		add_child(crack_light)
		# the Star Bridge door: an arch in the back wall, two leaves that swing in
		var door := Node3D.new()
		door.position = Vector3(door_x, 0.24, -hz + t + 0.03)
		add_child(door)
		var dw := 1.5
		var dh := 2.75
		door_glow = MeshInstance3D.new()
		var gq := QuadMesh.new()
		gq.size = Vector2(dw, dh)
		door_glow.mesh = gq
		var gm := ShaderMaterial.new()
		gm.shader = P.SWIRL
		gm.set_shader_parameter("noise", P.noise())
		gm.set_shader_parameter("color", Color(0.55, 0.25, 1.0))
		gm.set_shader_parameter("energy", 1.3)
		door_glow.material_override = gm
		door_glow.position = Vector3(0, dh * 0.5, 0.0)
		door.add_child(door_glow)
		door_light = OmniLight3D.new()
		door_light.light_color = Color(0.6, 0.35, 1.0)
		door_light.omni_range = 5.0
		door_light.position = Vector3(0, 1.4, 0.8)
		door.add_child(door_light)
		var frame = P.shiny(Color("#2E2A44"), 0.7, 0.3, Color("#8A5AFF"), 0.6)
		P.add_box(door, Vector3(-dw * 0.5 - 0.1, dh * 0.5, 0.04), Vector3(0.2, dh, 0.16), frame)
		P.add_box(door, Vector3(dw * 0.5 + 0.1, dh * 0.5, 0.04), Vector3(0.2, dh, 0.16), frame)
		P.add_box(door, Vector3(0, dh + 0.1, 0.04), Vector3(dw + 0.4, 0.22, 0.16), frame)
		var emblem := MeshInstance3D.new()
		emblem.mesh = P.star_mesh(0.22, 0.1, 0.06)
		emblem.material_override = P.glow_mat(Color("#C9A8FF"), 1.6)
		emblem.position = Vector3(0, dh + 0.42, 0.08)
		door.add_child(emblem)
		var leaf_m = P.mat(Color("#3E3458"), Color("#5A4C7E"), 0.0, dh, 0.6)
		for sx: float in [-1.0, 1.0]:
			var pv := Node3D.new()
			pv.position = Vector3(sx * dw * 0.5, 0, 0.06)
			door.add_child(pv)
			P.add_box(pv, Vector3(-sx * dw * 0.25, dh * 0.5, 0), Vector3(dw * 0.5 - 0.02, dh - 0.04, 0.08), leaf_m)
			P.add_ball(pv, Vector3(-sx * (dw * 0.5 - 0.15), dh * 0.45, 0.07), 0.05, trim, 8)
			if sx < 0:
				door_l = pv
			else:
				door_r = pv
		if hole:
			# deep space behind the opening: the pocket runs back 1 m from the wall's inside face,
			# short of the bedroom's curtains and picture frame (which would show inside it)
			pocket = load("res://cine/cine_worlds.gd").WorldPocket.new()
			pocket.position = Vector3(door_x, 0.24, -hz + t)
			add_child(pocket)
			pocket.build(Vector3(2.1, 2.85, 1.0), 0, global_position + Vector3(door_x, 0.24, -hz + t), 0.55)
			door_light.light_color = Color(0.55, 0.8, 1.0)
			door_light.position = Vector3(0, 1.9, -0.55)
			door_light.omni_range = 6.5
		door_open = 0.0

static func slope_wall(d: float, h_front: float, h_back: float, t: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := d * 0.5
	var ht := t * 0.5
	var fb := Vector3(0, 0, hz); var bb := Vector3(0, 0, -hz)
	var ft := Vector3(0, h_front, hz); var bt := Vector3(0, h_back, -hz)
	for sx: float in [-ht, ht]:
		var o := Vector3(sx, 0, 0)
		if sx > 0:
			st.add_vertex(fb + o); st.add_vertex(bb + o); st.add_vertex(bt + o)
			st.add_vertex(fb + o); st.add_vertex(bt + o); st.add_vertex(ft + o)
		else:
			st.add_vertex(fb + o); st.add_vertex(bt + o); st.add_vertex(bb + o)
			st.add_vertex(fb + o); st.add_vertex(ft + o); st.add_vertex(bt + o)
	# top edge
	var a := Vector3(-ht, 0, 0); var b := Vector3(ht, 0, 0)
	st.add_vertex(ft + a); st.add_vertex(bt + a); st.add_vertex(bt + b)
	st.add_vertex(ft + a); st.add_vertex(bt + b); st.add_vertex(ft + b)
	st.generate_normals()
	return st.commit()

# =================================================================== board night

## The toys' game: a round board mat with coloured spaces, a giant die and a coin pile.
class BoardNight extends Node3D:
	var die: Node3D
	var coins: Array = []
	func build() -> void:
		var P = load("res://cine/cine_props.gd")
		var mat_m = P.mat(Color("#F3E2B8"), Color("#FFF0CC"), 0.0, 0.2, 0.8)
		P.add_cyl(self, Vector3(0, 0.04, 0), 3.0, 3.05, 0.08, mat_m, 40)
		var cols := [Color("#E8443A"), Color("#2F7DE1"), Color("#F5C431"), Color("#3CB25A")]
		for i in 14:
			var a := TAU * i / 14.0
			var sp = P.add_cyl(self, Vector3(cos(a) * 2.45, 0.1, sin(a) * 2.45), 0.32, 0.32, 0.05, P.mat(cols[i % 4], cols[i % 4].lightened(0.2), 0, 0.2, 0.5), 18)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var star := MeshInstance3D.new()
		star.mesh = P.star_mesh(0.8, 0.36, 0.06)
		star.material_override = P.shiny(Color("#FFC640"), 0.4, 0.4)
		star.rotation = Vector3(-PI * 0.5, 0, 0)
		star.position = Vector3(0, 0.1, 0)
		add_child(star)
		die = P.make_die(0.62)
		add_child(die)
		die.position = Vector3(0, 0.31, 0)
		var gold = P.shiny(Color("#F2B830"), 0.8, 0.25, Color("#FFB020"), 0.25)
		for i in 7:
			var c = P.add_cyl(self, Vector3(-1.2 + (i % 3) * 0.16, 0.12 + (i / 3) * 0.07, 1.2 + (i % 2) * 0.1), 0.18, 0.18, 0.06, gold, 18)
			coins.append(c)

static func make_die(s: float) -> Node3D:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(s, s, s)
	body.mesh = bm
	body.material_override = shiny(Color("#FDF8EE"), 0.0, 0.35)
	n.add_child(body)
	var pip := shiny(Color("#1A1426"), 0.0, 0.5)
	var h := s * 0.5 + 0.005
	var o := s * 0.25
	# faces: +Y 1, -Y 6, +X 2, -X 5, +Z 3, -Z 4
	var faces := {
		Vector3.UP: [Vector2(0, 0)],
		Vector3.DOWN: [Vector2(-o, -o), Vector2(o, -o), Vector2(-o, 0), Vector2(o, 0), Vector2(-o, o), Vector2(o, o)],
		Vector3.RIGHT: [Vector2(-o, -o), Vector2(o, o)],
		Vector3.LEFT: [Vector2(-o, -o), Vector2(o, -o), Vector2(0, 0), Vector2(-o, o), Vector2(o, o)],
		Vector3.BACK: [Vector2(-o, -o), Vector2(0, 0), Vector2(o, o)],
		Vector3.FORWARD: [Vector2(-o, -o), Vector2(o, -o), Vector2(-o, o), Vector2(o, o)],
	}
	for nrm: Vector3 in faces:
		var u: Vector3 = Vector3.RIGHT if absf(nrm.x) < 0.5 else Vector3.BACK
		var v: Vector3 = nrm.cross(u)
		for q in faces[nrm]:
			var p := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = s * 0.085
			sm.height = s * 0.06
			sm.radial_segments = 10
			sm.rings = 4
			p.mesh = sm
			p.material_override = pip
			p.position = nrm * h + u * q.x + v * q.y
			p.basis = Basis(u, nrm, v)
			n.add_child(p)
	return n

# =================================================================== the gloom jar

class Jar extends Node3D:
	var glass: MeshInstance3D
	var cork: MeshInstance3D
	var swirl: MeshInstance3D
	var light: OmniLight3D
	var smoke: CPUParticles3D
	var upright := false   # held on a swinging arm: stay standing up
	var wobble := 0.0      # a side-to-side rattle (radians)
	func _init() -> void:
		var P = load("res://cine/cine_props.gd")
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(0.75, 0.85, 1.0, 0.28)
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.roughness = 0.05
		gm.metallic_specular = 1.0
		gm.rim_enabled = true
		gm.rim = 1.0
		gm.cull_mode = BaseMaterial3D.CULL_BACK
		glass = P.add_cyl(self, Vector3(0, 0.3, 0), 0.22, 0.25, 0.6, gm, 20)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		P.add_cyl(self, Vector3(0, 0.63, 0), 0.15, 0.2, 0.08, gm, 16)
		cork = P.add_cyl(self, Vector3(0, 0.72, 0), 0.15, 0.13, 0.14, P.mat(Color("#9A6A3A"), Color("#B8844E"), 0, 1, 0.8), 12)
		swirl = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.2; sm.height = 0.5; sm.radial_segments = 16; sm.rings = 8
		swirl.mesh = sm
		var m = P.storm_mat(1.0, 3.0)
		m.set_shader_parameter("billboard", false)
		m.set_shader_parameter("puff", 1.0)
		m.set_shader_parameter("swirl", 4.0)
		m.render_priority = -1
		swirl.material_override = m
		swirl.position = Vector3(0, 0.3, 0)
		add_child(swirl)
		light = OmniLight3D.new()
		light.light_color = Color(0.7, 0.3, 1.0)
		light.light_energy = 1.4
		light.omni_range = 3.0
		light.position = Vector3(0, 0.35, 0.3)
		add_child(light)

	func _process(dt: float) -> void:
		swirl.rotation.y += dt * 2.0
		if upright:
			var sc := global_basis.get_scale()
			global_basis = Basis(Vector3.BACK, wobble).scaled(sc)
		elif wobble != 0.0:
			rotation.z = wobble

	## Pop! The cork flies, gloom pours up out of the neck.
	func pop(fx_parent: Node3D) -> void:
		var tw: Tween = cork.create_tween()
		tw.tween_property(cork, "position", cork.position + Vector3(0.4, 1.6, 0.3), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(cork, "rotation", Vector3(4.0, 0, 2.0), 0.5)
		tw.tween_property(cork, "position", cork.position + Vector3(0.9, -2.5, 0.6), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(cork.hide)
		var st: Tween = swirl.create_tween()
		st.tween_property(swirl, "scale", Vector3(0.3, 0.3, 0.3), 1.2)
		smoke = CPUParticles3D.new()
		smoke.amount = 40
		smoke.lifetime = 1.6
		smoke.local_coords = false
		smoke.position = Vector3(0, 0.7, 0)
		smoke.direction = Vector3.UP
		smoke.spread = 22.0
		smoke.initial_velocity_min = 2.2
		smoke.initial_velocity_max = 3.4
		smoke.gravity = Vector3(0, 0.6, 0)
		smoke.damping_min = 0.8
		smoke.damping_max = 1.4
		smoke.scale_amount_min = 1.0
		smoke.scale_amount_max = 2.2
		var c := Curve.new()
		c.add_point(Vector2(0, 0.3)); c.add_point(Vector2(0.4, 1.0)); c.add_point(Vector2(1, 1.4))
		smoke.scale_amount_curve = c
		var grad := Gradient.new()
		grad.set_color(0, Color(0.5, 0.2, 0.8, 0.0))
		grad.add_point(0.15, Color(0.35, 0.12, 0.6, 0.85))
		grad.set_color(grad.get_point_count() - 1, Color(0.1, 0.04, 0.2, 0.0))
		smoke.color_ramp = grad
		var q := QuadMesh.new()
		q.size = Vector2(0.6, 0.6)
		var qm := StandardMaterial3D.new()
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qm.vertex_color_use_as_albedo = true
		var g2 := Gradient.new()
		g2.set_color(0, Color(1, 1, 1, 1)); g2.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g2; gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
		qm.albedo_texture = gt
		q.material = qm
		smoke.mesh = q
		add_child(smoke)
		var lt: Tween = light.create_tween()
		lt.tween_property(light, "light_energy", 4.0, 0.1)
		lt.tween_property(light, "light_energy", 1.0, 1.0)

# =================================================================== the gloom storm

## The storm: a vortex disc under the lid with gloom puffs boiling around it. `grow` is
## 0 (nothing) .. 1 (full); lightning is a bright ribbon that flickers for a moment.
class Storm extends Node3D:
	var disc: MeshInstance3D
	var puffs: Array = []
	var mats: Array = []
	var light: OmniLight3D
	var radius := 4.0
	var grow := 0.0:
		set(v):
			grow = v
			_apply()
	var _t := 0.0
	var _flash := 0.0

	func build(r := 4.0) -> void:
		radius = r
		var P = load("res://cine/cine_props.gd")
		disc = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(r * 2.0, r * 2.0)
		disc.mesh = q
		disc.rotation = Vector3(PI * 0.5, 0, 0)   # flat, seen from below
		var dm = P.storm_mat(1.0, 0.0)
		dm.set_shader_parameter("swirl", 1.6)
		disc.material_override = dm
		mats.append(dm)
		add_child(disc)
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		for i in 9:
			var mi := MeshInstance3D.new()
			var pq := QuadMesh.new()
			var s := rng.randf_range(2.0, 3.4) * r / 4.0
			pq.size = Vector2(s, s)
			mi.mesh = pq
			var pm = P.storm_mat(1.0, rng.randf() * 10.0, true)
			pm.set_shader_parameter("swirl", rng.randf_range(0.3, 0.8))
			mi.material_override = pm
			mats.append(pm)
			var a := TAU * i / 9.0 + rng.randf() * 0.4
			var rr := r * rng.randf_range(0.35, 0.85)
			mi.set_meta("home", Vector3(cos(a) * rr, rng.randf_range(-0.6, 0.3), sin(a) * rr))
			mi.set_meta("ph", rng.randf() * TAU)
			add_child(mi)
			puffs.append(mi)
		light = OmniLight3D.new()
		light.light_color = Color(0.8, 0.6, 1.0)
		light.light_energy = 0.0
		light.omni_range = r * 3.0
		light.position = Vector3(0, -1.0, 0)
		add_child(light)
		_apply()

	func _apply() -> void:
		visible = grow > 0.005
		var g := clampf(grow, 0.0, 1.0)
		if disc:
			disc.scale = Vector3.ONE * (0.15 + 0.85 * g)
			for m in mats:
				(m as ShaderMaterial).set_shader_parameter("alpha", smoothstep(0.0, 0.4, g))

	func _process(dt: float) -> void:
		_t += dt
		var g := clampf(grow, 0.0, 1.0)
		for p in puffs:
			var home: Vector3 = p.get_meta("home")
			var ph: float = p.get_meta("ph")
			var a := _t * 0.35 + ph
			var off := Vector3(cos(a), sin(a * 1.3) * 0.25, sin(a)) * 0.35
			p.position = (home + off) * (0.25 + 0.75 * g)
			p.scale = Vector3.ONE * (0.2 + 0.8 * g) * (1.0 + sin(_t * 1.1 + ph) * 0.08)
		_flash = move_toward(_flash, 0.0, dt * 3.5)
		var fl := _flash * (0.6 + 0.4 * sin(_t * 60.0))
		for m in mats:
			(m as ShaderMaterial).set_shader_parameter("flash", fl)
		if light:
			light.light_energy = fl * 6.0

	## A lightning bolt from the cloud to `to` (world), seen from `cam`.
	func strike(to: Vector3, cam: Camera3D) -> void:
		_flash = 1.0
		var P = load("res://cine/cine_props.gd")
		var from := global_position + Vector3(randf_range(-1.0, 1.0), -0.3, randf_range(-0.5, 0.5))
		var bolt := MeshInstance3D.new()
		bolt.mesh = P.bolt_mesh(from, to, cam.global_position, 0.09)
		bolt.material_override = P.glow_mat(Color(0.9, 0.8, 1.0), 4.0)
		bolt.top_level = true
		bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bolt)
		bolt.global_transform = Transform3D.IDENTITY
		var tw: Tween = bolt.create_tween()
		tw.tween_property(bolt, "visible", false, 0.05).set_delay(0.06)
		tw.tween_property(bolt, "visible", true, 0.01).set_delay(0.05)
		tw.tween_interval(0.12)
		tw.tween_callback(bolt.queue_free)

static func bolt_mesh(a: Vector3, b: Vector3, eye: Vector3, w: float) -> ArrayMesh:
	var pts: Array[Vector3] = [a]
	var n := 9
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var dir := (b - a)
	var side := dir.cross(eye - a).normalized()
	var up := dir.cross(side).normalized()
	for i in range(1, n):
		var k := float(i) / n
		pts.append(a + dir * k + side * rng.randf_range(-0.5, 0.5) * dir.length() * 0.09 + up * rng.randf_range(-0.2, 0.2))
	pts.append(b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		var p0 := pts[i]; var p1 := pts[i + 1]
		var seg := (p1 - p0)
		var s := seg.cross(eye - p0).normalized() * w * (1.0 - float(i) / pts.size() * 0.6)
		st.add_vertex(p0 - s); st.add_vertex(p0 + s); st.add_vertex(p1 + s)
		st.add_vertex(p0 - s); st.add_vertex(p1 + s); st.add_vertex(p1 - s)
	return st.commit()

# =================================================================== world doors

## A spinning world door: a gold ring round a glowing swirl, in that world's colour.
class Portal extends Node3D:
	var ring: MeshInstance3D
	var disc: MeshInstance3D
	var dm: ShaderMaterial
	var open := 0.0:
		set(v):
			open = v
			scale = Vector3.ONE * maxf(0.001, v)
			visible = v > 0.01
	var spin := 1.4
	var ring_turn := 0.3   # how fast the ring turns round its upright (0 holds it flat in a doorway)
	var col := Color.WHITE
	func build(c: Color, r := 1.3) -> void:
		col = c
		var P = load("res://cine/cine_props.gd")
		ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r * 0.9
		tm.outer_radius = r
		tm.rings = 32
		tm.ring_segments = 10
		ring.mesh = tm
		ring.material_override = P.shiny(Color("#E8B040"), 0.8, 0.25, col, 0.8)
		ring.rotation = Vector3(PI * 0.5, 0, 0)
		add_child(ring)
		disc = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(r * 1.85, r * 1.85)
		disc.mesh = q
		dm = ShaderMaterial.new()
		dm.shader = P.SWIRL
		dm.set_shader_parameter("noise", P.noise())
		dm.set_shader_parameter("color", col)
		dm.set_shader_parameter("energy", 1.5)
		disc.material_override = dm
		add_child(disc)
		P.halo(self, Vector3(0, 0, -0.05), r * 3.4, col, 0.55)
		open = 0.0

	func _process(dt: float) -> void:
		disc.rotation.z += dt * spin
		ring.rotation.y += dt * spin * ring_turn


# ================================================================== prologue v2 props

const NET_SHADER := """
shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_opaque;
uniform vec4 cord : source_color = vec4(0.25, 0.85, 0.78, 1.0);
uniform float energy = 1.4;
uniform vec2 cells = vec2(22.0, 7.0);
uniform float width = 0.11;
void fragment() {
	vec2 g = fract(UV * cells);
	vec2 d = min(g, 1.0 - g);
	float w = width;
	float line = 1.0 - step(w, min(d.x, d.y));
	if (line < 0.5) { discard; }
	float shade = 0.55 + 0.45 * clamp(dot(NORMAL, vec3(0.0, 0.0, 1.0)) * 0.5 + 0.5, 0.0, 1.0);
	ALBEDO = cord.rgb * energy * shade;
}
"""
static var _net_sh: Shader

## A one-shot shower of forge sparks at a point (frees itself).
static func sparks(parent: Node3D, pos: Vector3, n := 46, col := Color(2.6, 1.6, 0.5), speed := 3.2) -> void:
	var s := CPUParticles3D.new()
	s.one_shot = true
	s.explosiveness = 0.92
	s.amount = n
	s.lifetime = 0.75
	s.local_coords = false
	s.direction = Vector3.UP
	s.spread = 70.0
	s.initial_velocity_min = speed * 0.45
	s.initial_velocity_max = speed
	s.gravity = Vector3(0, -7.5, 0)
	s.damping_min = 0.5
	s.damping_max = 1.2
	s.scale_amount_min = 0.5
	s.scale_amount_max = 1.1
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1)); curve.add_point(Vector2(1, 0))
	s.scale_amount_curve = curve
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.11)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.albedo_color = col
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA   # use the dot's alpha (else it draws as a square)
	qm.albedo_texture = load("res://cine/cine_props.gd").soft_dot()
	q.material = qm
	s.mesh = q
	parent.add_child(s)
	s.global_position = pos
	s.emitting = true
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.35)
	l.light_energy = 2.4
	l.omni_range = 2.6
	parent.add_child(l)
	l.global_position = pos + Vector3(0, 0.15, 0)
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)
	var tf: Tween = s.create_tween()
	tf.tween_interval(1.2)
	tf.tween_callback(s.queue_free)

## Wanda's forge hammer: a pivot at her hand, the handle along +X, the head across it.
## Swing it round its Z axis (up is positive).
static func make_hammer() -> Node3D:
	var P = load("res://cine/cine_props.gd")
	var pv := Node3D.new()
	var wood = P.mat(Color("#8A5A34"), Color("#B07A4A"), 0.0, 1.0, 0.7)
	var iron = P.shiny(Color("#6E6C82"), 0.25, 0.35, Color("#FF9A40"), 0.12)
	P.add_cyl(pv, Vector3(0.3, 0, 0), 0.028, 0.032, 0.6, wood, 8, Vector3(0, 0, PI * 0.5))
	P.add_box(pv, Vector3(0.62, 0, 0), Vector3(0.15, 0.27, 0.15), iron)
	P.add_box(pv, Vector3(0.62, -0.14, 0), Vector3(0.17, 0.03, 0.17), iron)
	return pv

## Wanda's soup ladle (her weapon of choice): the handle along +X, a deep bowl at the end.
static func make_ladle() -> Node3D:
	var P = load("res://cine/cine_props.gd")
	var pv := Node3D.new()
	var cu = P.shiny(Color("#C9773A"), 0.55, 0.3, Color("#FF9A40"), 0.08)
	P.add_cyl(pv, Vector3(0.36, 0, 0), 0.024, 0.024, 0.72, cu, 8, Vector3(0, 0, PI * 0.5))
	var bowl := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14; sm.height = 0.28; sm.is_hemisphere = true; sm.radial_segments = 16; sm.rings = 6
	bowl.mesh = sm
	bowl.material_override = cu
	bowl.position = Vector3(0.8, -0.02, 0)
	bowl.rotation = Vector3(PI, 0, 0)
	pv.add_child(bowl)
	return pv

## Pip: the last spark off Wanda's anvil. A small glowing star with a face that floats and
## bobs. It stands in for an actor (at, yaw, height(), say()) so the player can make it
## talk, and the camera can look at it by key.
class PipSpark extends Node3D:
	var at := Vector3.ZERO
	var yaw := 0.0
	var spin := 0.0          # extra twirl on top of yaw (Pip spinning round)
	var hop_y := 0.0
	var glow := 1.0
	var awake := true        # eyes open
	var worry := 0.0         # 0 happy .. 1 worried (big eyes, little round mouth)
	var squint := 0.0        # 0 open .. 1 narrowed eyes (Pip peering at something)
	var float_amt := 1.0
	var body: MeshInstance3D
	var bm: StandardMaterial3D
	var eyes: Array = []
	var mouth: MeshInstance3D
	var halo_mi: MeshInstance3D
	var light: OmniLight3D
	var dust: CPUParticles3D
	var talking := 0.0
	var _t := 0.0
	var _blink := 2.0

	func _init() -> void:
		var P = load("res://cine/cine_props.gd")
		body = MeshInstance3D.new()
		body.mesh = P.star_mesh(0.2, 0.11, 0.13)
		bm = P.shiny(Color("#FFD24A"), 0.3, 0.25, Color("#FFC030"), 1.6)
		body.material_override = bm
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(body)
		var ink: StandardMaterial3D = P.shiny(Color("#1A1426"), 0.0, 0.4)
		for sx: float in [-1.0, 1.0]:
			var e: MeshInstance3D = P.add_ball(self, Vector3(sx * 0.055, 0.025, 0.1), 0.026, ink, 10)
			e.scale = Vector3(0.85, 1.25, 0.5)
			e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			eyes.append(e)
		mouth = P.add_ball(self, Vector3(0, -0.04, 0.1), 0.022, ink, 10)
		mouth.scale = Vector3(1.3, 0.45, 0.4)
		mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo_mi = P.halo(self, Vector3(0, 0, -0.04), 1.1, Color(1.0, 0.8, 0.35), 1.0, 1.0)
		light = OmniLight3D.new()
		light.light_color = Color(1.0, 0.82, 0.5)
		light.light_energy = 0.9
		light.omni_range = 2.4
		light.shadow_enabled = false
		add_child(light)
		dust = CPUParticles3D.new()
		dust.amount = 14
		dust.lifetime = 0.9
		dust.local_coords = false
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		dust.emission_sphere_radius = 0.12
		dust.direction = Vector3.DOWN
		dust.spread = 40.0
		dust.initial_velocity_min = 0.05
		dust.initial_velocity_max = 0.25
		dust.gravity = Vector3(0, -0.3, 0)
		var curve := Curve.new()
		curve.add_point(Vector2(0, 1)); curve.add_point(Vector2(1, 0))
		dust.scale_amount_curve = curve
		var q := QuadMesh.new()
		q.size = Vector2(0.06, 0.06)
		var qm := StandardMaterial3D.new()
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.albedo_color = Color(2.4, 1.9, 0.9)
		qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA   # use the dot's alpha (else it draws as a square)
		qm.albedo_texture = load("res://cine/cine_props.gd").soft_dot()
		q.material = qm
		dust.mesh = q
		add_child(dust)

	func height() -> float:
		return 0.12

	func face(point: Vector3) -> void:
		var d := point - at
		yaw = atan2(d.x, d.z)

	func place(pos: Vector3) -> void:
		at = pos
		hop_y = 0.0
		visible = true
		position = at

	## a hop (Pip has no legs: a little bounce of the whole spark)
	func hop(h := 0.25, dur := 0.4, to := Vector3.INF) -> Tween:
		var tw: Tween = create_tween()
		tw.tween_property(self, "hop_y", h, dur * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "hop_y", 0.0, dur * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if to != Vector3.INF:
			var tm: Tween = create_tween()
			tm.tween_property(self, "at", to, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return tw

	func say(dur: float) -> void:
		var tw: Tween = create_tween()
		tw.tween_property(self, "talking", 1.0, 0.08)
		tw.tween_interval(maxf(0.0, dur - 0.2))
		tw.tween_property(self, "talking", 0.0, 0.12)

	func _process(dt: float) -> void:
		_t += dt
		var bob := sin(_t * 2.3) * 0.035 * float_amt
		position = at + Vector3(0, bob + hop_y, 0)
		rotation = Vector3(0, yaw + spin, sin(_t * 1.4) * 0.12 * float_amt)
		var flap := talking * (0.5 + 0.5 * sin(_t * 16.0 + sin(_t * 5.0) * 2.0))
		body.scale = Vector3.ONE * (1.0 + sin(_t * 3.1) * 0.03 + flap * 0.06)
		_blink -= dt
		var shut := not awake
		if _blink < 0.0:
			shut = true
			if _blink < -0.11:
				_blink = randf_range(2.2, 4.2)
		for e in eyes:
			var big := 1.0 + worry * 0.35
			e.scale = Vector3(0.85 * big, (0.12 if shut else 1.25 * big * (1.0 - 0.62 * squint)), 0.5)
		mouth.scale = Vector3(lerpf(1.3, 0.7, worry), lerpf(0.45, 0.8, worry) + flap * 0.9, 0.4)
		var g := clampf(glow, 0.0, 1.5)
		light.light_energy = 0.9 * g
		bm.emission_energy_multiplier = 0.2 + 1.6 * g
		(halo_mi.material_override as ShaderMaterial).set_shader_parameter("energy", 1.0 * g)
		dust.emitting = g > 0.4

## The Hunter's net: a dome of glowing cord with a weighted rim. Drop it over toys with
## throw_to(); `wobble` shakes it (a toy wriggling inside).
class Net extends Node3D:
	var r := 1.2
	var dome: MeshInstance3D
	var rim: MeshInstance3D
	var wobble := 0.0
	var _t := 0.0
	var _base := Vector3.ONE
	func build(radius := 1.2) -> void:
		r = radius
		var P = load("res://cine/cine_props.gd")
		if P._net_sh == null:
			P._net_sh = Shader.new()
			P._net_sh.code = P.NET_SHADER
		dome = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 1.5
		sm.is_hemisphere = true
		sm.radial_segments = 32
		sm.rings = 12
		dome.mesh = sm
		var m := ShaderMaterial.new()
		m.shader = P._net_sh
		m.set_shader_parameter("cells", Vector2(26.0, 9.0))
		dome.material_override = m
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dome)
		rim = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r - 0.06
		tm.outer_radius = r + 0.06
		tm.rings = 40
		tm.ring_segments = 8
		rim.mesh = tm
		rim.material_override = P.shiny(Color("#3C4A5E"), 0.5, 0.35, Color("#3FD0C0"), 0.5)
		rim.position = Vector3(0, 0.05, 0)
		add_child(rim)
		var knot = P.add_ball(self, Vector3(0, r * 0.75, 0), 0.09, rim.material_override, 10)
		knot.name = "knot"

	## world point at the top of the dome (where its rope ties on)
	func top() -> Vector3:
		return global_position + Vector3(0, r * 0.75 * scale.y, 0)

	## Fly the net from `from` in an arc and drop it over `to` (floor point); it opens in
	## flight and squashes as it lands. Returns the tween.
	func throw_to(from: Vector3, to: Vector3, dur := 0.85, peak := 2.2) -> Tween:
		visible = true
		global_position = from
		scale = Vector3.ONE * 0.25
		var tw: Tween = create_tween()
		tw.tween_method(func(k: float):
			var q := from.lerp(to, k)
			q.y = lerpf(from.y, to.y, k) + peak * 4.0 * k * (1.0 - k)
			global_position = q
			scale = Vector3.ONE * lerpf(0.25, 1.0, smoothstep(0.0, 0.7, k))
			rotation.y = k * 2.0, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(self, "scale", Vector3(1.12, 0.7, 1.12), 0.08)
		tw.tween_property(self, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return tw

	## Straight down from above (the second net, dropped on Wanda).
	func drop_on(to: Vector3, h := 3.0, dur := 0.45) -> Tween:
		visible = true
		global_position = to + Vector3(0, h, 0)
		scale = Vector3(0.9, 1.1, 0.9)
		var tw: Tween = create_tween()
		tw.tween_property(self, "global_position", to, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(self, "scale", Vector3(1.15, 0.65, 1.15), 0.08)
		tw.tween_property(self, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return tw

	func _process(dt: float) -> void:
		_t += dt
		if wobble > 0.0:
			var w := wobble
			dome.scale = Vector3(1.0 + sin(_t * 17.0) * 0.05 * w, 1.0 + sin(_t * 13.0 + 1.0) * 0.08 * w, 1.0 + cos(_t * 15.0) * 0.05 * w)
			dome.rotation = Vector3(sin(_t * 9.0) * 0.06 * w, 0, cos(_t * 11.0) * 0.06 * w)
		else:
			dome.scale = Vector3.ONE
			dome.rotation = Vector3.ZERO

## A rope between two nodes (the Hunter's hand and a net's knot), redrawn every frame.
class Rope extends MeshInstance3D:
	var a: Node3D
	var a_off := Vector3.ZERO
	var b: Node3D
	var b_fn: Callable
	func _init() -> void:
		var c := CylinderMesh.new()
		c.top_radius = 0.022
		c.bottom_radius = 0.022
		c.height = 1.0
		c.radial_segments = 6
		c.rings = 1
		mesh = c
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#5A6A7A")
		m.emission_enabled = true
		m.emission = Color("#3FD0C0")
		m.emission_energy_multiplier = 0.4
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top_level = true
	func _process(_dt: float) -> void:
		if a == null or not is_instance_valid(a) or not b_fn.is_valid():
			visible = false
			return
		var p0: Vector3 = a.global_position + a.global_basis * a_off
		var p1: Vector3 = b_fn.call()
		var d := p1 - p0
		var len := d.length()
		if len < 0.01:
			return
		var up := d / len
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var fwd := side.cross(up)
		global_transform = Transform3D(Basis(side, up * len, fwd), (p0 + p1) * 0.5)

## Little star lamps arched round the Star Bridge door; out(i) puts one out.
class BridgeLamps extends Node3D:
	var bulbs: Array = []
	var halos: Array = []
	func build(pts: Array) -> void:
		var P = load("res://cine/cine_props.gd")
		for q: Vector3 in pts:
			var b := MeshInstance3D.new()
			b.mesh = P.star_mesh(0.085, 0.04, 0.04)
			b.material_override = P.glow_mat(Color(1.0, 0.82, 0.45), 2.2)
			b.position = q
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(b)
			bulbs.append(b)
			halos.append(P.halo(self, q + Vector3(0, 0, 0.02), 0.55, Color(1.0, 0.8, 0.4), 0.9))
	func set_lit(i: int, on: bool) -> void:
		var P = load("res://cine/cine_props.gd")
		bulbs[i].material_override = P.glow_mat(Color(1.0, 0.82, 0.45), 2.2) if on else P.shiny(Color("#4A4258"), 0.2, 0.5)
		halos[i].visible = on
	func all_lit(on := true) -> void:
		for i in bulbs.size():
			set_lit(i, on)

## The kid, asleep: a lump under the quilt (the blanket pulled right up, so no face is ever
## seen) and one pajama arm out over the top, its hand curled round a toy. Breathes.
class Sleeper extends Node3D:
	var mound: MeshInstance3D
	var head: MeshInstance3D
	var arm: Node3D
	var _t := 0.0
	func build(lump_at: Vector3, head_at: Vector3, shoulder: Vector3, hand: Vector3, quilt: Material, mitten := true) -> void:
		var P = load("res://cine/cine_props.gd")
		mound = P.add_ball(self, lump_at, 1.0, quilt, 24)
		mound.scale = Vector3(1.15, 0.42, 2.4)
		head = P.add_ball(self, head_at, 1.0, quilt, 20)
		head.scale = Vector3(0.62, 0.5, 0.66)
		var pj = P.mat(Color("#5E7FCC"), Color("#86A4E8"), shoulder.y - 0.4, shoulder.y + 0.4, 0.85)
		var cuff = P.mat(Color("#EDE6F5"), Color("#FFFFFF"), shoulder.y - 0.4, shoulder.y + 0.4, 0.85)
		var skin = P.mat(Color("#E9B892"), Color("#F6CFAE"), hand.y - 0.3, hand.y + 0.3, 0.75)
		arm = Node3D.new()
		add_child(arm)
		var d := hand - shoulder
		var len := d.length()
		var up := d / len
		var side := up.cross(Vector3.UP).normalized()
		var fwd := side.cross(up)
		var sleeve := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.15; c.bottom_radius = 0.19; c.height = len - 0.22; c.radial_segments = 14; c.rings = 2
		sleeve.mesh = c
		sleeve.material_override = pj
		sleeve.transform = Transform3D(Basis(side, up, fwd), shoulder + up * (len - 0.22) * 0.5)
		arm.add_child(sleeve)
		var cf := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = 0.155; cc.bottom_radius = 0.16; cc.height = 0.07; cc.radial_segments = 14; cc.rings = 1
		cf.mesh = cc
		cf.material_override = cuff
		cf.transform = Transform3D(Basis(side, up, fwd), shoulder + up * (len - 0.24))
		arm.add_child(cf)
		if not mitten:
			return   # the hand stays tucked under the quilt: only the pyjama sleeve shows
		# a soft mitten of a hand, fingers curled over (a toy's-eye view of a kid's hand)
		var palm = P.add_ball(arm, hand, 0.17, skin, 16)
		palm.scale = Vector3(1.0, 0.62, 1.1)
		palm.basis = Basis(side, up, fwd) * Basis.from_scale(Vector3(1.05, 1.15, 0.62))
		for i in 4:
			var fi = P.add_ball(arm, hand + up * 0.13 + side * (-0.11 + i * 0.075) + fwd * -0.06, 0.05, skin, 10)
			fi.scale = Vector3(1.0, 1.5, 1.0)
		var th = P.add_ball(arm, hand + up * 0.02 + side * 0.17 + fwd * 0.05, 0.05, skin, 10)
		th.scale = Vector3(1.0, 1.4, 1.0)
	func _process(dt: float) -> void:
		_t += dt
		var br := sin(_t * TAU / 3.8)
		if mound:
			mound.scale.y = 0.42 + br * 0.025
			head.scale.y = 0.5 + br * 0.012
			arm.position.y = br * 0.012

## A little Shadow Twin critter for the arrival films (a glossy-dark Rexlet, Minnow, Crab...):
## the board's own minion figure (board/minions.gd, its own idle) in the Shadow Twin look, on a
## pivot a shot can place, scurry, hop and turn, with a pair of glowing purple eyes. `lit`
## (0..1) is how much of the gloom shows: 0 in the dark is just the eyes, 1 is the full glossy
## Shadow Twin with its purple rim (tween it when a light comes up).
class Critter extends Node3D:
	var fig: Node3D
	var at := Vector3.ZERO
	var yaw := 0.0
	var hop_y := 0.0
	var lean := 0.0
	var lit := 1.0:
		set(v):
			lit = v
			_paint()
	var eyes_on := 1.0
	var eyes: Array = []
	var eye_mat: StandardMaterial3D
	var mat: ShaderMaterial
	var _t := 0.0
	var _blink := 1.0

	## `h`: height in the world; `eye_at`: the eyes' centre in the figure's own units (about
	## 1.0 tall, facing +Z); `eye_gap`: half the distance between them
	func build(id: String, h: float, eye_at: Vector3, eye_gap: float) -> void:
		fig = Minions.build(id)
		add_child(fig)
		fig.scale = Vector3.ONE * h
		ShadowLook.apply(fig, true)
		# its own copy of the shared Shadow Twin material, so `lit` can fade this film's gloom
		# without touching a board figure's
		mat = ShadowLook.material().duplicate()
		for mi in fig.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).material_overlay == ShadowLook.material():
				(mi as MeshInstance3D).material_overlay = mat
		eye_mat = StandardMaterial3D.new()
		eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eye_mat.albedo_color = Color(2.2, 1.0, 3.2)
		var head: Node3D = fig.parts.get("head", fig)
		# a soft purple glow around each eye, so a pair reads in the dark even small on a phone
		var halo_mat := StandardMaterial3D.new()
		halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		halo_mat.billboard_keep_scale = true   # shrinks and blinks with its eye
		halo_mat.albedo_color = Color(0.75, 0.35, 1.0, 0.55)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		gt.width = 32
		gt.height = 32
		halo_mat.albedo_texture = gt
		for s: float in [-1.0, 1.0]:
			var e := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.075
			sm.height = 0.15
			sm.radial_segments = 8
			sm.rings = 4
			e.mesh = sm
			e.material_override = eye_mat
			e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			e.scale = Vector3(0.8, 1.0, 0.45)
			head.add_child(e)
			e.position = head.transform.affine_inverse() * Vector3(s * eye_gap, eye_at.y, eye_at.z)
			eyes.append(e)
			var glow := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.42, 0.42)
			glow.mesh = q
			glow.material_override = halo_mat
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			e.add_child(glow)
			glow.position = Vector3(0, 0, 0.05)
		_blink = randf_range(0.4, 2.5)
		_paint()

	func _paint() -> void:
		if mat == null:
			return
		var k := clampf(lit, 0.0, 1.0)
		mat.set_shader_parameter("gloom", Color(0.13, 0.05, 0.26) * k)
		mat.set_shader_parameter("edge", Color(0.72, 0.36, 1.0).lerp(Color(0.02, 0.0, 0.05), 1.0 - k))
		mat.set_shader_parameter("amount", lerpf(1.0, 0.84, k))

	func place(pos: Vector3, face_yaw := INF) -> void:
		at = pos
		if face_yaw != INF:
			yaw = face_yaw
		hop_y = 0.0
		visible = true
		position = at

	func face(point: Vector3) -> void:
		var d := point - at
		yaw = atan2(d.x, d.z)

	func hop(h := 0.15, dur := 0.3) -> Tween:
		var tw: Tween = create_tween()
		tw.tween_property(self, "hop_y", h, dur * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "hop_y", 0.0, dur * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		return tw

	## a giggle: quick little bounces with a wiggle
	func giggle(n := 3) -> void:
		var tw: Tween = create_tween()
		for i in n:
			tw.tween_property(self, "hop_y", 0.06, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(self, "hop_y", 0.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if fig and fig.has_method("cheer"):
			fig.cheer()

	## skitter backwards to `to` (still facing the way it faced), with quick little steps
	func skitter(to: Vector3, dur := 0.6) -> Tween:
		var tw: Tween = create_tween()
		tw.tween_property(self, "at", to, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		var tb: Tween = create_tween()
		for i in int(dur / 0.12):
			tb.tween_property(self, "hop_y", 0.04, 0.06)
			tb.tween_property(self, "hop_y", 0.0, 0.06)
		return tw

	func _process(dt: float) -> void:
		_t += dt
		position = at + Vector3(0, hop_y, 0)
		rotation = Vector3(lean, yaw, 0)
		_blink -= dt
		var shut := false
		if _blink < 0.0:
			shut = true
			if _blink < -0.12:
				_blink = randf_range(1.2, 3.4)
		for e in eyes:
			(e as Node3D).visible = eyes_on > 0.01
			(e as Node3D).scale = Vector3(0.8, 0.12 if shut else 1.0, 0.45) * maxf(0.01, eyes_on)
