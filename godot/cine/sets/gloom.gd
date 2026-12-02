## The Gloom, Czernobog's shadow world, for the opening film (v5 shots 1 to 3, "Act 0 in the
## Gloom") and again for shot 19 (the view into the Gloom through the rip). Self-contained: it
## builds the whole set in code (own work, no art files besides Czernobog's own toy model) and
## holds the three shots.
##
##   GloomSet    the world: a colourless sky (dead grey stars, slow grey mist, one jagged crack
##               with the toy box world's warm night and the tiny gold Forge Star behind it), a
##               ring of upside-down black mountains hanging from the dark above and floating
##               upside-down peaks pointing down into a pale grey abyss, and Mount Gloom: an
##               upside-down mountain whose flat top holds the Gloom Forge (black iron, one red
##               fire in its mouth), Czernobog's obsidian throne on its dais, a crown of broken
##               rock teeth round the rim, black shards strewn over it, and the grey toys frozen round
##               the forge.
##   Giant       Czernobog, huge (about nine times a toy): his own rigged model, painted
##               charcoal with a cold grey sheen (only his belt gem keeps the gloom's purple), posed by hand (breath, the head
##               turning up to the crack, the arms coming up with the jar), big folded bat wings
##               built over his shoulders, and his red eyes.
##   Hands       his two clawed hands at full detail for the close shot, and GloomJar, the little
##               jar he fills with swirling purple gloom and seals (the same jar the Hunter
##               uncorks in shot 17: straight glass, a neck, a stopper).
##
## The colour rule (Matt, Dec 2): the Gloom has no colour, greys and black; the only colours are
## Czernobog's eyes and the purple gloom (and, from the locked script, the forge's one red glow
## and the Forge Star's tiny gold light through the crack).
##
## Cost on the iPhone (Compatibility), all with no shadows and no real point lights: sky 1,
## far mountains 1 (one merged mesh), Mount Gloom 1 (body, plateau, rim teeth, shards and the
## dais steps in one mesh), forge 3 (iron, fire, glow halo) + 2 particle systems, throne 1, the
## frozen toys 1 (all of them merged), ash 1, Czernobog 1 (his model) + wings 2 + eyes 1
## multimesh... about 16 draws for the whole world in shots 1 and 2; the close hands add 2
## (hands, claws in the same mesh), the jar 4 and the gloom stream 2. Two directional lights.
## The forge's red light and his eyes' glow are fake point lights computed in the set's own
## shaders (gloom_rock / gloom_giant / gloom_wing), not engine lights.
##
## Using it (style_v5.gd does this):
##   var gloom = load("res://cine/sets/gloom.gd").make(p.world)   # builds it at AT, hidden
##   Gloom.world_on(style, true)       # hides the bedroom's lights, sets the Gloom's air
##   S.append_array(Gloom.shots(style)) # v5 shots 1, 2 and 3
## For shot 19, show the set (world_on) and frame it from gloom.far_view(): the forge glowing
## red far off, the upside-down mountains, the dead stars (Czernobog can be hidden with
## gloom.giant.visible = false, or kept for shot 21's eyes: gloom.giant.eye).
extends RefCounted

const Props := preload("res://cine/cine_props.gd")
const Space := preload("res://cine/cine_space.gd")
const Worlds := preload("res://cine/cine_worlds.gd")
const SKY := preload("res://cine/shaders/gloom_sky.gdshader")
const ROCK := preload("res://cine/shaders/gloom_rock.gdshader")
const GIANT := preload("res://cine/shaders/gloom_giant.gdshader")
const WING := preload("res://cine/shaders/gloom_wing.gdshader")
const SWIRL := preload("res://cine/shaders/gloom_swirl.gdshader")
const FIRE := preload("res://cine/shaders/gloom_fire.gdshader")
const GIANT_GLB := "res://models/czernobog.rigged.glb"
const GIANT_TEX := "res://tex/czernobog_%s.png"
const MUSIC := "res://cine/audio/gloom_reverse.mp3"   # the music box played backwards, a low choir
const SELF := "res://cine/sets/gloom.gd"

## where the Gloom stands in the film's world: far from the bedroom (origin) and from deep
## space (z +600), so neither is ever drawn from the other (the camera sees 400 m)
const AT := Vector3(-800, 0, 0)
const SKY_R := 300.0
const GIANT_H := 14.0          # Czernobog's height (a toy is about 1.5)
const FORGE := Vector3(-6.5, 0, -5.0)
const THRONE := Vector3(6.0, 0, -11.0)
const STAND := Vector3(6.0, 1.2, -5.0)       # where Czernobog stands, on the throne's dais
const CRACK_DIR := Vector3(0.12, 0.97, -0.2)   # the crack in the sky: high over the throne, just behind him

## Build the Gloom under `parent` at AT, hidden. Returns the GloomSet.
static func make(parent: Node3D) -> Node3D:
	var g := GloomSet.new()
	g.name = "Gloom"
	parent.add_child(g)
	g.global_position = AT
	g.build()
	g.visible = false
	return g

# ================================================================== mesh helpers

static func _xf(at: Vector3, b := Basis.IDENTITY) -> Transform3D:
	return Transform3D(b, at)

## One triangle, wound so its front faces `out` (clockwise seen from `out`: Godot's front faces),
## with normals na, nb, nc (or the face's own, flat, when they are zero). Every builder here
## goes through this, so every vertex has a normal and culling never eats a face.
static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3, na := Vector3.ZERO, nb := Vector3.ZERO, nc := Vector3.ZERO, uv := Vector2.ZERO, uvs := []) -> void:
	var ua: Vector2 = uvs[0] if uvs.size() == 3 else uv
	var ub: Vector2 = uvs[1] if uvs.size() == 3 else uv
	var uc: Vector2 = uvs[2] if uvs.size() == 3 else uv
	var fn := (b - a).cross(c - a)
	if fn.dot(out) > 0.0:
		var t := b
		b = c
		c = t
		var tn := nb
		nb = nc
		nc = tn
		var tu := ub
		ub = uc
		uc = tu
		fn = -fn
	var flat := -fn.normalized()
	for v in [[a, na, ua], [b, nb, ub], [c, nc, uc]]:
		st.set_normal(flat if (v[1] as Vector3) == Vector3.ZERO else v[1])
		st.set_uv(v[2])
		st.add_vertex(v[0])

## an ellipsoid (radii r) into a SurfaceTool, smooth
static func ellipsoid_into(st: SurfaceTool, xf: Transform3D, r: Vector3, seg := 14, rings := 9) -> void:
	var nb := xf.basis.inverse().transposed()
	for i in rings:
		var v0 := PI * float(i) / rings - PI * 0.5
		var v1 := PI * float(i + 1) / rings - PI * 0.5
		for j in seg:
			var u0 := TAU * float(j) / seg
			var u1 := TAU * float(j + 1) / seg
			var q := [_sph(u0, v0), _sph(u1, v0), _sph(u1, v1), _sph(u0, v1)]
			var P := []
			var N := []
			for k in 4:
				var n: Vector3 = q[k]
				P.append(xf * Vector3(n.x * r.x, n.y * r.y, n.z * r.z))
				N.append((nb * Vector3(n.x / r.x, n.y / r.y, n.z / r.z)).normalized())
			var ctr: Vector3 = (P[0] + P[1] + P[2] + P[3]) * 0.25
			var out: Vector3 = (N[0] + N[1] + N[2] + N[3])
			if out.length() < 0.0001:
				out = ctr - xf.origin
			var uv := Vector2(float(j) / seg, float(i) / rings)
			tri(st, P[0], P[1], P[2], out, N[0], N[1], N[2], uv)
			tri(st, P[0], P[2], P[3], out, N[0], N[2], N[3], uv)

static func _sph(u: float, v: float) -> Vector3:
	return Vector3(cos(v) * cos(u), sin(v), cos(v) * sin(u))

## a tube along a polyline whose radius changes along it (radii: one per point); a radius of 0
## closes it to a point (claws, horns, tips)
static func ttube_into(st: SurfaceTool, pts: Array, radii: Array, seg := 10) -> void:
	var n := pts.size()
	var rings: Array = []
	var prev_side := Vector3.ZERO
	for i in n:
		var a: Vector3 = pts[maxi(0, i - 1)]
		var b: Vector3 = pts[mini(n - 1, i + 1)]
		var t := (b - a).normalized()
		var side := t.cross(Vector3.UP)
		if side.length() < 0.05:
			side = t.cross(Vector3.RIGHT)
		side = side.normalized()
		if prev_side != Vector3.ZERO:
			# keep the frame from flipping round the bends
			side = (prev_side - t * prev_side.dot(t)).normalized()
		prev_side = side
		var upv := side.cross(t).normalized()
		var ring: Array = []
		for j in seg + 1:
			var ang := TAU * float(j) / seg
			var dirv := side * cos(ang) + upv * sin(ang)
			ring.append([pts[i] + dirv * float(radii[i]), dirv])
		rings.append(ring)
	for i in n - 1:
		for j in seg:
			var q := [rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1]]
			var out: Vector3 = q[0][1] + q[1][1] + q[2][1] + q[3][1]
			var m := maxf(1.0, n - 1)
			var U := [Vector2(float(j) / seg, i / m), Vector2(float(j) / seg, (i + 1) / m), Vector2(float(j + 1) / seg, (i + 1) / m), Vector2(float(j + 1) / seg, i / m)]
			tri(st, q[0][0], q[1][0], q[2][0], out, q[0][1], q[1][1], q[2][1], U[0], [U[0], U[1], U[2]])
			tri(st, q[0][0], q[2][0], q[3][0], out, q[0][1], q[2][1], q[3][1], U[0], [U[0], U[2], U[3]])

## points along a quadratic curve a -> b bending toward c
static func curve(a: Vector3, c: Vector3, b: Vector3, n := 6) -> Array:
	var out := []
	for i in n:
		var t := float(i) / (n - 1)
		out.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return out

## Space's builders (no normals, no colour) into a scratch tool, then into `st` with the
## part's grey (set with _c) and normals: smooth for lathes, flat for slabs
static func _merge(st: SurfaceTool, tmp: SurfaceTool, smooth: bool) -> void:
	if smooth:
		tmp.index()
	tmp.generate_normals()
	if smooth:
		tmp.deindex()   # an indexed part would make `st` indexed and drop every other triangle
	st.append_from(tmp.commit(), 0, Transform3D.IDENTITY)

static func _scratch(st: SurfaceTool) -> SurfaceTool:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	if st.has_meta("c"):
		t.set_color(st.get_meta("c"))
	return t

static func lathe_y_into(st: SurfaceTool, prof: Array, at: Vector3, seg := 20, b := Basis.IDENTITY) -> void:
	# Space's lathe runs round Z; turn it upright (its Z becomes our Y)
	var xf := Transform3D(b * Basis(Vector3(1, 0, 0), -PI * 0.5), at)
	var t := _scratch(st)
	Space._lathe_into(t, prof, seg, 1.0, 0.0, TAU, xf)
	_merge(st, t, true)

static func slab_into(st: SurfaceTool, poly: PackedVector2Array, thick: float, bev: float, xf: Transform3D) -> void:
	var t := _scratch(st)
	Space._slab_into(t, poly, thick, bev, xf)
	_merge(st, t, false)

## An upside-down mountain into a SurfaceTool: a rough top of radius r at y = 0, a body of
## ridges and gullies tapering to a jagged point `depth` below. `cap` adds the top (hanging
## mountains never show theirs). Faceted on purpose (stylised cut rock).
static func peak_into(st: SurfaceTool, xf: Transform3D, r: float, depth: float, sd: int, segs := 26, rings := 9, cap := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var ph: Array = []
	for i in 6:
		ph.append(rng.randf() * TAU)
	var tip := Vector3(rng.randf_range(-0.15, 0.15) * r, -depth, rng.randf_range(-0.15, 0.15) * r)
	var grid: Array = []
	for i in rings + 1:
		var t := float(i) / rings
		var row: Array = []
		for j in segs:
			var a := TAU * float(j) / segs
			var ridge := 1.0 + 0.16 * sin(a * 3.0 + ph[0]) + 0.1 * sin(a * 5.0 + ph[1] + t * 2.0) + 0.07 * sin(a * 11.0 + ph[2] - t * 3.0)
			ridge += rng.randf_range(-0.06, 0.06)
			var rr := r * pow(1.0 - t, 0.8 + 0.25 * sin(a * 2.0 + ph[3])) * ridge
			# bulges and shelves down the body
			rr *= 1.0 + 0.12 * sin(t * 9.0 + ph[4] + a) * (1.0 - t)
			var y := -depth * pow(t, 1.15) + rng.randf_range(-0.03, 0.03) * depth * t * (1.0 - t)
			if i == 0:
				y = rng.randf_range(-0.04, 0.03) * r
			var c := Vector3(cos(a) * rr, y, sin(a) * rr).lerp(Vector3(tip.x, y, tip.z), t * t)
			row.append(c)
		grid.append(row)
	# smooth normals from the grid (the ridges and gullies are in the shape; the shading stays
	# soft and chunky rather than low-poly facets)
	var P := func(i: int, j: int) -> Vector3:
		return xf * (grid[i][posmod(j, segs)] if i < rings else tip)
	var N: Array = []
	for i in rings:
		var row: Array = []
		for j in segs:
			var c0: Vector3 = P.call(i, j)
			var dj: Vector3 = P.call(i, j + 1) - P.call(i, j - 1)
			var di: Vector3 = P.call(mini(i + 1, rings), j) - P.call(maxi(i - 1, 0), j)
			var nn := di.cross(dj).normalized()
			var ax: Vector3 = xf * Vector3(tip.x, (xf.affine_inverse() * c0).y, tip.z)
			if nn.dot(c0 - ax) < 0.0:
				nn = -nn
			if i == 0 and cap:
				nn = (nn + xf.basis.y.normalized() * 0.6).normalized()
			row.append(nn)
		N.append(row)
	var tipn: Vector3 = -xf.basis.y.normalized()
	var Nf := func(i: int, j: int) -> Vector3:
		return N[i][posmod(j, segs)] if i < rings else tipn
	for i in rings:
		for j in segs:
			var a: Vector3 = P.call(i, j)
			var b: Vector3 = P.call(i, j + 1)
			var c: Vector3 = P.call(i + 1, j + 1)
			var d: Vector3 = P.call(i + 1, j)
			var na: Vector3 = Nf.call(i, j)
			var nb: Vector3 = Nf.call(i, j + 1)
			var nc: Vector3 = Nf.call(i + 1, j + 1)
			var nd: Vector3 = Nf.call(i + 1, j)
			var out: Vector3 = na + nb + nc + nd
			var uv := Vector2(float(j) / segs, float(i) / rings)
			tri(st, a, c, b, out, na, nc, nb, uv)
			if i + 1 < rings:
				tri(st, a, d, c, out, na, nd, nc, uv)
	if cap:
		var mid := xf * Vector3(0, r * 0.05, 0)
		var upv := xf.basis * Vector3.UP
		for j in segs:
			tri(st, mid, xf * grid[0][j], xf * grid[0][(j + 1) % segs], upv)

static func rock_mat(base := Color(0.06, 0.06, 0.065), top := Color(0.3, 0.3, 0.31), detail := 0.12) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ROCK
	m.set_shader_parameter("noise", Props.noise())
	m.set_shader_parameter("base_col", base)
	m.set_shader_parameter("top_col", top)
	m.set_shader_parameter("detail", detail)
	return m

static func mi(parent: Node3D, mesh: Mesh, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

## finish a mesh; `gen` makes normals for one built without them (smooth: shared vertices)
static func commit(st: SurfaceTool, gen := false, smooth := false) -> ArrayMesh:
	if gen:
		if smooth:
			st.index()
		st.generate_normals()
	return st.commit()

## soft particles (embers, ash, wisps) in one draw
static func particles(parent: Node3D, n: int, life: float, col_a: Color, col_b: Color, sz: float, add := true) -> CPUParticles3D:
	var s := CPUParticles3D.new()
	s.amount = n
	s.lifetime = life
	s.preprocess = life
	s.local_coords = false
	s.gravity = Vector3.ZERO
	var g := Gradient.new()
	g.set_color(0, Color(col_a.r, col_a.g, col_a.b, 0.0))
	g.add_point(0.15, col_a)
	g.add_point(0.7, col_b)
	g.set_color(g.get_point_count() - 1, Color(col_b.r, col_b.g, col_b.b, 0.0))
	s.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(sz, sz)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Props.soft_dot()
	q.material = m
	s.mesh = q
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(s)
	return s

# ================================================================== the world

class GloomSet extends Node3D:
	var sky: MeshInstance3D
	var sky_m: ShaderMaterial
	var key: DirectionalLight3D      # a dead grey light from above and behind
	var under: DirectionalLight3D    # the abyss's pale glow from below
	var far_m: ShaderMaterial        # the hanging and floating mountains
	var mount_m: ShaderMaterial      # Mount Gloom
	var throne_m: ShaderMaterial
	var iron_m: ShaderMaterial
	var toy_m: ShaderMaterial        # the frozen toys
	var fire_m: ShaderMaterial
	var fire_halo: MeshInstance3D
	var rim_glow: MeshInstance3D     # the forge's red haze over the rim (for the far views)
	var motes: CPUParticles3D        # slow grey gloom motes drifting round the mountain
	var embers: CPUParticles3D
	var smoke: CPUParticles3D
	var ash: CPUParticles3D
	var star: Node3D                 # the Forge Star's tiny gold twinkle in the crack
	var giant                        # Giant
	var hands                        # Hands (with the jar), shown only in the close shot
	var forge_glow := 1.0            # the forge's red light (it breathes round this)
	var eye_light := 0.0             # Czernobog's eyes lighting his face and hands (flare)
	var toy_spots: Array = []        # where each frozen toy sits (set space)
	var _t := 0.0
	var _mats: Array = []            # every material that takes the forge's fake light

	func build() -> void:
		var M = load(SELF)
		_sky()
		_lights()
		_far_mountains()
		_mount()
		_forge()
		_throne()
		_toys()
		ash = M.particles(self, 160, 14.0, Color(0.62, 0.62, 0.64, 0.5), Color(0.4, 0.4, 0.42, 0.3), 0.14)
		ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		ash.emission_box_extents = Vector3(30, 10, 30)
		ash.position = Vector3(0, 6, -4)
		ash.direction = Vector3(0.15, 1, 0.05)   # in the Gloom even the ash falls up
		ash.spread = 30.0
		ash.initial_velocity_min = 0.25
		ash.initial_velocity_max = 0.6
		ash.scale_amount_min = 0.4
		ash.scale_amount_max = 1.3
		# slow grey motes drifting through the dark round and under Mount Gloom, so even the
		# darkest first seconds of the film have something alive in them
		motes = M.particles(self, 120, 18.0, Color(0.55, 0.55, 0.58, 0.45), Color(0.35, 0.35, 0.38, 0.2), 0.32)
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		motes.emission_box_extents = Vector3(34, 22, 30)
		motes.position = Vector3(-26, -10, 44)
		motes.direction = Vector3(0.3, 1, 0.1)
		motes.spread = 60.0
		motes.initial_velocity_min = 0.15
		motes.initial_velocity_max = 0.45
		motes.scale_amount_min = 0.5
		motes.scale_amount_max = 1.6
		motes.preprocess = 18.0
		giant = M.Giant.new()
		add_child(giant)
		giant.position = STAND
		giant.build(GIANT_H)
		giant.face_dir(Vector3(-0.35, 0, 1.0))
		giant.look_at_dir = CRACK_DIR
		hands = M.Hands.new()
		add_child(hands)
		hands.build()
		hands.visible = false
		if OS.get_environment("TF_CINE_LOG") != "":
			print("gloom toys at ", toy_spots)
		for m in [giant.mat, giant.wing_m, giant.bone_m]:
			_mats.append(m)
		hands.mat.set_shader_parameter("glow2_col", Color(0.62, 0.3, 1.0))
		hands.mat.set_shader_parameter("glow2_r", 1.1)
		hands.mat.set_shader_parameter("rim_k", 1.05)

	# ---------------------------------------------------------------- sky

	func _sky() -> void:
		sky = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = SKY_R
		sm.height = SKY_R * 2.0
		sm.radial_segments = 48
		sm.rings = 24
		sky.mesh = sm
		sky_m = ShaderMaterial.new()
		sky_m.shader = SKY
		sky_m.set_shader_parameter("noise", Props.noise())
		sky_m.set_shader_parameter("crack_dir", CRACK_DIR.normalized())
		sky_m.set_shader_parameter("crack_up", Vector3(1.0, 0.0, 0.35).normalized())
		sky_m.set_shader_parameter("crack_w", 0.05)
		sky_m.set_shader_parameter("crack_len", 0.26)
		sky_m.render_priority = -10
		sky.material_override = sky_m
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sky.extra_cull_margin = 16.0
		add_child(sky)
		# the Forge Star, far, far away through the crack: a tiny gold twinkle
		star = Node3D.new()
		add_child(star)
		# (80 m up along the crack's line from the foot of the dais, where shot 2 looks up from,
		# so it sits in the gap and the Gloom's fog barely dims it)
		star.position = Vector3(3.0, 1.5, 3.6) + CRACK_DIR.normalized() * 80.0
		var s := Props.halo(star, Vector3.ZERO, 3.0, Color(1.0, 0.78, 0.36), 2.0, 1.0)
		s.set_meta("base", 2.0)
		Props.halo(star, Vector3.ZERO, 0.55, Color(1.0, 0.95, 0.8), 3.0, 0.0)

	func _lights() -> void:
		key = DirectionalLight3D.new()
		key.light_color = Color(0.74, 0.74, 0.78)
		key.light_energy = 1.0
		key.shadow_enabled = false
		add_child(key)
		key.look_at_from_position(Vector3.ZERO, Vector3(0.45, -0.55, 0.7), Vector3.UP)
		under = DirectionalLight3D.new()
		under.light_color = Color(0.6, 0.6, 0.64)
		under.light_energy = 0.45
		under.shadow_enabled = false
		add_child(under)
		under.look_at_from_position(Vector3.ZERO, Vector3(-0.2, 1.0, -0.35), Vector3.FORWARD)

	# ---------------------------------------------------------------- mountains

	func _far_mountains() -> void:
		var M = load(SELF)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		# the upside-down range overhead: huge peaks hanging from the dark, pointing down
		for i in 15:
			var a := TAU * float(i) / 15.0 + rng.randf_range(-0.15, 0.15)
			var d := rng.randf_range(150.0, 235.0)
			var r := rng.randf_range(28.0, 52.0)
			var depth := rng.randf_range(80.0, 150.0)
			var top := rng.randf_range(150.0, 200.0)
			var b := Basis(Vector3.UP, rng.randf() * TAU)
			M.peak_into(st, Transform3D(b, Vector3(cos(a) * d, top, sin(a) * d)), r, depth, 100 + i, 22, 8, false)
		# floating upside-down peaks round Mount Gloom, from near to far, above and below
		var spots := [
			[Vector3(-52, -6, -40), 9.0, 26.0], [Vector3(46, 4, -58), 12.0, 34.0], [Vector3(-30, 14, -95), 14.0, 40.0],
			[Vector3(70, -18, -20), 8.0, 22.0], [Vector3(-85, -14, 10), 13.0, 36.0], [Vector3(24, -30, -110), 18.0, 44.0],
			[Vector3(-120, 6, -70), 20.0, 55.0], [Vector3(110, 12, -95), 22.0, 60.0], [Vector3(-70, 30, -150), 26.0, 70.0],
			[Vector3(10, 22, -170), 24.0, 64.0], [Vector3(140, -24, 40), 18.0, 50.0], [Vector3(-150, -30, 60), 22.0, 58.0],
			[Vector3(60, 40, 130), 20.0, 56.0], [Vector3(-60, 36, 140), 22.0, 60.0], [Vector3(-66, -22, 44), 7.0, 20.0],
			[Vector3(38, -8, 64), 9.0, 24.0], [Vector3(0, -40, 120), 16.0, 44.0], [Vector3(150, 30, -10), 20.0, 56.0],
		]
		for i in spots.size():
			var s: Array = spots[i]
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3(1, 0, 0), rng.randf_range(-0.12, 0.12))
			M.peak_into(st, Transform3D(b, s[0]), s[1], s[2], 300 + i, 20, 8, true)
			# a few broken shards hanging under the bigger ones
			if s[1] > 12.0:
				for k in 2:
					var o: Vector3 = Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * s[1] * rng.randf_range(0.9, 1.4)
					M.peak_into(st, Transform3D(b, s[0] + o + Vector3(0, -s[2] * rng.randf_range(0.2, 0.45), 0)), s[1] * 0.18, s[2] * 0.3, 900 + i * 3 + k, 8, 4, true)
		far_m = M.rock_mat(Color(0.1, 0.1, 0.105), Color(0.3, 0.3, 0.31), 0.03)
		far_m.set_shader_parameter("rim_k", 0.35)
		far_m.set_shader_parameter("strata_f", 0.12)
		var n = M.mi(self, M.commit(st), far_m)
		n.extra_cull_margin = 60.0

	## Mount Gloom: an upside-down mountain with a flat top. The top: cracked flagstone rock, a
	## crown of jagged teeth round its rim, the throne's dais (three steps) at the back.
	func _mount() -> void:
		var M = load(SELF)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var R := 24.0
		M.peak_into(st, Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0)), R + 1.5, 78.0, 42, 48, 16, false)
		# the plateau: a gently uneven disc
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var rings := 10
		var segs := 48
		var hgt := func(rr: float, a: float) -> float:
			return sin(a * 3.0 + rr * 0.4) * 0.12 + sin(a * 7.0 - rr * 0.9) * 0.06 - smoothstep(R * 0.8, R, rr) * 0.3
		for i in rings:
			var r0 := R * float(i) / rings
			var r1 := R * float(i + 1) / rings
			for j in segs:
				var a0 := TAU * float(j) / segs
				var a1 := TAU * float(j + 1) / segs
				var q := [Vector3(cos(a0) * r0, hgt.call(r0, a0), sin(a0) * r0), Vector3(cos(a1) * r0, hgt.call(r0, a1), sin(a1) * r0),
					Vector3(cos(a1) * r1, hgt.call(r1, a1), sin(a1) * r1), Vector3(cos(a0) * r1, hgt.call(r1, a0), sin(a0) * r1)]
				M.tri(st, q[0], q[1], q[2], Vector3.UP)
				M.tri(st, q[0], q[2], q[3], Vector3.UP)
		# the crown of broken teeth round the rim: low stumps at the front (the view in stays
		# open), rising to great leaning fangs behind the throne
		for i in 30:
			var a := TAU * float(i) / 30.0 + rng.randf_range(-0.06, 0.06)
			var back := pow(0.5 - 0.5 * sin(a), 2.2)
			var outv := Vector3(cos(a), 0, sin(a))
			var tang := Vector3(-sin(a), 0, cos(a))
			for k in 2:
				var h := (rng.randf_range(0.5, 1.4) + back * rng.randf_range(5.0, 11.0)) * (1.0 if k == 0 else rng.randf_range(0.35, 0.6))
				var w := (rng.randf_range(0.7, 1.3) + back * 1.2) * (1.0 if k == 0 else 0.6)
				var at := outv * (R - 0.9 - k * 0.6) + tang * (0.0 if k == 0 else rng.randf_range(-1.4, 1.4))
				# lean outward over the drop, with a little twist
				var lean := Basis(tang, -rng.randf_range(0.12, 0.38)) * Basis(Vector3.UP, rng.randf() * TAU)
				M.peak_into(st, Transform3D(lean * Basis(Vector3(1, 0, 0), PI), at + Vector3(0, -0.6, 0)), w, h + 0.6, 500 + i * 2 + k, 7, 4, false)
		# broken black shards and rubble strewn across the top (kept off the toys' ring, the
		# forge's front and the path up to the dais)
		var placed := 0
		var tries := 0
		while placed < 46 and tries < 400:
			tries += 1
			var a := rng.randf() * TAU
			var rr := sqrt(rng.randf_range(0.08, 1.0)) * (R - 2.0)
			var at := Vector3(cos(a) * rr, -0.2, sin(a) * rr)
			if at.distance_to(FORGE + Vector3(-2.2, 0, 5.0)) < 10.0 or at.distance_to(FORGE) < 5.5:
				continue
			if Vector2(at.x - THRONE.x, at.z - THRONE.z - 2.0).length() < 10.0:
				continue
			if absf(at.x - 1.0) < 3.0 and at.z > -4.0:
				continue
			var big := rng.randf() < 0.25
			var w := rng.randf_range(0.35, 0.8) * (2.2 if big else 1.0)
			var h := rng.randf_range(0.4, 1.4) * (2.6 if big else 1.0)
			var tilt := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.2, 1.1 if not big else 0.5))
			M.peak_into(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * tilt * Basis(Vector3(1, 0, 0), PI), at), w, h, 700 + placed, 6, 3, false)
			placed += 1
		# the dais: three wide steps round the throne
		for k in 3:
			var rr := 9.0 - k * 1.6
			var y0 := float(k) * 0.4
			var prof := [Vector2(y0 - 0.2, 0.0), Vector2(y0 - 0.2, rr), Vector2(y0 + 0.32, rr), Vector2(y0 + 0.4, rr - 0.12), Vector2(y0 + 0.4, 0.0)]
			M.lathe_y_into(st, prof, Vector3(THRONE.x, 0, THRONE.z + 2.0), 40)
		mount_m = M.rock_mat(Color(0.12, 0.12, 0.125), Color(0.27, 0.27, 0.28), 0.18)
		mount_m.set_shader_parameter("strata_f", 0.35)
		M.mi(self, M.commit(st), mount_m)

	# ---------------------------------------------------------------- the Gloom Forge

	func _forge() -> void:
		var M = load(SELF)
		var root := Node3D.new()
		root.name = "Forge"
		add_child(root)
		root.position = FORGE
		root.rotation.y = -0.35       # its mouth turned toward the frozen toys and the camera
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# the furnace: a squat iron belly on a stepped plinth, a tapering neck, a spiked crown
		var body := [Vector2(0.0, 0.0), Vector2(0.0, 4.2), Vector2(0.5, 4.2), Vector2(0.6, 3.7), Vector2(1.1, 3.5),
			Vector2(2.2, 3.9), Vector2(3.4, 3.8), Vector2(4.4, 3.3), Vector2(5.2, 2.5), Vector2(5.6, 2.1), Vector2(5.65, 2.4),
			Vector2(5.9, 2.4), Vector2(6.0, 1.9), Vector2(7.0, 1.5), Vector2(7.1, 1.75), Vector2(7.35, 1.75), Vector2(7.4, 1.2), Vector2(7.4, 0.0)]
		M.lathe_y_into(st, body, Vector3.ZERO, 32)
		# iron bands with rivets
		for y in [1.3, 2.6, 4.0]:
			var r := 0.0
			for p in body:
				if p.x <= y:
					r = p.y
			var band := [Vector2(y - 0.18, 0.0), Vector2(y - 0.18, r + 0.12), Vector2(y + 0.18, r + 0.12), Vector2(y + 0.18, 0.0)]
			M.lathe_y_into(st, band, Vector3.ZERO, 32)
			for k in 16:
				var a := TAU * float(k) / 16.0
				M.ellipsoid_into(st, Transform3D(Basis.IDENTITY, Vector3(cos(a) * (r + 0.13), y, sin(a) * (r + 0.13))), Vector3(0.12, 0.12, 0.12), 6, 4)
		# four clawed feet
		for k in 4:
			var a := TAU * float(k) / 4.0 + PI * 0.25
			var o := Vector3(cos(a), 0, sin(a))
			var pts: Array = M.curve(o * 3.2 + Vector3(0, 1.2, 0), o * 4.6 + Vector3(0, 0.4, 0), o * 5.0 + Vector3(0, -0.1, 0), 6)
			M.ttube_into(st, pts, [0.7, 0.6, 0.5, 0.38, 0.22, 0.0], 8)
		# two great chimney horns curling up and out of the crown
		for sx in [-1.0, 1.0]:
			# ribbed like a ram's, sweeping out and back, the smoke leaking from their split tips
			var pts: Array = M.curve(Vector3(sx * 0.9, 6.4, -0.3), Vector3(sx * 3.6, 8.6, -0.4), Vector3(sx * 3.4, 12.4, -2.2), 12)
			var rad := []
			for i in 12:
				var t := float(i) / 11.0
				rad.append(lerpf(0.85, 0.12, pow(t, 0.9)) * (1.0 + 0.07 * sin(t * 40.0)))
			M.ttube_into(st, pts, rad, 12)
		# spikes round the crown
		for k in 10:
			var a := TAU * float(k) / 10.0
			var o := Vector3(cos(a), 0, sin(a))
			M.ttube_into(st, [o * 1.7 + Vector3(0, 7.2, 0), o * 2.1 + Vector3(0, 8.0, 0), o * 2.3 + Vector3(0, 8.7, 0)], [0.28, 0.16, 0.0], 6)
		# the arch round the mouth, standing proud of the belly (front, +Z)
		# (a U-shaped frame: the outer arc over, down to the floor, back up the inner arc)
		var arch := PackedVector2Array()
		var aw := 2.0
		var ah := 2.8
		var outer := 0.55
		for i in 13:
			var t := PI * float(i) / 12.0
			arch.append(Vector2(cos(t) * (aw + outer), 1.0 + ah * 0.6 + sin(t) * (ah * 0.55 + outer)))
		arch.append(Vector2(-aw - outer, 0.5))
		arch.append(Vector2(-aw, 0.5))
		for i in range(12, -1, -1):
			var t := PI * float(i) / 12.0
			arch.append(Vector2(cos(t) * aw, 1.0 + ah * 0.6 + sin(t) * ah * 0.55))
		arch.append(Vector2(aw, 0.5))
		arch.append(Vector2(aw + outer, 0.5))
		M.slab_into(st, arch, 0.75, 0.14, Transform3D(Basis(Vector3(1, 0, 0), -PI * 0.5), Vector3(0, 0, 4.2)))
		# an iron anvil before the mouth
		var anvil := [Vector2(0.0, 0.0), Vector2(0.0, 0.9), Vector2(0.4, 0.9), Vector2(0.55, 0.45), Vector2(1.1, 0.45), Vector2(1.25, 0.8), Vector2(1.6, 0.8), Vector2(1.6, 0.0)]
		M.lathe_y_into(st, anvil, Vector3(1.9, 0, 6.6), 6, Basis(Vector3.UP, 0.4))
		iron_m = M.rock_mat(Color(0.11, 0.11, 0.115), Color(0.26, 0.26, 0.27), 0.6)
		iron_m.set_shader_parameter("metal", 0.55)
		iron_m.set_shader_parameter("gloss", 0.45)
		iron_m.set_shader_parameter("strata", 0.15)
		iron_m.set_shader_parameter("rim_k", 0.55)
		M.mi(root, M.commit(st), iron_m)
		# the fire inside the arch: the one red glow
		var fst := SurfaceTool.new()
		fst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var fp := PackedVector2Array()
		for i in 13:
			var t := PI * float(i) / 12.0
			fp.append(Vector2(cos(t) * aw, 1.0 + ah * 0.6 + sin(t) * ah * 0.55))
		fp.append(Vector2(-aw, 0.5))
		fp.append(Vector2(aw, 0.5))
		var tri := Geometry2D.triangulate_polygon(fp)
		for t in range(0, tri.size(), 3):
			for k in [0, 2, 1]:
				var v: Vector2 = fp[tri[t + k]]
				fst.set_uv(Vector2((v.x + aw) / (2.0 * aw), 1.0 - (v.y - 0.5) / (ah * 1.15 + 0.5)))
				fst.add_vertex(Vector3(v.x, v.y, 4.15))
		fire_m = ShaderMaterial.new()
		fire_m.shader = FIRE
		fire_m.set_shader_parameter("noise", Props.noise())
		M.mi(root, M.commit(fst, true), fire_m)
		fire_halo = Props.halo(root, Vector3(0, 2.3, 5.0), 9.0, Color(1.0, 0.16, 0.05), 0.55, 0.0)
		# the forge's glow bleeding up over the rim, a faint red haze seen from far and below
		rim_glow = Props.halo(root, Vector3(0, 7.0, 3.0), 30.0, Color(0.9, 0.12, 0.05), 0.24, 0.0)
		# embers and smoke rising from the horns and the mouth
		embers = M.particles(root, 70, 4.0, Color(1.0, 0.3, 0.12, 0.95), Color(0.5, 0.06, 0.03, 0.6), 0.16)
		embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		embers.emission_box_extents = Vector3(1.6, 0.5, 0.4)
		embers.position = Vector3(0, 2.0, 4.6)
		embers.direction = Vector3(0, 1, 0.35)
		embers.spread = 25.0
		embers.initial_velocity_min = 1.2
		embers.initial_velocity_max = 2.6
		embers.gravity = Vector3(0, 0.6, 0)
		embers.scale_amount_min = 0.4
		embers.scale_amount_max = 1.2
		smoke = M.particles(root, 40, 9.0, Color(0.22, 0.22, 0.23, 0.55), Color(0.12, 0.12, 0.13, 0.3), 3.2, false)
		smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		smoke.emission_points = PackedVector3Array([Vector3(-3.4, 0, 0), Vector3(3.4, 0, 0)])
		smoke.position = Vector3(0, 12.5, -2.2)
		smoke.direction = Vector3(0.1, 1, 0)
		smoke.spread = 18.0
		smoke.initial_velocity_min = 1.0
		smoke.initial_velocity_max = 1.6
		smoke.scale_amount_min = 0.6
		smoke.scale_amount_max = 1.8
		var c := Curve.new()
		c.add_point(Vector2(0, 0.4))
		c.add_point(Vector2(1, 2.2))
		smoke.scale_amount_curve = c
		_mats.append_array([mount_m, iron_m])

	## the forge mouth's glow point (world), for the fake light
	func forge_point() -> Vector3:
		return to_global(FORGE + Basis(Vector3.UP, -0.35) * Vector3(0, 2.2, 4.9))

	# ---------------------------------------------------------------- the throne

	func _throne() -> void:
		var M = load(SELF)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var base := Vector3(THRONE.x, 1.2, THRONE.z)
		var up := Basis(Vector3(1, 0, 0), -PI * 0.5)   # a slab's outline stood upright (XZ -> XY)
		# the seat: a deep block with a bevelled lip
		var seat := PackedVector2Array([Vector2(-4.6, -3.0), Vector2(4.6, -3.0), Vector2(4.9, 2.6), Vector2(-4.9, 2.6)])
		M.slab_into(st, seat, 3.6, 0.35, Transform3D(Basis.IDENTITY, base + Vector3(0, 1.8, 0.6)))
		M.slab_into(st, PackedVector2Array([Vector2(-5.2, -3.2), Vector2(5.2, -3.2), Vector2(5.4, 3.0), Vector2(-5.4, 3.0)]), 0.6, 0.2, Transform3D(Basis.IDENTITY, base + Vector3(0, 3.8, 0.6)))
		# the back: a fan of carved spires, the middle one tallest, like a broken black crown.
		# Each is a tapering faceted blade (ridged like cut obsidian) with hooked spurs
		# curling off its sides and a smaller blade growing beside it.
		var srng := RandomNumberGenerator.new()
		srng.seed = 23
		var spires := [[0.0, 22.0, 2.2, 0.0], [-2.7, 17.0, 1.7, 0.12], [2.7, 17.5, 1.7, -0.12], [-4.9, 12.5, 1.4, 0.26], [4.9, 13.0, 1.4, -0.26], [-6.4, 8.0, 1.1, 0.42], [6.4, 8.4, 1.1, -0.42]]
		for s in spires:
			var x: float = s[0]
			var h: float = s[1]
			var w: float = s[2]
			var lean: float = s[3]
			var foot := base + Vector3(x, 3.2, -2.6)
			var b := Basis(Vector3(0, 0, 1), lean) * Basis(Vector3.UP, srng.randf() * TAU)
			# flattened front to back, so it reads as a carved blade, not a cone
			var xf := Transform3D(b * Basis.from_scale(Vector3(1.0, 1.0, 0.55)) * Basis(Vector3(1, 0, 0), PI), foot)
			M.peak_into(st, xf, w, h, 60 + int(x * 10.0), 9, 10, false)
			var side := Basis(Vector3(0, 0, 1), lean) * Vector3.RIGHT
			var upv := Basis(Vector3(0, 0, 1), lean) * Vector3.UP
			# a smaller blade at its foot, leaning out
			var sx := -1.0 if x > 0.0 else 1.0
			if absf(x) < 0.1:
				sx = 1.0 if srng.randf() < 0.5 else -1.0
			M.peak_into(st, Transform3D(Basis(Vector3(0, 0, 1), lean + sx * -0.25) * Basis.from_scale(Vector3(1.0, 1.0, 0.6)) * Basis(Vector3(1, 0, 0), PI), foot + side * sx * w * 0.8), w * 0.55, h * 0.42, 90 + int(x * 10.0), 7, 6, false)
			# hooked spurs curling up off both edges, up the blade
			for k in 3:
				var tt := 0.28 + 0.2 * k
				var ww := w * (1.0 - tt) * 0.8
				for e in [-1.0, 1.0]:
					var at: Vector3 = foot + upv * h * tt + side * e * ww
					var o: Vector3 = side * e
					M.ttube_into(st, M.curve(at, at + o * 1.0 + upv * 0.3, at + o * 1.2 + upv * 1.3, 6), [0.3, 0.26, 0.2, 0.13, 0.06, 0.0], 7)
		# the backrest panel between the spires
		M.slab_into(st, PackedVector2Array([Vector2(-4.4, 0.0), Vector2(4.4, 0.0), Vector2(3.6, 10.0), Vector2(0.0, 12.0), Vector2(-3.6, 10.0)]), 1.0, 0.3, Transform3D(up, base + Vector3(0, 3.6, -2.0)))
		# armrests that end in great claws gripping orbs of stone
		for sx in [-1.0, 1.0]:
			M.slab_into(st, PackedVector2Array([Vector2(-0.8, -3.0), Vector2(0.8, -3.0), Vector2(0.9, 3.4), Vector2(-0.9, 3.4)]), 1.0, 0.25, Transform3D(Basis.IDENTITY, base + Vector3(sx * 5.4, 6.0, 0.4)))
			M.slab_into(st, PackedVector2Array([Vector2(-0.7, -2.4), Vector2(0.7, -2.4), Vector2(0.7, 2.4), Vector2(-0.7, 2.4)]), 2.2, 0.25, Transform3D(Basis.IDENTITY, base + Vector3(sx * 5.4, 4.8, 0.4)))
			var orb := base + Vector3(sx * 5.4, 7.3, 3.4)
			M.ellipsoid_into(st, Transform3D(Basis.IDENTITY, orb), Vector3(0.9, 0.9, 0.9), 14, 9)
			for k in 3:
				var a := -0.9 + 0.9 * k
				var o := Vector3(sin(a), 0, cos(a))
				M.ttube_into(st, M.curve(orb + Vector3(0, -0.4, -1.0) + o * 0.3, orb + o * 1.4 + Vector3(0, 0.5, 0), orb + o * 0.75 + Vector3(0, 0.95, 0), 6), [0.32, 0.3, 0.26, 0.2, 0.12, 0.0], 6)
		throne_m = M.rock_mat(Color(0.055, 0.055, 0.06), Color(0.2, 0.2, 0.21), 0.3)
		throne_m.set_shader_parameter("gloss", 0.85)
		throne_m.set_shader_parameter("strata", 0.1)
		throne_m.set_shader_parameter("rim_col", Color(0.48, 0.48, 0.52))
		throne_m.set_shader_parameter("rim_k", 0.7)
		M.mi(self, M.commit(st), throne_m)
		_mats.append(throne_m)

	# ---------------------------------------------------------------- the frozen toys

	## Old toys from worlds the Gloom already drained, frozen grey round the forge where they
	## gathered. Classic toy shapes (none of the toy box's own cast, so nobody a child knows
	## looks caught): a teddy bear, a tin soldier, a rocking horse, a jack-in-the-box, a
	## wind-up robot, a pull-along duck, a spinning top, a drum and blocks. All one mesh; each
	## part's old paint survives only as a shade of grey (COLOR.r).
	func _toys() -> void:
		var M = load(SELF)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		M._c(st, 0.5)
		var mouth := FORGE + Basis(Vector3.UP, -0.35) * Vector3(0, 0, 4.0)
		var fwd := Basis(Vector3.UP, -0.35) * Vector3(0, 0, 1)
		var place := func(ang: float, dist: float, extra_yaw := 0.0, tilt := Vector3.ZERO) -> Transform3D:
			var d := Basis(Vector3.UP, ang) * fwd
			var at: Vector3 = mouth + d * dist
			var face := atan2(-d.x, -d.z) + extra_yaw    # look back at the forge
			toy_spots.append(at)
			return Transform3D(Basis(Vector3.UP, face) * Basis.from_euler(tilt), at)
		M.teddy(st, place.call(-0.95, 5.6, 0.2))
		M.soldier(st, place.call(-0.45, 6.4, -0.1, Vector3(0, 0, 0.06)))
		M.horse(st, place.call(0.05, 7.0, 1.2))
		M.jack(st, place.call(0.55, 6.0, -0.2))
		M.robot(st, place.call(1.0, 5.2, 0.25, Vector3(0.0, 0.0, -0.08)))
		M.duck(st, place.call(-1.35, 4.6, 0.6))
		M.top(st, place.call(0.3, 4.3, 0.0))
		M.drum(st, place.call(-0.2, 4.4, 0.0))
		M.blocks(st, place.call(0.8, 3.9, 0.4))
		M.blocks(st, place.call(-0.7, 3.6, -0.9))
		toy_m = M.rock_mat(Color(0.4, 0.4, 0.4), Color(0.6, 0.6, 0.62), 0.9)
		toy_m.set_shader_parameter("use_vcol", 1.0)
		toy_m.set_shader_parameter("frost", 1.0)
		toy_m.set_shader_parameter("strata", 0.0)
		toy_m.set_shader_parameter("gloss", 0.3)
		toy_m.set_shader_parameter("rim_k", 0.75)
		toy_m.set_shader_parameter("rim_col", Color(0.62, 0.62, 0.68))
		M.mi(self, M.commit(st), toy_m)
		_mats.append(toy_m)

	# ---------------------------------------------------------------- running

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		_t += dt
		var breath := forge_glow * (0.86 + 0.1 * sin(_t * 1.3) + 0.05 * sin(_t * 4.7 + 1.0))
		fire_m.set_shader_parameter("lit", 0.55 + 0.45 * breath)
		(fire_halo.material_override as ShaderMaterial).set_shader_parameter("energy", 0.5 * breath)
		(rim_glow.material_override as ShaderMaterial).set_shader_parameter("energy", 0.24 * breath)
		var fp := forge_point()
		var ep: Vector3 = giant.eye_point()
		for m in _mats:
			m.set_shader_parameter("glow_pos", fp)
			m.set_shader_parameter("glow_e", 2.6 * breath)
			m.set_shader_parameter("glow_r", 9.0)
			m.set_shader_parameter("glow2_pos", ep)
			m.set_shader_parameter("glow2_e", eye_light)
		# the jar's purple light on the hand that holds it
		if hands.visible:
			hands.mat.set_shader_parameter("glow_pos", fp)
			hands.mat.set_shader_parameter("glow_e", 0.8 * breath)
			hands.mat.set_shader_parameter("glow2_pos", hands.jar.global_position + Vector3(0, 0.35, 0))
			hands.mat.set_shader_parameter("glow2_e", 0.4 + 2.2 * hands.jar.fill)
		# the Forge Star twinkles, tiny and far
		for h in star.get_children():
			if h.has_meta("base"):
				(h.material_override as ShaderMaterial).set_shader_parameter("energy", float(h.get_meta("base")) * (0.8 + 0.25 * sin(_t * 2.3) * sin(_t * 0.7 + 1.0)))

	## the crack's centre far up in the sky (world), and the Forge Star in it
	func star_point() -> Vector3:
		return star.global_position

	## A camera key for the view into the Gloom from far off (shot 19, through the rip): the
	## forge glowing red far away on Mount Gloom, the hanging mountains, the dead stars.
	func far_view() -> Dictionary:
		return {"pos": to_global(Vector3(-30, 9, 70)), "look": to_global(Vector3(-2, 4, -6)), "fov": 38.0}

# ================================================================== the frozen toys' shapes
# Each builds into `st` at transform `xf` (feet at the origin, facing +Z). COLOR.r is the grey
# that part's paint drained to.

static func _col(st: SurfaceTool, c: Color) -> void:
	st.set_color(c)
	st.set_meta("c", c)

static func _c(st: SurfaceTool, g: float) -> void:
	st.set_color(Color(g, 0, 0))
	st.set_meta("c", Color(g, 0, 0))

static func teddy(st: SurfaceTool, xf: Transform3D) -> void:
	var M = load(SELF)
	var E := func(p: Vector3, r: Vector3, g: float, b := Basis.IDENTITY):
		M._c(st, g)
		M.ellipsoid_into(st, xf * Transform3D(b, p), r, 10, 7)
	E.call(Vector3(0, 0.44, 0), Vector3(0.36, 0.42, 0.31), 0.46)
	E.call(Vector3(0, 0.42, 0.13), Vector3(0.24, 0.3, 0.21), 0.66)
	E.call(Vector3(0, 0.98, 0.02), Vector3(0.3, 0.28, 0.27), 0.46)
	E.call(Vector3(0, 0.91, 0.25), Vector3(0.14, 0.1, 0.1), 0.68)
	E.call(Vector3(0, 0.95, 0.35), Vector3(0.05, 0.04, 0.035), 0.08)
	for sx in [-1.0, 1.0]:
		E.call(Vector3(sx * 0.1, 1.05, 0.25), Vector3(0.035, 0.04, 0.025), 0.06)
		E.call(Vector3(sx * 0.22, 1.21, -0.01), Vector3(0.1, 0.1, 0.05), 0.46)
		E.call(Vector3(sx * 0.22, 1.21, 0.03), Vector3(0.06, 0.06, 0.03), 0.66)
		E.call(Vector3(sx * 0.37, 0.56, 0.1), Vector3(0.11, 0.24, 0.11), 0.46, Basis(Vector3(0, 0, 1), sx * 0.35) * Basis(Vector3(1, 0, 0), -0.4))
		E.call(Vector3(sx * 0.19, 0.15, 0.27), Vector3(0.13, 0.13, 0.23), 0.46)
		E.call(Vector3(sx * 0.19, 0.16, 0.49), Vector3(0.1, 0.11, 0.03), 0.66)
	# a ribbon bow at the neck
	E.call(Vector3(0, 0.74, 0.25), Vector3(0.06, 0.05, 0.04), 0.28)
	for sx in [-1.0, 1.0]:
		E.call(Vector3(sx * 0.09, 0.75, 0.24), Vector3(0.08, 0.05, 0.03), 0.28, Basis(Vector3(0, 0, 1), sx * 0.3))

static func soldier(st: SurfaceTool, xf: Transform3D) -> void:
	var M = load(SELF)
	var E := func(p: Vector3, r: Vector3, g: float, b := Basis.IDENTITY):
		M._c(st, g)
		M.ellipsoid_into(st, xf * Transform3D(b, p), r, 9, 6)
	var T := func(pts: Array, r: Array, g: float):
		M._c(st, g)
		var w := []
		for p in pts:
			w.append(xf * p)
		M.ttube_into(st, w, r, 10)
	var L := func(prof: Array, y: float, g: float):
		M._c(st, g)
		var q := []
		for p in prof:
			q.append(p)
		var tmp: SurfaceTool = M._scratch(st)
		Space._lathe_into(tmp, q, 18, 1.0, 0.0, TAU, xf * Transform3D(Basis(Vector3(1, 0, 0), -PI * 0.5), Vector3(0, y, 0)))
		M._merge(st, tmp, true)
	for sx in [-1.0, 1.0]:
		E.call(Vector3(sx * 0.09, 0.07, 0.03), Vector3(0.075, 0.07, 0.12), 0.1)
		T.call([Vector3(sx * 0.09, 0.1, 0), Vector3(sx * 0.09, 0.62, 0)], [0.07, 0.075], 0.72)
		T.call([Vector3(sx * 0.105, 0.12, 0.0), Vector3(sx * 0.105, 0.6, 0.0)], [0.02, 0.02], 0.2)   # trouser stripe
	L.call([Vector2(0.0, 0.0), Vector2(0.0, 0.2), Vector2(0.08, 0.2), Vector2(0.3, 0.19), Vector2(0.46, 0.17), Vector2(0.5, 0.0)], 0.56, 0.36)
	L.call([Vector2(0.0, 0.205), Vector2(0.07, 0.205)], 0.68, 0.85)   # belt
	L.call([Vector2(-0.01, 0.0), Vector2(-0.01, 0.207), Vector2(0.08, 0.207), Vector2(0.08, 0.0)], 0.67, 0.86)
	for k in 3:
		E.call(Vector3(0, 0.8 + k * 0.08, 0.175), Vector3(0.018, 0.018, 0.012), 0.9)
	for sx in [-1.0, 1.0]:
		E.call(Vector3(sx * 0.2, 1.02, 0), Vector3(0.07, 0.04, 0.06), 0.85)   # epaulettes
		T.call([Vector3(sx * 0.21, 1.0, 0), Vector3(sx * 0.23, 0.82, 0.02), Vector3(sx * 0.23, 0.68, 0.04)], [0.055, 0.05, 0.048], 0.36)
		E.call(Vector3(sx * 0.23, 0.64, 0.05), Vector3(0.045, 0.05, 0.045), 0.8)
	E.call(Vector3(0, 1.16, 0), Vector3(0.11, 0.12, 0.11), 0.78)
	E.call(Vector3(0, 1.14, 0.105), Vector3(0.022, 0.022, 0.03), 0.78)
	for sx in [-1.0, 1.0]:
		E.call(Vector3(sx * 0.04, 1.18, 0.1), Vector3(0.014, 0.016, 0.01), 0.05)
		E.call(Vector3(sx * 0.07, 1.12, 0.085), Vector3(0.025, 0.02, 0.01), 0.55)   # painted cheeks
	L.call([Vector2(0.0, 0.0), Vector2(0.0, 0.12), Vector2(0.05, 0.125), Vector2(0.24, 0.13), Vector2(0.3, 0.11), Vector2(0.32, 0.0)], 1.22, 0.1)
	E.call(Vector3(0, 1.54, 0.03), Vector3(0.04, 0.07, 0.04), 0.88)   # plume
	T.call([Vector3(-0.08, 1.24, 0.11), Vector3(0, 1.21, 0.125), Vector3(0.08, 1.24, 0.11)], [0.012, 0.012, 0.012], 0.85)   # chin strap
	T.call([Vector3(0.3, 0.55, 0.06), Vector3(0.31, 1.32, 0.03)], [0.024, 0.02], 0.12)   # rifle
	T.call([Vector3(0.31, 1.32, 0.03), Vector3(0.31, 1.46, 0.03)], [0.01, 0.0], 0.75)

static func horse(st: SurfaceTool, xf: Transform3D) -> void:
	var M = load(SELF)
	var E := func(p: Vector3, r: Vector3, g: float, b := Basis.IDENTITY):
		M._c(st, g)
		M.ellipsoid_into(st, xf * Transform3D(b, p), r, 10, 7)
	var T := func(pts: Array, r: Array, g: float):
		M._c(st, g)
		var w := []
		for p in pts:
			w.append(xf * p)
		M.ttube_into(st, w, r, 8)
	E.call(Vector3(0, 0.74, 0), Vector3(0.2, 0.22, 0.46), 0.62)
	E.call(Vector3(0, 0.98, 0.36), Vector3(0.12, 0.24, 0.13), 0.62, Basis(Vector3(1, 0, 0), 0.55))
	E.call(Vector3(0, 1.12, 0.56), Vector3(0.1, 0.11, 0.22), 0.62, Basis(Vector3(1, 0, 0), 0.35))
	E.call(Vector3(0, 1.06, 0.74), Vector3(0.085, 0.08, 0.07), 0.5)
	for sx in [-1.0, 1.0]:
		E.call(Vector3(sx * 0.085, 1.16, 0.6), Vector3(0.02, 0.025, 0.02), 0.05)
		T.call([Vector3(sx * 0.05, 1.2, 0.48), Vector3(sx * 0.07, 1.33, 0.46)], [0.035, 0.0], 0.62)
	for k in 7:
		var t := float(k) / 6.0
		E.call(Vector3(0, 1.0 + t * 0.26, 0.24 + t * 0.3) + Vector3(0, 0.1, -0.06), Vector3(0.05, 0.08, 0.06), 0.15)
	T.call(M.curve(Vector3(0, 0.82, -0.44), Vector3(0, 0.82, -0.66), Vector3(0, 0.5, -0.66), 6), [0.07, 0.08, 0.07, 0.06, 0.04, 0.0], 0.15)
	E.call(Vector3(0, 0.95, -0.02), Vector3(0.21, 0.05, 0.17), 0.18)   # saddle
	T.call([Vector3(-0.2, 0.92, 0.12), Vector3(-0.21, 0.72, 0.12)], [0.012, 0.012], 0.8)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			T.call([Vector3(sx * 0.1, 0.66, sz * 0.3), Vector3(sx * 0.15, 0.36, sz * 0.38), Vector3(sx * 0.17, 0.16, sz * 0.42)], [0.06, 0.05, 0.045], 0.62)
			E.call(Vector3(sx * 0.17, 0.15, sz * 0.43), Vector3(0.05, 0.035, 0.06), 0.15)
		var rk := []
		for i in 11:
			var z := -0.8 + 1.6 * float(i) / 10.0
			rk.append(Vector3(sx * 0.18, 0.06 + 0.14 * (z / 0.8) * (z / 0.8), z))
		T.call(rk, [0.04, 0.045, 0.045, 0.045, 0.045, 0.045, 0.045, 0.045, 0.045, 0.045, 0.04], 0.3)
	T.call([Vector3(-0.18, 0.08, 0.0), Vector3(0.18, 0.08, 0.0)], [0.025, 0.025], 0.3)

static func jack(st: SurfaceTool, xf: Transform3D) -> void:
	var M = load(SELF)
	var E := func(p: Vector3, r: Vector3, g: float, b := Basis.IDENTITY):
		M._c(st, g)
		M.ellipsoid_into(st, xf * Transform3D(b, p), r, 10, 7)
	M._c(st, 0.5)
	var sq := PackedVector2Array([Vector2(-0.27, -0.27), Vector2(0.27, -0.27), Vector2(0.27, 0.27), Vector2(-0.27, 0.27)])
	M.slab_into(st, sq, 0.54, 0.04, xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0)))
	M._c(st, 0.75)
	M.slab_into(st, PackedVector2Array([Vector2(-0.12, -0.12), Vector2(0.12, -0.12), Vector2(0.12, 0.12), Vector2(-0.12, 0.12)]), 0.02, 0.01, xf * Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, 0.27, 0.275)))
	M._c(st, 0.5)
	M.slab_into(st, sq, 0.04, 0.015, xf * Transform3D(Basis(Vector3(1, 0, 0), -1.9), Vector3(0, 0.56, -0.29)))   # the lid, flung open
	# the spring and the clown, frozen leaning over the side
	var lean := Basis(Vector3(0, 0, 1), 0.38) * Basis(Vector3(1, 0, 0), 0.12)
	var coil := []
	var rr := []
	for i in 49:
		var t := float(i) / 48.0
		var a := t * TAU * 6.0
		coil.append(xf * (Vector3(0, 0.54, 0) + lean * Vector3(cos(a) * 0.07, t * 0.42, sin(a) * 0.07)))
		rr.append(0.014)
	M._c(st, 0.8)
	M.ttube_into(st, coil, rr, 6)
	var hp := Vector3(0, 0.54, 0) + lean * Vector3(0, 0.56, 0)
	for k in 10:
		var a := TAU * float(k) / 10.0
		E.call(hp + lean * Vector3(cos(a) * 0.15, -0.1, sin(a) * 0.15), Vector3(0.07, 0.035, 0.07), 0.82 if k % 2 == 0 else 0.4, lean)
	E.call(hp, Vector3(0.14, 0.15, 0.14), 0.8, lean)
	E.call(hp + lean * Vector3(0, -0.01, 0.14), Vector3(0.045, 0.045, 0.045), 0.3)
	for sx in [-1.0, 1.0]:
		E.call(hp + lean * Vector3(sx * 0.05, 0.04, 0.12), Vector3(0.022, 0.03, 0.012), 0.05)
	M._c(st, 0.35)
	var tip: Vector3 = hp + lean * Vector3(0.02, 0.42, 0)
	M.ttube_into(st, [xf * (hp + lean * Vector3(0, 0.1, 0)), xf * (hp + lean * Vector3(0.01, 0.26, 0)), xf * tip], [0.11, 0.06, 0.0], 12)
	E.call(tip, Vector3(0.035, 0.035, 0.035), 0.85)

static func robot(st: SurfaceTool, xf: Transform3D) -> void:
	var M = load(SELF)
	var E := func(p: Vector3, r: Vector3, g: float, b := Basis.IDENTITY):
		M._c(st, g)
		M.ellipsoid_into(st, xf * Transform3D(b, p), r, 9, 6)
	var T := func(pts: Array, r: Array, g: float):
		M._c(st, g)
		var w := []
		for p in pts:
			w.append(xf * p)
		M.ttube_into(st, w, r, 8)
	var B := func(c: Vector3, w: float, d: float, h: float, g: float, bev := 0.05):
		M._c(st, g)
		M.slab_into(st, PackedVector2Array([Vector2(-w, -d), Vector2(w, -d), Vector2(w, d), Vector2(-w, d)]), h, bev, xf * Transform3D(Basis.IDENTITY, c))
	for sx in [-1.0, 1.0]:
		B.call(Vector3(sx * 0.11, 0.04, 0.03), 0.08, 0.12, 0.08, 0.2, 0.02)
		T.call([Vector3(sx * 0.11, 0.06, 0), Vector3(sx * 0.11, 0.34, 0)], [0.045, 0.045], 0.68)
		for k in 3:
			E.call(Vector3(sx * 0.11, 0.12 + k * 0.08, 0), Vector3(0.055, 0.018, 0.055), 0.3)
	B.call(Vector3(0, 0.58, 0), 0.22, 0.17, 0.48, 0.58)
	E.call(Vector3(0, 0.62, 0.17), Vector3(0.09, 0.09, 0.02), 0.85)   # chest dial
	T.call([Vector3(0, 0.62, 0.185), Vector3(0.05, 0.66, 0.19)], [0.008, 0.006], 0.1)
	for k in 3:
		E.call(Vector3(-0.12 + k * 0.12, 0.44, 0.175), Vector3(0.025, 0.025, 0.012), 0.25 + 0.25 * k)
	B.call(Vector3(0, 0.98, 0), 0.15, 0.14, 0.26, 0.6)
	for sx in [-1.0, 1.0]:
		E.call(Vector3(sx * 0.065, 1.0, 0.14), Vector3(0.04, 0.04, 0.02), 0.9)
		E.call(Vector3(sx * 0.065, 1.0, 0.155), Vector3(0.018, 0.018, 0.01), 0.05)
		E.call(Vector3(sx * 0.16, 0.98, 0), Vector3(0.025, 0.05, 0.05), 0.3)   # ear bolts
		T.call([Vector3(sx * 0.23, 0.76, 0), Vector3(sx * 0.3, 0.6, 0.06), Vector3(sx * 0.31, 0.44, 0.14)], [0.04, 0.038, 0.036], 0.68)
		E.call(Vector3(sx * 0.31, 0.42, 0.15), Vector3(0.05, 0.04, 0.05), 0.35)
	B.call(Vector3(0, 0.93, 0.142), 0.08, 0.008, 0.02, 0.15, 0.004)   # mouth grille
	T.call([Vector3(0, 1.11, 0), Vector3(0, 1.26, 0)], [0.012, 0.01], 0.4)
	E.call(Vector3(0, 1.28, 0), Vector3(0.035, 0.035, 0.035), 0.9)
	# the wind-up key in his back, run down
	T.call([Vector3(0, 0.62, -0.17), Vector3(0, 0.62, -0.3)], [0.025, 0.025], 0.4)
	var ring := []
	for sx in [-1.0, 1.0]:
		ring = []
		for i in 9:
			var a := TAU * float(i) / 8.0
			ring.append(Vector3(sx * 0.11 + cos(a) * 0.07, 0.62 + sin(a) * 0.08, -0.31))
		T.call(ring, [0.018, 0.018, 0.018, 0.018, 0.018, 0.018, 0.018, 0.018, 0.018], 0.45)

static func duck(st: SurfaceTool, xf: Transform3D) -> void:
	var M = load(SELF)
	var E := func(p: Vector3, r: Vector3, g: float, b := Basis.IDENTITY):
		M._c(st, g)
		M.ellipsoid_into(st, xf * Transform3D(b, p), r, 10, 7)
	E.call(Vector3(0, 0.3, 0), Vector3(0.18, 0.17, 0.27), 0.82)
	E.call(Vector3(0, 0.36, -0.25), Vector3(0.08, 0.07, 0.08), 0.82, Basis(Vector3(1, 0, 0), -0.6))
	E.call(Vector3(0, 0.55, 0.17), Vector3(0.12, 0.12, 0.12), 0.82)
	E.call(Vector3(0, 0.52, 0.3), Vector3(0.06, 0.025, 0.07), 0.45)
	for sx in [-1.0, 1.0]:
		E.call(Vector3(sx * 0.07, 0.59, 0.25), Vector3(0.018, 0.022, 0.015), 0.05)
		E.call(Vector3(sx * 0.16, 0.33, -0.02), Vector3(0.04, 0.1, 0.16), 0.7, Basis(Vector3(1, 0, 0), 0.3))
		for sz in [-1.0, 1.0]:
			M._c(st, 0.25)
			M.lathe_y_into(st, [Vector2(-0.025, 0.0), Vector2(-0.025, 0.09), Vector2(0.025, 0.09), Vector2(0.025, 0.0)], Vector3(sx * 0.17, 0.09, sz * 0.15), 14, Basis(Vector3(0, 0, 1), PI * 0.5))
			E.call(Vector3(sx * 0.2, 0.09, sz * 0.15), Vector3(0.012, 0.03, 0.03), 0.8)
	M._c(st, 0.6)
	M.ttube_into(st, [xf * Vector3(0, 0.15, 0.27), xf * Vector3(0, 0.08, 0.45), xf * Vector3(0.05, 0.01, 0.75)], [0.008, 0.008, 0.008], 5)
	E.call(Vector3(0.05, 0.03, 0.76), Vector3(0.035, 0.035, 0.035), 0.3)

static func top(st: SurfaceTool, xf: Transform3D) -> void:
	var M = load(SELF)
	# a spinning top that fell over and stopped
	var b := Basis(Vector3(0, 0, 1), 1.15)
	var at := Vector3(0.0, 0.2, 0.0)
	var bands := [[0.0, 0.08, 0.3], [0.08, 0.18, 0.75], [0.18, 0.26, 0.3], [0.26, 0.34, 0.75], [0.34, 0.4, 0.4]]
	var prof := func(y: float) -> float:
		return 0.24 * sin(clampf(y / 0.36, 0.0, 1.0) * PI * 0.9) + 0.01
	for bd in bands:
		var pr := []
		for i in 5:
			var y: float = lerpf(bd[0], bd[1], float(i) / 4.0)
			pr.append(Vector2(y - 0.2, prof.call(y)))
		M._c(st, bd[2])
		M.lathe_y_into(st, pr, at, 20, b)
	M._c(st, 0.35)
	M.lathe_y_into(st, [Vector2(0.18, 0.04), Vector2(0.38, 0.035), Vector2(0.4, 0.0)], at, 10, b)
	M.lathe_y_into(st, [Vector2(-0.24, 0.0), Vector2(-0.2, 0.012)], at, 8, b)

static func drum(st: SurfaceTool, xf: Transform3D) -> void:
	var M = load(SELF)
	M._c(st, 0.55)
	M.lathe_y_into(st, [Vector2(0.0, 0.0), Vector2(0.0, 0.22), Vector2(0.3, 0.22), Vector2(0.3, 0.0)], xf * Vector3(0, 0.0, 0), 22, xf.basis)
	M._c(st, 0.85)
	for y in [0.02, 0.28]:
		M.lathe_y_into(st, [Vector2(y - 0.02, 0.225), Vector2(y + 0.02, 0.225), Vector2(y + 0.02, 0.236), Vector2(y - 0.02, 0.236)], xf * Vector3.ZERO, 22, xf.basis)
	M._c(st, 0.3)
	var zz := []
	for i in 13:
		var a := TAU * float(i) / 12.0
		zz.append(xf * Vector3(cos(a) * 0.228, 0.06 if i % 2 == 0 else 0.24, sin(a) * 0.228))
	var rr := []
	for i in zz.size():
		rr.append(0.008)
	M.ttube_into(st, zz, rr, 4)
	M._c(st, 0.7)
	M.ttube_into(st, [xf * Vector3(-0.2, 0.33, -0.1), xf * Vector3(0.25, 0.31, 0.15)], [0.015, 0.012], 6)
	M.ttube_into(st, [xf * Vector3(-0.2, 0.34, 0.12), xf * Vector3(0.22, 0.32, -0.12)], [0.015, 0.012], 6)

static func blocks(st: SurfaceTool, xf: Transform3D) -> void:
	var M = load(SELF)
	var cube := PackedVector2Array([Vector2(-0.14, -0.14), Vector2(0.14, -0.14), Vector2(0.14, 0.14), Vector2(-0.14, 0.14)])
	var spots := [[Vector3(0, 0.14, 0), 0.0, 0.6], [Vector3(0.32, 0.14, 0.05), 0.4, 0.35], [Vector3(0.15, 0.42, 0.02), 0.2, 0.8], [Vector3(-0.2, 0.11, 0.3), 0.9, 0.45]]
	for s in spots:
		M._c(st, s[2])
		var b := Basis(Vector3.UP, s[1])
		if s == spots[3]:
			b = b * Basis(Vector3(1, 0, 0), 0.6)
		M.slab_into(st, cube, 0.28, 0.03, xf * Transform3D(b, s[0]))
		# a raised letter-ish emboss on the front face
		M._c(st, s[2] * 0.6)
		M.slab_into(st, PackedVector2Array([Vector2(-0.07, -0.08), Vector2(0.07, -0.08), Vector2(0.0, 0.09)]), 0.02, 0.008, xf * Transform3D(b * Basis(Vector3(1, 0, 0), PI * 0.5), s[0] + b * Vector3(0, 0, 0.145)))

# ================================================================== Czernobog

## Czernobog: his own rigged toy model (the fights' model), scaled up to a giant, posed by hand
## each frame (no animation player): breathing, his head turning up to the crack, his arms
## coming up to hold the jar. His model's own small wings are folded away (the "tail" bone,
## which carries them, is shrunk to nothing) and big folded bat wings are built over his
## shoulders instead.
class Giant extends Node3D:
	var model: Node3D
	var skel: Skeleton3D
	var body_mi: MeshInstance3D
	var mat: ShaderMaterial
	var wing_m: ShaderMaterial
	var bone_m: ShaderMaterial
	var wings: Node3D
	var eyes: Node3D
	var eye_mm: MeshInstance3D       # the two eyes' glows (halos)
	var eye_halo: Array = []
	var k := 1.0                     # model units -> metres
	var pivot: Node3D
	# what a shot drives (Tweens)
	var look := 0.0                  # 0 straight ahead .. 1 up at the crack
	var look_at_dir := Vector3(0, 1, 0)
	var breathe := 1.0
	var arms := 0.0                  # 0 at his sides .. 1 holding the jar up before his chest
	var eye := 0.0                   # 0 shut .. 1 open .. 2 flared
	var shade := 0.0                 # 1 = a black shape against the sky (rim light only)
	var _t := 0.0
	var _rest: Array = []
	var _G: Array = []
	var _bone := {}
	var _fist_rest := {}             # model-space rest centre of each fist
	var _ok := false
	const EYE_COL := Color(1.0, 0.13, 0.08)

	func build(height: float) -> void:
		pivot = Node3D.new()
		add_child(pivot)
		k = height / 1.893
		pivot.scale = Vector3.ONE * k
		mat = ShaderMaterial.new()
		mat.shader = GIANT
		mat.set_shader_parameter("noise", Props.noise())
		wing_m = ShaderMaterial.new()
		wing_m.shader = WING
		wing_m.set_shader_parameter("noise", Props.noise())
		bone_m = ShaderMaterial.new()
		bone_m.shader = GIANT
		bone_m.set_shader_parameter("noise", Props.noise())
		bone_m.set_shader_parameter("use_tex", false)
		bone_m.set_shader_parameter("skin_scale", 9.0)
		_fist_rest = {"arm_front": Vector3(0.048, 0.584, 0.361), "arm_back": Vector3(0.045, 0.579, -0.347)}
		# His model is in the rest of the art, which lands a little after the game starts
		# on a first visit (autoload/packs.gd). The film only plays from screens that wait
		# for it (Game._needs_more_art: "board", "cine"), so it is normally here; if it
		# ever isn't, he is put together the moment it lands, never left out.
		if ResourceLoader.exists(GIANT_GLB):
			_load_model()
		else:
			var packs := get_node_or_null("/root/Packs")
			if packs and packs.has_signal("rest_ready"):
				packs.rest_ready.connect(_load_model, CONNECT_ONE_SHOT)

	## true once his model, wings and eyes are built
	func has_model() -> bool:
		return model != null

	func _load_model() -> void:
		if model or not ResourceLoader.exists(GIANT_GLB):
			return
		var ps: PackedScene = load(GIANT_GLB)
		model = ps.instantiate()
		pivot.add_child(model)
		skel = model.find_child("Skeleton3D", true, false)
		for n in model.find_children("*", "MeshInstance3D", true, false):
			body_mi = n
		for b in ["albedo", "normal", "emit"]:
			var p := GIANT_TEX % b
			if ResourceLoader.exists(p):
				mat.set_shader_parameter(b + "_tex", load(p))
		if body_mi:
			body_mi.material_override = mat
			body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body_mi.extra_cull_margin = 2.0
		for ap in model.find_children("*", "AnimationPlayer", true, false):
			(ap as AnimationPlayer).stop()
		if skel:
			for i in skel.get_bone_count():
				_rest.append(skel.get_bone_global_rest(i))
				_G.append(skel.get_bone_global_rest(i))
				_bone[skel.get_bone_name(i)] = i
			_ok = _bone.has("head") and _bone.has("chest")
		_wings()
		_eyes()
		_pose()

	## turn him to face a set-space direction (his model's forward is +X)
	func face_dir(d: Vector3) -> void:
		rotation.y = atan2(-d.z, d.x)

	func _attach(bone: String) -> Node3D:
		if skel and _bone.has(bone):
			var a := BoneAttachment3D.new()
			a.bone_name = bone
			skel.add_child(a)
			return a
		var n := Node3D.new()
		pivot.add_child(n)
		return n

	# ---------------------------------------------------------------- eyes

	func _eyes() -> void:
		eyes = _attach("head")
		# head bone rest at (0.04, 1.5, 0); eyes sit under the brow at about (0.165, 1.665, +-0.05)
		var base := Vector3(0.125, 0.165, 0.0)
		if not (eyes is BoneAttachment3D):
			base += Vector3(0.04, 1.5, 0)
		for sz in [-1.0, 1.0]:
			var e := Node3D.new()
			eyes.add_child(e)
			e.position = base + Vector3(0, 0, sz * 0.05)
			var core := Props.halo(e, Vector3(0.012, 0, 0), 0.05, EYE_COL, 0.0, 0.0)
			var glow := Props.halo(e, Vector3(0.015, 0, 0), 0.16, EYE_COL, 0.0, 0.0)
			var hot := Props.halo(e, Vector3(0.016, 0, 0), 0.022, Color(1.0, 0.75, 0.6), 0.0, 0.0)
			eye_halo.append([core, glow, hot])

	## where his eyes are (world), between the two
	func eye_point() -> Vector3:
		if eye_halo.is_empty():
			return global_position + Vector3(0, 13, 0)
		var a: Node3D = eye_halo[0][0]
		var b: Node3D = eye_halo[1][0]
		return (a.global_position + b.global_position) * 0.5

	func head_point() -> Vector3:
		if skel and _bone.has("head"):
			return skel.global_transform * (_G[_bone.head].origin + Vector3(0.05, 0.12, 0))
		return global_position + Vector3(0, 12.5, 0)

	func chest_point() -> Vector3:
		if skel and _bone.has("chest"):
			return skel.global_transform * (_G[_bone.chest].origin + Vector3(0.08, 0.28, 0))
		return global_position + Vector3(0, 9, 0)

	## the centre of one of his model's fists now (world): "arm_front" or "arm_back"
	func fist_point(arm: String) -> Vector3:
		if skel and _bone.has(arm):
			var i: int = _bone[arm]
			return skel.global_transform * (_G[i] * (_rest[i].affine_inverse() * _fist_rest[arm]))
		return global_position + Vector3(2, 7, 0)

	# ---------------------------------------------------------------- wings

	## Big folded bat wings: from each shoulder blade the wing's arm climbs to a hooked wrist
	## claw above his shoulders, and four long fingers fall from it to his ankles with leathery
	## membrane between, wrapping round his sides like a cloak. Built in his model's units on
	## the chest bone, so they ride his breathing.
	func _wings() -> void:
		var M = load(SELF)
		wings = _attach("chest")
		var off := Vector3(0, 0.96, 0) if wings is BoneAttachment3D else Vector3.ZERO
		var mst := SurfaceTool.new()
		mst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bst := SurfaceTool.new()
		bst.begin(Mesh.PRIMITIVE_TRIANGLES)
		M._col(bst, Color(0, 0, 0))
		for s in [-1.0, 1.0]:
			var Z := func(v: Vector3) -> Vector3: return Vector3(v.x, v.y, v.z * s) - off
			# folded high: the wrists stand up over his shoulders, the long fingers drape down
			# his back to his calves like a great torn cloak
			var sh: Vector3 = Z.call(Vector3(-0.15, 1.45, 0.2))       # shoulder blade
			var el: Vector3 = Z.call(Vector3(-0.4, 1.66, 0.5))        # elbow, folded out and back
			var wr: Vector3 = Z.call(Vector3(-0.3, 2.5, 0.36))        # wrist: a hooked peak over his shoulder
			# the fingers fan out from the wrist, the long ones flaring wide and low like a
			# torn cloak, the short ones tucked back
			# (the fingers fan back in depth too, so seen from the side the wing is a deep
			# pleated fold, not a flat board)
			var knuck := [Z.call(Vector3(-0.2, 2.3, 0.5)), Z.call(Vector3(-0.42, 2.22, 0.56)), Z.call(Vector3(-0.62, 2.18, 0.48)), Z.call(Vector3(-0.58, 2.28, 0.32))]
			var tips := [Z.call(Vector3(0.1, 0.42, 0.8)), Z.call(Vector3(-0.3, 0.12, 0.94)), Z.call(Vector3(-0.78, 0.24, 0.62)), Z.call(Vector3(-0.62, 0.44, 0.3))]
			# arm bones
			M.ttube_into(bst, [sh, sh.lerp(el, 0.5), el], [0.075, 0.06, 0.058], 10)
			M.ttube_into(bst, [el, el.lerp(wr, 0.5), wr], [0.058, 0.046, 0.052], 10)
			M.ellipsoid_into(bst, Transform3D(Basis.IDENTITY, el), Vector3(0.072, 0.072, 0.072), 10, 6)
			M.ellipsoid_into(bst, Transform3D(Basis.IDENTITY, wr), Vector3(0.064, 0.072, 0.064), 10, 6)
			# the hooked thumb claw on the wrist
			M._col(bst, Color(0, 1, 0))
			M.ttube_into(bst, M.curve(wr + Vector3(0, 0.04, 0), wr + Z.call(Vector3(0.03, 0.26, 0.07)) + off, wr + Z.call(Vector3(0.16, 0.3, 0.05)) + off, 6), [0.045, 0.038, 0.03, 0.02, 0.01, 0.0], 8)
			M._col(bst, Color(0, 0, 0))
			# fingers: wrist -> knuckle -> down to the tip
			var fpts: Array = []
			for f in 4:
				var kn: Vector3 = knuck[f]
				var tp: Vector3 = tips[f]
				# each finger bows out and back like a bent bone, so the edges curve and the fold has depth
				var mid: Vector3 = kn.lerp(tp, 0.45) + Vector3(-0.06 - 0.03 * f, 0.0, (0.14 - 0.02 * f) * s)
				var pts: Array = [wr] + M.curve(kn, mid, tp, 7)
				var rr := [0.05, 0.044, 0.037, 0.03, 0.024, 0.018, 0.012, 0.005]
				M.ttube_into(bst, pts, rr, 8)
				fpts.append(pts)
			# membrane panels: the arm to finger 0, finger 0 to 1, ..., finger 3 back to his side
			var body_line: Array = [sh, Z.call(Vector3(-0.2, 1.15, 0.18)), Z.call(Vector3(-0.22, 0.9, 0.17)), Z.call(Vector3(-0.24, 0.66, 0.15))]
			var edges: Array = [[el, wr]] + fpts + [body_line]
			edges[0] = [sh, el, wr]
			for e in edges.size() - 1:
				var A: Array = _resample(edges[e], 12)
				var B: Array = _resample(edges[e + 1], 12)
				var bulge: Vector3 = Z.call(Vector3(-0.1, 0, -0.1)) + off   # sags in between the bones, so they stand proud
				for i in 11:
					for j in 6:
						var u0 := float(j) / 6.0
						var u1 := float(j + 1) / 6.0
						var v0 := float(i) / 11.0
						var v1 := float(i + 1) / 11.0
						var P := func(u: float, v: float, ii: int) -> Vector3:
							var a: Vector3 = A[ii]
							var b: Vector3 = B[ii]
							var p := a.lerp(b, u)
							# the skin sags between bones, and scallops up at the trailing edge
							# (the sag is deepest mid-panel and fades toward the knuckles)
							p += bulge * sin(u * PI) * (0.35 + 0.65 * float(ii) / 11.0)
							if ii == 11:
								p += Vector3(0, 0.11, 0) * sin(u * PI)
							return p
						var q := [[P.call(u0, v0, i), Vector2(u0, v0)], [P.call(u1, v0, i), Vector2(u1, v0)], [P.call(u1, v1, i + 1), Vector2(u1, v1)], [P.call(u0, v1, i + 1), Vector2(u0, v1)]]
						for kk in [0, 1, 2, 0, 2, 3]:
							mst.set_uv(q[kk][1])
							mst.add_vertex(q[kk][0])
		var wm = M.mi(wings, M.commit(mst, true, true), wing_m)
		wm.extra_cull_margin = 1.0
		M.mi(wings, M.commit(bst), bone_m)

	## points evenly spaced along a polyline
	func _resample(pts: Array, n: int) -> Array:
		var L := [0.0]
		for i in range(1, pts.size()):
			L.append(L[i - 1] + (pts[i] as Vector3).distance_to(pts[i - 1]))
		var total: float = L[L.size() - 1]
		var out := []
		var j := 0
		for i in n:
			var d := total * float(i) / (n - 1)
			while j < pts.size() - 2 and L[j + 1] < d:
				j += 1
			var t: float = (d - L[j]) / maxf(0.00001, L[j + 1] - L[j])
			out.append((pts[j] as Vector3).lerp(pts[j + 1], clampf(t, 0.0, 1.0)))
		return out

	# ---------------------------------------------------------------- pose

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		_t += dt
		_pose()
		var e := eye
		for pair in eye_halo:
			(pair[0].material_override as ShaderMaterial).set_shader_parameter("energy", 2.4 * minf(e, 1.0) + 2.0 * maxf(0.0, e - 1.0))
			(pair[1].material_override as ShaderMaterial).set_shader_parameter("energy", 0.9 * minf(e, 1.0) + 1.6 * maxf(0.0, e - 1.0))
			(pair[1].material_override as ShaderMaterial).set_shader_parameter("rays", maxf(0.0, e - 1.0) * 1.2)
			(pair[2].material_override as ShaderMaterial).set_shader_parameter("energy", 1.5 * minf(e, 1.0) + 2.5 * maxf(0.0, e - 1.0))
			pair[1].scale = Vector3.ONE * (1.0 + maxf(0.0, e - 1.0) * 1.6)
		mat.set_shader_parameter("crack_e", maxf(0.0, eye - 1.0) * 1.6)
		for m in [mat, wing_m, bone_m]:
			m.set_shader_parameter("shade", shade)

	## his bones, posed by hand from the shot's values
	func _pose() -> void:
		if not _ok:
			return
		var br := sin(_t * 0.9) * breathe
		var R := {}
		# the head turns up toward the crack (in his model's space: forward +X, up +Y)
		var d := (global_basis.inverse() * look_at_dir).normalized()
		# (a look almost straight up keeps his head square on: no swing round to the back)
		var yaw := clampf(atan2(-d.z, maxf(d.x, 0.3)), -0.8, 0.8)
		var pitch := clampf(asin(clampf(d.y, -1.0, 1.0)), -0.3, 0.95)
		R["body"] = Basis(Vector3(0, 0, 1), -0.02 * br)
		R["chest"] = Basis(Vector3.UP, yaw * 0.25 * look) * Basis(Vector3(0, 0, 1), pitch * 0.22 * look + 0.025 * br - 0.12 * arms)
		R["head"] = Basis(Vector3.UP, yaw * 0.6 * look) * Basis(Vector3(0, 0, 1), pitch * 0.62 * look - 0.012 * br + 0.16 * arms)
		# arms: from hanging at his sides, up and in to hold the jar before his chest
		var af := arms
		R["arm_front"] = Basis(Vector3(1, 0, 0), 0.5 * af) * Basis(Vector3(0, 0, 1), 0.98 * af + 0.03 * br)
		R["arm_back"] = Basis(Vector3(1, 0, 0), -0.42 * af) * Basis(Vector3(0, 0, 1), 1.22 * af + 0.03 * br)
		for i in skel.get_bone_count():
			var nm := skel.get_bone_name(i)
			var par := skel.get_bone_parent(i)
			var inh := Transform3D.IDENTITY
			if par >= 0:
				inh = _G[par] * (_rest[par] as Transform3D).affine_inverse()
			var g: Transform3D = inh * _rest[i]
			if R.has(nm):
				g.basis = (R[nm] as Basis) * g.basis
			if nm == "tail":
				g.basis = g.basis.scaled(Vector3.ONE * 0.001)   # his model's own small wings, away
			_G[i] = g
			var loc: Transform3D = g if par < 0 else (_G[par] as Transform3D).affine_inverse() * g
			skel.set_bone_pose_position(i, loc.origin)
			skel.set_bone_pose_rotation(i, loc.basis.get_rotation_quaternion())
			skel.set_bone_pose_scale(i, loc.basis.get_scale())

	## cut his model's own fists away (the detailed hands take their place), or put them back
	func hide_fists(a: Vector3, b: Vector3, r: float) -> void:
		mat.set_shader_parameter("hide_a", a)
		mat.set_shader_parameter("hide_b", b)
		mat.set_shader_parameter("hide_ar", r)
		mat.set_shader_parameter("hide_br", r)

# ================================================================== his hands and the jar

## His two big clawed hands for the close shot (one merged mesh: leathery skin with small
## scales, knuckle plates, long glossy black claws, a dark iron gauntlet with a dull purple
## gem), and the little jar. The lower hand holds the jar on its palm; the upper hand hovers
## over it, gloom pouring from between its fingers, then presses the stopper home.
class Hands extends Node3D:
	var low: Node3D      # the hand under the jar (palm up)
	var high: Node3D     # the hand over it (palm down)
	var mat: ShaderMaterial
	var jar              # GloomJar
	var stream: MeshInstance3D
	var stream_m: ShaderMaterial
	var wisps: CPUParticles3D

	func build() -> void:
		var M = load(SELF)
		var mesh_open: ArrayMesh = _hand(0.55)
		var mesh_cup: ArrayMesh = _hand(0.95)
		mat = ShaderMaterial.new()
		mat.shader = GIANT
		mat.set_shader_parameter("noise", Props.noise())
		mat.set_shader_parameter("use_tex", false)
		mat.set_shader_parameter("skin_scale", 2.2)
		low = Node3D.new()
		add_child(low)
		M.mi(low, mesh_cup, mat)
		high = Node3D.new()
		add_child(high)
		var h = M.mi(high, mesh_open, mat)
		h.rotation = Vector3(PI, 0, 0)    # palm down
		jar = M.GloomJar.new()
		low.add_child(jar)
		jar.build()
		jar.position = Vector3(0.62, 0.2, 0.0)
		# the gloom pouring down from between the upper hand's fingers into the jar's neck
		stream = MeshInstance3D.new()
		stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stream)
		stream_m = ShaderMaterial.new()
		stream_m.shader = SWIRL
		stream_m.set_shader_parameter("noise", Props.noise())
		stream_m.set_shader_parameter("stream", true)
		stream_m.set_shader_parameter("flow", 0.0)
		stream_m.set_shader_parameter("alpha", 0.85)
		stream_m.render_priority = 2
		stream.material_override = stream_m
		wisps = M.particles(self, 40, 1.6, Color(0.7, 0.35, 1.0, 0.7), Color(0.3, 0.08, 0.55, 0.4), 0.16)
		wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		wisps.emission_sphere_radius = 0.25
		wisps.direction = Vector3(0, -1, 0)
		wisps.spread = 60.0
		wisps.initial_velocity_min = 0.1
		wisps.initial_velocity_max = 0.4
		wisps.orbit_velocity_min = 0.3
		wisps.orbit_velocity_max = 0.6
		wisps.emitting = false

	## lay the stream from the upper hand down into the jar's neck (call after moving hands)
	func lay_stream() -> void:
		var M = load(SELF)
		var a: Vector3 = to_local(high.to_global(Vector3(0.62, -0.32, 0.0)))
		var b: Vector3 = to_local(jar.to_global(Vector3(0, 0.62, 0)))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# two strands twisting round each other, and a thin core
		# three wisps corkscrewing round each other, wide where they leave his fingers and
		# drawn tight into the neck, and a thin core
		for s in 4:
			var pts := []
			var rr := []
			for i in 33:
				var t := float(i) / 32.0
				var ang := t * TAU * 2.6 + s * TAU / 3.0 + sin(t * 7.0 + s) * 0.3
				var r := (0.17 * pow(1.0 - t, 1.3) + 0.02) * (1.0 if s < 3 else 0.0)
				var p := a.lerp(b, t) + Vector3(cos(ang) * r, 0, sin(ang) * r)
				pts.append(p)
				rr.append((0.038 - 0.018 * t) * (1.0 if s < 3 else 1.2) * (0.6 + 0.4 * sin(t * PI + 0.3)))
			M.ttube_into(st, pts, rr, 8)
		stream.mesh = M.commit(st)

	## one clawed hand, palm up, wrist at the origin, fingers along +X, thumb toward +Z.
	## `curl` 0 open .. 1 cupped round something.
	func _hand(curl: float) -> ArrayMesh:
		var M = load(SELF)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var SK := Color(0, 0, 0)
		var CL := Color(0, 1, 0)
		M._col(st, SK)
		# forearm and wrist, up into the gauntlet
		M.ttube_into(st, [Vector3(-1.9, -0.05, 0), Vector3(-1.0, -0.02, 0), Vector3(-0.2, 0.0, 0), Vector3(0.05, 0.0, 0)], [0.5, 0.44, 0.34, 0.33], 16)
		# palm: a broad pad, thicker at the heel
		M.ellipsoid_into(st, Transform3D(Basis.IDENTITY, Vector3(0.45, -0.02, 0.0)), Vector3(0.55, 0.2, 0.46), 16, 10)
		M.ellipsoid_into(st, Transform3D(Basis.IDENTITY, Vector3(0.2, 0.06, 0.24)), Vector3(0.3, 0.16, 0.2), 12, 8)   # the thumb's heel
		# the gauntlet: an iron cuff with ridges and a gem
		M._col(st, Color(1, 0, 0))
		for x in [-1.25, -0.85, -0.45]:
			M.lathe_y_into(st, [Vector2(-0.12, 0.0), Vector2(-0.12, 0.5), Vector2(-0.06, 0.56), Vector2(0.06, 0.56), Vector2(0.12, 0.5), Vector2(0.12, 0.0)], Vector3(x, -0.03, 0), 18, Basis(Vector3(0, 0, 1), -PI * 0.5))
		M.ttube_into(st, [Vector3(-1.4, 0.0, 0), Vector3(-0.3, 0.0, 0)], [0.47, 0.4], 18)
		for k in 6:
			var a := TAU * float(k) / 6.0 + 0.5
			M.ttube_into(st, [Vector3(-1.0, cos(a) * 0.46, sin(a) * 0.46), Vector3(-0.75, cos(a) * 0.52, sin(a) * 0.52), Vector3(-0.55, cos(a) * 0.62, sin(a) * 0.62)], [0.07, 0.05, 0.0], 6)
		M._col(st, Color(0, 0, 1))
		M.ellipsoid_into(st, Transform3D(Basis.IDENTITY, Vector3(-0.85, -0.5, 0.0)), Vector3(0.14, 0.1, 0.14), 10, 6)
		M._col(st, SK)
		# four fingers: three joints each, knuckle pads, a long hooked claw
		var bases := [Vector3(0.92, 0.0, -0.33), Vector3(0.98, 0.02, -0.11), Vector3(0.96, 0.02, 0.12), Vector3(0.86, 0.0, 0.33)]
		var lens := [[0.36, 0.28, 0.22], [0.42, 0.32, 0.25], [0.4, 0.3, 0.24], [0.32, 0.25, 0.2]]
		var spread := [-0.22, -0.07, 0.07, 0.2]
		for f in 4:
			var p: Vector3 = bases[f]
			var dirv := Vector3(cos(spread[f]), 0, sin(spread[f]))
			var bend := 0.0
			var pts := [p]
			var rr := [0.13]
			for s in 3:
				bend += (0.25 + 0.5 * curl) * (0.8 + 0.2 * s)
				var dd := (dirv * cos(bend) + Vector3(0, sin(bend), 0)).normalized()
				p = p + dd * float(lens[f][s])
				pts.append(p)
				rr.append(0.12 - 0.02 * s)
				M.ellipsoid_into(st, Transform3D(Basis.IDENTITY, pts[s]), Vector3(0.14, 0.14, 0.14) * (1.0 - 0.12 * s), 10, 6)
			M.ttube_into(st, pts, rr, 12)
			# a knobbly plate over each knuckle
			M.ellipsoid_into(st, Transform3D(Basis.IDENTITY, pts[1] + Vector3(0, -0.08, 0)), Vector3(0.1, 0.06, 0.09), 8, 5)
			# the claw: long, glossy black, hooking on along the bend
			M._col(st, CL)
			var cd := (dirv * cos(bend + 0.35) + Vector3(0, sin(bend + 0.35), 0)).normalized()
			var cd2 := (dirv * cos(bend + 0.9) + Vector3(0, sin(bend + 0.9), 0)).normalized()
			var c0: Vector3 = pts[3]
			var c1 := c0 + cd * 0.16
			var c2 := c1 + cd2 * 0.14
			M.ttube_into(st, [c0, c0.lerp(c1, 0.5), c1, c1.lerp(c2, 0.5), c2], [0.095, 0.085, 0.065, 0.035, 0.0], 10)
			M._col(st, SK)
		# the thumb
		var tp := Vector3(0.3, 0.05, 0.42)
		var td := Vector3(0.55, 0.15, 0.75).normalized()
		var tpts := [tp]
		var tb := 0.0
		for s in 2:
			tb += 0.3 + 0.45 * curl
			var dd := (td * cos(tb) + Vector3(-0.4, sin(tb), 0) * 0.8).normalized()
			tp = tp + dd * (0.32 - 0.06 * s)
			tpts.append(tp)
			M.ellipsoid_into(st, Transform3D(Basis.IDENTITY, tpts[s]), Vector3(0.15, 0.15, 0.15), 10, 6)
		M.ttube_into(st, tpts, [0.15, 0.13, 0.11], 12)
		M._col(st, CL)
		var t0: Vector3 = tpts[2]
		var tdir: Vector3 = (tpts[2] - tpts[1]).normalized()
		var t1 := t0 + (tdir + Vector3(0, 0.6, 0)).normalized() * 0.15
		var t2 := t1 + (tdir + Vector3(0, 1.4, -0.3)).normalized() * 0.13
		M.ttube_into(st, [t0, t1, t1.lerp(t2, 0.5), t2], [0.1, 0.07, 0.035, 0.0], 10)
		return M.commit(st)

## The little jar (straight glass, a neck and a stopper, like the Hunter's jar in shot 17): the
## gloom fills it from the bottom (fill), the stopper presses home (seal), a purple pulse.
class GloomJar extends Node3D:
	var glass: MeshInstance3D
	var gloom: MeshInstance3D
	var gloom_m: ShaderMaterial
	var stopper: Node3D
	var pulse: MeshInstance3D
	var fill := 0.0:
		set(v):
			fill = v
			if gloom_m:
				gloom_m.set_shader_parameter("fill", v)
	var seal := 0.0:     # 0 the stopper held above .. 1 pressed into the neck
		set(v):
			seal = v
			if stopper:
				stopper.position = Vector3(0, lerpf(1.9, 0.66, v), 0)
				stopper.visible = v > 0.001

	func build() -> void:
		var M = load(SELF)
		# the glass: a straight jar with a rounded shoulder, a short neck and a lip
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prof := [Vector2(0.0, 0.0), Vector2(0.0, 0.21), Vector2(0.015, 0.24), Vector2(0.05, 0.25), Vector2(0.48, 0.25),
			Vector2(0.55, 0.23), Vector2(0.6, 0.17), Vector2(0.63, 0.15), Vector2(0.7, 0.15), Vector2(0.72, 0.18), Vector2(0.75, 0.18), Vector2(0.76, 0.15)]
		M.lathe_y_into(st, prof, Vector3.ZERO, 28)
		var gm := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
uniform vec3 tint : source_color = vec3(0.82, 0.84, 0.9);
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = tint * 0.25;
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	METALLIC = 0.0;
	// a cool rim on the glass and a vertical highlight strip
	float strip = smoothstep(0.03, 0.0, abs(NORMAL.x + 0.55)) * 0.6;
	EMISSION = vec3(0.55, 0.55, 0.6) * (f * 0.7 + strip * 0.4);
	ALPHA = clamp(0.12 + f * 0.75 + strip, 0.0, 0.95);
}
"""
		gm.shader = sh
		gm.render_priority = 3
		glass = M.mi(self, M.commit(st), gm)
		# the gloom inside, a little smaller than the glass
		var gs := SurfaceTool.new()
		gs.begin(Mesh.PRIMITIVE_TRIANGLES)
		M.lathe_y_into(gs, [Vector2(0.02, 0.0), Vector2(0.02, 0.215), Vector2(0.47, 0.22), Vector2(0.54, 0.2), Vector2(0.59, 0.14), Vector2(0.66, 0.125), Vector2(0.66, 0.0)], Vector3.ZERO, 24)
		gloom_m = ShaderMaterial.new()
		gloom_m.shader = SWIRL
		gloom_m.set_shader_parameter("noise", Props.noise())
		gloom_m.set_shader_parameter("y0", 0.03)
		gloom_m.set_shader_parameter("y1", 0.64)
		gloom_m.set_shader_parameter("fill", 0.0)
		gloom_m.render_priority = 1
		gloom = M.mi(self, M.commit(gs), gloom_m)
		# the stopper: a tapered plug with a cap and a ring
		stopper = Node3D.new()
		add_child(stopper)
		var ss := SurfaceTool.new()
		ss.begin(Mesh.PRIMITIVE_TRIANGLES)
		M.lathe_y_into(ss, [Vector2(-0.08, 0.0), Vector2(-0.08, 0.12), Vector2(0.04, 0.14), Vector2(0.06, 0.19), Vector2(0.14, 0.19), Vector2(0.16, 0.16), Vector2(0.2, 0.0)], Vector3.ZERO, 18)
		M.lathe_y_into(ss, [Vector2(0.2, 0.0), Vector2(0.2, 0.05), Vector2(0.27, 0.04), Vector2(0.28, 0.0)], Vector3.ZERO, 12)
		var sm = M.rock_mat(Color(0.2, 0.2, 0.21), Color(0.3, 0.3, 0.31), 6.0)
		sm.set_shader_parameter("strata", 0.0)
		sm.set_shader_parameter("gloss", 0.35)
		M.mi(stopper, M.commit(ss), sm)
		seal = 0.0
		# the seal's pulse: a purple ring that flashes out round the neck
		pulse = Props.halo(self, Vector3(0, 0.66, 0), 1.1, Color(0.7, 0.3, 1.0), 0.0, 1.0)

	func pulse_now() -> void:
		var m := pulse.material_override as ShaderMaterial
		var t := pulse.create_tween()
		t.tween_method(func(v: float): m.set_shader_parameter("energy", v), 2.6, 0.0, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

# ================================================================== the shots

## the Gloom on (the bedroom's and deep space's lights off, the Gloom's dark grey air) or off
## (everything back as it was). `st` is the film's style (style_v5.gd).
static func world_on(st, on: bool) -> void:
	var g = st.gloom
	if g == null:
		return
	var arena = st.arena
	var env: Environment = arena.env
	if on:
		if not g.has_meta("env"):
			g.set_meta("env", {"fog": env.fog_enabled, "fog_c": env.fog_light_color, "fog_e": env.fog_light_energy, "fog_d": env.fog_density,
				"fog_sky": env.fog_sky_affect, "amb_c": env.ambient_light_color, "amb_e": env.ambient_light_energy, "exp": env.tonemap_exposure,
				"sat": env.adjustment_saturation, "sun": arena.sun.visible, "fill": arena.fill.visible if arena.fill else false})
		if st.space:
			st.space.visible = false
			st.cockpit.visible = false
		arena.sun.visible = false
		if arena.fill:
			arena.fill.visible = false
		env.fog_enabled = true
		env.fog_light_color = Color(0.14, 0.14, 0.15)
		env.fog_light_energy = 1.0
		env.fog_density = 0.0055
		env.fog_sky_affect = 0.0
		env.ambient_light_color = Color(0.42, 0.42, 0.46)
		env.ambient_light_energy = 0.55
		env.tonemap_exposure = 1.0
		env.adjustment_saturation = 1.0
		g.visible = true
	else:
		g.visible = false
		if g.has_meta("env"):
			var e: Dictionary = g.get_meta("env")
			env.fog_enabled = e.fog
			env.fog_light_color = e.fog_c
			env.fog_light_energy = e.fog_e
			env.fog_density = e.fog_d
			env.fog_sky_affect = e.fog_sky
			env.ambient_light_color = e.amb_c
			env.ambient_light_energy = e.amb_e
			env.tonemap_exposure = e.exp
			env.adjustment_saturation = e.sat
			arena.sun.visible = e.sun
			if arena.fill:
				arena.fill.visible = e.fill
			g.remove_meta("env")

## v5 shots 1 to 3, "Act 0 in the Gloom", for style_v5.gd's list. Every move is slow; the
## villain gets real silence and a held beat; nothing on screen is narrated.
static func shots(st) -> Array:
	var S := []
	var p = st.p
	var g = st.gloom
	if g == null:
		return S
	var gz = g.giant
	var hd = g.hands
	var jar = hd.jar
	var at := func(v: Vector3) -> Vector3: return g.to_global(v)
	var M = load(SELF)

	var reset := func():
		st.kill_tweens()
		M.world_on(st, true)
		gz.look = 0.0
		gz.arms = 0.0
		gz.eye = 0.0
		gz.shade = 0.0
		gz.breathe = 1.0
		gz.hide_fists(Vector3.ZERO, Vector3.ZERO, 0.0)
		g.eye_light = 0.0
		g.forge_glow = 1.0
		hd.visible = false
		hd.wisps.emitting = false
		jar.fill = 0.0
		jar.seal = 0.0
		g.sky_m.set_shader_parameter("crack_open", 1.0)
		g.sky_m.set_shader_parameter("dim", 1.0)

	# 1. Black, then fade up on the Gloom. No colour at all. Upside-down black mountains, dead
	#    grey stars. On top of Mount Gloom, one red glow: the Gloom Forge. Grey toys sit around
	#    it, perfectly still. Nobody plays. (The music box played backwards, a deep low choir.)
	S.append({"n": 1, "in": {"kind": "dip", "dur": 1.2, "open": 3.2},
		"setup": func():
			reset.call()
			gz.shade = 0.85      # a black shape on his throne; he isn't shown yet
			p.music_stop(0.05)
			p.music(MUSIC, 2.5, 0.95),
		"cam": {"from": {"pos": at.call(Vector3(-44, -16, 78)), "look": at.call(Vector3(-4, 1, -4)), "fov": 42.0},
			"to": {"pos": at.call(Vector3(-36, 2.5, 60)), "look": at.call(Vector3(-2, 3, -6)), "fov": 36.0},
			"move": 6.4, "ease": "inout"},
		"ev": [
			# down among the frozen toys, the forge's red light on their faces
			[5.6, func():
				# low at the edge of the ring, at a toy's height, easing in among the still toys,
				# the forge's mouth burning behind them
				p.recam({"from": {"pos": at.call(Vector3(-11.2, 0.75, 9.4)), "look": at.call(Vector3(-9.2, 1.0, 1.8)), "fov": 42.0},
					"to": {"pos": at.call(Vector3(-10.2, 0.85, 8.0)), "look": at.call(Vector3(-8.8, 1.3, 1.0)), "fov": 40.0},
					"move": 4.4, "ease": "inout"}, "dip", 0.9), "fx"],
		], "len": 10.6, "tap_after": 4.0})

	# 2. Slow push up to the throne beside the forge. Czernobog, huge, wings folded, looks up
	#    through a crack in the sky. Far, far away, a tiny gold light twinkles: the Forge Star.
	#    CZERNOBOG: "A star... where toys still play."
	S.append({"n": 2, "in": {"kind": "dip", "dur": 1.0},
		"setup": func():
			reset.call()
			gz.shade = 0.0
			gz.look = 0.0
			p.music_level(0.75, 1.5),
		"cam": {"from": {"pos": at.call(Vector3(-3.0, 1.3, 14.0)), "look": at.call(Vector3(5.6, 8.5, -4.0)), "fov": 46.0},
			"to": {"pos": at.call(Vector3(1.4, 3.2, 7.4)), "look": at.call(Vector3(5.4, 12.6, -4.0)), "fov": 40.0},
			"move": 5.2, "ease": "inout"},
		"ev": [
			[0.6, func():
				st.tw(gz).tween_property(gz, "eye", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
				p.sfx_file("res://audio/moves/czernobog-huff.mp3", 0.55, 0.45)],
			[1.6, func():
				st.tw(gz).tween_property(gz, "look", 1.0, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				p.sfx_file("res://audio/moves/czernobog-wings.mp3", 0.5, 0.35)],
			# down low before him, the camera tilts up past his lifted face to the sky: the
			# crack, and far, far away in it, the tiny gold star
			[4.6, func():
				p.recam({"to": {"pos": at.call(Vector3(3.0, 1.5, 3.6)), "look": func(): return gz.head_point() + Vector3(0.4, 7.4, -1.3), "fov": 56.0},
					"move": 4.0, "ease": "inout"}, "glide")],
		],
		"line_at": 6.4, "hold": 2.2})

	# 3. Close on his hand. He fills a little jar with swirling purple gloom and seals it. His
	#    eyes flare. CZERNOBOG: "Its light keeps me out. So my hunter will open the door."
	var hold_hands := func():
		# his arms up, the detailed hands where his model's fists are (the fists cut away): the
		# jar stands in his cupped right palm before his chest, the other hand hangs over it,
		# palm down, the gloom pouring from between its fingers
		var lf: Vector3 = gz.fist_point("arm_back")
		var hf: Vector3 = gz.fist_point("arm_front")
		gz.hide_fists(lf, hf, 1.3)
		var fwd: Vector3 = gz.global_basis.x.normalized()
		var side: Vector3 = gz.global_basis.z.normalized()
		var up := Vector3.UP
		var jar_at: Vector3 = lf.lerp(hf, 0.5) + fwd * 1.1 + Vector3(0, -0.5, 0)
		hd.global_position = Vector3.ZERO
		hd.global_basis = Basis.IDENTITY
		# the hand's own frame: fingers along +X (away from him), palm up +Y, thumb +Z
		var hb := Basis(fwd, up, fwd.cross(up).normalized())
		if hb.determinant() < 0.0:
			hb = Basis(fwd, up, -fwd.cross(up).normalized())
		var lowb := hb * Basis(Vector3(1, 0, 0), 0.12) * Basis(Vector3(0, 0, 1), 0.1)
		hd.low.global_transform = Transform3D(lowb, jar_at - lowb * Vector3(0.62, 0.2, 0.0))
		var highb := hb * Basis(Vector3(0, 1, 0), 0.5) * Basis(Vector3(0, 0, 1), -0.18)
		# (high over the jar, above the frame: only the gloom pouring from it shows)
		hd.high.global_transform = Transform3D(highb, jar_at + Vector3(0, 2.5, 0) - highb * Vector3(0.62, 0.0, 0.0) + side * 0.15)
		hd.lay_stream()
	S.append({"n": 3, "in": {"kind": "dip", "dur": 0.9},
		"setup": func():
			reset.call()
			gz.look = 0.15
			gz.arms = 1.0
			gz.eye = 1.0
			gz.shade = 0.65      # his body falls back into the dark behind the hand
			g.sky_m.set_shader_parameter("dim", 0.4)
			gz._pose()
			hold_hands.call()
			hd.visible = true
			hd.stream_m.set_shader_parameter("flow", 0.0)
			hd.stream_m.set_shader_parameter("tail", 0.0)
			hd.wisps.global_position = jar.global_position + Vector3(0, 0.5, 0)
			p.music_level(0.6, 1.0),
		# from the little finger's side, a touch above: the jar standing centred in his
		# cupped palm, the claws curling up round it, the gloom spiralling down from above
		"cam": {"from": {"pos": func(): return jar.global_position + gz.global_basis.x.normalized() * 0.35 - gz.global_basis.z.normalized() * 3.2 + Vector3(0, 0.8, 0), "look": func(): return jar.global_position + Vector3(0, 0.45, 0), "fov": 34.0},
			"to": {"pos": func(): return jar.global_position + gz.global_basis.x.normalized() * 0.25 - gz.global_basis.z.normalized() * 2.7 + Vector3(0, 0.66, 0), "look": func(): return jar.global_position + Vector3(0, 0.42, 0), "fov": 33.0},
			"move": 5.4, "ease": "inout"},
		"ev": [
			# the gloom pours from between his fingers and swirls into the jar
			[0.4, func():
				var t: Tween = st.tw(hd)
				t.tween_method(func(v: float): hd.stream_m.set_shader_parameter("flow", v), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
				st.tw(jar).tween_property(jar, "fill", 1.0, 3.6).set_delay(0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				hd.wisps.emitting = true
				p.sfx_file("res://audio/moves/potion-storm.mp3", 0.6, 0.45)],
			[4.3, func():
				st.tw(hd).tween_method(func(v: float): hd.stream_m.set_shader_parameter("tail", v), 0.0, 1.0, 0.7)
				hd.wisps.emitting = false],
		],
		"ev_line": [
			# "So my hunter..." the stopper goes home
			[2.3, func():
				st.tw(jar).tween_property(jar, "seal", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)],
			[2.8, func():
				jar.pulse_now()
				p.sfx_file("res://audio/sfx/block.mp3", 0.5, 0.6)
				st.tw(gz).tween_property(gz, "shade", 0.0, 1.4)
				st.tw(g).tween_method(func(v: float): g.sky_m.set_shader_parameter("dim", v), 0.4, 1.0, 1.4)
				# up from the jar to his face
				p.recam({"to": {"pos": func(): return gz.eye_point() + gz.global_basis.x.normalized() * 9.0 + gz.global_basis.z.normalized() * 2.2 + Vector3(0, -1.5, 0), "look": func(): return gz.eye_point() + Vector3(0, -1.0, 0), "fov": 32.0},
					# out past his little finger first, so the rise never cuts through his arm
					"via": {"pos": func(): return jar.global_position + gz.global_basis.x.normalized() * 7.0 - gz.global_basis.z.normalized() * 1.5 + Vector3(0, 3.0, 0)},
					"move": 2.0, "ease": "inout"}, "glide")],
			# "... open the door." His eyes flare.
			[4.7, func():
				st.tw(gz).tween_property(gz, "eye", 1.7, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				st.tw(g).tween_property(g, "eye_light", 0.9, 0.35)
				p.sfx_file("res://audio/moves/czernobog-swoop.mp3", 0.6, 0.55)
				p.shake(0.15)],
		],
		"line_at": 2.4, "hold": 1.8})
	return S
