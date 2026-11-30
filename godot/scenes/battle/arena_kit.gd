# Shared base for the fight arenas (graphics thread, Nov 29). The Haunted Forest
# stays in arena.gd; every other arena is a small subclass that returns a theme
# (sky, light, floor, water, ambient motes) and dresses the set in dress().
# Look A standard, same as the party board: filmic tone mapping, one warm sun with
# 2-split soft shadows, a cool fill, colour ambient, light depth fog, glow only on
# real highlights. Web build (Compatibility): no extra real lights, glowing props
# paint pools on the floor instead, and every static prop is merged into a couple
# of meshes that are kept for the page's life (cached per arena).
class_name ArenaKit
extends Arena

const KIT := preload("res://shaders/kit/kit.gdshader")
const RIM_LAYER := 1 << 19
const KIT_HERO := preload("res://shaders/kit/kit_hero.gdshader")
const KIT_BAKED := preload("res://shaders/kit/kit_baked.gdshader")

var id := ""
var T := {}
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var water_mat: ShaderMaterial
var lamps: Array = []          # [OmniLight3D, base energy] (desktop only)
var swaying: Array = []        # [Node3D, axis, amount, speed, phase]
var spinning: Array = []       # [Node3D, axis, speed]
var bobbing: Array = []        # [Node3D, base y, amount, speed, phase]
var _mats := {}
static var _kit_cache := {}    # id -> Array[ArrayMesh]
static var _rbox_cache := {}
static var _hash_tex: ImageTexture   # shared value-noise lattice (kit_common kn)

func _init(arena_id := "") -> void:
	id = arena_id

## Perf (gpu pass): the lattice behind kit_common's kn()/kn2(). R holds a random
## value per lattice point, G the same lattice shifted by (37, 17) so one
## bilinear fetch gives two z slices of 3D value noise. Made once per page.
static func kit_hash_tex() -> ImageTexture:
	if _hash_tex == null:
		var r := RandomNumberGenerator.new()
		r.seed = 7638
		var v := PackedByteArray()
		v.resize(256 * 256)
		for k in v.size():
			v[k] = r.randi() & 255
		var px := PackedByteArray()
		px.resize(256 * 256 * 2)
		for y in 256:
			for x in 256:
				var k := (y * 256 + x) * 2
				px[k] = v[y * 256 + x]
				px[k + 1] = v[((y + 17) & 255) * 256 + ((x + 37) & 255)]
		_hash_tex = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_RG8, px))
	return _hash_tex

func build(world_env: WorldEnvironment) -> void:
	super(world_env)
	_bind_hash(self)
	_collect_front()

## Every shader that includes kit_common gets the lattice as its default, so
## any material made from it (now or later) samples the same texture.
func _bind_hash(n: Node) -> void:
	var tex := kit_hash_tex()
	var seen := {}
	var stack: Array[Node] = [n]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		var mats: Array = []
		if c is GeometryInstance3D:
			mats.append(c.material_override)
			mats.append(c.material_overlay)
		if c is MeshInstance3D and c.mesh:
			for si in c.mesh.get_surface_count():
				mats.append(c.mesh.surface_get_material(si))
				mats.append(c.get_surface_override_material(si))
		if c is GPUParticles3D:
			for di in c.draw_passes:
				var dm: Mesh = c.get_draw_pass_mesh(di)
				if dm:
					for si in dm.get_surface_count():
						mats.append(dm.surface_get_material(si))
		if c is MultiMeshInstance3D and c.multimesh and c.multimesh.mesh:
			for si in c.multimesh.mesh.get_surface_count():
				mats.append(c.multimesh.mesh.surface_get_material(si))
		for m in mats:
			while m is ShaderMaterial:
				var sh: Shader = m.shader
				if sh and not seen.has(sh):
					seen[sh] = true
					sh.set_default_texture_parameter("kit_hash", tex)
				m = m.next_pass
		stack.append_array(c.get_children())

# ---- to override ------------------------------------------------------------
func theme() -> Dictionary:
	return {}

func dress() -> void:
	pass

# ---- build hooks (called by Arena.build) -------------------------------------
func _environment(we: WorldEnvironment) -> void:
	T = theme()
	env = Environment.new()
	var sk: Dictionary = T.get("sky", {})
	if T.get("indoor", false):
		env.background_mode = Environment.BG_COLOR
		env.background_color = T.get("bg", Color(0.2, 0.2, 0.25))
	else:
		env.background_mode = Environment.BG_SKY
		var sky := Sky.new()
		sky_mat = ShaderMaterial.new()
		sky_mat.shader = preload("res://shaders/kit/sky_kit.gdshader")
		sky_mat.set_shader_parameter("noise_tex", noise_tex)
		for k in sk:
			sky_mat.set_shader_parameter(k, sk[k])
		sky.sky_material = sky_mat
		sky.radiance_size = Sky.RADIANCE_SIZE_128
		env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = T.get("amb", Color(0.62, 0.7, 0.85))
	env.ambient_light_energy = T.get("amb_e", 0.5)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if not T.get("indoor", false) else Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = T.get("exposure", 0.95)
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = T.get("glow", 0.4)
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = T.get("glow_th", 1.15)
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(1, 1.0)
	env.set_glow_level(3, 0.7)
	env.set_glow_level(5, 0.4)
	env.ssao_enabled = tier == "forward_plus"
	env.ssao_radius = 0.9
	env.ssao_intensity = 1.6
	env.fog_enabled = true
	env.fog_light_color = T.get("fog", Color(0.75, 0.85, 1.0))
	# depth fog: clear around the fighters, thickening into the background
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = T.get("fog_begin", 17.0)
	env.fog_depth_end = T.get("fog_end", 60.0)
	env.fog_depth_curve = 1.4
	env.fog_density = T.get("fog_amt", 0.5)
	env.fog_sky_affect = T.get("fog_sky", 0.25)
	env.fog_aerial_perspective = 0.2
	if T.has("fog_h"):
		env.fog_height = T.fog_h
		env.fog_height_density = T.get("fog_hd", 0.2)
	env.adjustment_enabled = true
	env.adjustment_saturation = T.get("sat", 1.08)
	env.adjustment_contrast = T.get("contrast", 1.04)
	we.environment = env

func _lights() -> void:
	sun = DirectionalLight3D.new()
	sun.light_color = T.get("sun", Color(1.0, 0.93, 0.8))
	sun.light_energy = T.get("sun_e", 1.4)
	sun.shadow_enabled = true
	sun.shadow_blur = T.get("shadow_blur", 2.0)
	sun.light_angular_distance = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = T.get("shadow_dist", 24.0)
	sun.shadow_normal_bias = 1.2
	sun.rotation_degrees = T.get("sun_rot", Vector3(-48, -32, 0))
	add_child(sun)
	moon = sun
	fill = DirectionalLight3D.new()
	fill.light_color = T.get("fill", Color("#B8C8FF"))
	fill.light_energy = T.get("fill_e", 0.3)
	fill.light_specular = 0.0
	fill.rotation_degrees = T.get("fill_rot", Vector3(-25, 150, 0))
	add_child(fill)
	# rim: a back light aimed at the camera so fighters' edges pop off the background
	if T.get("rim_e", 2.2) > 0.0:
		# two mirrored back lights, one per fighter's outer edge
		var rr: Vector3 = T.get("rim_rot", Vector3(-28, 150, 0))
		for k in 2:
			var rim := DirectionalLight3D.new()
			rim.light_color = T.get("rim", Color(1.0, 0.86, 0.7))
			# round 3: rims a third brighter everywhere so dark toys (Spooky Tree) separate
			rim.light_energy = T.get("rim_e", 2.2) * T.get("rim_mul", 1.3)
			rim.light_specular = 0.6
			rim.rotation_degrees = rr if k == 0 else Vector3(rr.x, 360.0 - rr.y, rr.z)
			rim.light_cull_mask = RIM_LAYER
			add_child(rim)
		# a soft fighter-only lift from the camera side, tinted like the rim, so a
		# dark toy's front never sinks into a dark set
		if T.get("lift_e", 0.5) > 0.0:
			var lift := DirectionalLight3D.new()
			var rc: Color = T.get("rim", Color(1.0, 0.86, 0.7))
			lift.light_color = T.get("lift", rc.lerp(Color.WHITE, 0.55))
			lift.light_energy = T.get("lift_e", 0.5)
			lift.light_specular = 0.15
			lift.rotation_degrees = Vector3(-16, 8, 0)
			lift.light_cull_mask = RIM_LAYER
			add_child(lift)
		_queue_rim()
		# the battle keeps this arena between fights and reparents it back in;
		# new toys then need the rim layer too
		tree_entered.connect(_queue_rim)

func _queue_rim() -> void:
	if is_inside_tree() and not get_tree().process_frame.is_connected(_rim_fighters):
		get_tree().process_frame.connect(_rim_fighters, CONNECT_ONE_SHOT)

## Fighters join the rim light's layer, so the rim lights only them, never the set.
## An arena with "rim_take" > 0 also tints the toys' own fresnel rim (toy shaders' arena_rim),
## so a toy's built-in rim colour (Spooky Tree's mint) doesn't wash out the arena's rim (Star Bridge gold).
func _rim_fighters() -> void:
	var rc: Color = T.get("rim", Color(1.0, 0.86, 0.7))
	var tint := Color(rc.r, rc.g, rc.b, float(T.get("rim_take", 0.0)))
	for n in get_parent().get_children():
		if n is Fighter:
			_rim_layer(n, tint)

func _rim_layer(n: Node, tint: Color) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers |= RIM_LAYER
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).set_instance_shader_parameter("arena_rim", tint)
	for c in n.get_children():
		_rim_layer(c, tint)

func _ground() -> void:
	var gd: Dictionary = T.get("ground", {})
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 60)
	var flat: bool = gd.get("hill", 2.0) == 0.0 and not gd.has("island") and float(gd.get("furrow_h", 0.0)) == 0.0
	pm.subdivide_width = 8 if flat else (120 if lite else 200)
	pm.subdivide_depth = 6 if flat else (92 if lite else 150)
	var g := MeshInstance3D.new()
	g.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/kit/ground_kit.gdshader")
	m.set_shader_parameter("noise_tex", noise_tex)
	for k in gd:
		if k == "island_c":
			m.set_shader_parameter(k, gd[k] + Vector2(0, 0))
		else:
			m.set_shader_parameter(k, gd[k])
	_stage(m)
	g.material_override = m
	# the floor never casts: self-shadowing on the hills and soil rows drew a
	# woven acne pattern (read as knit/felt/herringbone by the art review)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground_mat = m
	g.position = Vector3(0, 0, -12)
	add_child(g)
	var col := GPUParticlesCollisionBox3D.new()
	col.size = Vector3(30, 2, 20)
	col.position = Vector3(0, -1.0, 0)
	add_child(col)
	var wd: Dictionary = T.get("water", {})
	if not wd.is_empty():
		var wm := PlaneMesh.new()
		# "size"/"at": a set whose own sea covers the far water opaquely only
		# needs the kit water where that sea is see-through (perf, gpu pass)
		wm.size = wd.get("size", Vector2(160, 120))
		var w := MeshInstance3D.new()
		w.mesh = wm
		water_mat = ShaderMaterial.new()
		water_mat.shader = preload("res://shaders/kit/water_kit.gdshader")
		water_mat.set_shader_parameter("noise_tex", noise_tex)
		for k in wd:
			if k != "y" and k != "size" and k != "at":
				water_mat.set_shader_parameter(k, wd[k])
		if gd.has("island"):
			water_mat.set_shader_parameter("island", gd.island)
			water_mat.set_shader_parameter("island_c", gd.get("island_c", Vector2.ZERO))
		w.material_override = water_mat
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var wat: Vector2 = wd.get("at", Vector2(0, -20))
		w.position = Vector3(wat.x, wd.get("y", -0.35), wat.y)
		add_child(w)

func _backdrop() -> void:
	dress()
	_contact_grime()
	_sun_shafts()
	_prune_casters()
	for n in swaying + spinning + bobbing:
		_compact(n[0])
	_join_heroes()

# ---- foreground props the fight camera can move out of a close-up ----------------
## Props that frame the front of the set (a cannon, a big rock, a toy car) sit
## right where some close fight cameras look past them at a toy. Each one is
## marked here and kept as its own mesh (one draw, instead of riding in the big
## merged mesh), so the battle can hide it for a shot where it would cover a toy,
## the way a film set moves a plant out of a close-up. Wide shots still show it.
var occluders := {}   # tag -> [Node3D] (a prop may be several meshes; they go together)

## Everything `make` adds to the arena becomes the foreground prop `tag`.
func front_prop(tag: String, make: Callable) -> void:
	var n0 := get_child_count()
	make.call()
	for i in range(n0, get_child_count()):
		get_child(i).set_meta("front", tag)

func _front_tag(n: Node) -> String:
	return str(n.get_meta("front", ""))

## After the merges: the arena's front props by tag.
func _collect_front() -> void:
	occluders.clear()
	for c in get_children():
		if c is Node3D and c.has_meta("front") and not c.is_queued_for_deletion():
			var tag := _front_tag(c)
			if not occluders.has(tag):
				occluders[tag] = []
			occluders[tag].append(c)

## Perf (gpu pass): the sun draws shadows only out to its max shadow distance,
## measured as view depth. Inside the view frustum (corner half-angle under 48
## degrees even on a 2.4:1 screen at the widest fight fov) a point's distance from
## the camera is at most 1.5x its depth, and every fight camera stays inside
## CAM_REACH. So a prop whose shadow (its box swept down along the sun's direction
## to below the lowest floor) stays farther than 1.5x that distance from the whole
## camera box can't put a visible shadow anywhere. It stops casting, so both
## shadow splits skip it and the web merge moves it to the non-casting mesh.
## Shadows that are drawn don't change.
const CAM_REACH := AABB(Vector3(-10.0, 0.0, -1.0), Vector3(20.0, 9.0, 19.0))
var pruned_casters := 0

func _prune_casters() -> void:
	if sun == null or not sun.shadow_enabled:
		return
	var L := -sun.transform.basis.z.normalized()
	if L.y > -0.1:
		return
	var reach := sun.directional_shadow_max_distance * 1.5 + 1.0
	var stack: Array = []
	for c in get_children():
		stack.append([c, Transform3D.IDENTITY])
	while not stack.is_empty():
		var e: Array = stack.pop_back()
		var n: Node = e[0]
		if not (n is Node3D):
			continue
		var xf: Transform3D = e[1] * (n as Node3D).transform
		for c in n.get_children():
			stack.append([c, xf])
		if not (n is GeometryInstance3D) or n is GPUParticles3D:
			continue
		var gi := n as GeometryInstance3D
		if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var bb: AABB = xf * (gi as VisualInstance3D).get_aabb()
		if bb.size == Vector3.ZERO:
			continue
		# sway and bob margin
		bb = bb.grow(1.0)
		if not _shadow_reaches(bb, L, reach):
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pruned_casters += 1

## Does the box, swept along L down to y = -3, come within `reach` of CAM_REACH?
## (a box swept by a box = the centre segment against the camera box grown by
## the prop's half size; sampled finely, with the step added to the margin)
func _shadow_reaches(bb: AABB, L: Vector3, reach: float) -> bool:
	var h := bb.size * 0.5
	var c := bb.position + h
	var g := AABB(CAM_REACH.position - h, CAM_REACH.size + h * 2.0)
	var tmax := maxf(0.0, (c.y + h.y + 3.0) / -L.y)
	var steps := 64
	var step := tmax / steps
	for k in steps + 1:
		var p := c + L * (step * k)
		var q := Vector3(clampf(p.x, g.position.x, g.end.x), clampf(p.y, g.position.y, g.end.y), clampf(p.z, g.position.z, g.end.z))
		if p.distance_to(q) <= reach + step:
			return true
	return false

## Hero props keep their own material (never baked), but every piece that
## shares one is joined into a single mesh, so a carved wall costs one draw.
func _join_heroes() -> void:
	var anim := {}
	for n in swaying + spinning + bobbing:
		anim[n[0]] = true
	var groups := {}
	for c in get_children():
		if c is MeshInstance3D and not anim.has(c) and c.get_child_count() == 0 and c.material_override is ShaderMaterial and c.material_override.shader == KIT_HERO:
			var k := str(c.material_override.get_instance_id()) + ":" + str(c.cast_shadow) + ":" + _front_tag(c)
			if not groups.has(k):
				groups[k] = []
			groups[k].append(c)
	for k in groups:
		var list: Array = groups[k]
		if list.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for c in list:
			for si in c.mesh.get_surface_count():
				st.append_from(c.mesh, si, c.transform)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = list[0].material_override
		mi.cast_shadow = list[0].cast_shadow
		mi.set_meta("keep", true)
		if _front_tag(list[0]) != "":
			mi.set_meta("front", _front_tag(list[0]))
		add_child(mi)
		for c in list:
			remove_child(c)
			c.queue_free()

## Animated groups (a palm crown, a bobbing boat) keep moving as one node, but
## their plain child meshes are joined per material so each costs one draw.
func _compact(node: Node3D) -> void:
	var groups := {}
	for c in node.get_children():
		if c is MeshInstance3D and not c.has_meta("keep") and c.get_child_count() == 0 and c.mesh and c.material_override:
			var k := str(c.material_override.get_instance_id()) + ":" + str(c.cast_shadow)
			if not groups.has(k):
				groups[k] = [c.material_override, c.cast_shadow, []]
			groups[k][2].append(c)
	for k in groups:
		var g: Array = groups[k]
		if g[2].size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for c in g[2]:
			for si in c.mesh.get_surface_count():
				st.append_from(c.mesh, si, c.transform)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = g[0]
		mi.cast_shadow = g[1]
		node.add_child(mi)
		for c in g[2]:
			node.remove_child(c)
			c.queue_free()

func _trees() -> void:
	pass

func _props() -> void:
	pass

## Light shafts slanting down along the key light ("shafts": {count, col,
## alpha, x, z, w, len}). Additive quads, so they cost almost nothing.
func _fake_shafts() -> void:
	pass

func _sun_shafts() -> void:
	var sd: Dictionary = T.get("shafts", {})
	if sd.is_empty():
		return
	var dir := -sun.transform.basis.z
	# keep beams steep: a low sun would lay them flat across the ground
	dir.y = minf(dir.y, -0.0)
	var hz := Vector2(dir.x, dir.z).normalized() * 0.55
	dir = Vector3(hz.x, -1.0, hz.y).normalized()
	var xr: Vector2 = sd.get("x", Vector2(-8, 8))
	var zr: Vector2 = sd.get("z", Vector2(-9, -3))
	var wr: Vector2 = sd.get("w", Vector2(0.7, 1.8))
	var ln: float = sd.get("len", 16.0)
	for i in int(sd.get("count", 5)):
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(rng.randf_range(wr.x, wr.y), ln)
		mi.mesh = q
		mi.material_override = shaft_mat(sd.get("col", Color(1.0, 0.9, 0.7)), float(sd.get("alpha", 0.12)) * rng.randf_range(0.7, 1.2))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("keep", true)
		var base := Vector3(rng.randf_range(xr.x, xr.y), 0.0, rng.randf_range(zr.x, zr.y))
		var pos := base - dir * (ln * 0.5) + Vector3(0, 0.6, 0)
		add_child(mi)
		mi.look_at_from_position(pos, pos + Vector3(0, 0, 1), -dir)
		shafts.append(mi)

## Small things lying about (Road to Vostok style clutter). o: count, rect,
## kinds (pebble, twig, leaf, shell, plank, brick, straw, coin, sock),
## cols, skip (Callable(x, z) -> bool).
func litter(o: Dictionary) -> void:
	var rect: Rect2 = o.get("rect", Rect2(-12, -8, 24, 12))
	var kinds: Array = o.get("kinds", ["pebble"])
	var cols: Array = o.get("cols", [Color("#8A8478")])
	var skip: Callable = o.get("skip", Callable())
	var n: int = o.get("count", 30)
	var placed := 0
	var tries := 0
	while placed < n and tries < n * 5:
		tries += 1
		var x := rect.position.x + rng.randf() * rect.size.x
		var z := rect.position.y + rng.randf() * rect.size.y
		if skip.is_valid() and skip.call(x, z):
			continue
		placed += 1
		var y := ground_y(x, z)
		var p := Vector3(x, y, z)
		var c: Color = cols[rng.randi() % cols.size()]
		var ry := rng.randf() * TAU
		var k: String = kinds[rng.randi() % kinds.size()]
		var s := rng.randf_range(0.7, 1.3) * float(o.get("scale", 1.0))
		match k:
			"pebble":
				ball(p + Vector3(0, 0.03 * s, 0), 0.09 * s, mat(c.darkened(0.15), c, y, y + 0.15, 0.9), Vector3(1.3, 0.6, 1.0), 6, Vector3(0, ry, 0))
			"twig":
				cyl(p + Vector3(0, 0.03, 0), 0.025 * s, 0.035 * s, 0.9 * s, mat(c.darkened(0.2), c, 0, 1, 0.85), 5, Vector3(PI * 0.5, ry, rng.randf_range(-0.2, 0.2)), false)
			"leaf":
				ball(p + Vector3(0, 0.015, 0), 0.11 * s, mat(c, c.lightened(0.15), 0, 1, 0.8), Vector3(1.0, 0.08, 0.6), 6, Vector3(rng.randf_range(-0.2, 0.2), ry, 0), false)
			"shell":
				cyl(p + Vector3(0, 0.04 * s, 0), 0.01, 0.11 * s, 0.09 * s, mat(c, c.lightened(0.3), y, y + 0.1, 0.4), 8, Vector3(rng.randf_range(-0.4, 0.4), ry, 0), false)
			"plank":
				box(p + Vector3(0, 0.03, 0), Vector3(0.9 * s, 0.05, 0.16 * s), mat(c.darkened(0.15), c, 0, 1, 0.85), Vector3(0, ry, rng.randf_range(-0.05, 0.05)), 0.01)
			"brick":
				var bm := mat(c, c.lightened(0.2), y, y + 0.25, 0.35)
				box(p + Vector3(0, 0.09 * s, 0), Vector3(0.36 * s, 0.18 * s, 0.18 * s), bm, Vector3(0, ry, 0), 0.02)
				var b := Basis(Vector3.UP, ry)
				for q in 2:
					cyl(p + Vector3(0, 0.2 * s, 0) + b * Vector3((-0.09 + q * 0.18) * s, 0, 0), 0.045 * s, 0.045 * s, 0.05 * s, bm, 8, Vector3.ZERO, false)
			"straw":
				for q in 4:
					cyl(p + Vector3(rng.randf_range(-0.15, 0.15), 0.02, rng.randf_range(-0.15, 0.15)), 0.012, 0.012, 0.5 * s, mat(c, c.lightened(0.2), 0, 1, 0.8), 4, Vector3(PI * 0.5, ry + rng.randf_range(-0.6, 0.6), 0), false)
			"coin":
				cyl(p + Vector3(0, 0.02, 0), 0.08, 0.08, 0.025, mat(c, c.lightened(0.3), 0, 1, 0.25, Color(1, 0.8, 0.3), 0.3), 10, Vector3(rng.randf_range(-0.2, 0.2), ry, 0), false)
			"sock":
				ball(p + Vector3(0, 0.04, 0), 0.16 * s, mat(c, c.lightened(0.15), 0, 1, 0.95), Vector3(1.6, 0.3, 0.6), 8, Vector3(0, ry, 0))
				ball(p + Basis(Vector3.UP, ry) * Vector3(0.22 * s, 0.04, 0.08 * s), 0.1 * s, mat(c, c.lightened(0.15), 0, 1, 0.95), Vector3(1.0, 0.4, 1.0), 8)

func _fireflies() -> void:
	for spec in T.get("motes", []):
		motes(spec)

func _mist() -> void:
	var md: Dictionary = T.get("mist", {})
	if md.is_empty():
		return
	var p := GPUParticles3D.new()
	p.amount = md.get("amount", 40)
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
	pm.angle_max = 360.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	var a: float = md.get("alpha", 0.07)
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, a), Color(1, 1, 1, a), Color(1, 1, 1, 0)])
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var q := QuadMesh.new()
	var m := billboard_mat(md.get("col", Color(0.8, 0.85, 0.95)), 1.0, false, soft_dot(128))
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 1.0
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(0, md.get("y", 0.25), -4.0)
	add_child(p)

func flicker(t: float) -> void:
	for i in lamps.size():
		var l: OmniLight3D = lamps[i][0]
		l.light_energy = lamps[i][1] * (0.92 + 0.06 * sin(t * 11.0 + i * 3.0) + 0.04 * sin(t * 29.0 + i))
	for s in swaying:
		var n: Node3D = s[0]
		if is_instance_valid(n):
			n.rotation[s[1]] = s[5] + sin(t * s[3] + s[4]) * s[2]
	for s in spinning:
		var n: Node3D = s[0]
		if is_instance_valid(n):
			n.rotation[s[1]] = t * s[2]
	for s in bobbing:
		var n: Node3D = s[0]
		if is_instance_valid(n):
			n.position.y = s[1] + sin(t * s[3] + s[4]) * s[2]

# ---- materials ----------------------------------------------------------------
## Sculpted surface: colour gradient base->top between heights y0..y1.
## Stage light and weathering from the theme ("stage": {c, r, dark, tint},
## "grime", "grime_col"), shared by props, ground and grass.
func _stage(m: ShaderMaterial, props := false) -> void:
	var sd: Dictionary = T.get("stage", {})
	m.set_shader_parameter("stage_c", sd.get("c", Vector3(0, 0, -1)))
	m.set_shader_parameter("stage_r", sd.get("r", Vector2(8, 24)))
	m.set_shader_parameter("stage_dark", sd.get("dark", 0.0))
	m.set_shader_parameter("stage_tint", sd.get("tint", Color(1, 1, 1)))
	if props:
		m.set_shader_parameter("grime", T.get("grime", 0.0))
		m.set_shader_parameter("grime_col", T.get("grime_col", Color(0.3, 0.24, 0.18)))

func mat(base: Color, top := Color(-1, 0, 0), y0 := 0.0, y1 := 3.0, rough := 0.7, glow := Color.BLACK, glow_e := 0.0) -> ShaderMaterial:
	if top.r < 0.0:
		top = base.lightened(0.18)
	var key := "%s|%s|%.2f|%.2f|%.2f|%s|%.2f" % [base.to_html(), top.to_html(), y0, y1, rough, glow.to_html(), glow_e]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = KIT
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("y0", y0)
	m.set_shader_parameter("y1", y1)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("glow_energy", glow_e)
	_stage(m, true)
	_mats[key] = m
	return m

func glowmat(col: Color, e := 3.0) -> ShaderMaterial:
	return mat(col, col, 0, 1, 0.4, col, e)

# ---- shapes (all children of the arena, so the web merge can bake them) --------
func _place(mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## Rounded box: a subdivided box whose corners are pulled onto spheres, so blocks,
## walls and planks catch a highlight on every edge instead of a hard crease.
func rbox_mesh(size: Vector3, r := 0.06) -> ArrayMesh:
	r = min(r, min(size.x, min(size.y, size.z)) * 0.49)
	var key := "%s|%.3f" % [str(size), r]
	if _rbox_cache.has(key):
		return _rbox_cache[key]
	var b := BoxMesh.new()
	b.size = size
	b.subdivide_width = 3
	b.subdivide_height = 3
	b.subdivide_depth = 3
	var arr := b.get_mesh_arrays()
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var h := size * 0.5 - Vector3(r, r, r)
	for i in V.size():
		var v := V[i]
		var c := Vector3(clampf(v.x, -h.x, h.x), clampf(v.y, -h.y, h.y), clampf(v.z, -h.z, h.z))
		var d := v - c
		if d.length() < 0.0001:
			d = N[i]
		V[i] = c + d.normalized() * r
		N[i] = d.normalized()
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_TANGENT] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_rbox_cache[key] = out
	return out

func box(pos: Vector3, size: Vector3, m: Material, rot := Vector3.ZERO, r := 0.06, shadow := true) -> MeshInstance3D:
	return _place(rbox_mesh(size, r), m, pos, rot, Vector3.ONE, shadow)

func cyl(pos: Vector3, rt: float, rb: float, h: float, m: Material, seg := 16, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return _place(c, m, pos, rot, Vector3.ONE, shadow)

func ball(pos: Vector3, r: float, m: Material, scl := Vector3.ONE, seg := 16, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = max(4, seg / 2)
	return _place(s, m, pos, rot, scl, shadow)

func torus(pos: Vector3, r_in: float, r_out: float, m: Material, rot := Vector3.ZERO, seg := 20) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = r_in
	t.outer_radius = r_out
	t.rings = seg
	t.ring_segments = 8
	return _place(t, m, pos, rot)

func tube(pos: Vector3, pts: Array, radii: Array, m: Material, sides := 8, shadow := true) -> MeshInstance3D:
	return _place(_tube(PackedVector3Array(pts), PackedFloat32Array(radii), sides), m, pos, Vector3.ZERO, Vector3.ONE, shadow)

## A glowing light source: a real omni light on desktop, a painted floor pool on the web.
func lamp(pos: Vector3, col: Color, energy := 2.5, rng_m := 6.0) -> void:
	if lite:
		glow_pts.append([Vector3(pos.x, pos.y - 0.55, pos.z), rng_m * 0.55])
	else:
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = energy
		l.omni_range = rng_m
		l.omni_attenuation = 1.3
		l.position = pos
		add_child(l)
		lamps.append([l, energy])

## Animated pieces stay separate from the web merge.
func sway(n: Node3D, axis: int, amount: float, speed: float) -> Node3D:
	n.set_meta("keep", true)
	swaying.append([n, axis, amount, speed, rng.randf() * TAU, n.rotation[axis]])
	return n

func spin(n: Node3D, axis: int, speed: float) -> Node3D:
	n.set_meta("keep", true)
	spinning.append([n, axis, speed])
	return n

func bob(n: Node3D, amount: float, speed: float) -> Node3D:
	n.set_meta("keep", true)
	bobbing.append([n, n.position.y, amount, speed, rng.randf() * TAU])
	return n

# ---- composites shared by several arenas -----------------------------------------
func rock(at: Vector3, s: float, base: Color, top := Color(-1, 0, 0)) -> MeshInstance3D:
	var mi := _place(lumpy(_sphere(0.6 * s, 12), 0.16 * s, 1.4 / s, rng.randi() % 6), mat(base, top, at.y - 0.2, at.y + 0.7 * s, 0.85), at + Vector3(0, 0.12 * s, 0), Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.3), Vector3(1.0, rng.randf_range(0.55, 0.8), rng.randf_range(0.8, 1.1)))
	return mi

# ---- sculpting ----------------------------------------------------------------------
static var _lumpy_cache := {}
static var _noise: FastNoiseLite
func _sphere(r: float, seg: int) -> SphereMesh:
	var sp := SphereMesh.new()
	sp.radius = r
	sp.height = r * 2.0
	sp.radial_segments = seg
	sp.rings = max(4, seg / 2)
	return sp

## A primitive pushed in and out by noise along its normals: rocks, leafy
## canopies, carved stone. Cached by shape, so each costs one bake per page.
func lumpy(mesh: Mesh, amp: float, freq: float, variant := 0) -> ArrayMesh:
	var key := "%s|%.3f|%.3f|%d" % [str(mesh.get_rid()) if not (mesh is PrimitiveMesh) else _prim_key(mesh), amp, freq, variant]
	if _lumpy_cache.has(key):
		return _lumpy_cache[key]
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.fractal_octaves = 3
		_noise.frequency = 1.0
	var arr: Array = mesh.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var off := Vector3(variant * 17.3, variant * 5.1, variant * 9.7)
	for i in v.size():
		var p := v[i] * freq + off
		var d := _noise.get_noise_3dv(p) * amp
		v[i] += n[i] * d
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.generate_normals()
	var out := st.commit()
	_lumpy_cache[key] = out
	return out

func _prim_key(m: PrimitiveMesh) -> String:
	if m is SphereMesh:
		return "sph%.3f_%.3f_%d_%d" % [m.radius, m.height, m.radial_segments, m.rings]
	if m is CylinderMesh:
		return "cyl%.3f_%.3f_%.3f_%d_%d" % [m.top_radius, m.bottom_radius, m.height, m.radial_segments, m.rings]
	if m is BoxMesh:
		return "box%s_%d_%d_%d" % [str(m.size), m.subdivide_width, m.subdivide_height, m.subdivide_depth]
	return str(m.get_rid())

## Hero-prop material: carved cracks, moss on top, wet base. o: crack,
## crack_scale, moss, moss_col, wet_y, strata. Never merged.
func hero_mat(base: Color, top: Color, y0: float, y1: float, rough := 0.85, o := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = KIT_HERO
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("y0", y0)
	m.set_shader_parameter("y1", y1)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("grain", o.get("grain", 0.18))
	for k in ["crack", "crack_scale", "moss", "moss_col", "wet_y", "strata"]:
		if o.has(k):
			m.set_shader_parameter(k, o[k])
	_stage(m, true)
	return m

## Silhouette ridge far behind the arena: a strip with a noisy top edge that
## the depth fog turns into layered hills, treelines or islands.
## kind: "hills", "trees" (bumpy crowns), "spiky" (dead trees), "islands".
func skyline(z: float, y0: float, h: float, col: Color, kind := "hills", seed := 1, width := 200.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var segs := 160
	var ph := [r.randf() * 10.0, r.randf() * 10.0, r.randf() * 10.0]
	var tops: Array[float] = []
	for i in segs + 1:
		var x := -width * 0.5 + width * i / segs
		var t: float
		match kind:
			"trees":
				t = 0.55 + 0.25 * sin(x * 0.05 + ph[0]) + 0.2 * absf(sin(x * 0.9 + ph[1])) + 0.08 * sin(x * 2.3)
			"spiky":
				t = 0.5 + 0.2 * sin(x * 0.07 + ph[0]) + (0.5 if r.randf() < 0.18 else 0.0) * r.randf()
			"islands":
				var u := sin(x * 0.045 + ph[0]) * 0.6 + sin(x * 0.11 + ph[1]) * 0.4
				t = maxf(0.0, u) * (0.8 + 0.2 * sin(x * 0.7))
			_:
				t = 0.5 + 0.3 * sin(x * 0.03 + ph[0]) + 0.15 * sin(x * 0.09 + ph[1]) + 0.05 * sin(x * 0.4 + ph[2])
		tops.append(y0 + h * t)
	for i in segs:
		var x0 := -width * 0.5 + width * i / segs
		var x1 := -width * 0.5 + width * (i + 1) / segs
		var q := [Vector3(x0, y0 - 6.0, z), Vector3(x1, y0 - 6.0, z), Vector3(x0, tops[i], z), Vector3(x1, tops[i + 1], z)]
		for k in [0, 2, 1, 1, 2, 3]:
			st.set_normal(Vector3(0, 0.3, 1).normalized())
			st.add_vertex(q[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat(col.darkened(0.15), col, y0, y0 + h, 0.95)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ---- mid-size clutter -------------------------------------------------------------
func rope_coil(at: Vector3, s := 1.0, col := Color("#C8A878")) -> void:
	var m := mat(col.darkened(0.25), col, at.y, at.y + 0.4 * s, 0.9)
	for k in 3:
		torus(at + Vector3(0, 0.07 * s + k * 0.1 * s, 0), 0.26 * s - k * 0.03 * s, 0.4 * s - k * 0.03 * s, m, Vector3(0, rng.randf() * TAU, 0), 14)
	tube(at, [Vector3(0.38 * s, 0.05, 0), Vector3(0.7 * s, 0.03, 0.25 * s), Vector3(1.1 * s, 0.03, 0.1 * s)], [0.06 * s, 0.06 * s, 0.05 * s], m, 6)

func net_pile(at: Vector3, s := 1.0) -> void:
	var nm := mat(Color("#2E3A2A"), Color("#5A6A48"), at.y, at.y + 0.6 * s, 0.95)
	_place(lumpy(_sphere(0.7 * s, 12), 0.18 * s, 2.0 / s, 2), nm, at + Vector3(0, 0.12 * s, 0), Vector3(0, rng.randf() * TAU, 0), Vector3(1.4, 0.45, 1.0))
	for k in 4:
		var a := rng.randf() * TAU
		ball(at + Vector3(cos(a) * 0.7 * s, 0.2 * s, sin(a) * 0.45 * s), 0.12 * s, mat(Color("#E8582E"), Color("#FF8A4A"), 0, 1, 0.4), Vector3.ONE, 8)

func tide_pool(at: Vector3, s := 1.0) -> void:
	cyl(at + Vector3(0, 0.02, 0), 0.9 * s, 0.9 * s, 0.03, mat(Color("#1E4A5A"), Color("#2E6A7A"), 0, 1, 0.04), 20, Vector3.ZERO, false)
	for k in 9:
		var a := TAU * k / 9.0 + rng.randf() * 0.3
		rock(at + Vector3(cos(a) * 1.0 * s, -0.05, sin(a) * 0.75 * s), rng.randf_range(0.35, 0.6) * s, Color("#5E564E"), Color("#8A8076"))

func root(at: Vector3, dir_y: float, ln: float, s := 1.0, col := Color("#5A4232")) -> void:
	var b := Basis(Vector3.UP, dir_y)
	var m := mat(col.darkened(0.2), col, at.y, at.y + 0.5, 0.9)
	tube(at, [Vector3.ZERO, b * Vector3(ln * 0.3, 0.18 * s, 0), b * Vector3(ln * 0.65, 0.12 * s, 0.1), b * Vector3(ln, -0.05, 0.05)], [0.16 * s, 0.13 * s, 0.09 * s, 0.04 * s], m, 7)

func hay_clump(at: Vector3, s := 1.0) -> void:
	var hm := mat(Color("#7A5E2A"), Color("#B8964A"), at.y, at.y + 0.6 * s, 0.95)
	_place(lumpy(_sphere(0.6 * s, 12), 0.2 * s, 2.6 / s, 3), hm, at + Vector3(0, 0.15 * s, 0), Vector3(0, rng.randf() * TAU, 0), Vector3(1.3, 0.55, 1.0))
	litter({"count": 6, "rect": Rect2(at.x - 1.0 * s, at.z - 0.8 * s, 2.0 * s, 1.6 * s), "kinds": ["straw"], "cols": [Color("#D8B860")]})

func leaf_clump(at: Vector3, s := 1.0, cols := [Color("#C8702E"), Color("#A84A2A"), Color("#D8A83A")]) -> void:
	litter({"count": 16, "rect": Rect2(at.x - 0.7 * s, at.z - 0.5 * s, 1.4 * s, 1.0 * s), "kinds": ["leaf"], "scale": 1.5 * s, "cols": cols})

## Mid-size clutter scattered round the fight floor (never on it).
func clutter(kinds: Array, n: int, rect := Rect2(-11, -6, 22, 10), s := 1.0) -> void:
	var placed := 0
	var tries := 0
	while placed < n and tries < n * 8:
		tries += 1
		var x := rect.position.x + rng.randf() * rect.size.x
		var z := rect.position.y + rng.randf() * rect.size.y
		if absf(z - 0.1) < 1.6 and absf(x) < 5.0:
			continue
		placed += 1
		var p := Vector3(x, ground_y(x, z), z)
		var k: String = kinds[rng.randi() % kinds.size()]
		var ss := s * rng.randf_range(0.8, 1.2)
		match k:
			"rope": rope_coil(p, ss)
			"net": net_pile(p, ss)
			"pool": tide_pool(p, ss)
			"root": root(p, rng.randf() * TAU, rng.randf_range(1.2, 2.2) * ss, ss)
			"hay": hay_clump(p, ss)
			"leaves": leaf_clump(p, ss)
			"rock": rock(p, rng.randf_range(0.5, 0.9) * ss, Color("#6E665C"), Color("#9A9084"))
			"crate": crate(p, rng.randf_range(0.6, 0.85) * ss, Color("#9A6E46"), rng.randf() * TAU)
			"barrel": barrel(p, rng.randf_range(0.7, 0.9) * ss, Color("#7A5232"))


func round_tree(at: Vector3, h: float, s: float, trunk: Color, leaf: Color, leaf_top: Color, puffs := 5) -> void:
	var tm := mat(trunk.darkened(0.2), trunk, at.y, at.y + h, 0.85)
	tube(at, [Vector3.ZERO, Vector3(0.05 * s, h * 0.5, 0), Vector3(-0.05 * s, h, 0.02)], [0.32 * s, 0.22 * s, 0.14 * s], tm, 8)
	var lm := mat(leaf, leaf_top, at.y + h - 0.8 * s, at.y + h + 1.6 * s, 0.75)
	for i in puffs:
		var a := TAU * i / puffs + rng.randf() * 0.6
		var rr := rng.randf_range(0.75, 1.05) * s
		var o := Vector3(cos(a) * 0.7 * s, rng.randf_range(-0.1, 0.6) * s, sin(a) * 0.5 * s)
		_place(lumpy(_sphere(rr, 12), 0.2 * rr, 2.2 / rr, i % 5), lm, at + Vector3(0, h + 0.3 * s, 0) + o, Vector3(0, rng.randf() * TAU, 0), Vector3(1, 0.85, 1))
	_place(lumpy(_sphere(0.9 * s, 12), 0.18 * s, 2.0 / s, 5), lm, at + Vector3(0, h + 0.95 * s, 0), Vector3.ZERO, Vector3(1, 0.85, 1))

func pine(at: Vector3, h: float, s: float, col: Color, top: Color, shadow := true) -> void:
	var m := mat(col, top, at.y, at.y + h, 0.85)
	cyl(at + Vector3(0, 0.35 * s, 0), 0.12 * s, 0.16 * s, 0.7 * s, mat(Color(0.32, 0.2, 0.14)), 8, Vector3.ZERO, shadow)
	for k in 3:
		var y0 := 0.5 * s + k * h * 0.26
		var hh := h * (0.5 - k * 0.08)
		cyl(at + Vector3(0, y0 + hh * 0.5, 0), 0.0, h * (0.32 - k * 0.07), hh, m, 10, Vector3(0, rng.randf() * TAU, 0), shadow)

func fence(from: Vector3, to: Vector3, col: Color, posts := 6, h := 0.9) -> void:
	var m := mat(col.darkened(0.15), col, 0, h + 0.3, 0.85)
	var d := to - from
	var ang := atan2(-d.z, d.x)
	for i in posts:
		var p := from + d * (float(i) / (posts - 1))
		box(p + Vector3(0, h * 0.5, 0), Vector3(0.14, h, 0.14), m, Vector3(rng.randf_range(-0.05, 0.05), ang, rng.randf_range(-0.06, 0.06)), 0.03)
	for y in [h * 0.4, h * 0.8]:
		box(from + d * 0.5 + Vector3(0, y, 0), Vector3(d.length(), 0.1, 0.05), m, Vector3(0, ang, rng.randf_range(-0.02, 0.02)), 0.02)

func crate(at: Vector3, s: float, col: Color, rot_y := 0.0) -> void:
	var m := mat(col.darkened(0.12), col.lightened(0.05), at.y, at.y + s, 0.8)
	box(at + Vector3(0, s * 0.5, 0), Vector3(s, s, s), m, Vector3(0, rot_y, 0), 0.04)
	var e := mat(col.darkened(0.35))
	for y in [0.08, 0.92]:
		box(at + Vector3(0, s * y, 0), Vector3(s * 1.02, s * 0.1, s * 1.02), e, Vector3(0, rot_y, 0), 0.02)

func barrel(at: Vector3, s: float, col: Color, band := Color(0.25, 0.25, 0.28)) -> void:
	var m := mat(col.darkened(0.15), col, at.y, at.y + s, 0.8)
	cyl(at + Vector3(0, s * 0.5, 0), 0.34 * s, 0.34 * s, s, m, 14)
	ball(at + Vector3(0, s * 0.5, 0), 0.4 * s, m, Vector3(1, 1.05, 1), 14)
	var bm := mat(band, band.lightened(0.2), 0, 1, 0.45)
	for y in [0.18, 0.82]:
		torus(at + Vector3(0, s * y, 0), 0.36 * s, 0.4 * s, bm)

## Height of the ground shader's surface at x,z (same formula as ground_kit).
var _nimg: Image
func ground_y(x: float, z: float) -> float:
	var gd: Dictionary = T.get("ground", {})
	var hill: float = gd.get("hill", 2.0)
	var d := Vector2(x * 0.55, z * 0.42 if z > 0.0 else z).length()
	var ring := smoothstep(4.5, 9.0, d)
	var y := 0.0
	if hill != 0.0:
		if _nimg == null:
			_nimg = noise_tex.get_image()
			if _nimg.is_compressed():
				_nimg.decompress()
		var u := fposmod(x * 0.035, 1.0) * _nimg.get_width()
		var v := fposmod(z * 0.035, 1.0) * _nimg.get_height()
		var n := _nimg.get_pixel(int(u) % _nimg.get_width(), int(v) % _nimg.get_height()).r
		y = (n - 0.35) * hill * ring + ring * ring * 1.2 * signf(hill)
	if gd.has("island"):
		var isl: Vector2 = gd.island
		var c: Vector2 = gd.get("island_c", Vector2.ZERO)
		var e := ((Vector2(x, z) - c) / isl).length()
		y -= smoothstep(0.92, 1.12, e) * float(gd.get("island_sink", 1.4))
	var fh := float(gd.get("furrow_h", 0.0))
	if fh > 0.0:
		var inlane := (1.0 - smoothstep(1.4, 2.6, absf(z - 0.2))) * (1.0 - smoothstep(5.0, 7.5, absf(x)))
		y += maxf(sin(z * 3.0 + sin(x * 0.35) * 0.9), -0.4) * fh * (1.0 - inlane * 0.85)
	return y

static var _tuft_mesh: ArrayMesh
func _tuft() -> ArrayMesh:
	if _tuft_mesh:
		return _tuft_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 99
	for b in 7:
		var a := r.randf() * TAU
		var lean := r.randf_range(0.1, 0.45)
		var h := r.randf_range(0.18, 0.34)
		var w := r.randf_range(0.022, 0.034)
		var base := Vector3(r.randf_range(-0.07, 0.07), 0, r.randf_range(-0.07, 0.07))
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var segs := 2
		var prev_l := base - side * w
		var prev_r := base + side * w
		for k in segs:
			var t := float(k + 1) / segs
			var c := base + Vector3(0, h * t, 0) + dir * lean * h * t * t
			var ww := w * (1.0 - t * 0.9)
			var l := c - side * ww
			var rr := c + side * ww
			var t0 := float(k) / segs
			var nrm := (dir * -1.0 + Vector3.UP * 0.5).normalized()
			for v in [[prev_l, t0], [prev_r, t0], [rr, t], [prev_l, t0], [rr, t], [l, t]]:
				st.set_color(Color(1, 1, 1, v[1]))
				st.set_normal(nrm)
				st.add_vertex(v[0])
			prev_l = l
			prev_r = rr
	_tuft_mesh = st.commit()
	return _tuft_mesh

## Grass tufts over an area as one MultiMesh. o: count, rect (Rect2 in x,z),
## root, tip, skip (Callable(x, z) -> bool), scale range, tints.
func grass(o: Dictionary) -> MultiMeshInstance3D:
	var count: int = o.get("count", 2500)
	if lite:
		count = int(count * 0.7)
	var rect: Rect2 = o.get("rect", Rect2(-14, -12, 28, 16))
	var skip: Callable = o.get("skip", Callable())
	var smin: float = o.get("smin", 0.8)
	var smax: float = o.get("smax", 1.6)
	var xf: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = hash(id) + 7
	var tries := 0
	while xf.size() < count and tries < count * 4:
		tries += 1
		var x := rect.position.x + r.randf() * rect.size.x
		var z := rect.position.y + r.randf() * rect.size.y
		if skip.is_valid() and skip.call(x, z):
			continue
		var y := ground_y(x, z)
		if y < -0.25:
			continue
		var s := r.randf_range(smin, smax)
		var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.8, 1.3), s)), Vector3(x, y - 0.02, z))
		xf.append(t)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _tuft()
	mm.instance_count = xf.size()
	var tints: Array = o.get("tints", [Color(1, 1, 1)])
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		var c: Color = tints[r.randi() % tints.size()]
		mm.set_instance_color(i, c * r.randf_range(0.85, 1.1))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/kit/grass_kit.gdshader")
	_stage(m)
	m.set_shader_parameter("root", o.get("root", Color(0.2, 0.35, 0.12)))
	m.set_shader_parameter("tip", o.get("tip", Color(0.55, 0.75, 0.3)))
	m.set_shader_parameter("wind", o.get("wind", 1.0))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## Drifting glowing dots: fireflies, dust in a sunbeam, embers, sparkles.
func motes(o: Dictionary) -> void:
	var p := GPUParticles3D.new()
	p.amount = o.get("amount", 50)
	p.lifetime = o.get("life", 6.0)
	p.preprocess = p.lifetime
	p.visibility_aabb = AABB(Vector3(-16, -3, -16), Vector3(32, 14, 32))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = o.get("box", Vector3(10, 1.5, 6))
	pm.gravity = o.get("gravity", Vector3.ZERO)
	pm.direction = o.get("dir", Vector3(0, 1, 0))
	pm.spread = o.get("spread", 180.0)
	pm.initial_velocity_min = o.get("vel", 0.0) * 0.5
	pm.initial_velocity_max = o.get("vel", 0.0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = o.get("turb", 1.0)
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = o.get("turb_max", 0.12)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	if o.get("spin", false):
		pm.angle_max = 360.0
		pm.angular_velocity_min = -120.0
		pm.angular_velocity_max = 120.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.5, 0.8, 1.0])
	var tw: float = o.get("twinkle", 0.3)
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, tw), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var q := QuadMesh.new()
	var sz: float = o.get("size", 0.05)
	q.size = o.get("quad", Vector2(sz, sz))
	q.material = billboard_mat(o.get("col", Color(1, 1, 0.6)), o.get("energy", 4.0), o.get("add", true), o.get("tex", null))
	if o.get("lit", false):
		var sm := StandardMaterial3D.new()
		sm.albedo_color = o.get("col", Color.WHITE)
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sm.vertex_color_use_as_albedo = true
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		q.material = sm
	p.draw_pass_1 = q
	p.position = o.get("pos", Vector3(0, 2.0, -2.0))
	add_child(p)

# ---- web merge: same idea as the forest, cached per arena ---------------------------
func _merge_static() -> void:
	var groups := {}
	for c in get_children():
		if c is MeshInstance3D and c.mesh and c.material_override is ShaderMaterial and c.material_override.shader == KIT and not c.has_meta("keep"):
			# a front prop bakes into a mesh of its own, so the camera can hide it
			var key := str(c.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) + ("|" + _front_tag(c) if _front_tag(c) != "" else "")
			if not groups.has(key):
				groups[key] = []
			groups[key].append(c)
	var keys := groups.keys()
	keys.sort()
	var cache: Array = _kit_cache.get(id, [])
	var bake := cache.is_empty()
	var m := ShaderMaterial.new()
	m.shader = KIT_BAKED
	_stage(m, true)
	for gi in keys.size():
		var list: Array = groups[keys[gi]]
		if bake:
			cache.append(_kit_bake(list))
		var mi := MeshInstance3D.new()
		mi.mesh = cache[gi]
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if keys[gi].begins_with("true") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if "|" in keys[gi]:
			mi.set_meta("front", keys[gi].get_slice("|", 1))
		add_child(mi)
		for c in list:
			remove_child(c)
			c.queue_free()
	_kit_cache[id] = cache

func _kit_bake(list: Array) -> ArrayMesh:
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
				var w := xf * sv[k]
				var t: float = clamp((w.y - y0) / max(0.001, y1 - y0), 0.0, 1.0)
				var col := base.lerp(top, t)
				V.append(w)
				N.append((nb * (sn[k] if k < sn.size() else Vector3.UP)).normalized())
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


## Contact grime (round 4): a soft dark blob on the floor under every prop that
## stands on the ground, so barrels, crates and mushrooms sit in the set instead
## of floating. One MultiMesh, one draw, no shadows. Skips big set pieces
## (walls, merged meshes), anything not touching the floor and nodes marked
## "no_contact". Theme "contact": 0 turns it off; "contact_col" tints it.
func _contact_grime() -> void:
	var amt: float = T.get("contact", 0.55)
	if amt <= 0.0:
		return
	var spots: Array = []
	for c in get_children():
		if not (c is MeshInstance3D) or c.has_meta("no_contact") or c.mesh == null:
			continue
		var mi := c as MeshInstance3D
		var bb: AABB = mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.transform * mi.get_aabb()
		var foot := Vector2(bb.size.x, bb.size.z)
		if foot.x < 0.12 or foot.y < 0.12 or foot.x > 3.2 or foot.y > 3.2:
			continue
		var cx := bb.position.x + bb.size.x * 0.5
		var cz := bb.position.z + bb.size.z * 0.5
		var gy := ground_y(cx, cz)
		if absf(bb.position.y - gy) > 0.25 or bb.size.y < 0.08:
			continue
		# not in the fight lane (fighters stand there)
		if absf(cz - 0.2) < 1.0 and absf(cx) < 4.0:
			continue
		spots.append([Vector3(cx, gy + 0.02, cz), foot * 0.62 + Vector2(0.12, 0.12)])
	if spots.is_empty():
		return
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	q.orientation = PlaneMesh.FACE_Y
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = spots.size()
	for i in spots.size():
		var s: Array = spots[i]
		var r: Vector2 = s[1]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(r.x, 1.0, r.y)), s[0]))
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/kit/contact_kit.gdshader")
	sm.set_shader_parameter("amount", amt)
	sm.set_shader_parameter("tint", T.get("contact_col", Color(0.08, 0.06, 0.05)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = sm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("keep", true)
	add_child(node)
