# Haunted Forest arena, built in code: sky, moonlight, fog, rolling ground,
# twisted purple trees with teal canopies, glowing mushrooms, rocks, stumps,
# lanterns with real light, distant pine layers, fireflies and ground mist.
# Same place as the three.js Haunted Forest backdrop, but fully 3D.
class_name Arena
extends Node3D

var env: Environment
var sky_mat: ShaderMaterial
var moon: DirectionalLight3D
var lanterns: Array[OmniLight3D] = []
var noise_tex: ImageTexture
var rng := RandomNumberGenerator.new()
var tier := "forward_plus"

func carved(base: Color, top: Color, y0 := 0.0, y1 := 3.0, rough := 0.75, glow := Color.BLACK, glow_e := 0.0, wobble := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/carved.gdshader")
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("y0", y0)
	m.set_shader_parameter("y1", y1)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("glow_energy", glow_e)
	m.set_shader_parameter("wobble", wobble)
	return m

static var _noise_cache: ImageTexture
static var _detail_cache: ImageTexture
var lite := false
# web renderer: mushroom glow pools are painted by the ground shader instead of
# a dozen real lights, since every light there means another pass over the scene
var glow_pts: Array = []
var ground_mat: ShaderMaterial

func build(world_env: WorldEnvironment) -> void:
	rng.seed = 7638
	tier = RenderingServer.get_current_rendering_method()
	lite = tier == "gl_compatibility"
	# the noise textures take a while to make, so they are made once per page
	# load and reused when the web preview reloads the scene for the next loop
	if _noise_cache == null:
		var fn := FastNoiseLite.new()
		fn.frequency = 0.02
		fn.fractal_octaves = 5
		var nimg := fn.get_seamless_image(512, 512)
		nimg.generate_mipmaps()
		_noise_cache = ImageTexture.create_from_image(nimg)
	noise_tex = _noise_cache
	_environment(world_env)
	_lights()
	_ground()
	_backdrop()
	_trees()
	if tier != "forward_plus":
		call_deferred("_fake_shafts")
	_props()
	if lite:
		var pts := PackedVector4Array()
		for g in glow_pts.slice(0, 12):
			pts.append(Vector4(g[0].x, g[0].y + 0.55, g[0].z + 12.0, g[1]))  # ground mesh sits at z -12
		while pts.size() < 12:
			pts.append(Vector4(0, -100, 0, 0.001))
		ground_mat.set_shader_parameter("glow_pts", pts)
		ground_mat.set_shader_parameter("glow_count", min(glow_pts.size(), 12))
		ground_mat.set_shader_parameter("glow_energy", 1.2)
	if lite and OS.get_environment("TF_NOMERGE") == "":
		_merge_static()
	_fireflies()
	_mist()

# Web build: the forest is ~370 separate pieces, and every piece is drawn once lit
# and once per shadow-casting light, which buries a phone in draw calls. Bake
# every carved piece into a couple of big meshes that keep each piece's colours,
# gradient, wobble and glow, so the scene looks the same for a fraction of the
# draws. The result is kept for the page's life, like the noise textures.
static var _merged_cache: Array = []

static func _hash(p: Vector3) -> float:
	var v := sin(p.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453
	return v - floor(v)

func _merge_static() -> void:
	var carved_shader := preload("res://shaders/carved.gdshader")
	var groups := {}
	for c in get_children():
		if c is MeshInstance3D and c.mesh and c.material_override is ShaderMaterial and c.material_override.shader == carved_shader:
			var key := str(c.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			if not groups.has(key):
				groups[key] = []
			groups[key].append(c)
	var keys := groups.keys()
	keys.sort()
	var bake := _merged_cache.is_empty()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/carved_baked.gdshader")
	for gi in keys.size():
		var list: Array = groups[keys[gi]]
		if bake:
			_merged_cache.append(_bake(list))
		var mi := MeshInstance3D.new()
		mi.mesh = _merged_cache[gi]
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if keys[gi].begins_with("true") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		for c in list:
			remove_child(c)
			c.queue_free()

func _bake(list: Array) -> ArrayMesh:
	var V := PackedVector3Array(); var N := PackedVector3Array()
	var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var C := PackedColorArray(); var I := PackedInt32Array()
	for c: MeshInstance3D in list:
		var m: ShaderMaterial = c.material_override
		var base: Color = m.get_shader_parameter("base").srgb_to_linear()
		var top: Color = m.get_shader_parameter("top").srgb_to_linear()
		var y0: float = m.get_shader_parameter("y0")
		var y1: float = m.get_shader_parameter("y1")
		var rough: float = m.get_shader_parameter("rough")
		var glow: Color = m.get_shader_parameter("glow").srgb_to_linear()
		var ge: float = m.get_shader_parameter("glow_energy")
		var wob: float = m.get_shader_parameter("wobble")
		var em := Vector3(glow.r, glow.g, glow.b) * ge
		var emax: float = max(em.x, max(em.y, em.z))
		var ecol := Color(0, 0, 0, 0)
		if emax > 0.0:
			var a: float = min(emax / 8.0, 1.0)
			ecol = Color(em.x / (a * 8.0), em.y / (a * 8.0), em.z / (a * 8.0), a)
		var xf: Transform3D = c.transform
		var nb: Basis = xf.basis.inverse().transposed()
		for s in c.mesh.get_surface_count():
			var arr: Array = c.mesh.surface_get_arrays(s)
			var sv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var sn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var si = arr[Mesh.ARRAY_INDEX]
			var off := V.size()
			for k in sv.size():
				var lv := sv[k]
				var ln := sn[k] if k < sn.size() else Vector3.UP
				if wob != 0.0:
					lv += ln * wob * (_hash((xf * sv[k] * 3.0).floor()) - 0.5)
				var w := xf * lv
				var t: float = clamp((w.y - y0) / max(0.001, y1 - y0), 0.0, 1.0)
				var col := base.lerp(top, t)
				V.append(w)
				N.append((nb * ln).normalized())
				U.append(Vector2(col.r, col.g))
				U2.append(Vector2(col.b, rough))
				C.append(ecol)
			if si == null or si.is_empty():
				for k in sv.size():
					I.append(off + k)
			else:
				for k in si:
					I.append(off + k)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2
	a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_INDEX] = I
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out

func _environment(we: WorldEnvironment) -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(1, 1.0)
	env.set_glow_level(3, 0.6)
	env.set_glow_level(5, 0.4)
	env.ssao_enabled = tier == "forward_plus"
	env.ssao_radius = 0.8
	env.ssao_intensity = 2.2
	env.ssao_detail = 0.6
	env.ssil_enabled = tier == "forward_plus"
	env.ssil_intensity = 1.2
	env.ssr_enabled = false
	env.volumetric_fog_enabled = tier == "forward_plus"
	env.volumetric_fog_density = 0.013
	env.volumetric_fog_albedo = Color(0.55, 0.6, 0.9)
	env.volumetric_fog_emission = Color(0.015, 0.02, 0.06)
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_ambient_inject = 0.35
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.16, 0.38)
	env.fog_density = 0.007
	env.fog_sky_affect = 0.0
	if tier != "forward_plus":
		# no volumetric fog outside Forward+: thicker depth fog plus low height fog
		env.fog_density = 0.016
		env.fog_light_color = Color(0.2, 0.24, 0.5)
		env.fog_height = 0.4
		env.fog_height_density = 0.35
		env.fog_aerial_perspective = 0.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.1
	we.environment = env

func _lights() -> void:
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.72, 1.0)
	moon.light_energy = 1.25
	moon.shadow_enabled = true
	moon.light_angular_distance = 1.5
	moon.shadow_blur = 1.5
	moon.directional_shadow_max_distance = 30.0
	moon.light_volumetric_fog_energy = 1.4
	add_child(moon)
	moon.look_at_from_position(Vector3.ZERO, Vector3(0.35, -0.55, 0.84), Vector3.UP)
	# warm key from the left lantern side, cool rim from behind
	var rim := SpotLight3D.new()
	rim.light_color = Color(0.55, 0.6, 1.0)
	rim.light_energy = 6.0
	rim.spot_range = 18.0
	rim.spot_angle = 40.0
	rim.shadow_enabled = false
	rim.light_volumetric_fog_energy = 0.4
	add_child(rim)
	rim.look_at_from_position(Vector3(0, 5, -7), Vector3(0, 1, 0), Vector3.UP)
	var key := SpotLight3D.new()
	key.light_color = Color(1.0, 0.72, 0.45)
	key.light_energy = 3.0
	key.spot_range = 20.0
	key.spot_angle = 38.0
	key.shadow_enabled = true
	key.light_volumetric_fog_energy = 0.25
	add_child(key)
	key.look_at_from_position(Vector3(-4, 6, 6), Vector3(0, 0.8, 0), Vector3.UP)

func _ground() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 60)
	pm.subdivide_width = 120 if lite else 220
	pm.subdivide_depth = 92 if lite else 170
	var g := MeshInstance3D.new()
	g.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ground.gdshader")
	m.set_shader_parameter("noise_tex", noise_tex)
	if _detail_cache == null:
		var dn := FastNoiseLite.new()
		dn.noise_type = FastNoiseLite.TYPE_CELLULAR
		dn.frequency = 0.04
		var dimg := dn.get_seamless_image(512, 512)
		dimg.generate_mipmaps()
		_detail_cache = ImageTexture.create_from_image(dimg)
	m.set_shader_parameter("detail_tex", _detail_cache)
	g.material_override = m
	ground_mat = m
	g.position = Vector3(0, 0, -12)
	add_child(g)
	# particles bounce off the fight ring floor
	var col := GPUParticlesCollisionBox3D.new()
	col.size = Vector3(30, 2, 20)
	col.position = Vector3(0, -1.0, 0)
	add_child(col)

func _tube(points: PackedVector3Array, radii: PackedFloat32Array, sides := 7, flat := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	var n := points.size()
	for i in n:
		var fwd: Vector3 = (points[min(i + 1, n - 1)] - points[max(i - 1, 0)]).normalized()
		var side := fwd.cross(Vector3(0.3, 0, 1).normalized()).normalized()
		if side.length() < 0.1:
			side = Vector3.RIGHT
		var up := side.cross(fwd).normalized()
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			ring.append(points[i] + (side * cos(a) + up * sin(a)) * radii[i])
		rings.append(ring)
	for i in n - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][k2]
			var c: Vector3 = rings[i + 1][k]
			var d: Vector3 = rings[i + 1][k2]
			var u0 := float(k) / sides
			var u1 := float(k + 1) / sides
			var v0 := float(i) / (n - 1)
			var v1 := float(i + 1) / (n - 1)
			for tri in [[a, u0, v0], [c, u0, v1], [b, u1, v0], [b, u1, v0], [c, u0, v1], [d, u1, v1]]:
				st.set_uv(Vector2(tri[1], tri[2]))
				st.add_vertex(tri[0])
	st.generate_normals()
	return st.commit()

func _twisted_tree(pos: Vector3, h: float, lean: float, s: float) -> void:
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	var seg := 10
	var dir := Vector3(lean, 1, rng.randf_range(-0.2, 0.2)).normalized()
	var p := Vector3.ZERO
	for i in seg + 1:
		var t := float(i) / seg
		pts.append(p)
		rad.append(lerp(0.55, 0.16, pow(t, 0.8)) * s * (1.25 if i == 0 else 1.0))
		dir = (dir + Vector3(sin(t * 6.0 + pos.x) * 0.25, 0, cos(t * 5.0 + pos.z) * 0.15)).normalized()
		p += dir * h / seg
	var trunk := MeshInstance3D.new()
	trunk.mesh = _tube(pts, rad, 7)
	trunk.material_override = carved(Color(0.36, 0.16, 0.38), Color(0.62, 0.3, 0.62), 0, h, 0.8)
	trunk.position = pos
	add_child(trunk)
	# branches
	for b in 3:
		var start := pts[int(seg * rng.randf_range(0.45, 0.8))]
		var bd := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.3, 0.9), rng.randf_range(-0.6, 0.6)).normalized()
		var bp := PackedVector3Array([start, start + bd * h * 0.18, start + bd * h * 0.32 + Vector3(0, 0.3, 0)])
		var br := MeshInstance3D.new()
		br.mesh = _tube(bp, PackedFloat32Array([0.16 * s, 0.1 * s, 0.05 * s]), 6)
		br.material_override = trunk.material_override
		br.position = pos
		add_child(br)
		_canopy(pos + bp[2], s * 0.7)
	_canopy(pos + pts[seg], s)

func _canopy(at: Vector3, s: float) -> void:
	var m := carved(Color(0.06, 0.38, 0.42), Color(0.2, 0.78, 0.72), at.y - 1.0, at.y + 1.2, 0.7, Color.BLACK, 0.0, 0.08)
	for i in 5:
		var sp := SphereMesh.new()
		var r := rng.randf_range(0.7, 1.15) * s
		sp.radius = r
		sp.height = r * 1.6
		sp.radial_segments = 9
		sp.rings = 5
		var mi := MeshInstance3D.new()
		mi.mesh = sp
		mi.material_override = m
		mi.position = at + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.6), rng.randf_range(-0.8, 0.8)) * s
		mi.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, 0)
		add_child(mi)

func _mushroom(at: Vector3, s: float, glow := true) -> void:
	var stem := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.12 * s
	cy.bottom_radius = 0.18 * s
	cy.height = 0.7 * s
	cy.radial_segments = 8
	stem.mesh = cy
	stem.material_override = carved(Color(0.75, 0.82, 0.85), Color(0.92, 0.95, 0.98), at.y, at.y + 0.7 * s, 0.6, Color(0.45, 0.9, 1.0), 0.75 if (glow and lite) else 0.0)
	stem.position = at + Vector3(0, 0.35 * s, 0)
	add_child(stem)
	var cap := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.55 * s
	sp.height = 0.55 * s
	sp.is_hemisphere = true
	sp.radial_segments = 10
	sp.rings = 3
	cap.mesh = sp
	cap.material_override = carved(Color(0.08, 0.5, 0.62), Color(0.3, 0.95, 0.95), at.y + 0.6 * s, at.y + 0.95 * s, 0.45, Color(0.2, 0.9, 1.0), (2.0 if lite else 0.6) if glow else 0.0)
	cap.position = at + Vector3(0, 0.66 * s, 0)
	add_child(cap)
	if glow and lite:
		glow_pts.append([at, 2.5 * s, 1.2 * s])
	elif glow:
		var l := OmniLight3D.new()
		l.light_color = Color(0.3, 0.95, 1.0)
		l.light_energy = 1.2 * s
		l.omni_range = 2.5 * s
		l.light_volumetric_fog_energy = 2.0
		l.position = at + Vector3(0, 0.55 * s, 0)
		add_child(l)

func _rock(at: Vector3, s: float) -> void:
	var sp := SphereMesh.new()
	sp.radius = 0.6 * s
	sp.height = 0.85 * s
	sp.radial_segments = 8
	sp.rings = 5
	var mi := MeshInstance3D.new()
	mi.mesh = sp
	mi.material_override = carved(Color(0.28, 0.2, 0.48), Color(0.52, 0.4, 0.78), at.y - 0.2, at.y + 0.6 * s, 0.85, Color.BLACK, 0.0, 0.18 * s)
	mi.position = at + Vector3(0, 0.15 * s, 0)
	mi.rotation = Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)
	add_child(mi)

func _stump(at: Vector3, s: float) -> void:
	var cy := CylinderMesh.new()
	cy.top_radius = 0.45 * s
	cy.bottom_radius = 0.6 * s
	cy.height = 0.55 * s
	cy.radial_segments = 9
	var mi := MeshInstance3D.new()
	mi.mesh = cy
	mi.material_override = carved(Color(0.38, 0.18, 0.4), Color(0.66, 0.4, 0.62), at.y, at.y + 0.55 * s, 0.8, Color.BLACK, 0.0, 0.05)
	mi.position = at + Vector3(0, 0.27 * s, 0)
	add_child(mi)

func _lantern(at: Vector3, flip := 1.0) -> void:
	var wood := carved(Color(0.3, 0.15, 0.3), Color(0.55, 0.3, 0.5), at.y, at.y + 3.0, 0.8)
	var post := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.22, 3.0, 0.22)
	post.mesh = bx
	post.material_override = wood
	post.position = at + Vector3(0, 1.5, 0)
	add_child(post)
	var arm := MeshInstance3D.new()
	var ab := BoxMesh.new()
	ab.size = Vector3(0.9, 0.14, 0.14)
	arm.mesh = ab
	arm.material_override = wood
	arm.position = at + Vector3(0.4 * flip, 2.85, 0)
	add_child(arm)
	var lamp := MeshInstance3D.new()
	var lb := CylinderMesh.new()
	lb.top_radius = 0.16
	lb.bottom_radius = 0.22
	lb.height = 0.42
	lb.radial_segments = 6
	lamp.mesh = lb
	lamp.material_override = carved(Color(1.0, 0.65, 0.25), Color(1.0, 0.85, 0.45), 0, 10, 0.3, Color(1.0, 0.62, 0.2), 6.0)
	lamp.position = at + Vector3(0.8 * flip, 2.5, 0)
	add_child(lamp)
	var cap := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.02
	cc.bottom_radius = 0.3
	cc.height = 0.22
	cc.radial_segments = 6
	cap.mesh = cc
	cap.material_override = carved(Color(0.15, 0.1, 0.2), Color(0.3, 0.2, 0.35))
	cap.position = at + Vector3(0.8 * flip, 2.8, 0)
	add_child(cap)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.28)
	l.light_energy = 3.2
	l.omni_range = 8.0
	l.omni_attenuation = 1.2
	l.shadow_enabled = not lite  # point-light shadows render the scene six more times
	l.light_volumetric_fog_energy = 3.0
	l.position = at + Vector3(0.8 * flip, 2.4, 0)
	add_child(l)
	lanterns.append(l)

func _backdrop() -> void:
	# layered pine silhouettes that fade into the fog
	for layer in 4:
		var z := -14.0 - layer * 7.0
		var col := Color(0.05, 0.1, 0.28).lerp(Color(0.1, 0.16, 0.42), layer / 3.0)
		var m := carved(col * 0.8, col, 0, 10, 0.95)
		for i in 26:
			var x := -40.0 + i * 3.2 + rng.randf_range(-1, 1)
			var h := rng.randf_range(4.0, 8.5) * (1.0 + layer * 0.25)
			var cn := CylinderMesh.new()
			cn.top_radius = 0.0
			cn.bottom_radius = h * 0.28
			cn.height = h
			cn.radial_segments = 6
			var mi := MeshInstance3D.new()
			mi.mesh = cn
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3(x, h * 0.5 + 0.5 + layer * 0.6, z + rng.randf_range(-2, 2))
			add_child(mi)

func _trees() -> void:
	_twisted_tree(Vector3(-7.2, 0, -1.5), 6.5, 0.35, 1.25)
	_twisted_tree(Vector3(7.8, 0, -2.2), 7.0, -0.4, 1.35)
	_twisted_tree(Vector3(-11.5, 0.6, -6.0), 7.5, 0.1, 1.2)
	_twisted_tree(Vector3(11.0, 0.6, -7.0), 8.0, -0.15, 1.3)
	_twisted_tree(Vector3(-4.5, 0.2, -9.0), 6.0, 0.25, 1.0)
	_twisted_tree(Vector3(5.0, 0.2, -10.0), 6.5, -0.2, 1.0)
	_twisted_tree(Vector3(0.5, 0.6, -14.0), 7.0, 0.1, 1.1)

func _props() -> void:
	_lantern(Vector3(-5.6, 0, -0.6), 1.0)
	_lantern(Vector3(5.9, 0, -0.9), -1.0)
	for p in [Vector3(-5.2, 0, 1.2), Vector3(5.4, 0, 0.9), Vector3(-6.4, 0, -3.5), Vector3(6.6, 0, -4.0), Vector3(-2.8, 0, -4.4), Vector3(3.4, 0, -5.0)]:
		_mushroom(p, rng.randf_range(0.9, 1.6))
	for i in 18:
		var a := rng.randf() * TAU
		var r := rng.randf_range(5.0, 9.0)
		_mushroom(Vector3(cos(a) * r * 1.4, 0, min(sin(a) * r * 0.7 - 2.5, 1.0)), rng.randf_range(0.3, 0.6), i % 3 == 0)
	for p in [Vector3(-5.0, 0, -2.2), Vector3(5.6, 0, -2.6), Vector3(-8.5, 0, 1.0), Vector3(8.8, 0, 0.6), Vector3(-3.5, 0, -6.5), Vector3(2.2, 0, -7.0)]:
		_rock(p, rng.randf_range(1.0, 2.0))
	for i in 24:
		var a := rng.randf() * TAU
		_rock(Vector3(cos(a) * rng.randf_range(4.5, 10.0), 0, sin(a) * rng.randf_range(2.5, 6.0) - 2.0), rng.randf_range(0.2, 0.5))
	_stump(Vector3(-3.6, 0, -2.8), 1.3)
	_stump(Vector3(4.2, 0, -3.2), 1.1)

static var _dots := {}

func soft_dot(size := 64) -> GradientTexture2D:
	# shared: every burst used to bake its own copy of this texture on the spot
	if _dots.has(size):
		return _dots[size]
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = size
	t.height = size
	_dots[size] = t
	return t

func billboard_mat(col: Color, energy: float, additive := true, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(col.r * energy, col.g * energy, col.b * energy, col.a)
	m.albedo_texture = tex if tex else soft_dot()
	return m

func _fireflies() -> void:
	var p := GPUParticles3D.new()
	p.amount = 70
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.visibility_aabb = AABB(Vector3(-15, -2, -15), Vector3(30, 10, 30))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(10, 1.5, 6)
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.0
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.12
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.5, 0.8, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.3), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	q.material = billboard_mat(Color(0.9, 1.0, 0.45), 4.0)
	p.draw_pass_1 = q
	p.position = Vector3(0, 2.0, -2.0)
	add_child(p)

func _mist() -> void:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.visibility_aabb = AABB(Vector3(-20, -2, -15), Vector3(40, 6, 30))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14, 0.1, 4)
	pm.direction = Vector3(1, 0, 0)
	pm.spread = 20.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.3
	pm.gravity = Vector3.ZERO
	pm.scale_min = 4.0
	pm.scale_max = 7.0
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0)])
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var m := billboard_mat(Color(0.55, 0.62, 0.95, 1.0), 1.0, false, soft_dot(128))
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 1.0
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(0, 0.25, -4.0)
	add_child(p)

func flicker(t: float) -> void:
	for i in lanterns.size():
		var l := lanterns[i]
		l.light_energy = 3.2 * (0.9 + 0.08 * sin(t * 13.0 + i * 3.0) + 0.05 * sin(t * 31.0 + i))


# ---- light shafts for renderers without volumetric fog (Mobile, web) ----
var shafts: Array[MeshInstance3D] = []
func shaft_mat(col: Color, a: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/shaft.gdshader")
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("alpha", a)
	return m

func _fake_shafts() -> void:
	for l in lanterns:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.18
		c.bottom_radius = 1.5
		c.height = 2.4
		c.radial_segments = 24
		c.cap_top = false
		c.cap_bottom = false
		mi.mesh = c
		mi.material_override = shaft_mat(Color(1.0, 0.62, 0.3), 0.5)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = l.position - Vector3(0, 1.2, 0)
		add_child(mi)
		shafts.append(mi)
	# moonbeams slanting down through the canopy
	var dir := -moon.global_transform.basis.z
	for i in 5:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(rng.randf_range(0.6, 1.4), 14.0)
		mi.mesh = q
		mi.material_override = shaft_mat(Color(0.55, 0.65, 1.0), rng.randf_range(0.09, 0.15))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var base := Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-6.0, -2.0))
		mi.position = base - dir * 7.0
		mi.look_at_from_position(mi.position, mi.position + Vector3(0, 0, 1), -dir)
		add_child(mi)
		shafts.append(mi)
