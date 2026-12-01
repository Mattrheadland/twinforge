## The 3D party board: baked islands and props, sea, sky, light, and the moving parts
## (train, flags, lighthouse, boats, lily pads, gates, fireflies, clouds).
## Static art comes from board/baked/ (tools/bake.gd), so this stays light on the phone.
class_name BoardWorld
extends Node3D

const SKIES := [
	# top, horizon, sun colour, light energy, ambient, night
	{"top": Color("#4F94F0"), "hor": Color("#FFE6C4"), "sun": Color("#FFE9C2"), "e": 1.05, "amb": Color("#BFD4F0"), "night": 0.0},
	{"top": Color("#3E86F0"), "hor": Color("#D6EEFF"), "sun": Color("#FFF2D6"), "e": 1.1, "amb": Color("#B8D2F2"), "night": 0.0},
	{"top": Color("#2C9CF4"), "hor": Color("#C4F2FF"), "sun": Color("#FFF4DA"), "e": 1.1, "amb": Color("#BFE4F2"), "night": 0.0},
	{"top": Color("#5E7C8A"), "hor": Color("#E2D2A2"), "sun": Color("#FFD48A"), "e": 1.0, "amb": Color("#A8B494"), "night": 0.25},
	{"top": Color("#120E2E"), "hor": Color("#5A3478"), "sun": Color("#B8B4FF"), "e": 0.55, "amb": Color("#6A5A9E"), "night": 1.0},
]

var board: Dictionary
var shore: Image
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var water_mat: ShaderMaterial
var cloud_mat: ShaderMaterial
var sky_dome: MeshInstance3D
var gates := {}        # lock name -> {node, kind, open}
var lily_nodes: Array = []
var train_cars: Array = []
var train_curve: Curve3D
var train_t := 0.0
var train_speed := 2.2
var beam: Node3D
var boats: Array = []
var fish: Node3D
var fish_t := 0.0
var cam_x := 0.0
var cam_y := 0.0
var far_fx: Array = []  # [particles, world x, on-screen notifier] for the drifting effects (see _rest_far_fx)
var rig: Node          # option B light rig (null in the locked look)
var _sky_w := -1.0     # world blend the sky, sea and light were last set for

func setup(b: Dictionary) -> void:
	board = b
	shore = (load("res://board/baked/shore.png") as Texture2D).get_image()
	_environment()
	_sea()
	_sky()
	var glow := ShaderMaterial.new()
	glow.shader = load("res://board/glow_vc.gdshader")
	for wi in BoardData.WORLD_DEFS.size():
		var t: Mesh = load("res://board/baked/terrain_%d.res" % wi)
		if t:
			Art.mesh_instance(t, Look.ground(wi), self)
		PropTiles.attach(wi, Look.prop_mat(), self)
		Look.add_scatter(wi, self)
		var g := Art.mesh_instance(Look.indexed(load("res://board/baked/glow_%d.res" % wi)), glow, self, Vector3.ZERO, false)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clouds()
	_train()
	_flags()
	_gates()
	_lighthouse()
	_boats_and_fish()
	_particles()
	MapFx.attach(self, board)
	for c in get_children():
		if c is MultiMeshInstance3D:
			scatter.append(c)
	_merge_scatter()
	for c in get_children():
		if c is CPUParticles3D:
			var p := c as CPUParticles3D
			var seen := VisibleOnScreenNotifier3D.new()
			seen.aabb = p.visibility_aabb
			p.add_child(seen)
			far_fx.append([p, p.global_position.x, seen])

## Ground height from the baked shore map (cheap; good to a couple of centimetres).
func ground(x: float, z: float) -> float:
	var u := (x - Terrain.X0) / Terrain.CELL
	var v := (z - Terrain.Z0) / Terrain.CELL
	if u < 0 or v < 0 or u >= shore.get_width() - 1 or v >= shore.get_height() - 1:
		return -3.2
	var i := int(u)
	var j := int(v)
	var fu := u - i
	var fv := v - j
	var a := lerpf(shore.get_pixel(i, j).r, shore.get_pixel(i + 1, j).r, fu)
	var c := lerpf(shore.get_pixel(i, j + 1).r, shore.get_pixel(i + 1, j + 1).r, fu)
	return lerpf(a, c, fv) * 4.2 - 3.2

# ------------------------------------------------------------------ light and air

func _environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#9CC8F4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = SKIES[0].amb
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	env.fog_enabled = true
	env.fog_light_color = SKIES[0].hor
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.0
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = SKIES[0].sun
	sun.light_energy = SKIES[0].e
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 42.0
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	# soft fill from the other side so shadowed faces keep their colour
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 140, 0)
	fill.light_color = Color("#B8C8FF")
	fill.light_energy = 0.28
	add_child(fill)
	# option B light and post rig (graphics thread); does nothing in option A. It is a
	# child node, so its per-frame blend runs after this script's and wins in B.
	rig = LightRig.attach(self, env, sun, fill, func(): return clampf((cam_x + 4.0) / BoardData.WORLD_GAP, 0.0, 4.0))

func _sky() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://board/sky.gdshader")
	var sm := SphereMesh.new()
	sm.radius = 240.0 * BoardData.LAYOUT
	sm.height = 480.0 * BoardData.LAYOUT
	sm.radial_segments = 24
	sm.rings = 12
	sky_dome = Art.mesh_instance(sm, sky_mat, self, Vector3.ZERO, false)
	sky_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky_dome.extra_cull_margin = 1000.0

func _sea() -> void:
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://board/water.gdshader")
	water_mat.set_shader_parameter("shore", load("res://board/baked/shore.png"))
	water_mat.set_shader_parameter("ripple_n", load("res://board/assets/tex/water_n.png"))
	water_mat.set_shader_parameter("foam_m", load("res://board/assets/tex/water_m.png"))
	var pm := PlaneMesh.new()
	pm.size = Vector2(320, 140) * BoardData.LAYOUT
	pm.subdivide_width = 208
	pm.subdivide_depth = 73
	water_mat.set_shader_parameter("rect", Vector4(Terrain.X0, Terrain.Z0, Terrain.X1 - Terrain.X0, Terrain.Z1 - Terrain.Z0))
	water_mat.set_shader_parameter("world_gap", BoardData.WORLD_GAP)
	var w := Art.mesh_instance(pm, water_mat, self, Vector3(70 * BoardData.LAYOUT, Terrain.WATER, 0), false)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _clouds() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 99
	for k in 29:
		var cx := (-40.0 + k * 10.5 / BoardData.LAYOUT + rnd.randf_range(-3, 3)) * BoardData.LAYOUT
		var cz := (rnd.randf_range(-48, -24) if k % 3 != 0 else rnd.randf_range(26, 40)) * BoardData.LAYOUT
		var cy := rnd.randf_range(13, 20)
		var speed := rnd.randf()
		var tmp := SurfaceTool.new()
		tmp.begin(Mesh.PRIMITIVE_TRIANGLES)
		var s := rnd.randf_range(1.6, 3.0)
		for b in 5:
			var off := Vector3(rnd.randf_range(-2.2, 2.2), rnd.randf_range(0, 1.0), rnd.randf_range(-1.0, 1.0)) * s
			var r := rnd.randf_range(1.0, 1.7) * s
			Art.add_ball(tmp, Vector3(cx, cy, cz) + off, Vector3(r, r * 0.7, r), Color.WHITE, 8, 5)
		var arr := tmp.commit_to_arrays()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in verts.size():
			st.set_uv(Vector2(cx, speed))
			st.set_normal(norms[i])
			st.add_vertex(verts[i])
	st.index()
	cloud_mat = ShaderMaterial.new()
	cloud_mat.shader = load("res://board/cloud.gdshader")
	var m := Art.mesh_instance(st.commit(), cloud_mat, self, Vector3.ZERO, false)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 400.0

# ------------------------------------------------------------------ moving parts

## Bedroom: a toy train loops on a trestle behind the block towers.
func _train() -> void:
	var o: Vector3 = BoardData.WORLD_DEFS[0].origin
	train_curve = Curve3D.new()
	train_curve.bake_interval = 0.1
	var n := roundi(48 * BoardData.LAYOUT)
	var pts: Array = []
	for k in n:
		var a := TAU * k / n
		var x := o.x + (2.0 + cos(a) * 11.0) * BoardData.LAYOUT
		var z := (-10.6 + sin(a) * 2.3) * BoardData.LAYOUT
		var y := maxf(ground(x, z), Terrain.WATER + 0.35) + 0.22
		pts.append(Vector3(x, y, z))
	# smooth the heights so the train glides
	for _it in 3:
		var sm: Array = []
		for k in n:
			sm.append(Vector3(pts[k].x, (pts[(k - 1 + n) % n].y + pts[k].y * 2.0 + pts[(k + 1) % n].y) / 4.0, pts[k].z))
		pts = sm
	for k in n + 1:
		train_curve.add_point(pts[k % n])
	# track: rails, ties, trestle legs
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := train_curve.get_baked_length()
	var d := 0.0
	while d < length:
		var p := train_curve.sample_baked(d, true)
		var q := train_curve.sample_baked(fmod(d + 0.2, length), true)
		var fwd := (q - p).normalized()
		var side := fwd.cross(Vector3.UP).normalized()
		var basis := Basis(side, Vector3.UP, fwd)
		Art.add_bevel_box(st, p - Vector3(0, 0.06, 0), Vector3(1.15, 0.07, 0.18), 0.02, Color("#9A6A3E"), Color(0, 0, 0, 0), basis)
		if int(d / 0.35) % 6 == 0:
			var g := ground(p.x, p.z)
			var top := p.y - 0.1
			var bot := maxf(g, Terrain.WATER - 1.0)
			if top - bot > 0.15:
				for sx in [-0.5, 0.5]:
					var lp: Vector3 = p + side * sx
					Art.add_prism(st, Vector3(lp.x, bot, lp.z), 0.06, 0.06, top - bot, 6, Color("#E8473A"))
		d += 0.35
	# rails as thin strips
	var steps := int(length / 0.2)
	for k in steps:
		var a := train_curve.sample_baked(k * 0.2, true)
		var b := train_curve.sample_baked(minf((k + 1) * 0.2, length), true)
		var side := (b - a).normalized().cross(Vector3.UP).normalized()
		for sx in [-0.36, 0.36]:
			var o1: Vector3 = side * sx
			Art.add_bevel_box(st, (a + b) * 0.5 + o1, Vector3(0.06, 0.06, (b - a).length() + 0.02), 0.0, Color("#C8CCD8"), Color(0, 0, 0, 0), Basis(side, Vector3.UP, (b - a).normalized()))
	st.index() # shared corners shaded once (same pixels, a third of the vertex work)
	Art.mesh_instance(st.commit(), Art.vmat(0.5, 0.25), self)
	# engine and two cars
	var cols := [Color("#E8473A"), Color("#3E7FE0"), Color("#F3C21E"), Color("#3DBA5A"), Color("#8E54D8")]
	for c in 5:
		var cst := SurfaceTool.new()
		cst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var col: Color = cols[c]
		Art.add_bevel_box(cst, Vector3(0, 0.32, 0), Vector3(0.62, 0.3, 1.0), 0.06, col.darkened(0.2))
		if c == 0:
			Art.add_prism(cst, Vector3(0, 0.62, 0.42), 0.26, 0.26, 0.8, 12, col, Color(0, 0, 0, 0), 0.0, Basis(Vector3.RIGHT, -PI / 2))
			Art.add_bevel_box(cst, Vector3(0, 0.8, -0.28), Vector3(0.6, 0.6, 0.45), 0.06, col, Color("#FFF6E0"))
			Art.add_prism(cst, Vector3(0, 0.8, 0.62), 0.09, 0.14, 0.4, 8, Color("#2E2E38"))
			Art.add_bevel_box(cst, Vector3(0, 1.12, -0.28), Vector3(0.7, 0.08, 0.55), 0.03, Color("#2E2E38"))
		else:
			Art.add_bevel_box(cst, Vector3(0, 0.62, 0), Vector3(0.56, 0.3, 0.9), 0.05, col)
			for b in 2:
				Art.add_bevel_box(cst, Vector3(0.1 - 0.2 * b, 0.86, 0.15 - 0.3 * b), Vector3(0.3, 0.3, 0.3), 0.05, cols[(c + b + 1) % 5])
		for w in 4:
			var wp := Vector3(-0.34 if w % 2 == 0 else 0.34, 0.16, -0.3 if w < 2 else 0.3)
			Art.add_prism(cst, wp - Vector3(0.05 * sign(wp.x), 0, 0), 0.15, 0.15, 0.1, 10, Color("#2E2E38"), Color("#F3C21E"), 0.0, Basis(Vector3.FORWARD, PI / 2))
		var car := Art.mesh_instance(cst.commit(), Art.vmat(0.45, 0.3), self)
		car.scale = Vector3.ONE * 1.35
		train_cars.append(car)
	var smoke := CPUParticles3D.new()
	smoke.amount = 14
	smoke.lifetime = 1.6
	smoke.mesh = _ball_mesh(0.16, Color("#F4F1EA"))
	smoke.direction = Vector3.UP
	smoke.spread = 18.0
	smoke.initial_velocity_min = 0.8
	smoke.initial_velocity_max = 1.2
	smoke.gravity = Vector3(0, 0.2, 0)
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 1.6
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(0.4, 1.0))
	curve.add_point(Vector2(1, 0.0))
	smoke.scale_amount_curve = curve
	smoke.position = Vector3(0, 1.2, 0.62)
	train_cars[0].add_child(smoke)

func _ball_mesh(r: float, col: Color) -> Mesh:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 8
	sm.rings = 4
	sm.material = Art.cmat(col, 0.9)
	return sm

## Castle: pennants on every tower top.
func _flags() -> void:
	var o: Vector3 = BoardData.WORLD_DEFS[1].origin
	var tops := [[Vector2(1, -0.5), 5.6 + 1.25 * 1.6, Color("#F3C21E")], [Vector2(-7, -7), 3.4 + 0.9 * 1.6, Color("#3E7FE0")], [Vector2(9, -7), 3.4 + 0.9 * 1.6, Color("#3E7FE0")]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pole := SurfaceTool.new()
	pole.begin(Mesh.PRIMITIVE_TRIANGLES)
	var apex: Array = []
	for t in tops:
		var base := BoardData.at(o, t[0].x, 0, t[0].y)
		base.y = ground(base.x, base.z) + float(t[1]) - (0.4 if t[0].x == 1 else 0.0)
		apex.append(base)
		Art.add_prism(pole, base, 0.05, 0.035, 2.1, 6, Color("#4A3A2A"))
		Art.add_ball(pole, base + Vector3(0, 2.12, 0), Vector3(0.09, 0.09, 0.09), Color("#F3C21E"), 6, 3)
		# a big swallow-tail pennant: UV.x = distance from the pole
		_flag_strip(st, base + Vector3(0, 2.0, 0), Vector3.RIGHT, 1.9, 0.85, t[2], true)
	# bunting strung from each corner tower to the keep
	var cols := [Color("#E8473A"), Color("#F3C21E"), Color("#3E7FE0"), Color("#3DBA5A"), Color("#FFFFFF")]
	for side in [1, 2]:
		var a0: Vector3 = apex[side] + Vector3(0, 0.9, 0)
		var a1: Vector3 = apex[0] + Vector3(0, -0.9, 0)
		var n := roundi(12 * BoardData.LAYOUT)
		for k in n:
			var t0 := (k + 0.15) / float(n)
			var t1 := (k + 0.85) / float(n)
			var p0 := a0.lerp(a1, t0) - Vector3(0, sin(t0 * PI) * 0.9, 0)
			var p1 := a0.lerp(a1, t1) - Vector3(0, sin(t1 * PI) * 0.9, 0)
			var tip := (p0 + p1) * 0.5 - Vector3(0, 0.42, 0)
			var c: Color = cols[k % cols.size()]
			for v in [[p0, 0.0], [p1, 0.0], [tip, 1.0]]:
				st.set_color(c)
				st.set_uv(Vector2(v[1], 0))
				st.set_normal(Vector3.BACK)
				st.add_vertex(v[0])
		# the rope
		var prev := a0
		for k in range(1, 13):
			var t := k / 12.0
			var q := a0.lerp(a1, t) - Vector3(0, sin(t * PI) * 0.9, 0)
			Art.add_prism(pole, prev, 0.015, 0.015, prev.distance_to(q), 3, Color("#E8DCC0"), Color(0, 0, 0, 0), 0.0, _toward_basis(q - prev))
			prev = q
	# long royal banners hanging down the keep's front, hinged at the top
	var kb: Vector3 = apex[0] - Vector3(0, 1.25 * 1.6, 0)
	for sx in [-0.6, 0.6]:
		var top := kb + Vector3(sx, -0.55, 1.42)
		Art.add_prism(pole, top + Vector3(-0.4, 0, 0), 0.03, 0.03, 0.8, 4, Color("#4A3A2A"), Color(0, 0, 0, 0), 0.0, Basis(Vector3.FORWARD, -PI / 2))
		_hang_strip(st, top, 0.66, 2.1, Color("#C8303A") if sx < 0 else Color("#3E62C8"))
	Art.mesh_instance(pole.commit(), Art.vmat(0.8, 0.1), self)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://board/flag.gdshader")
	Art.mesh_instance(st.commit(), fm, self)

func _toward_basis(d: Vector3) -> Basis:
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y).normalized())

## A pennant in the XY plane from p along dir: n strips, UV.x = distance from the pole.
func _flag_strip(st: SurfaceTool, p0: Vector3, dir: Vector3, length: float, height: float, col: Color, swallow: bool) -> void:
	var n := 8
	for k in n:
		var u0 := float(k) / n
		var u1 := float(k + 1) / n
		var h0 := height * (1.0 - 0.45 * u0)
		var h1 := height * (1.0 - 0.45 * u1)
		var a := p0 + dir * u0 * length
		var b := p0 + dir * u1 * length
		var a2 := a - Vector3(0, h0, 0)
		var b2 := b - Vector3(0, h1, 0)
		var c := col if k % 2 == 0 else col.lightened(0.12)
		if swallow and k == n - 1:
			# notch: two points instead of a square end
			var m := (b + b2) * 0.5 - dir * length * 0.1
			for v in [[a, u0], [b, u1], [m, u1], [a, u0], [m, u1], [a2, u0], [a2, u0], [m, u1], [b2, u1]]:
				_fv(st, v[0], v[1], c)
		else:
			for v in [[a, u0], [b, u1], [b2, u1], [a, u0], [b2, u1], [a2, u0]]:
				_fv(st, v[0], v[1], c)
	# a gold stripe near the pole
	var s0 := p0 + dir * 0.08
	var s1 := p0 + dir * 0.22
	for v in [[s0, 0.04], [s1, 0.12], [s1 - Vector3(0, height * 0.97, 0), 0.12], [s0, 0.04], [s1 - Vector3(0, height * 0.97, 0), 0.12], [s0 - Vector3(0, height, 0), 0.04]]:
		_fv(st, v[0] + Vector3(0, 0, 0.004), v[1], Color("#F3D24A"))

## A banner hanging from a rod at top (centre), UV.x = distance from the rod, pointed hem.
func _hang_strip(st: SurfaceTool, top: Vector3, width: float, length: float, col: Color) -> void:
	var n := 8
	for k in n:
		var u0 := float(k) / n
		var u1 := float(k + 1) / n
		var y0 := -u0 * length
		var y1 := -u1 * length
		for sx in [-1.0, 1.0]:
			var w: float = width * 0.5 * sx
			var c := col if (sx < 0) == (k % 2 == 0) else col.darkened(0.1)
			var a := top + Vector3(0, y0, 0)
			var b := top + Vector3(0, y1 if k < n - 1 else y1 - 0.0, 0)
			var aw := top + Vector3(w, y0, 0)
			var bw := top + Vector3(w, y1 + (0.35 if k == n - 1 else 0.0), 0)
			for v in [[a, u0], [aw, u0], [bw, u1], [a, u0], [bw, u1], [b, u1]]:
				_fv(st, v[0], v[1], c)
	# gold crest in the middle
	var cc := top + Vector3(0, -length * 0.35, 0.01)
	for k in 8:
		var a0 := TAU * k / 8.0
		var a1 := TAU * (k + 1) / 8.0
		var u := 0.35
		_fv(st, cc, u, Color("#F3D24A"))
		_fv(st, cc + Vector3(cos(a0), sin(a0), 0) * width * 0.22, u, Color("#F3D24A"))
		_fv(st, cc + Vector3(cos(a1), sin(a1), 0) * width * 0.22, u, Color("#F3D24A"))

func _fv(st: SurfaceTool, p: Vector3, u: float, c: Color) -> void:
	st.set_color(c)
	st.set_uv(Vector2(u, 0))
	st.set_normal(Vector3.BACK)
	st.add_vertex(p)

## A visible barrier on each locked branch: castle portcullis, boathouse gate, sunken lily pads.
func _gates() -> void:
	for seg in board.segs:
		if seg.lock == "":
			continue
		var first: Dictionary = board.spaces[seg.ids[0]]
		var prev_id := -1
		for sp in board.spaces:
			if seg.ids[0] in sp.next:
				prev_id = sp.id
		if seg.lock == "lilies":
			_lilies(seg)
			continue
		var prev: Dictionary = board.spaces[prev_id]
		var mid: Vector3 = (prev.pos + first.pos) * 0.5
		mid.y = minf(prev.pos.y, first.pos.y) + 0.02
		var fwd: Vector3 = first.pos - prev.pos
		fwd.y = 0
		fwd = fwd.normalized()
		var side := fwd.cross(Vector3.UP).normalized()
		var root := Node3D.new()
		root.position = mid
		root.basis = Basis(side, Vector3.UP, fwd)
		add_child(root)
		var posts := SurfaceTool.new()
		posts.begin(Mesh.PRIMITIVE_TRIANGLES)
		var moving := SurfaceTool.new()
		moving.begin(Mesh.PRIMITIVE_TRIANGLES)
		if seg.lock == "drawbridge":
			for sx in [-1.2, 1.2]:
				Art.add_bevel_box(posts, Vector3(sx, 1.1, 0), Vector3(0.55, 2.2, 0.6), 0.06, Color("#A8A2AE"))
				Art.add_bevel_box(posts, Vector3(sx, 2.35, 0), Vector3(0.7, 0.3, 0.7), 0.05, Color("#B4AEB8"))
			Art.add_bevel_box(posts, Vector3(0, 2.4, 0), Vector3(2.4, 0.4, 0.5), 0.05, Color("#9A94A2"))
			for k in 5:
				Art.add_bevel_box(moving, Vector3(-0.8 + 0.4 * k, 1.0, 0), Vector3(0.08, 2.0, 0.08), 0.01, Color("#4A4A58"))
			for k in 4:
				Art.add_bevel_box(moving, Vector3(0, 0.25 + 0.5 * k, 0), Vector3(1.8, 0.07, 0.07), 0.01, Color("#4A4A58"))
			for k in 5:
				Art.add_prism(moving, Vector3(-0.8 + 0.4 * k, 0.02, 0), 0.06, 0.0, -0.18, 4, Color("#4A4A58"))
			# the lowered drawbridge deck in front of the gate, with iron straps
			for k in 7:
				var z := -0.25 - 0.26 * k
				Art.add_bevel_box(posts, Vector3(0, 0.05, z), Vector3(2.0, 0.08, 0.24), 0.02, Color("#9A6A3E").darkened(0.08 * (k % 2)))
			for sx2 in [-0.7, 0.7]:
				Art.add_bevel_box(posts, Vector3(sx2, 0.1, -1.03), Vector3(0.1, 0.03, 1.7), 0.01, Color("#4A4A58"))
			# chains from the gatehouse down to the deck's front corners
			for sx2 in [-1.0, 1.0]:
				var c0 := Vector3(sx2 * 0.95, 2.2, -0.2)
				var c1 := Vector3(sx2 * 0.95, 0.12, -1.85)
				for k in 11:
					var t := k / 10.0
					var cp := c0.lerp(c1, t) - Vector3(0, sin(t * PI) * 0.15, 0)
					Art.add_ball(posts, cp, Vector3(0.05, 0.07, 0.05) if k % 2 == 0 else Vector3(0.07, 0.05, 0.05), Color("#3E3E4A"), 5, 3)
			# winch wheels on the outside of the posts
			for sx2 in [-1.55, 1.55]:
				Art.add_prism(posts, Vector3(sx2, 1.5, 0), 0.32, 0.32, 0.08, 10, Color("#7A5534"), Color(0, 0, 0, 0), 0.0, Basis(Vector3.FORWARD, PI / 2))
				for k in 4:
					Art.add_bevel_box(posts, Vector3(sx2 + (0.04 if sx2 > 0 else -0.04), 1.5, 0), Vector3(0.04, 0.6, 0.06), 0.01, Color("#5A3E26"), Color(0, 0, 0, 0), Basis(Vector3.RIGHT, k * PI / 4))
		else: # key gate
			for sx in [-1.1, 1.1]:
				Art.add_prism(posts, Vector3(sx, 0, 0), 0.12, 0.1, 1.6, 6, Color("#7A5534"))
				Art.add_ball(posts, Vector3(sx, 1.65, 0), Vector3(0.15, 0.12, 0.15), Color("#F3C21E"), 6, 3)
			for k in 8:
				Art.add_bevel_box(moving, Vector3(0.18 + 0.25 * k, 0.65, 0), Vector3(0.18, 1.0, 0.06), 0.02, Color("#B88A56").darkened(0.06 * (k % 2)))
			for ry in [0.95, 0.4]:
				Art.add_bevel_box(moving, Vector3(1.05, ry, 0.03), Vector3(1.95, 0.12, 0.06), 0.02, Color("#9A6A3E"))
			# padlock on the latch side
			Art.add_bevel_box(moving, Vector3(1.95, 0.7, 0.1), Vector3(0.26, 0.22, 0.1), 0.03, Color("#F3C21E"))
			Art.add_prism(moving, Vector3(1.95, 0.8, 0.1), 0.08, 0.08, 0.14, 8, Color("#C8CCD8"))
		Art.mesh_instance(posts.commit(), Art.vmat(0.8, 0.2), root)
		var pivot := Node3D.new()
		root.add_child(pivot)
		if seg.lock != "drawbridge":
			pivot.position = Vector3(-1.05, 0, 0) # hinge on the left post
		Art.mesh_instance(moving.commit(), Art.vmat(0.5, 0.3), pivot)
		gates[seg.lock] = {"node": pivot, "kind": seg.lock, "open": false}

func _lilies(seg: Dictionary) -> void:
	var c: Curve3D = seg.curve
	var length := c.get_baked_length()
	var d := 0.0
	var space_pos: Array = []
	for id in seg.ids:
		space_pos.append(board.spaces[id].pos)
	# one big pad per space, small stepping pads in between
	var spots: Array = []
	for p in space_pos:
		spots.append([p, true])
	while d < length:
		var p := c.sample_baked(d, true)
		var near := false
		for q in space_pos:
			if p.distance_to(q) < 1.3:
				near = true
		if not near:
			spots.append([p, false])
		d += 0.9
	var i := 0
	for s in spots:
		var big: bool = s[1]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r := 1.15 if big else 0.45
		var n := 16
		for k in n:
			if k == 0:
				continue # the notch
			var a0 := TAU * k / n
			var a1 := TAU * (k + 1) / n if k < n - 1 else TAU
			var g := Color("#5FB04A").lerp(Color("#3E8E3C"), float(k % 3) / 3.0)
			Art.tri(st, Vector3(0, 0.05, 0), Vector3(cos(a0) * r, 0, sin(a0) * r), Vector3(cos(a1) * r, 0, sin(a1) * r), g)
			Art.tri(st, Vector3(cos(a0) * r, 0, sin(a0) * r), Vector3(cos(a0) * r, -0.12, sin(a0) * r), Vector3(cos(a1) * r, 0, sin(a1) * r), g.darkened(0.3))
		if big:
			var sp_type := ""
			for id in seg.ids:
				if board.spaces[id].pos.distance_to(s[0]) < 0.01:
					sp_type = board.spaces[id].type
			var gl := SurfaceTool.new()
			gl.begin(Mesh.PRIMITIVE_TRIANGLES)
			Dress.disc(st, gl, Vector3(0, 0.25, 0), sp_type)
		else:
			# a little flower on some stepping pads
			if i % 3 == 0:
				for k in 5:
					var a := TAU * k / 5.0
					Art.add_ball(st, Vector3(cos(a) * 0.1, 0.12, sin(a) * 0.1), Vector3(0.09, 0.05, 0.09), Color("#FF8AB4"), 5, 2)
				Art.add_ball(st, Vector3(0, 0.15, 0), Vector3(0.06, 0.05, 0.06), Color("#FFD23A"), 5, 2)
		var node := Art.mesh_instance(st.commit(), Art.vmat(0.6, 0.25), self)
		var p: Vector3 = s[0]
		node.position = Vector3(p.x, Terrain.WATER - 1.4, p.z)
		node.rotation.y = i * 1.7
		node.set_meta("up_y", Terrain.WATER + 0.02 + (0.0 if big else 0.0))
		node.set_meta("order", i)
		node.visible = false
		lily_nodes.append(node)
		i += 1
	gates["lilies"] = {"node": null, "kind": "lilies", "open": false}

## Open or close a locked branch's barrier (animated unless instant).
func set_open(lock: String, open: bool, instant: bool = false) -> void:
	if not gates.has(lock) or gates[lock].open == open:
		return
	gates[lock].open = open
	var dur := 0.0 if instant else 1.4
	match lock:
		"drawbridge":
			var tw := create_tween()
			tw.tween_property(gates[lock].node, "position:y", 2.3 if open else 0.0, maxf(dur, 0.01)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"lilies":
			for n in lily_nodes:
				n.visible = true
				var tw := create_tween()
				var y: float = n.get_meta("up_y") if open else Terrain.WATER - 1.4
				tw.tween_interval(0.0 if instant else 0.12 * float(n.get_meta("order")))
				tw.tween_property(n, "position:y", y, maxf(dur * 0.7, 0.01)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_:
			var tw := create_tween()
			tw.tween_property(gates[lock].node, "rotation:y", -1.9 if open else 0.0, maxf(dur, 0.01)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Pier: a turning lighthouse beam.
func _lighthouse() -> void:
	var o: Vector3 = BoardData.WORLD_DEFS[2].origin
	var p := BoardData.at(o, 13.5, 0, -6.5)
	p.y = ground(p.x, p.z) + 4.8
	beam = Node3D.new()
	beam.position = p
	add_child(beam)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.15
	cone.bottom_radius = 1.6
	cone.height = 11.0
	cone.radial_segments = 14
	cone.material = Art.glow_mat(Color(1.0, 0.95, 0.6, 0.24), 1.5)
	var m := MeshInstance3D.new()
	m.mesh = cone
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.rotation_degrees = Vector3(0, 0, 90)
	m.position = Vector3(5.6, 0, 0)
	beam.add_child(m)

func _boats_and_fish() -> void:
	var o: Vector3 = BoardData.WORLD_DEFS[2].origin
	var spots := [Vector2(-16, 10), Vector2(16, 3), Vector2(-15, -9), Vector2(9, 13)]
	var cols := [Color("#E8473A"), Color("#3E7FE0"), Color("#F3C21E"), Color("#F4F1EA")]
	var k := 0
	for s in spots:
		var p := BoardData.at(o, s.x, Terrain.WATER, s.y)
		if ground(p.x, p.z) > Terrain.WATER - 0.8:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var col: Color = cols[k % 4]
		# hull: a stretched half ball, deck, mast and sail
		Art.add_ball(st, Vector3(0, 0.05, 0), Vector3(0.55, 0.32, 1.25), col, 10, 4)
		Art.add_bevel_box(st, Vector3(0, 0.26, 0), Vector3(0.8, 0.06, 1.9), 0.02, Color("#C89A66"))
		Art.add_prism(st, Vector3(0, 0.26, 0.1), 0.04, 0.03, 2.0, 5, Color("#6A4428"))
		Art.tri(st, Vector3(0.02, 0.5, 0.15), Vector3(0.02, 2.2, 0.15), Vector3(0.02, 0.55, 1.1), Color("#FFF6E0"))
		Art.tri(st, Vector3(0.02, 0.5, 0.0), Vector3(0.02, 1.8, 0.0), Vector3(0.02, 0.55, -0.9), cols[(k + 1) % 4])
		var b := Art.mesh_instance(st.commit(), Art.vmat(0.6, 0.25), self, p)
		b.rotation.y = k * 1.3
		b.set_meta("phase", k * 1.7)
		boats.append(b)
		k += 1
	var fst := SurfaceTool.new()
	fst.begin(Mesh.PRIMITIVE_TRIANGLES)
	Art.add_ball(fst, Vector3.ZERO, Vector3(0.12, 0.16, 0.36), Color("#FF9A3A"), 8, 4)
	Art.tri(fst, Vector3(0, 0, -0.3), Vector3(0, 0.18, -0.55), Vector3(0, -0.18, -0.55), Color("#FFC24A"))
	fish = Art.mesh_instance(fst.commit(), Art.vmat(0.4, 0.3), self)
	fish.visible = false

func _particles() -> void:
	# fireflies over the bog and the haunted forest
	for spec in [[3, 44, Vector3(0, 1.4, 1), Vector3(14, 1.2, 9)], [4, 118, Vector3(0, 1.8, 0), Vector3(17, 2.0, 11)]]:
		var o: Vector3 = BoardData.WORLD_DEFS[spec[0]].origin
		var p := CPUParticles3D.new()
		p.amount = spec[1]
		p.lifetime = 5.0
		p.preprocess = 5.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		var ext: Vector3 = spec[3] * Vector3(BoardData.LAYOUT, 1, BoardData.LAYOUT)
		p.emission_box_extents = ext
		p.direction = Vector3.UP
		p.spread = 180.0
		p.gravity = Vector3.ZERO
		p.initial_velocity_min = 0.1
		p.initial_velocity_max = 0.4
		p.mesh = _glow_dot(0.07, Color("#D8FF6A") if spec[0] == 3 else Color("#FFE27A"))
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0))
		curve.add_point(Vector2(0.2, 1))
		curve.add_point(Vector2(0.8, 1))
		curve.add_point(Vector2(1, 0))
		p.scale_amount_curve = curve
		p.position = BoardData.at(o, spec[2].x, spec[2].y, spec[2].z)
		p.visibility_aabb = AABB(-ext - Vector3.ONE * 2, ext * 2 + Vector3.ONE * 4)
		add_child(p)
	# surface detail: dust motes and pollen drifting through the sunlight
	if Look.detail():
		for wi in BoardData.WORLD_DEFS.size():
			var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
			var ext := Vector3(17 * BoardData.LAYOUT, 1.6, 11 * BoardData.LAYOUT)
			var p := CPUParticles3D.new()
			p.amount = 100
			p.lifetime = 9.0
			p.preprocess = 9.0
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = ext
			p.direction = Vector3(1, 0.2, 0.3)
			p.spread = 60.0
			p.gravity = Vector3(0, -0.01, 0)
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.18
			var dcol: Color = Look.WORLDS_B[wi].dust
			p.mesh = _glow_dot(0.04, Color(dcol, 0.8))
			var curve := Curve.new()
			curve.add_point(Vector2(0, 0))
			curve.add_point(Vector2(0.3, 1))
			curve.add_point(Vector2(0.7, 1))
			curve.add_point(Vector2(1, 0))
			p.scale_amount_curve = curve
			p.position = o + Vector3(0, 1.8, 0)
			p.visibility_aabb = AABB(-ext - Vector3.ONE * 2, ext * 2 + Vector3.ONE * 4)
			add_child(p)
		_shafts_and_mist()
	# bubbles in the bog pond and the cauldron
	var ob: Vector3 = BoardData.WORLD_DEFS[3].origin
	for spot in [[BoardData.at(ob, 1.5, Terrain.WATER, 2.5), Vector3(3 * BoardData.LAYOUT, 0, 1.5 * BoardData.LAYOUT), Color("#CFF7A8"), 16], [BoardData.at(ob, 8, 0, -6.5), Vector3(0.4, 0, 0.4), Color("#9CFF8A"), 8]]:
		var b := CPUParticles3D.new()
		b.amount = spot[3]
		b.lifetime = 1.4
		b.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		b.emission_box_extents = spot[1]
		b.direction = Vector3.UP
		b.spread = 10.0
		b.initial_velocity_min = 0.3
		b.initial_velocity_max = 0.7
		b.gravity = Vector3(0, 0.3, 0)
		b.mesh = _glow_dot(0.06, spot[2])
		var p0: Vector3 = spot[0]
		if p0.y > Terrain.WATER:
			p0.y = ground(p0.x, p0.z) + 0.85
		b.position = p0
		add_child(b)

## Option B atmosphere: soft light shafts slanting through the air and low mist
## creeping over the bog and the haunted forest. Cheap: unshaded cards, no fog volumes.
func _shafts_and_mist() -> void:
	var shaft_sh: Shader = load("res://board/look/shaft.gdshader")
	# world, colour, strength, spots (x, z offsets from the world centre)
	var specs := [
		[4, Color("#C8D0FF"), 0.11, [Vector2(-8, -4), Vector2(1, -7), Vector2(9, -5)]],
	]
	for sp in specs:
		var o: Vector3 = BoardData.WORLD_DEFS[sp[0]].origin
		var m := ShaderMaterial.new()
		m.shader = shaft_sh
		m.set_shader_parameter("col", sp[1])
		m.set_shader_parameter("strength", sp[2])
		# all the cards of a world in one mesh (one draw call); UV2.x keeps each shaft's own
		# x for its shimmer phase (it was the card node's position), blending is additive so
		# draw order does not matter
		var q := QuadMesh.new()
		q.size = Vector2(1.3, 8.0)
		var qa := q.get_mesh_arrays()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for xz: Vector2 in sp[3]:
			var hp0 := BoardData.at(o, xz.x, 0, xz.y)
			var hpos := Vector3(hp0.x, ground(hp0.x, hp0.z) + 3.6, hp0.z)
			var hxf := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-24), deg_to_rad(-30), deg_to_rad(10))), hpos)
			for k in 2:
				_add_quad(st, qa, hxf * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO), Vector2(hpos.x, 0.0))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	# low mist
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	_bog_mist_patches()
	for mw in [[3, Color(0.92, 0.97, 0.9, 0.18)], [4, Color(0.82, 0.8, 1.0, 0.15)]]:
		var o: Vector3 = BoardData.WORLD_DEFS[mw[0]].origin
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.albedo_texture = gt
		mat.albedo_color = mw[1]
		mat.vertex_color_use_as_albedo = true
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var q := QuadMesh.new()
		q.size = Vector2(4.5, 2.2)
		q.material = mat
		var p := CPUParticles3D.new()
		p.amount = 57 if mw[0] == 3 else 37
		p.lifetime = 16.0
		p.preprocess = 16.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(17 * BoardData.LAYOUT, 0.2, 11 * BoardData.LAYOUT)
		p.direction = Vector3(1, 0, 0.2)
		p.spread = 30.0
		p.gravity = Vector3.ZERO
		p.initial_velocity_min = 0.08
		p.initial_velocity_max = 0.2
		p.scale_amount_min = 0.8
		p.scale_amount_max = 1.6
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 0))
		ramp.add_point(0.25, Color(1, 1, 1, 1))
		ramp.add_point(0.75, Color(1, 1, 1, 1))
		ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
		p.color_ramp = ramp
		p.mesh = q
		p.position = o + Vector3(0, Terrain.WATER + 0.7, 0)
		p.visibility_aabb = AABB(Vector3(-20, -2, -14), Vector3(40, 5, 28))
		add_child(p)

## Flat mist patches lying on the bog's open water, drifting slowly (one shared material).
func _bog_mist_patches() -> void:
	var o: Vector3 = BoardData.WORLD_DEFS[3].origin
	var nt := NoiseTexture2D.new()
	nt.width = 128
	nt.height = 128
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.03
	fn.fractal_octaves = 3
	nt.noise = fn
	var m := ShaderMaterial.new()
	m.shader = load("res://board/mist_patch.gdshader")
	m.set_shader_parameter("noise_tex", nt)
	var made := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3303
	var patches: Array = [] # [Transform3D, PlaneMesh arrays]
	for t in 200:
		if made >= 18:
			break
		var x := o.x + rng.randf_range(-16, 16) * BoardData.LAYOUT
		var z := o.z + rng.randf_range(-12, 13) * BoardData.LAYOUT
		if ground(x, z) > Terrain.WATER - 0.1:
			continue
		var q := PlaneMesh.new()
		var sz := rng.randf_range(4.0, 7.0)
		q.size = Vector2(sz, sz * rng.randf_range(0.55, 0.8))
		var pos := Vector3(x, Terrain.WATER + 0.12 + 0.05 * (made % 3), z)
		patches.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU), pos), q.get_mesh_arrays()])
		made += 1
	# all patches in one mesh (one draw call instead of eleven), far ones first so the
	# soft edges blend in the same order the per-patch depth sort gave from the board camera
	patches.sort_custom(func(a, b): return a[0].origin.z < b[0].origin.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pt in patches:
		_add_quad(st, pt[1], pt[0], Vector2.ZERO)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Appends a primitive mesh's triangles (its arrays), moved by xf, to st; uv2 is stored on
## every vertex.
func _add_quad(st: SurfaceTool, arr: Array, xf: Transform3D, uv2: Vector2) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in idx:
		st.set_normal((xf.basis * n[i]).normalized())
		st.set_uv(uv[i])
		st.set_uv2(uv2)
		st.add_vertex(xf * v[i])

func _glow_dot(r: float, col: Color) -> Mesh:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = Art.glow_mat(col, 3.0)
	return sm

# ------------------------------------------------------------------ per frame

## The camera tells the world where it is, so sky and light can shift world to world.
func follow(cam: Camera3D) -> void:
	cam_x = cam.global_position.x
	cam_y = cam.global_position.y
	sky_dome.global_position = cam.global_position
	_rest_far_fx()
	_far_detail()

## Grass, flowers, pebbles and twigs (the scatter) are drawn in small ground chunks so
## the close views skip what is off screen. Seen from high above (free look zoomed out)
## nearly every chunk is on screen at once, and each one is its own draw call. So each
## island also gets the same instances merged into one batch per kind; while the camera
## is high the merged batches are drawn instead of the chunks. Same tufts, same
## transforms, same materials: the picture is identical, with far fewer draw calls.
var scatter: Array[MultiMeshInstance3D] = []
var scatter_whole: Array[MultiMeshInstance3D] = []
var _whole_on := false
const WHOLE_ON := 27.0    # camera height (old map view ~24) above which the merged batches draw
const WHOLE_OFF := 24.0   # and below which the chunks come back (a gap so it never flickers)

func _merge_scatter() -> void:
	var groups := {}
	var order: Array = []
	for mi in scatter:
		var mm := mi.multimesh
		var w := roundi(mi.get_aabb().get_center().x / BoardData.WORLD_GAP)
		var key := [mm.mesh, mi.material_override, w]
		if not groups.has(key):
			groups[key] = PackedFloat32Array()
			order.append(key)
		var buf: PackedFloat32Array = groups[key]
		buf.append_array(mm.buffer)
		groups[key] = buf
	for key in order:
		var buf: PackedFloat32Array = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = key[0]
		mm.instance_count = buf.size() / 16
		mm.buffer = buf
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = key[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		scatter_whole.append(mi)

func _far_detail() -> void:
	var want := cam_y > (WHOLE_OFF if _whole_on else WHOLE_ON)
	if want == _whole_on or scatter_whole.is_empty():
		return
	_whole_on = want
	for mi in scatter:
		mi.visible = not want
	for mi in scatter_whole:
		mi.visible = want

## Dust, fireflies, mist and bubbles on islands two or more away from the camera are
## specks at the horizon: hold them still (no per-frame update) until the camera comes
## near again. From the map view (camera high up) every island's effects run. Effects
## whose box is off screen hold still too, which nobody can see.
func _rest_far_fx() -> void:
	var map_view := cam_y > 20.0
	for e in far_fx:
		var p: CPUParticles3D = e[0]
		var run := map_view or absf(float(e[1]) - cam_x) < BoardData.WORLD_GAP * 1.5
		run = run and (e[2] as VisibleOnScreenNotifier3D).is_on_screen()
		var want := Node.PROCESS_MODE_INHERIT if run else Node.PROCESS_MODE_DISABLED
		if p.process_mode != want:
			p.process_mode = want

var _sky_top := Color(-1, -1, -1)   # the sky values the materials last got
var _sky_hor := Color(-1, -1, -1)
var _sky_night := -1.0
var _sky_sun := Vector3.ZERO

func _process(dt: float) -> void:
	var w := clampf((cam_x + 4.0) / BoardData.WORLD_GAP, 0.0, 4.0)
	# the sky, sea and light only depend on w: set them when it changes, not every frame
	# (option B's rig scales the light on top each frame, so it keeps the old path)
	if rig != null or w != _sky_w:
		_sky_w = w
		_set_sky(w)
	_animate(dt)

func _set_sky(w: float) -> void:
	var i := int(floor(w))
	var f := smoothstep(0.55, 0.95, w - i)
	var a: Dictionary = SKIES[i]
	var b: Dictionary = SKIES[mini(i + 1, 4)]
	var top: Color = a.top.lerp(b.top, f)
	var hor: Color = a.hor.lerp(b.hor, f)
	var night := lerpf(a.night, b.night, f)
	var sun_dir := -sun.global_transform.basis.z
	# the materials are only touched when a value moves (between worlds); a repeat
	# would still make the renderer re-upload all three every frame
	if top != _sky_top or hor != _sky_hor or night != _sky_night or sun_dir != _sky_sun:
		_sky_top = top
		_sky_hor = hor
		_sky_night = night
		_sky_sun = sun_dir
		sky_mat.set_shader_parameter("top", top)
		sky_mat.set_shader_parameter("horizon", hor)
		sky_mat.set_shader_parameter("night", night)
		sky_mat.set_shader_parameter("sun_dir", sun_dir)
		water_mat.set_shader_parameter("sky_col", hor)
		water_mat.set_shader_parameter("sky_top", top)
		water_mat.set_shader_parameter("night", night)
		cloud_mat.set_shader_parameter("night", night)
	sun.light_color = a.sun.lerp(b.sun, f)
	sun.light_energy = lerpf(a.e, b.e, f)
	env.ambient_light_color = a.amb.lerp(b.amb, f)
	env.fog_light_color = hor
	env.background_color = hor

func _animate(dt: float) -> void:
	# train
	if train_curve:
		var length := train_curve.get_baked_length()
		train_t = fmod(train_t + dt * train_speed, length)
		for c in train_cars.size():
			var d := fmod(train_t - c * 1.55 + length, length)
			var p := train_curve.sample_baked(d, true)
			var q := train_curve.sample_baked(fmod(d + 0.3, length), true)
			train_cars[c].global_position = p
			if q.distance_to(p) > 0.01:
				train_cars[c].look_at(q, Vector3.UP, true)
		train_speed = move_toward(train_speed, 2.2, dt * 1.5)
	if beam:
		beam.rotation.y += dt * 0.9
	var t := Time.get_ticks_msec() / 1000.0
	for bt in boats:
		var ph: float = bt.get_meta("phase")
		bt.position.y = Terrain.WATER + sin(t * 1.3 + ph) * 0.06
		bt.rotation.z = sin(t * 1.1 + ph) * 0.07
		bt.rotation.x = sin(t * 0.9 + ph * 1.3) * 0.05
	# a fish jumps by the boardwalk every few seconds
	fish_t += dt
	var cycle := 5.0
	var ft := fmod(fish_t, cycle)
	if ft < 1.0:
		var o: Vector3 = BoardData.WORLD_DEFS[2].origin
		var start := BoardData.at(o, -1.0 + 6.0 * fmod(floor(fish_t / cycle) * 0.37, 1.0), Terrain.WATER, 12.5)
		fish.visible = true
		fish.position = start + Vector3(ft * 1.6, sin(ft * PI) * 1.4, 0)
		fish.rotation = Vector3(0, PI / 2, -cos(ft * PI) * 1.1)
	else:
		fish.visible = false

## Speed the train up (the bedroom event).
func toot() -> void:
	train_speed = 9.0
