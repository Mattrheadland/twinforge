## Loads the toy models (GLB), sizes them to a standing height with feet at y=0,
## adds evolution gear, and renders small portraits for the book and the hero picker.
class_name Figures
extends RefCounted

const GEAR_SPIN := preload("res://board/gear_spin.gd")

static var _scenes := {}
static var _portraits := {}
## Gear meshes by part and height, built once and shared (set_gear runs on every evolution).
static var _gear_meshes := {}

const TOY_FIGURE := preload("res://board/toy_figure.gd")

## A hero scaled to `height` (world units), feet on the floor, facing +Z. Uses the game's
## own toy (rigged model, toy paint, idle breathing), the same one the fight shows.
## `size_range` clamps the toy's fight size: a boss figure on the board passes a floor of 1.0 so a
## small boss (Remy, Bassford) still stands boss-big; Czernobog keeps his full size (the boss room fits him).
static func hero(id: String, height: float = 1.3, size_range := Vector2(0.0, 99.0)) -> Node3D:
	var info: Dictionary = Roster.HEROES.get(id, Roster.HEROES.rex)
	var holder := Node3D.new()
	holder.name = "Hero_" + id
	var h := height * float(info.get("height", 1.0))
	holder.set_meta("height", h)
	var m: Dictionary = Data.toy_model(id)
	if m.is_empty():
		var ids: Array = Data.playable_ids()
		if ids.is_empty():
			return holder
		m = Data.toy_model(str(ids[0]))
	var f: Fighter
	if m.get("proc", false):   # one of the code-built four (scenes/battle/proc_fighter.gd)
		f = ProcFighter.make_toy(str(m.model))
	else:
		f = Fighter.new()
		f.setup(m.glb, _tex(m.albedo), _tex(m.normal), _tex(m.emit), TFLook.opts(id))
	f.facing = 1.0
	f.sway = 0.8
	# the same size as in a fight: the model's own height times its fight size
	# (ui/look.gd SIZE), on the 1.9 standard, so the board, the toy box and a
	# fight all agree (Remy dog-sized, Czernobog towering)
	var top := 1.9
	if f.mesh:
		top = maxf(0.5, f.mesh.get_aabb().end.y)
	var k := height / 1.9 * clampf(TFLook.size(id), size_range.x, size_range.y)
	h = top * k
	holder.set_meta("height", h)
	var pivot := TOY_FIGURE.new()
	pivot.name = "Toy"
	pivot.fighter = f
	pivot.scale = Vector3.ONE * k
	pivot.add_child(f)
	holder.add_child(pivot)
	return holder

static func _tex(path: String) -> Texture2D:
	if not _scenes.has(path):
		_scenes[path] = load(path) if ResourceLoader.exists(path) else null
	return _scenes[path]

static func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var b := t * (n as MeshInstance3D).mesh.get_aabb()
		out = b
		first = false
	for c in n.get_children():
		var cb := _aabb(c, t)
		if cb.size != Vector3.ZERO:
			out = cb if first else out.merge(cb)
			first = false
	return out

## Evolution gear: each tier changes the silhouette. Tier 1 Spark: orbiting sparks and a
## glowing ring. Tier 2 Gold: a gold cape and shoulder crest. Tier 3 Crown: a crown and a
## bigger aura. Gear sits on its own node so it can be swapped.
static func set_gear(holder: Node3D, tier: int) -> void:
	var old := holder.get_node_or_null("Gear")
	if old:
		old.name = "GearOld" # free the name now, so the new gear is found next time
		old.queue_free()
	if tier <= 0:
		return
	var h: float = holder.get_meta("height", 1.3)
	var gear := Node3D.new()
	gear.name = "Gear"
	gear.set_script(GEAR_SPIN)
	holder.add_child(gear)
	# Spark ring at the feet (every tier keeps it, brighter as it grows)
	var ring_col: Color = [Color("#7FE8FF"), Color("#FFD23A"), Color("#FFE27A")][tier - 1]
	var ring := _gear_mesh("ring%d" % tier, h) as TorusMesh
	if ring == null:
		ring = TorusMesh.new()
		ring.inner_radius = 0.42 * h
		ring.outer_radius = 0.5 * h
		ring.rings = 24
		ring.ring_segments = 6
		ring.material = Art.glow_mat(ring_col, 2.0 + tier)
		_keep_gear_mesh("ring%d" % tier, h, ring)
	var rm := MeshInstance3D.new()
	rm.mesh = ring
	rm.name = "Ring"
	rm.position.y = 0.04
	rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gear.add_child(rm)
	# orbiting sparks
	var orbit := Node3D.new()
	orbit.name = "Orbit"
	gear.add_child(orbit)
	var sm := _gear_mesh("spark%d" % tier, h) as SphereMesh
	if sm == null:
		sm = SphereMesh.new()
		sm.radius = 0.06 * h
		sm.height = 0.12 * h
		sm.radial_segments = 6
		sm.rings = 3
		sm.material = Art.glow_mat(ring_col, 4.0)
		_keep_gear_mesh("spark%d" % tier, h, sm)
	for k in 2 + tier:
		var a := TAU * k / float(2 + tier)
		var sp := MeshInstance3D.new()
		sp.mesh = sm
		sp.position = Vector3(cos(a) * 0.55 * h, 0.55 * h + 0.15 * h * sin(a * 2.0), sin(a) * 0.55 * h)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orbit.add_child(sp)
	if tier >= 2:
		var cape_mesh := _gear_mesh("cape", h)
		if cape_mesh == null:
			cape_mesh = _cape_mesh(h)
			_keep_gear_mesh("cape", h, cape_mesh)
		var cape := Art.mesh_instance(cape_mesh, Art.cmat(Color.WHITE, 0.35, 0.0, 0.6), gear)
		cape.material_override = Art.vmat(0.3, 0.45)
		cape.name = "Cape"
	if tier >= 3:
		var crown_mesh := _gear_mesh("crown", h)
		if crown_mesh == null:
			crown_mesh = _crown_mesh(h)
			_keep_gear_mesh("crown", h, crown_mesh)
		var crown := Art.mesh_instance(crown_mesh, Art.vmat(0.25, 0.5), gear)
		crown.name = "Crown"
		var aura := MeshInstance3D.new()
		var am := _gear_mesh("aura", h) as CylinderMesh
		if am == null:
			am = CylinderMesh.new()
			am.top_radius = 0.55 * h
			am.bottom_radius = 0.7 * h
			am.height = 1.3 * h
			am.radial_segments = 16
			am.cap_top = false
			am.cap_bottom = false
			am.material = Art.glow_mat(Color(1.0, 0.85, 0.35, 0.16), 1.5)
			_keep_gear_mesh("aura", h, am)
		aura.mesh = am
		aura.position.y = 0.65 * h
		aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gear.add_child(aura)

static func _gear_mesh(part: String, h: float) -> Mesh:
	return _gear_meshes.get("%s_%.4f" % [part, h], null)

static func _keep_gear_mesh(part: String, h: float, m: Mesh) -> void:
	_gear_meshes["%s_%.4f" % [part, h]] = m

static func _cape_mesh(h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# cape: a curved panel behind the shoulders, gold outside, red inside
	var n := 6
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var a0 := lerpf(-0.9, 0.9, u0)
		var a1 := lerpf(-0.9, 0.9, u1)
		var top0 := Vector3(sin(a0) * 0.28 * h, 0.78 * h, -cos(a0) * 0.2 * h - 0.05 * h)
		var top1 := Vector3(sin(a1) * 0.28 * h, 0.78 * h, -cos(a1) * 0.2 * h - 0.05 * h)
		var bot0 := Vector3(sin(a0) * 0.42 * h, 0.12 * h, -cos(a0) * 0.32 * h - 0.18 * h)
		var bot1 := Vector3(sin(a1) * 0.42 * h, 0.12 * h, -cos(a1) * 0.32 * h - 0.18 * h)
		var col := Color("#E8B020") if i % 2 == 0 else Color("#F4C838")
		Art.tri(st, top0, bot0, bot1, col)
		Art.tri(st, top0, bot1, top1, col)
	# shoulder crest
	for sx in [-1.0, 1.0]:
		Art.add_ball(st, Vector3(sx * 0.26 * h, 0.8 * h, -0.08 * h), Vector3(0.13, 0.08, 0.13) * h, Color("#FFD23A"), 8, 4)
	return st.commit()

static func _crown_mesh(h: float) -> ArrayMesh:
	var cst := SurfaceTool.new()
	cst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Vector3(0, h * 1.02, 0)
	Art.add_prism(cst, base, 0.2 * h, 0.22 * h, 0.08 * h, 12, Color("#FFC21A"))
	for k in 6:
		var a := TAU * k / 6.0
		Art.add_prism(cst, base + Vector3(cos(a) * 0.19 * h, 0.08 * h, sin(a) * 0.19 * h), 0.05 * h, 0.0, 0.16 * h, 4, Color("#FFD23A"))
		Art.add_ball(cst, base + Vector3(cos(a) * 0.21 * h, 0.04 * h, sin(a) * 0.21 * h), Vector3(0.03, 0.03, 0.03) * h, Color("#E8473A") if k % 2 == 0 else Color("#3E7FE0"), 5, 3)
	return cst.commit()

## A portrait texture of a hero or a minion, rendered once and cached. Await it.
static func portrait(host: Node, id: String) -> Texture2D:
	if _portraits.has(id):
		return _portraits[id]
	await prewarm_portraits(host, [id])
	return _portraits.get(id, null)

## Render every portrait in `ids` that isn't cached yet, all in the same frames (the
## board's warm-up does this once behind its loading cover, so no portrait is ever
## rendered or read back from the GPU during play). Await it.
static func prewarm_portraits(host: Node, ids: Array) -> void:
	var rigs: Array = []
	for id in ids:
		var key := str(id)
		if _portraits.has(key):
			continue
		rigs.append([key, _portrait_rig(host, key)])
	if rigs.is_empty():
		return
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	for r in rigs:
		var key: String = r[0]
		var vp: SubViewport = r[1]
		if not _portraits.has(key):
			var img := vp.get_texture().get_image()
			_portraits[key] = ImageTexture.create_from_image(img)
		vp.queue_free()

static func _portrait_rig(host: Node, id: String) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	host.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#C8D4F0")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	root.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, -30, 0)
	l.light_energy = 1.2
	root.add_child(l)
	var fig: Node3D
	var h := 1.3
	if Roster.HEROES.has(id):
		fig = hero(id, 1.3)
		h = fig.get_meta("height", 1.3)
	else:
		fig = Minions.build(id, false)
		h = 1.0
	root.add_child(fig)
	fig.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	cam.position = Vector3(0.0, h * 0.62, h * 2.5)
	cam.look_at(Vector3(0, h * 0.5, 0), Vector3.UP)
	cam.current = true
	return vp
