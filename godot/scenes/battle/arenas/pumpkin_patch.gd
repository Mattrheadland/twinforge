# Midnight Pumpkin Patch: a friendly Halloween night under a big harvest moon.
# Art pass (Nov 29, review fixes): raised soil furrows with a moonlit sheen
# replace the striped floor; curly vines with big leaves run along the lane;
# jack-o'-lanterns have carved faces with pale cut walls and a candle flicker;
# a burlap scarecrow in patched overalls with a crow; a red barn with white X
# doors, a lit hayloft and a weathervane; strawy hay bales with twine; a
# foreground pumpkin cluster and a broken wheelbarrow; warm rim light on the
# fighters against a darker, bluer background.
# Round 4: clod soil with real furrow normals instead of felt; pumpkins are
# smooth lathed gourds with ribbed lobes, woody twisted stems and curled
# tendrils, their carved faces cut with a bevel of yellow flesh; the scarecrow
# is the hero, holding a hanging lantern that lights him, with a stitched grin,
# glowing button eyes and two crows; a real wheelbarrow spills pumpkins
# front-right; clods and straw line the furrows.
# Round 5: the soil is a field of raised, lit clods with contact and cast
# shadows (no more drawn crackle lines); ghost pumpkins get the full smooth
# lathe and soft crevices; more, paler clods and brighter straw; a bigger
# scarecrow.
# Round 7: the lane is a trodden dirt path (cart-wheel ruts, boot prints,
# pebbles, damp patches, stray straw, clods and fallen leaves, a short grassy
# fringe at the beds) and stays calm in the middle; vine leaves are shaped
# (cupped blade, arched lobes over raised veins, curled tips showing a pale
# underside, a few yellowing) with curly spring tendrils.
extends ArenaKit

const GLOW_SH := preload("res://shaders/arenas/pumpkin_patch_glow.gdshader")
const PROP := preload("res://shaders/arenas/pumpkin_patch_prop.gdshader")
const SOIL := preload("res://shaders/arenas/pumpkin_patch_soil.gdshader")
const CAM := Vector3(0, 1.95, 8.3)

func theme() -> Dictionary:
	return {
		"fog_amt": 0.6, "fog_begin": 16.0, "fog_end": 66.0,
		"grime_col": Color(0.25, 0.2, 0.15),
		"grime": 0.62,
		"stage": {"c": Vector3(0, 0, 0.0), "r": Vector2(7.0, 18.0), "dark": 0.5, "tint": Color(0.62, 0.62, 0.95)},
		"contrast": 1.14,
		"sky": {"zenith": Color("#0C1238"), "horizon": Color("#323478"), "below": Color("#20204A"), "sun_dir": Vector3(0.34, 0.075, -0.94),
			"sun_col": Color(1.0, 0.9, 0.7), "sun_size": 0.9986, "halo": 1.1, "clouds": 0.28, "cloud_col": Color("#5A5AA0"), "cloud_shade": Color("#22225A"), "stars": 1.0},
		"amb": Color("#7068B0"), "amb_e": 0.25,
		"sun": Color(0.78, 0.82, 1.0), "sun_e": 1.6, "sun_rot": Vector3(-38, 128, 0),
		"fill": Color(1.0, 0.62, 0.32), "fill_e": 0.42, "fill_rot": Vector3(-22, -20, 0),
		"rim": Color(1.0, 0.58, 0.22), "rim_e": 4.0, "rim_rot": Vector3(-18, 150, 0),
		"exposure": 1.05, "glow_th": 0.85, "glow": 0.6, "sat": 1.12,
		"fog": Color("#2A2E6A"), "fog_h": 0.3, "fog_hd": 0.2,
		"ground": {"hill": 1.4, "furrow_h": 0.17, "c1": Color("#2A1C0E"), "c2": Color("#5C4628"), "c3": Color("#2E4426"),
			"moon_col": Color("#8A94C8"), "lane_col": Color("#886C44"), "lane_amt": 0.85, "glow_col": Color(1.0, 0.5, 0.15)},
		"motes": [{"amount": 50, "col": Color(1.0, 0.7, 0.3), "energy": 4.5, "size": 0.05, "box": Vector3(12, 2.0, 7), "pos": Vector3(0, 1.6, -3)}],
		"mist": {"col": Color(0.55, 0.58, 0.95), "alpha": 0.07, "amount": 40, "y": 0.1},
	}

## The kit floor with the clod-soil surface swapped in (same lift, furrows
## included, so ground_y still matches), on a grid that spends its vertices
## where the furrows are: dense across them near the camera, coarse far off.
## It casts no shadow (it never shaded anything; the shadow passes were
## drawing all of it twice).
func _ground() -> void:
	super._ground()
	ground_mat.shader = SOIL
	ground_mat.set_shader_parameter("noise_tex", noise_tex)
	for k in T.ground:
		ground_mat.set_shader_parameter(k, T.ground[k])
	_stage(ground_mat)
	for c in get_children():
		if c is MeshInstance3D and c.material_override == ground_mat:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.mesh = _soil_grid(c.position)

static var _grid_cache: ArrayMesh
func _soil_grid(origin: Vector3) -> ArrayMesh:
	if _grid_cache:
		return _grid_cache
	var xs := PackedFloat32Array()
	var x := -40.0
	while x < 40.01:
		xs.append(x)
		x += 0.5 if absf(x) < 11.0 else (1.0 if absf(x) < 16.0 else 2.0)
	var zs := PackedFloat32Array()
	var z := -42.0
	while z < 18.01:
		zs.append(z)
		z += 0.2 if (z > -11.0 and z < 6.0) else (0.6 if z > -16.0 and z < 12.0 else 1.5)
	var V := PackedVector3Array(); var N := PackedVector3Array(); var UV := PackedVector2Array()
	for zz in zs:
		for xx in xs:
			V.append(Vector3(xx, 0.0, zz) - origin)
			N.append(Vector3.UP)
			UV.append(Vector2((xx + 40.0) / 80.0, (zz + 42.0) / 60.0))
	var I := PackedInt32Array()
	var nx := xs.size()
	for r in zs.size() - 1:
		for c in nx - 1:
			var a := r * nx + c
			I.append_array(PackedInt32Array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_TEX_UV] = UV
	arr[Mesh.ARRAY_INDEX] = I
	_grid_cache = ArrayMesh.new()
	_grid_cache.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_grid_cache.custom_aabb = AABB(Vector3(-40, -3, -30), Vector3(80, 10, 60))
	return _grid_cache

var faces := SurfaceTool.new()
var _warm: Array = []   # Vector4(x, y, z, radius): warm lights the prop shader paints on nearby props
var _pa := {}   # hay bales and the burlap head: one vertex-coloured mesh (pumpkin_patch_prop)
var _gh := {}   # round 6: the pale ghost pumpkins, same shader, their own shadowless mesh
var _pfront := []   # [tag, prop buffer, faces tool]: foreground props in meshes of their own (see front_prop)
static var _fn: FastNoiseLite
var _lr := RandomNumberGenerator.new()   # round 7: leaf, tendril and lane detail (keeps the main rng sequence)

func dress() -> void:
	_lr.seed = 7707
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pa = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "u2": PackedVector2Array(), "i": PackedInt32Array()}
	_gh = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "u2": PackedVector2Array(), "i": PackedInt32Array()}
	if _fn == null:
		_fn = FastNoiseLite.new()
		_fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_fn.frequency = 1.0
		_fn.fractal_octaves = 2
	# corn row behind, a dark blue-green wall the fighters read against
	for i in 64:
		var x := -24.0 + i * 0.75 + rng.randf_range(-0.2, 0.2)
		var cz := -11.0 + rng.randf_range(-0.8, 0.8)
		_corn(Vector3(x, ground_y(x, cz) - 0.1, cz), rng.randf_range(2.6, 3.4))
	_fence(Vector3(-14, 0, -7.5), Vector3(-4, 0, -7.8), Color("#4A3A36"), 7)
	_fence(Vector3(4, 0, -7.8), Vector3(14, 0, -7.5), Color("#4A3A36"), 7)
	# the hero: a scarecrow holding up a lantern, between the fighters at the back
	_scarecrow(Vector3(0.3, 0, -7.0), 1.06)
	_crow(Vector3(-4.0, ground_y(-4.0, -7.8) + 0.86, -7.8), 0.9, 0.25)
	_bales(Vector3(8.8, 0, -5.2))
	# jack-o'-lanterns lighting the ring edge and the scarecrow's feet
	for p in [Vector3(-6.4, 0, -3.6), Vector3(6.0, 0, -3.4), Vector3(-8.4, 0, 0.6), Vector3(8.4, 0, 0.9), Vector3(-1.5, 0, -6.4)]:
		_pumpkin(p, rng.randf_range(0.75, 0.95), true)
	_pumpkin(Vector3(1.6, 0, -6.6), 0.45, false)
	# pumpkins and vines along both lane edges
	for side in [-1.0, 1.0]:
		var zl: float = -2.0 if side < 0 else 2.15
		_vine_row(zl, side)
	for i in 18:
		var p := Vector3(rng.randf_range(-13, 13), 0, rng.randf_range(-9.5, -2.6))
		if absf(p.x) < 4.0 and p.z > -5.0:
			continue
		if absf(p.x - 0.3) < 1.6 and p.z < -5.5:
			continue
		_pumpkin(p, rng.randf_range(0.35, 0.7), false)
	# foreground: a pumpkin cluster bottom-left, a wheelbarrow spilling pumpkins bottom-right
	_front_piece("pumpkins", func():
		_pumpkin(Vector3(-4.3, 0, 3.15), 0.95, true)
		_pumpkin(Vector3(-3.35, 0, 3.55), 0.6, false)
		_pumpkin(Vector3(-4.9, 0, 2.5), 0.55, false))
	_wheelbarrow(Vector3(4.3, 0, 3.1))
	_front_vine()
	_tree(Vector3(-13.5, 0, -6.5))
	_tree(Vector3(13.0, 0, -8.0))
	_barn(Vector3(-12.5, 0, -23.0))
	_clods()
	_lane_dress()
	var fm := MeshInstance3D.new()
	fm.mesh = faces.commit()
	var gm := ShaderMaterial.new()
	gm.shader = GLOW_SH
	_stage(gm)
	fm.material_override = gm
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fm.set_meta("keep", true)
	add_child(fm)
	for f in _pfront:
		var ff := MeshInstance3D.new()
		ff.mesh = f[2].commit()
		if ff.mesh.get_surface_count() == 0:
			continue
		ff.material_override = gm
		ff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ff.set_meta("keep", true)
		ff.set_meta("front", f[0])
		add_child(ff)
	_prop_commit()
	grass({"count": 1000, "rect": Rect2(-16, -10.5, 32, 15), "root": Color("#2A3A22"), "tip": Color("#8A8A50"), "smin": 0.8, "smax": 1.5,
		"skip": func(x, z): return absf(x) < 9.0 and z > -9.0})
	skyline(-40.0, 0.5, 7.0, Color("#141838"), "trees", 21)
	skyline(-58.0, 0.5, 11.0, Color("#20245A"), "hills", 22)

func _fence(from: Vector3, to: Vector3, col: Color, posts: int) -> void:
	from.y = ground_y(from.x, from.z) - 0.05
	to.y = ground_y(to.x, to.z) - 0.05
	fence(from, to, col, posts)

## Soil clods (two sizes of squashed lumpy ball) and dry straw bits scattered
## along the furrow flanks, never in the lane; both in the prop mesh (no extra
## draw). Round 5: more, bigger, paler clods and wider, brighter
## straw, so they actually read at the fight camera.
func _clods() -> void:
	var placed := 0
	var tries := 0
	while placed < 120 and tries < 3000:
		tries += 1
		var x := rng.randf_range(-12.0, 12.0)
		var z := rng.randf_range(-7.0, 4.6)
		if absf(z - 0.2) < 1.8 and absf(x) < 6.8:
			continue
		var ph := z * 3.0 + sin(x * 0.35) * 0.9
		if absf(sin(ph)) > 0.6:
			continue
		placed += 1
		var big := rng.randf() < 0.35
		var r := rng.randf_range(0.1, 0.17) if big else rng.randf_range(0.05, 0.09)
		var y := ground_y(x, z)
		var xf := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))).scaled(Vector3(1.2, 0.6, 1.0)), Vector3(x, y + r * 0.25, z))
		var c := Color("#5E4430").lerp(Color("#8A6A4A"), rng.randf())
		_pkit(lumpy(_sphere(r, 5 if big else 4), r * 0.35, 6.0 / maxf(r, 0.05) * 0.1, rng.randi() % 6), xf, c.darkened(0.3), c, y, y + r, 3.0)
	# straw (round 6): thin pale-gold strands in loose tufts, each strand at
	# its own angle, some lying flat and some poking up out of the soil, in
	# their own shader branch (id 10) so the soil dirt and the lantern glow
	# no longer turn them into orange matchsticks
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var ix := PackedInt32Array()
	placed = 0
	tries = 0
	while placed < 70 and tries < 3000:
		tries += 1
		var x := rng.randf_range(-12.0, 12.0)
		var z := rng.randf_range(-7.0, 4.6)
		if absf(z - 0.2) < 1.7 and absf(x) < 6.6:
			continue
		var ph := z * 3.0 + sin(x * 0.35) * 0.9
		if absf(sin(ph)) > 0.75:
			continue
		placed += 1
		var a0 := rng.randf() * TAU
		var n := rng.randi_range(4, 9)
		for k in n:
			var a := a0 + rng.randf_range(-1.3, 1.3) if rng.randf() < 0.7 else rng.randf() * TAU
			var up := rng.randf_range(0.0, 0.18) if rng.randf() < 0.7 else rng.randf_range(0.3, 0.9)
			var d := Vector3(cos(a), up, sin(a)).normalized()
			var ln := rng.randf_range(0.07, 0.2)
			var px := x + rng.randf_range(-0.12, 0.12)
			var pz := z + rng.randf_range(-0.1, 0.1)
			var p0 := Vector3(px, ground_y(px, pz) + 0.012, pz)
			var p1 := p0 + d * ln
			var wv := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
			var w0 := wv * rng.randf_range(0.005, 0.008)
			var i0 := P.size()
			var col := Color("#E8D8A0").lerp(Color("#C8B478"), rng.randf())
			var nrm := (Vector3.UP * 0.8 + d.cross(wv) * 0.2).normalized()
			for q in [p0 - w0, p0 + w0, p1 + w0 * 0.4, p1 - w0 * 0.4]:
				P.append(q)
				N.append(nrm)
				C.append(_lin(col, rng.randf_range(0.8, 1.0)))
				U.append(Vector2(10.0, 0))
				U2.append(Vector2.ZERO)
			ix.append_array(PackedInt32Array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3]))
	_padd(P, N, C, U, U2, ix)

# ---- vertex-coloured mesh helper -------------------------------------------------
func _vc(st: SurfaceTool, mesh: Mesh, xf: Transform3D, col: Color, uv := Vector2.ZERO) -> void:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx = arr[Mesh.ARRAY_INDEX]
	var nb := xf.basis.inverse().transposed()
	var list := PackedInt32Array()
	if idx == null or (idx as PackedInt32Array).is_empty():
		list.resize(v.size())
		for i in v.size():
			list[i] = i
	else:
		list = idx
	for i in list:
		st.set_color(col)
		st.set_uv(uv)
		st.set_uv2(Vector2.ZERO)
		st.set_normal((nb * n[i]).normalized())
		st.add_vertex(xf * v[i])

# ---- pumpkins --------------------------------------------------------------------
## A pumpkin (round 4): one smooth lathed gourd in the prop mesh with 10 to 12
## lobes and smooth normals, squashed, dimpled at the stem and the bottom, true
## orange with lighter shoulders and a pale yellow-green belly patch where it
## lay on the soil; the crevices between lobes are darkened in the shader from
## the same radial sine. A woody twisted stem and a curled tendril on top. Lit
## ones get a carved face with a bevel of yellow flesh round each cut-out.
## at.y is a height above the soil.
func _pumpkin(at: Vector3, s: float, lit: bool, pale := false) -> void:
	at.y += ground_y(at.x, at.z)
	var cols := [Color("#FF8A1E"), Color("#F77A14"), Color("#FF9A30"), Color("#F08A2A")]
	var col: Color = cols[rng.randi() % cols.size()]
	if (not lit and rng.randf() < 0.12) or pale:
		col = Color("#D2CCB4")  # a pale ghost pumpkin now and then (round 6: off-white, so the moonlit top no longer clips)
	var ry := atan2(CAM.x - at.x, CAM.z - at.z) if lit else rng.randf() * TAU
	var nl := 12 if s > 0.6 else 10
	var seg := nl * 3 if s > 0.45 else nl * 2 + 4
	var rings := 10 if s > 0.45 else 7
	# round 5: pale ghost pumpkins and anything near the camera get the full
	# smooth lathe (they read faceted at the low count), and ghosts are tagged
	# (lobes + 50) so the shader softens their crevices
	# round 6: what drew the ghosts "faceted" in round 5 was not the lathe but
	# the shadow map: the prop mesh casts shadows, so each pale gourd shadowed
	# itself and the shadow edge cut a hard, jagged line across it (white cap
	# over a tan body), with the dense crevice lines on top. Ghosts now go in
	# their own shadowless mesh (no self-shadow line, the terminator is the
	# smooth lighting falloff), with a denser lathe, rounder lobes that show
	# in the silhouette, and soft wide crevices in the shader.
	var ghost := col == Color("#D2CCB4")
	if ghost:
		nl = 10
		seg = nl * 5
		rings = 16
	elif at.z > 2.3:
		rings = maxi(rings, 9)
	var R := 0.62 * s
	var H := 0.92 * s
	var sd := rng.randf() * 20.0
	var belly := rng.randf() * TAU
	var tilt := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.12)) if not lit else Basis()
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	for r in rings + 1:
		var ph := PI * r / rings
		var x := sin(ph)
		var y := 0.5 - 0.5 * cos(ph)
		if ph > PI * 0.5:
			y -= 0.17 * exp(-pow(x / 0.4, 2.0))
		else:
			y += 0.08 * exp(-pow(x / 0.42, 2.0))
		for j in seg:
			var th := TAU * j / seg
			var L := th * nl / TAU
			var lobe := sqrt(absf(cos(PI * L)))
			var irr := 1.0 + 0.035 * sin(th * 3.0 + sd) + 0.02 * sin(th * 7.0 + sd * 2.0)
			var rr := R * x * ((0.86 + 0.14 * pow(absf(cos(PI * L)), 0.6)) if ghost else (0.9 + 0.1 * lobe)) * irr
			var d := Vector3(sin(th + ry), 0, cos(th + ry))
			P.append(at + tilt * (d * rr + Vector3.UP * (H * y + 0.01 * s * sin(th * 5.0 + sd) * x)))
			var c := col.darkened(0.18 * (1.0 - smoothstep(0.0, 0.45, y)))
			c = c.lightened(0.14 * smoothstep(0.55, 0.85, y) * smoothstep(0.25, 0.5, x))
			var bp := smoothstep(0.35, 0.0, y) * smoothstep(-0.2, 0.9, cos(th + ry - belly))
			c = c.lerp(Color("#D6C25A"), bp * 0.75)
			c = c.lerp(Color("#7A6A2A"), (1.0 - smoothstep(0.08, 0.3, x)) * smoothstep(0.6, 0.9, y) * 0.8)
			C.append(_lin(c, lerpf(0.5, 1.0, smoothstep(0.05, 0.4, y)) * lerpf(0.7, 1.0, lobe)))
			U.append(Vector2(4.0 + (nl + (50 if ghost else 0)) * 0.01, y))
			U2.append(Vector2(cos(th), sin(th)))
	var ix := PackedInt32Array()
	for r in rings:
		for j in seg:
			var a0 := r * seg + j
			var b0 := r * seg + (j + 1) % seg
			ix.append_array(PackedInt32Array([a0, b0, a0 + seg, b0, b0 + seg, a0 + seg]))
	var N := _normals(P, ix, Vector3.ZERO)
	if ghost:
		var keep := _pa
		_pa = _gh
		_padd(P, N, C, U, U2, ix)
		_pa = keep
	else:
		_padd(P, N, C, U, U2, ix)
	var top := at + tilt * Vector3(0, H * (1.0 - 0.17) - 0.01 * s, 0)
	_stem(top, tilt * Vector3.UP, s)
	if lit:
		_carve(at + Vector3(0, H * 0.5, 0), R, H, s, ry)
		lamp(at + Vector3(0, 0.6 * s, 0) + Basis(Vector3.UP, ry) * Vector3(0, 0, 0.9 * s), Color(1.0, 0.55, 0.2), 1.6, 3.5)
		_warm.append(Vector4(at.x, at.y + H * 0.5, at.z, 2.2 * s + 0.6))

## A woody, twisted, ridged stem that flares where it meets the pumpkin and
## ends in a pale cut, plus a thin vine tendril curling away from its foot.
func _stem(base: Vector3, up: Vector3, s: float) -> void:
	var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
	var pts := PackedVector3Array(); var rad := PackedFloat32Array()
	var K := 6
	for q in K:
		var t := float(q) / (K - 1)
		pts.append(base + up * (0.24 * s * t) + lean * (0.07 * s * t * t))
		rad.append(lerpf(0.11, 0.05, pow(t, 0.6)) * s)
	_ptube(pts, rad, 7, Color("#4E5A26"), Color("#9A8A58"), 5.0, 0.22, 2.2, true)
	var tp := PackedVector3Array(); var tr := PackedFloat32Array()
	var a0 := rng.randf() * TAU
	var o := base + up * 0.03 * s
	for q in 16:
		var t := float(q) / 15.0
		var a := a0 + t * 9.0
		var rr := (0.03 + 0.1 * t) * s
		tp.append(o + Vector3(cos(a0), 0, sin(a0)) * (0.1 + 0.28 * t) * s + Vector3(cos(a), 0, sin(a)) * rr * 0.6 + up * (0.02 + 0.07 * sin(t * PI)) * s)
		tr.append(lerpf(0.016, 0.007, t) * s)
	_ptube(tp, tr, 4, Color("#4E7A2A"), Color("#8AAE48"), 6.0)

## A carved face that follows the pumpkin's curve: each cut-out is a bevelled
## hole, a sloping wall of candle-lit yellow flesh stepping down to the glowing
## inside. Built in the faces mesh (its own flicker shader).
func _carve(c: Vector3, R: float, H: float, s: float, ry: float) -> void:
	var b := Basis(Vector3.UP, ry)
	var fwd := b * Vector3(0, 0, 1)
	var right := b * Vector3(1, 0, 0)
	var ph := rng.randf()
	var fire := Color(1.0, 0.6, 0.14, ph)
	var flesh := Color(1.0, 0.8, 0.36, ph)
	var polys := []
	for sx in [-1.0, 1.0]:
		var e := PackedVector2Array()
		for q in [Vector2(-0.12, -0.065), Vector2(0.12, -0.065), Vector2(0.015 * sx, 0.11)]:
			e.append(q + Vector2(sx * 0.21, 0.12))
		polys.append(e)
	polys.append(PackedVector2Array([Vector2(-0.055, -0.035), Vector2(0.055, -0.035), Vector2(0.0, 0.05)]))
	polys.append(PackedVector2Array([Vector2(-0.34, -0.05), Vector2(-0.28, -0.15), Vector2(-0.18, -0.23), Vector2(-0.06, -0.27), Vector2(0.06, -0.27), Vector2(0.18, -0.23), Vector2(0.28, -0.15), Vector2(0.34, -0.05),
		Vector2(0.2, -0.11), Vector2(0.15, -0.12), Vector2(0.15, -0.19), Vector2(0.07, -0.19), Vector2(0.07, -0.13), Vector2(-0.07, -0.13), Vector2(-0.07, -0.19), Vector2(-0.15, -0.19), Vector2(-0.15, -0.12), Vector2(-0.2, -0.11)]))
	var hh := H * 0.5
	var proj := func(q: Vector2, k: float) -> Vector3:
		var d := (fwd * R + right * q.x * s + Vector3.UP * q.y * s).normalized()
		var re := 1.0 / sqrt((d.x * d.x + d.z * d.z) / (R * R) + d.y * d.y / (hh * hh))
		return c + d * re * k
	for poly: PackedVector2Array in polys:
		var ctr := Vector2.ZERO
		for q in poly:
			ctr += q
		ctr /= poly.size()
		var n := poly.size()
		var outer := []
		var inner := []
		for q in poly:
			outer.append(proj.call(q, 1.05))
			inner.append(proj.call(ctr + (q - ctr) * 0.74, 1.062))
		for i in n:
			var j := (i + 1) % n
			var nrm: Vector3 = (outer[i] - c).normalized()
			# the cut wall: the lower lip catches the candle, the upper lip is in shadow
			var em: Vector2 = (poly[i] + poly[j]) * 0.5 - ctr
			var lit_w := clampf(0.5 - em.y / maxf(em.length(), 0.001) * 0.5, 0.0, 1.0)
			var fl := flesh.lerp(Color(0.62, 0.36, 0.1, ph), (1.0 - lit_w) * 0.6)
			for v in [outer[i], outer[j], inner[j], outer[i], inner[j], inner[i]]:
				faces.set_color(fl)
				faces.set_uv(Vector2(0.5 + 1.1 * lit_w, 0))
				faces.set_uv2(Vector2.ZERO)
				faces.set_normal(nrm)
				faces.add_vertex(v)
		var tri := Geometry2D.triangulate_polygon(poly)
		for k in tri:
			faces.set_color(fire)
			faces.set_uv(Vector2(4.2, 0))
			faces.set_uv2(Vector2.ZERO)
			faces.set_normal(fwd)
			faces.add_vertex(inner[k])

func _corn(at: Vector3, h: float) -> void:
	var stalk := mat(Color("#4A4232"), Color("#9A8A5A"), 0, h, 0.85)
	cyl(at + Vector3(0, h * 0.5, 0), 0.035, 0.06, h, stalk, 5, Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.06, 0.06)), false)
	var leaf := CylinderMesh.new()
	leaf.top_radius = 0.0
	leaf.bottom_radius = 0.09
	leaf.height = 1.1
	leaf.radial_segments = 4
	leaf.rings = 1
	for k in 5:
		var y := h * (0.25 + k * 0.14)
		var a := rng.randf() * TAU
		var droop := rng.randf_range(0.9, 1.5)
		var b := Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), -droop)
		_place(leaf, stalk, at + Vector3(0, y, 0) + b * Vector3(0, 0.5, 0), (Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), -droop)).get_euler(), Vector3(1, 1, 0.22), false)
	for k in 3:
		cyl(at + Vector3(0, h + 0.15, 0), 0.0, 0.015, 0.4, mat(Color("#B8A060"), Color("#E0C880"), 0, 9, 0.8), 3, Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)), false)
	if rng.randf() > 0.5:
		ball(at + Vector3(0.1, h * 0.6, 0.05), 0.08, mat(Color("#8A7A3A"), Color("#C8B060"), 0, 9, 0.7), Vector3(1, 2.4, 1), 6, Vector3(0.3, 0, 0.3), false)

# ---- vines -----------------------------------------------------------------------
## A low vine curling across the very front, below the fighters' feet.
func _front_vine() -> void:
	var stem := mat(Color("#2E4A22"), Color("#5A7A32"), 0, 0.3, 0.8)
	var leaf := mat(Color("#3A6A2E"), Color("#6AA04A"), 0, 0.3, 0.6)
	var pts := []
	var rad := []
	var x := -3.6
	while x < 3.4:
		pts.append(Vector3(x, ground_y(x, 3.35 + 0.2 * sin(x * 1.7)) + 0.04, 3.35 + 0.2 * sin(x * 1.7)))
		rad.append(0.035)
		x += 0.3
	tube(Vector3.ZERO, pts, rad, stem, 5, false)
	for i in range(2, pts.size() - 1, 3):
		var p: Vector3 = pts[i]
		_leaf(p + Vector3(0, 0, rng.randf_range(-0.2, 0.25)), rng.randf_range(1.1, 1.5), leaf)
		if rng.randf() < 0.6:
			_tendril(p, 1.0)
	# the two pale ghost pumpkins on the front vine, the patch's accent
	_pumpkin(Vector3(-1.2, 0, 3.7), 0.42, false, true)
	_pumpkin(Vector3(1.9, 0, 3.6), 0.36, false, true)


func _vine_row(zl: float, side: float) -> void:
	var stem := mat(Color("#2E4A22"), Color("#5A7A32"), 0, 0.3, 0.8)
	var leaf := mat(Color("#3A6A2E"), Color("#6AA04A"), 0, 0.3, 0.6)
	var leaf2 := mat(Color("#4A7A32"), Color("#80B058"), 0, 0.3, 0.6)
	for seg in [[-11.0, -5.2], [5.2, 11.0]]:
		var x: float = seg[0]
		var pts := []
		var rad := []
		var wob := rng.randf() * TAU
		while x < seg[1]:
			var z := zl + side * (0.35 * sin(x * 1.3 + wob) + 0.15 * sin(x * 3.1))
			pts.append(Vector3(x, ground_y(x, z) + 0.05 + 0.03 * sin(x * 4.0), z))
			rad.append(0.035)
			x += 0.35
		tube(Vector3.ZERO, pts, rad, stem, 5, false)
		for i in range(1, pts.size() - 1, 2):
			var p: Vector3 = pts[i]
			var lm := leaf if i % 4 == 1 else leaf2
			var lp := p + Vector3(rng.randf_range(-0.1, 0.1), 0.0, side * rng.randf_range(0.15, 0.4))
			lp.y = ground_y(lp.x, lp.z) + 0.03
			_leaf(lp, rng.randf_range(1.2, 1.7), lm)
			if rng.randf() < 0.45:
				_tendril(p, side)
		# pumpkins growing on the vine, kept low and off the fighters' feet
		for k in 2:
			var px := lerpf(seg[0], seg[1], 0.25 + k * 0.5) + rng.randf_range(-0.6, 0.6)
			var ps := rng.randf_range(0.45, 0.62) if side < 0 else rng.randf_range(0.38, 0.5)
			_pumpkin(Vector3(px, 0, zl + side * 0.55), ps, false)

## A big pumpkin leaf (round 7): five rounded lobes with soft toothed edges
## round a notch at the stalk. The blade is a real shape now, not a flat
## cutout: the whole leaf cups up from the stalk, each lobe arches over its
## raised main vein and dips into the sinus beside it, and one or two lobe
## tips curl up and over so the paler underside shows. Colour drifts from
## deep green to a few tired yellowing leaves. Built into the faces mesh (no
## shadow casting, so it costs no draw); veins are embossed by its shader.
## The six main-rng draws are kept so everything placed after stays put.
func _leaf(at: Vector3, s: float, _m: ShaderMaterial = null, autumn := false) -> void:
	var ry := rng.randf() * TAU
	var b := Basis(Vector3.UP, ry) * Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.12))
	var L := 0.42 * s
	var lift := 0.1 * s
	var A := 40
	var FR := [0.0, 0.16, 0.36, 0.58, 0.8, 1.0]
	var dark: Color = [Color("#22461C"), Color("#2A5222"), Color("#335E28"), Color("#3A6A2C")][rng.randi() % 3 + _lr.randi() % 2]
	var lite_c := Color("#78A84C").lerp(Color("#8CB454"), _lr.randf())
	var old := rng.randf() < 0.3
	var curl := rng.randf_range(0.05, 0.22)
	var sd := rng.randf() * 30.0
	var yellow := autumn or _lr.randf() < 0.14
	if autumn:
		L *= 0.45
		lift *= 0.2
		curl *= 0.6
	# per-lobe tip curl: most lie open, one or two roll up and over
	var lc := PackedFloat32Array()
	for k in 5:
		lc.append(_lr.randf_range(0.0, 0.12) if _lr.randf() < 0.65 else _lr.randf_range(0.2, 0.38))
	var cup := _lr.randf_range(0.16, 0.26)
	var P := PackedVector3Array(); var C := PackedColorArray(); var U2 := PackedVector2Array()
	var cols := A + 1
	for k in FR.size():
		var f: float = FR[k]
		for j in cols:
			var u := float(j) / A
			var th := lerpf(-PI + 0.3, PI - 0.3, u) + PI * 0.5
			var lw := u * 5.0
			var li := clampi(int(lw), 0, 4)
			var lf := absf(fmod(lw, 1.0) - 0.5) * 2.0   # 0 at a lobe's centre line, 1 in the sinus
			var tooth := 0.03 * absf(sin(lw * PI * 3.0)) * smoothstep(0.6, 1.0, f)
			var R := L * (1.0 - 0.3 * pow(smoothstep(0.0, 1.0, lf), 1.6)) * (1.0 + tooth - 0.015)
			var tipc: float = lc[li] * (1.0 - lf * 0.7)
			var rc := smoothstep(0.62, 1.0, f)
			var r := R * f * (1.0 - 0.16 * tipc * rc * rc)
			var y := lift * (1.0 - f) * 0.6
			y += cup * L * f * f + curl * L * pow(f, 3.0)                  # the whole blade cups up
			y += 0.075 * L * sin(PI * minf(f * 1.15, 1.0)) * pow(1.0 - lf, 2.0)   # lobe arches over its vein
			y -= 0.05 * L * f * lf * lf                                    # and dips into the sinus
			y += 0.03 * L * f * sin(u * 5.0 * TAU + sd)                    # a gentle wave
			y += tipc * L * rc * rc * 0.9                                  # tip curls up and over
			P.append(at + b * Vector3(cos(th) * r, y, sin(th) * r))
			var col := dark.lerp(lite_c, clampf(0.12 + 0.42 * f + 0.28 * _nz(Vector3(u * 6.0, f * 3.0, sd)) + 0.12 * (1.0 - lf), 0.0, 1.0))
			if old:
				col = col.lerp(Color("#B0A040"), smoothstep(0.7, 1.0, f) * (0.5 + 0.5 * _nz(Vector3(u * 9.0, sd, 0))))
				col = col.lerp(Color("#5A4426"), smoothstep(0.74, 0.82, _nz(Vector3(u * 14.0, f * 6.0, sd))) * 0.6)
			if yellow:
				var yc: Color = Color("#C8B040") if not autumn else [Color("#D89A30"), Color("#C8A040"), Color("#A86A2A")][int(sd) % 3]
				col = col.lerp(yc, clampf(0.55 + 0.35 * f + 0.2 * (_nz(Vector3(u * 5.0, f * 4.0, sd + 3.0)) - 0.5), 0.0, 0.92))
				col = col.lerp(Color("#6A4A24"), smoothstep(0.7, 0.8, _nz(Vector3(u * 12.0, f * 5.0, sd))) * 0.5)
			C.append(_lin(col, lerpf(0.62, 1.0, f) * lerpf(1.0, 0.82, lf * f)))
			U2.append(Vector2(u, f))
	var ix := PackedInt32Array()
	for r in FR.size() - 1:
		for j in A:
			var a0 := r * cols + j
			ix.append_array(PackedInt32Array([a0, a0 + 1, a0 + cols, a0 + 1, a0 + 1 + cols, a0 + cols]))
	_face_mesh(P, C, U2, ix, Vector3.UP)
	if autumn:
		return
	# stalk down to the vine
	P = PackedVector3Array(); C = PackedColorArray(); U2 = PackedVector2Array()
	var c0 := at + b * Vector3(0, lift * 0.6, 0)
	var c1 := at + Vector3(0, 0.02, 0) - b * Vector3(0, 0, -L * 0.25)
	for k in 3:
		var t := float(k) / 2.0
		var c := c0.lerp(c1, t) + Vector3(0, 0.03 * sin(t * PI), 0)
		for j in 4:
			var a := TAU * j / 4.0
			P.append(c + Vector3(cos(a), 0, sin(a)) * 0.014 * s)
			C.append(_lin(Color("#5A8A3A"), 0.9))
			U2.append(Vector2(0.1, 0.0))
	ix = PackedInt32Array()
	for r in 2:
		for j in 4:
			var a0 := r * 4 + j
			var b0 := r * 4 + (j + 1) % 4
			ix.append_array(PackedInt32Array([a0, b0, a0 + 4, b0, b0 + 4, a0 + 4]))
	_face_mesh(P, C, U2, ix, Vector3.ZERO)

## Triangles into the faces mesh as leaf material, with smooth normals that
## agree with the winding (hint: the side the normals face, ZERO = outward).
func _face_mesh(P: PackedVector3Array, C: PackedColorArray, U2: PackedVector2Array, ix: PackedInt32Array, hint: Vector3) -> void:
	var N := _normals(P, ix, hint)
	for k in ix:
		faces.set_color(C[k])
		faces.set_uv(Vector2(0.0, 1.0))
		faces.set_uv2(U2[k])
		faces.set_normal(N[k])
		faces.add_vertex(P[k])

## Smooth normals consistent with Godot's winding; flips the winding in ix
## (in place) when the normals came out facing away from hint.
func _normals(P: PackedVector3Array, ix: PackedInt32Array, hint: Vector3) -> PackedVector3Array:
	var N := PackedVector3Array()
	N.resize(P.size())
	for t in range(0, ix.size(), 3):
		var a := P[ix[t]]
		var fn := (P[ix[t + 2]] - a).cross(P[ix[t + 1]] - a)
		N[ix[t]] += fn
		N[ix[t + 1]] += fn
		N[ix[t + 2]] += fn
	var ctr := Vector3.ZERO
	for p in P:
		ctr += p
	ctr /= maxf(1.0, P.size())
	var score := 0.0
	for i in P.size():
		N[i] = N[i].normalized() if N[i].length_squared() > 1e-12 else Vector3.UP
		score += N[i].dot(hint if hint != Vector3.ZERO else P[i] - ctr)
	if score < 0.0:
		for t in range(0, ix.size(), 3):
			var k := ix[t + 1]
			ix[t + 1] = ix[t + 2]
			ix[t + 2] = k
		for i in N.size():
			N[i] = -N[i]
	return N

func _nz(p: Vector3) -> float:
	return _fn.get_noise_3dv(p) * 0.5 + 0.5

static func _lin(c: Color, a := 1.0) -> Color:
	var l := c.srgb_to_linear()
	l.a = a
	return l

# ---- prop mesh (hay bales, burlap head) -------------------------------------------
func _padd(P: PackedVector3Array, N: PackedVector3Array, C: PackedColorArray, U: PackedVector2Array, U2: PackedVector2Array, ix: PackedInt32Array) -> void:
	var off: int = _pa.v.size()
	_pa.v.append_array(P)
	_pa.n.append_array(N)
	_pa.c.append_array(C)
	_pa.u.append_array(U)
	_pa.u2.append_array(U2)
	for k in ix:
		_pa.i.append(k + off)

## Any kit mesh into the prop mesh, coloured lo..hi by height.
func _pkit(mesh: Mesh, xf: Transform3D, lo: Color, hi: Color, y0: float, y1: float, mid: float) -> void:
	var arr := mesh.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var NN: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx = arr[Mesh.ARRAY_INDEX]
	var nb := xf.basis.inverse().transposed()
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	for i in V.size():
		var w := xf * V[i]
		P.append(w)
		N.append((nb * NN[i]).normalized())
		var t := clampf((w.y - y0) / maxf(0.001, y1 - y0), 0.0, 1.0)
		C.append(_lin(lo.lerp(hi, t * (0.8 + 0.4 * _nz(w * 4.0))), lerpf(0.6, 1.0, clampf(NN[i].y * 0.5 + 0.5, 0.0, 1.0))))
		U.append(Vector2(mid, 0))
		U2.append(Vector2.ZERO)
	var ix := PackedInt32Array()
	if idx == null or (idx as PackedInt32Array).is_empty():
		for i in V.size():
			ix.append(i)
	else:
		ix = idx
	_padd(P, N, C, U, U2, ix)

## A tube through pts into the prop mesh: optionally ridged (ridge = depth of
## five flutes) and twisted (radians over its length), shaded c0 -> c1 along
## it, with a pale cut cap at the end if asked. UV2 = (round, metres along).
func _ptube(pts: PackedVector3Array, rad: PackedFloat32Array, sides: int, c0: Color, c1: Color, id: float, ridge := 0.0, twist := 0.0, cap := false) -> void:
	var n := pts.size()
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var nx := Vector3.ZERO
	var along := 0.0
	if ridge > 0.0:
		sides = maxi(sides, 10)
	for i in n:
		var t := float(i) / (n - 1)
		var tg := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if i == 0:
			nx = tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT).normalized()
		else:
			nx = (nx - tg * nx.dot(tg)).normalized()
			along += pts[i].distance_to(pts[i - 1])
		var ny := tg.cross(nx).normalized()
		for j in sides:
			var a0 := TAU * j / sides
			var fl := cos(a0 * 5.0)
			var a := a0 + twist * t
			var d := nx * cos(a) + ny * sin(a)
			P.append(pts[i] + d * rad[i] * (1.0 + ridge * fl))
			N.append(d)
			C.append(_lin(c0.lerp(c1, t), lerpf(1.0, 0.5 + 0.5 * fl, signf(ridge))))
			U.append(Vector2(id, 0))
			U2.append(Vector2(a0, along))
	var ix := PackedInt32Array()
	for r in n - 1:
		for j in sides:
			var a0 := r * sides + j
			var b0 := r * sides + (j + 1) % sides
			ix.append_array(PackedInt32Array([a0, b0, a0 + sides, b0, b0 + sides, a0 + sides]))
	if cap:
		var tg := (pts[n - 1] - pts[n - 2]).normalized()
		var ci := P.size()
		P.append(pts[n - 1] + tg * rad[n - 1] * 0.15)
		N.append(tg)
		C.append(_lin(Color("#C8B888"), 0.8))
		U.append(Vector2(id, 0))
		U2.append(Vector2.ZERO)
		var base := (n - 1) * sides
		for j in sides:
			P.append(P[base + j])
			N.append(tg)
			C.append(_lin(Color("#B0A070"), 0.9))
			U.append(Vector2(id, 0))
			U2.append(Vector2.ZERO)
		for j in sides:
			ix.append_array(PackedInt32Array([ci, ci + 1 + j, ci + 1 + (j + 1) % sides]))
	_padd(P, N, C, U, U2, ix)

## A foreground prop built in its own meshes (the prop mesh, its glowing faces,
## and any nodes it adds), so the fight camera can move it out of a close-up.
## The pale ghost pumpkins keep their own shared mesh.
func _front_piece(tag: String, make: Callable) -> void:
	var kp := _pa
	var kf := faces
	_pa = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "u2": PackedVector2Array(), "i": PackedInt32Array()}
	faces = SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n0 := get_child_count()
	make.call()
	for i in range(n0, get_child_count()):
		get_child(i).set_meta("front", tag)
	_pfront.append([tag, _pa, faces])
	_pa = kp
	faces = kf

func _prop_commit() -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _pa.v
	arr[Mesh.ARRAY_NORMAL] = _pa.n
	arr[Mesh.ARRAY_COLOR] = _pa.c
	arr[Mesh.ARRAY_TEX_UV] = _pa.u
	arr[Mesh.ARRAY_TEX_UV2] = _pa.u2
	arr[Mesh.ARRAY_INDEX] = _pa.i
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = PROP
	_stage(m, true)
	# the lantern first, then the jack-o'-lanterns nearest the camera
	var rest := _warm.slice(1)
	rest.sort_custom(func(p, q): return p.z > q.z)
	var keep := _warm.slice(0, 1) + rest
	var lv := PackedVector4Array()
	for l in keep.slice(0, 6):
		lv.append(l)
	while lv.size() < 6:
		lv.append(Vector4(0, -100, 0, 0.001))
	m.set_shader_parameter("lights", lv)
	m.set_shader_parameter("light_count", mini(_warm.size(), 6))
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.set_meta("keep", true)
	add_child(mi)
	for f in _pfront:
		var d: Dictionary = f[1]
		if d.i.is_empty():
			continue
		var fa := []
		fa.resize(Mesh.ARRAY_MAX)
		fa[Mesh.ARRAY_VERTEX] = d.v
		fa[Mesh.ARRAY_NORMAL] = d.n
		fa[Mesh.ARRAY_COLOR] = d.c
		fa[Mesh.ARRAY_TEX_UV] = d.u
		fa[Mesh.ARRAY_TEX_UV2] = d.u2
		fa[Mesh.ARRAY_INDEX] = d.i
		var fm := ArrayMesh.new()
		fm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fa)
		var fi := MeshInstance3D.new()
		fi.mesh = fm
		fi.material_override = m
		fi.set_meta("keep", true)
		fi.set_meta("front", f[0])
		add_child(fi)
	if not _gh.i.is_empty():
		var ga := []
		ga.resize(Mesh.ARRAY_MAX)
		ga[Mesh.ARRAY_VERTEX] = _gh.v
		ga[Mesh.ARRAY_NORMAL] = _gh.n
		ga[Mesh.ARRAY_COLOR] = _gh.c
		ga[Mesh.ARRAY_TEX_UV] = _gh.u
		ga[Mesh.ARRAY_TEX_UV2] = _gh.u2
		ga[Mesh.ARRAY_INDEX] = _gh.i
		var gm := ArrayMesh.new()
		gm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ga)
		var gi := MeshInstance3D.new()
		gi.mesh = gm
		gi.material_override = m
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.set_meta("keep", true)
		add_child(gi)

## Round 7: a curly tendril, a light yellow-green wire that runs out from the
## vine and winds into a tapering spring, in the faces mesh (leaf branch, no
## draw). One main-rng draw as before so the placement after it is unchanged.
func _tendril(at: Vector3, side: float) -> void:
	var a0 := rng.randf() * TAU
	var d := Vector3(cos(a0), 0.0, sin(a0) * 0.5 + side * 0.6).normalized()
	var nx := d.cross(Vector3.UP).normalized()
	var pts := PackedVector3Array(); var rad := PackedFloat32Array()
	var o := at + Vector3(0, 0.03, 0)
	var run := _lr.randf_range(0.14, 0.24)
	for k in 6:
		var t := float(k) / 5.0
		pts.append(o + d * run * t + Vector3.UP * (0.09 * sin(t * PI * 0.6)) + nx * 0.03 * sin(t * PI))
		rad.append(0.012)
	var ax := (d * 0.75 + Vector3.UP * 0.35).normalized()
	var e1 := ax.cross(Vector3.UP).normalized()
	if e1.length_squared() < 0.01:
		e1 = nx
	var e2 := ax.cross(e1).normalized()
	var turns := _lr.randf_range(2.5, 3.8)
	var hs := pts[pts.size() - 1]
	var r0 := _lr.randf_range(0.05, 0.07)
	var dirn := 1.0 if _lr.randf() < 0.5 else -1.0
	var M := 40
	for k in range(1, M + 1):
		var t := float(k) / M
		var a := dirn * t * turns * TAU
		var rr := r0 * (1.0 - 0.55 * t)
		var ctr := hs + ax * (0.11 * t) + e1 * r0
		pts.append(ctr - e1 * cos(a) * rr + e2 * sin(a) * rr)
		rad.append(lerpf(0.011, 0.006, t))
	_ftube(pts, rad, 5, Color("#6E9A36"), Color("#A8C858"))

## A tube in the faces mesh (leaf material), shaded c0 -> c1 along it.
func _ftube(pts: PackedVector3Array, rad: PackedFloat32Array, sides: int, c0: Color, c1: Color) -> void:
	var n := pts.size()
	var nx := Vector3.ZERO
	var ring := []
	for i in n:
		var tg := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if i == 0:
			nx = tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT).normalized()
		else:
			nx = (nx - tg * nx.dot(tg)).normalized()
		var ny := tg.cross(nx).normalized()
		var rr := []
		for j in sides:
			var a := TAU * j / sides
			var dd := nx * cos(a) + ny * sin(a)
			rr.append([pts[i] + dd * rad[i], dd])
		ring.append(rr)
	for i in n - 1:
		var t0 := float(i) / (n - 1)
		var t1 := float(i + 1) / (n - 1)
		for j in sides:
			var j2 := (j + 1) % sides
			for q in [[i, j, t0], [i, j2, t0], [i + 1, j, t1], [i, j2, t0], [i + 1, j2, t1], [i + 1, j, t1]]:
				var v: Array = ring[q[0]][q[1]]
				faces.set_color(_lin(c0.lerp(c1, q[2]), 1.0))
				faces.set_uv(Vector2(0.0, 1.0))
				faces.set_uv2(Vector2(0.1, 0.0))
				faces.set_normal(v[1])
				faces.add_vertex(v[0])

## Round 7: the trodden path. The ruts, prints, pebbles and damp patches are
## painted in the soil shader; this adds the loose stuff that sits on top:
## small clods and pebbles, stray straw and a few fallen leaves, all kept to
## the lane's margins so the middle under the fighters stays calm. Everything
## goes in the prop and faces meshes (no draws) and uses its own rng.
func _lane_dress() -> void:
	var keep := rng
	rng = _lr
	# clods and pebbles, thicker toward the edges
	var placed := 0
	var tries := 0
	while placed < 46 and tries < 2000:
		tries += 1
		var x := rng.randf_range(-7.2, 7.2)
		var lz := rng.randf_range(-1.75, 1.75)
		var a := absf(lz)
		if a < 0.5 or rng.randf() > smoothstep(0.45, 1.5, a):
			continue
		var z := 0.2 + lz
		placed += 1
		var y := ground_y(x, z)
		var peb := rng.randf() < 0.45
		var r := rng.randf_range(0.022, 0.05) if peb else rng.randf_range(0.03, 0.07)
		var xf := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))).scaled(Vector3(1.25, 0.55 if peb else 0.62, 1.0)), Vector3(x, y + r * 0.18, z))
		if peb:
			var c := Color("#8A8478").lerp(Color("#B0A890"), rng.randf())
			_pkit(_sphere(r, 4), xf, c.darkened(0.35), c, y, y + r * 0.6, 6.0)
		else:
			var c := Color("#5E4430").lerp(Color("#8A6A4A"), rng.randf())
			_pkit(lumpy(_sphere(r, 4), r * 0.35, 1.2, rng.randi() % 6), xf, c.darkened(0.3), c, y, y + r, 3.0)
	# stray straw: two to four strands, lying flat, along the margins
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var ix := PackedInt32Array()
	placed = 0
	tries = 0
	while placed < 26 and tries < 2000:
		tries += 1
		var x := rng.randf_range(-7.0, 7.0)
		var lz := rng.randf_range(-1.7, 1.7)
		if absf(lz) < 0.6:
			continue
		placed += 1
		var a0 := rng.randf() * TAU
		for k in rng.randi_range(2, 4):
			var a := a0 + rng.randf_range(-0.9, 0.9)
			var d := Vector3(cos(a), rng.randf_range(0.0, 0.06), sin(a)).normalized()
			var ln := rng.randf_range(0.08, 0.18)
			var px := x + rng.randf_range(-0.08, 0.08)
			var pz := 0.2 + lz + rng.randf_range(-0.06, 0.06)
			var p0 := Vector3(px, ground_y(px, pz) + 0.01, pz)
			var p1 := p0 + d * ln
			var wv := d.cross(Vector3.UP).normalized() * rng.randf_range(0.005, 0.0075)
			var i0 := P.size()
			var col := Color("#E2D29A").lerp(Color("#BCA870"), rng.randf())
			for q in [p0 - wv, p0 + wv, p1 + wv * 0.4, p1 - wv * 0.4]:
				P.append(q)
				N.append(Vector3.UP)
				C.append(_lin(col, rng.randf_range(0.8, 1.0)))
				U.append(Vector2(10.0, 0))
				U2.append(Vector2.ZERO)
			ix.append_array(PackedInt32Array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3]))
	_padd(P, N, C, U, U2, ix)
	# a soft fringe of short grass and weeds where the path meets the beds:
	# low clumps of blades in the faces mesh, thick at the bed side, thinning
	# out onto the path
	placed = 0
	tries = 0
	while placed < 230 and tries < 4000:
		tries += 1
		var x := rng.randf_range(-7.6, 7.6)
		var sd := -1.0 if rng.randf() < 0.5 else 1.0
		var e := rng.randf_range(1.15, 2.05) + 0.1 * sin(x * 1.7 + sd)
		if rng.randf() > smoothstep(1.1, 1.75, e):
			continue
		if absf(x) > 6.2 and rng.randf() < 0.5:
			continue
		placed += 1
		var z := 0.2 + sd * e
		var y := ground_y(x, z)
		var hk := rng.randf_range(0.6, 1.0) * smoothstep(1.0, 1.8, e)
		for k in rng.randi_range(4, 7):
			var a := rng.randf() * TAU
			var bx := x + cos(a) * rng.randf_range(0.0, 0.05)
			var bz := z + sin(a) * rng.randf_range(0.0, 0.05)
			var h := rng.randf_range(0.06, 0.15) * hk + 0.03
			var lean := Vector3(cos(a), 0, sin(a)) * h * rng.randf_range(0.2, 0.55)
			var w := Vector3(-sin(a), 0, cos(a)) * rng.randf_range(0.007, 0.011)
			var b0 := Vector3(bx, y - 0.01, bz)
			var tip := b0 + Vector3(0, h, 0) + lean
			var mid := b0 + Vector3(0, h * 0.55, 0) + lean * 0.3
			var root_c := _lin(Color("#2A3A1E"), 0.7)
			var mid_c := _lin(Color("#4E6A2E").lerp(Color("#6A7A34"), rng.randf()), 0.9)
			var tip_c := _lin(Color("#8AA048").lerp(Color("#B0A85A"), rng.randf()), 1.0)
			var nrm := (Vector3.UP * 0.7 - lean.normalized() * 0.3).normalized()
			for v in [[b0 - w, root_c], [b0 + w, root_c], [mid + w * 0.7, mid_c], [b0 - w, root_c], [mid + w * 0.7, mid_c], [mid - w * 0.7, mid_c], [mid - w * 0.7, mid_c], [mid + w * 0.7, mid_c], [tip, tip_c]]:
				faces.set_color(v[1])
				faces.set_uv(Vector2(0.0, 1.0))
				faces.set_uv2(Vector2(0.1, 0.0))
				faces.set_normal(nrm)
				faces.add_vertex(v[0])
	# a few fallen, yellowing leaves blown onto the path
	for q in [[-6.2, -1.25], [-3.9, 1.35], [-1.4, -1.45], [0.9, 1.5], [2.6, -1.2], [4.8, 1.3], [6.4, -1.4], [-5.0, 1.55], [3.7, 1.62]]:
		var x: float = q[0] + rng.randf_range(-0.3, 0.3)
		var z: float = 0.2 + q[1]
		_leaf(Vector3(x, ground_y(x, z) + 0.012, z), rng.randf_range(0.55, 0.8), null, true)
	rng = keep

# ---- farm ------------------------------------------------------------------------
func _bales(at: Vector3) -> void:
	at.y = ground_y(at.x, at.z) - 0.05
	_bale(at + Vector3(-0.2, 0, 0), 0.3)
	_bale(at + Vector3(0.9, 0, 1.0), -0.2)
	_bale(at + Vector3(0.35, 0.9, 0.5), 0.1)
	_pumpkin(at + Vector3(0.35, 1.8 - ground_y(at.x + 0.35, at.z + 0.5), 0.5), 0.55, true)
	var hc := at + Vector3(-1.4, 0, 1.2)
	hc.y = ground_y(hc.x, hc.z)
	hay_clump(hc, 0.8)

## A hay bale: pale straw (not orange), soft rounded edges, the straw
## bulging between two twine bands that bite into it, a slight sag on top,
## bristly cut ends, loose wisps sticking out, dirt soaked up at the foot.
func _bale(at: Vector3, ry: float) -> void:
	var b := Basis(Vector3.UP, ry)
	var size := Vector3(1.8, 0.9, 1.0)
	# round 6: the old grid (10 x 5 x 6) put a single row of vertices in the
	# 0.17 m rounding, so every edge was one flat chamfer and the bale read
	# as a box. A denser grid, pulled toward the edges (sine remap below),
	# puts three or four rows in a wider round, and every face pillows out.
	var rr := 0.22
	var bm := BoxMesh.new()
	bm.size = size
	bm.subdivide_width = 15
	bm.subdivide_height = 8
	bm.subdivide_depth = 9
	var arr := bm.get_mesh_arrays()
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var NN: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var h := size * 0.5 - Vector3(rr, rr, rr)
	var sd := rng.randf() * 20.0
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var base := at + Vector3(0, 0.45, 0)
	var e := size * 0.5
	for i in V.size():
		var v := V[i]
		v = Vector3(e.x * sin(clampf(v.x / e.x, -1.0, 1.0) * PI * 0.5), e.y * sin(clampf(v.y / e.y, -1.0, 1.0) * PI * 0.5), e.z * sin(clampf(v.z / e.z, -1.0, 1.0) * PI * 0.5))
		var c := Vector3(clampf(v.x, -h.x, h.x), clampf(v.y, -h.y, h.y), clampf(v.z, -h.z, h.z))
		var d := v - c
		if d.length() < 0.0001:
			d = NN[i]
		var n0 := d.normalized()
		v = c + n0 * rr
		# pillow: each face bulges a little in its middle
		var fq := Vector3(c.x / h.x, c.y / h.y, c.z / h.z)
		var pil := (1.0 - fq.x * fq.x * absf(n0.y + n0.z)) * (1.0 - fq.y * fq.y * absf(n0.x + n0.z)) * (1.0 - fq.z * fq.z * absf(n0.x + n0.y))
		v += n0 * 0.035 * clampf(pil, 0.0, 1.0)
		var side := 1.0 - absf(n0.x)
		var g := 0.0
		for x0 in [-0.45, 0.45]:
			g = maxf(g, 1.0 - smoothstep(0.03, 0.09, absf(v.x - x0)))
		g *= side
		v -= n0 * 0.035 * g
		v += n0 * side * 0.025 * (1.0 - g) * sin(clampf((absf(v.x) - 0.45) / 0.45, -1.0, 1.0) * PI * 0.5 + PI * 0.5)
		v += n0 * 0.014 * (_nz(v * 5.0 + Vector3(sd, 0, 0)) - 0.5) * 2.0
		if v.y > 0.0:
			v.y -= 0.025 * (1.0 - pow(v.x / 0.9, 2.0)) * (v.y / 0.45)
		P.append(base + b * v)
		N.append(b * n0)
		var t := clampf(v.y / 0.9 + 0.5, 0.0, 1.0)
		var col := Color("#C9C690").lerp(Color("#FBF8DA"), t * 0.65 + _nz(v * 2.5 + Vector3(0, sd, 0)) * 0.35)
		col = col.lerp(Color("#B4BA84"), smoothstep(0.62, 0.8, _nz(v * 1.7 + Vector3(sd, sd, 0))) * 0.35)
		C.append(_lin(col, clampf(1.0 - g * 0.55, 0.0, 1.0)))
		U.append(Vector2(0.0, v.x))
		U2.append(Vector2(v.y, v.z))
	_padd(P, N, C, U, U2, ix)
	# loose wisps poking out of the faces
	P = PackedVector3Array(); N = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array()
	var wi := PackedInt32Array()
	for k in 70:
		var face := rng.randi() % 3
		var o: Vector3
		var nd: Vector3
		match face:
			0:
				o = Vector3(rng.randf_range(-0.85, 0.85), 0.43, rng.randf_range(-0.45, 0.45)); nd = Vector3.UP
			1:
				o = Vector3(rng.randf_range(-0.85, 0.85), rng.randf_range(-0.35, 0.4), 0.5); nd = Vector3.BACK
			_:
				o = Vector3(0.9 * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(-0.35, 0.4), rng.randf_range(-0.45, 0.45)); nd = Vector3(signf(o.x), 0, 0)
		if absf(absf(o.x) - 0.45) < 0.08:
			continue
		var dir := (nd * 0.6 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.6), rng.randf_range(-1, 1)) * 0.6).normalized()
		var ln := rng.randf_range(0.08, 0.24)
		var wv := dir.cross(nd if absf(dir.dot(nd)) < 0.95 else Vector3.RIGHT).normalized() * 0.008
		var p0 := base + b * (o - dir * 0.03)
		var p1 := base + b * (o + dir * ln)
		var i0 := P.size()
		for q in [p0 - b * wv, p0 + b * wv, p1 + b * wv * 0.3, p1 - b * wv * 0.3]:
			P.append(q)
			N.append(b * nd)
			C.append(_lin(Color("#F4E8B4").lerp(Color("#D2C48A"), rng.randf()), 1.0))
			U.append(Vector2(1.0, 0))
			U2.append(Vector2.ZERO)
		wi.append_array(PackedInt32Array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3]))
	_padd(P, N, C, U, U2, wi)

## The hero scarecrow (round 4): plaid flannel shirt and patched denim
## overalls, straw bursting from cuffs, collar and boots, a burlap sack head
## with a wide stitched grin and two glowing button eyes, a floppy hat, a crow
## on one arm and a lantern hanging from the other that lights him (the prop
## shader paints its light on everything in the prop mesh nearby).
func _scarecrow(at: Vector3, k: float) -> void:
	at.y = ground_y(at.x, at.z) - 0.05
	var S := func(v: Vector3) -> Vector3: return at + v * k
	var X := func(v: Vector3) -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ONE * k), at + v * k)
	var wood_lo := Color("#3E2E20")
	var wood_hi := Color("#6E5238")
	var y0 := at.y
	var y1 := at.y + 4.0 * k
	_pkit(rbox_mesh(Vector3(0.16, 3.2, 0.16), 0.04), X.call(Vector3(0, 1.6, 0)), wood_lo, wood_hi, y0, y1, 5.0)
	_pkit(rbox_mesh(Vector3(2.4, 0.14, 0.14), 0.04), X.call(Vector3(0, 2.5, 0)), wood_lo, wood_hi, y0, y1, 5.0)
	var plaid_lo := Color("#9A2622")
	var plaid_hi := Color("#D8483A")
	var den_lo := Color("#2A4472")
	var den_hi := Color("#5A7CB0")
	_pkit(rbox_mesh(Vector3(0.95, 1.05, 0.5), 0.15), Transform3D(Basis(Vector3(0, 0, 1), 0.04).scaled(Vector3.ONE * k), S.call(Vector3(0, 2.15, 0))), plaid_lo, plaid_hi, y0 + 1.6 * k, y0 + 2.8 * k, 8.0)
	_pkit(rbox_mesh(Vector3(0.98, 0.7, 0.52), 0.12), Transform3D(Basis(Vector3(0, 0, 1), 0.04).scaled(Vector3.ONE * k), S.call(Vector3(0, 1.85, 0.03))), den_lo, den_hi, y0 + 1.4 * k, y0 + 2.6 * k, 9.0)
	_pkit(rbox_mesh(Vector3(0.6, 0.45, 0.06), 0.03), X.call(Vector3(0, 2.3, 0.25)), den_lo, den_hi, y0 + 1.4 * k, y0 + 2.6 * k, 9.0)
	for sx in [-1.0, 1.0]:
		_pkit(rbox_mesh(Vector3(0.09, 0.4, 0.04), 0.01), Transform3D(Basis(Vector3(0, 0, 1), sx * -0.08).scaled(Vector3.ONE * k), S.call(Vector3(sx * 0.22, 2.55, 0.25))), den_lo, den_hi, y0 + 1.4 * k, y0 + 2.6 * k, 9.0)
		_pkit(rbox_mesh(Vector3(0.34, 0.5, 0.38), 0.1), Transform3D(Basis(Vector3(0, 0, 1), sx * 0.08).scaled(Vector3.ONE * k), S.call(Vector3(sx * 0.18, 1.3, 0.0))), den_lo, den_hi, y0 + 1.0 * k, y0 + 2.2 * k, 9.0)
		ball(S.call(Vector3(sx * 0.12, 2.42, 0.29)), 0.03 * k, mat(Color("#C8A040"), Color("#F0D878"), 0, 9, 0.3), Vector3.ONE, 6)
		# straw bursting out of the trouser legs
		for q in 6:
			var a := TAU * q / 6.0
			cyl(S.call(Vector3(sx * 0.2 + cos(a) * 0.08, 0.96, sin(a) * 0.08)), 0.008 * k, 0.03 * k, 0.32 * k, mat(Color("#C8A040"), Color("#F0D070"), y0 + 0.7 * k, y0 + 1.2 * k, 0.9), 3, Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5 - sx * 0.2), false)
	box(S.call(Vector3(0.22, 1.95, 0.3)), Vector3(0.22, 0.2, 0.02) * k, mat(Color("#C8A040"), Color("#E0C060")), Vector3(0, 0, 0.2), 0.01)
	box(S.call(Vector3(-0.25, 1.68, 0.3)), Vector3(0.18, 0.18, 0.02) * k, mat(Color("#A84A3A"), Color("#C8604A")), Vector3(0, 0, -0.15), 0.01)
	for sx in [-1.0, 1.0]:
		_pkit(rbox_mesh(Vector3(0.7, 0.32, 0.32), 0.12), Transform3D(Basis(Vector3(0, 0, 1), sx * 0.1).scaled(Vector3.ONE * k), S.call(Vector3(sx * 0.85, 2.45, 0))), plaid_lo, plaid_hi, y0 + 2.0 * k, y0 + 3.0 * k, 8.0)
		for q in 7:
			cyl(S.call(Vector3(sx * (1.28 + rng.randf() * 0.06), 2.43 + rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))), 0.006 * k, 0.022 * k, rng.randf_range(0.22, 0.36) * k, mat(Color("#C8A040"), Color("#F0D070"), y0 + 2.2 * k, y0 + 2.7 * k, 0.9), 3, Vector3(rng.randf_range(-0.5, 0.5), 0, sx * (PI * 0.5 + rng.randf_range(-0.5, 0.5))), false)
	for q in 11:
		var a := TAU * q / 11.0
		cyl(S.call(Vector3(cos(a) * 0.18, 2.72, sin(a) * 0.14)), 0.006 * k, 0.022 * k, 0.26 * k, mat(Color("#C8A040"), Color("#F0D070"), y0 + 2.5 * k, y0 + 3.0 * k, 0.9), 3, Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7), false)
	# burlap sack head, cinched with twine
	var hc: Vector3 = S.call(Vector3(0, 3.18, 0))
	_pkit(lumpy(_sphere(0.42, 16), 0.04, 5.0, 2), Transform3D(Basis.from_scale(Vector3(1, 1.05, 0.95) * k), hc), Color("#A6855A"), Color("#EACC9A"), y0 + 2.8 * k, y0 + 3.6 * k, 2.0)
	torus(S.call(Vector3(0, 2.86, 0)), 0.16 * k, 0.2 * k, mat(Color("#5A3A22")), Vector3.ZERO, 12)
	var thread := mat(Color("#1A1418"))
	var surf := func(x: float, y: float) -> Vector3:
		var zz := sqrt(maxf(0.0, 0.42 * 0.42 - x * x - y * y)) * 0.95
		return hc + Vector3(x, y, zz + 0.01) * k
	# glowing button eyes: a dark button rim round a warm glow, cross-stitched on
	var ph := rng.randf()
	for sx in [-1.0, 1.0]:
		var e: Vector3 = surf.call(sx * 0.15, 0.09)
		var en := (e - hc).normalized()
		var eb := Basis.looking_at(-en, Vector3.UP)
		_pkit(_torus_mesh(0.045, 0.075), Transform3D(eb * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * k), e), Color("#1E1612"), Color("#3A2A20"), 0, 1, 6.0)
		var disc := CylinderMesh.new()
		disc.top_radius = 0.05
		disc.bottom_radius = 0.05
		disc.height = 0.012
		disc.radial_segments = 12
		disc.rings = 1
		_vc(faces, disc, Transform3D(eb * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * k), e + en * 0.006 * k), Color(1.0, 0.82, 0.3, ph), Vector2(4.5, 0))
		for sg in [-1.0, 1.0]:
			box(e + en * 0.014 * k, Vector3(0.09, 0.012, 0.01) * k, thread, (eb * Basis(Vector3(0, 0, 1), sg * 0.78)).get_euler(), 0.003, false)
	# a wide stitched grin
	var gp := []
	var gr := []
	for q in 9:
		var x := -0.24 + q * 0.06
		gp.append(surf.call(x, -0.12 + 0.11 * pow(x / 0.24, 2.0)) - hc)
		gr.append(0.012 * k)
	tube(hc, gp, gr, thread, 4, false)
	for q in 7:
		var x := -0.18 + q * 0.06
		var c0: Vector3 = surf.call(x, -0.12 + 0.11 * pow(x / 0.24, 2.0))
		box(c0 + (c0 - hc).normalized() * 0.006 * k, Vector3(0.012, 0.075, 0.012) * k, thread, Vector3(0, 0, -x * 1.6), 0.003, false)
	# floppy hat
	var hat_lo := Color("#3A2A1E")
	var hat_hi := Color("#6A5034")
	var brim := CylinderMesh.new()
	brim.top_radius = 0.72
	brim.bottom_radius = 0.76
	brim.height = 0.05
	brim.radial_segments = 18
	brim.rings = 1
	_pkit(brim, Transform3D(Basis(Vector3.RIGHT, 0.1).scaled(Vector3.ONE * k), S.call(Vector3(0, 3.52, 0))), hat_lo, hat_hi, y0 + 3.4 * k, y0 + 3.7 * k, 6.0)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.2
	cone.bottom_radius = 0.36
	cone.height = 0.42
	cone.radial_segments = 14
	cone.rings = 2
	_pkit(cone, Transform3D(Basis.from_euler(Vector3(0.08, 0, 0.14)).scaled(Vector3.ONE * k), S.call(Vector3(0.03, 3.74, 0))), hat_lo, hat_hi, y0 + 3.5 * k, y0 + 4.0 * k, 6.0)
	_pkit(_torus_mesh(0.33, 0.38), Transform3D(Basis(Vector3.RIGHT, 0.08).scaled(Vector3.ONE * k), S.call(Vector3(0, 3.6, 0.02))), Color("#C85A1A"), Color("#F07A2A"), 0, 1, 6.0)
	# the lantern hanging from his right arm
	var hook: Vector3 = S.call(Vector3(1.08, 2.43, 0))
	var iron := mat(Color("#1A1A20"), Color("#3A3A44"), 0, 9, 0.5)
	for q in 3:
		torus(hook - Vector3(0, (0.06 + q * 0.07) * k, 0), 0.015 * k, 0.03 * k, iron, Vector3(0, q * PI * 0.5, PI * 0.5), 8)
	var lc := hook - Vector3(0, 0.48 * k, 0)
	cyl(lc + Vector3(0, 0.2, 0) * k, 0.02 * k, 0.14 * k, 0.1 * k, iron, 8)
	box(lc + Vector3(0, 0.14, 0) * k, Vector3(0.22, 0.03, 0.22) * k, iron, Vector3(0, 0.3, 0), 0.01)
	box(lc - Vector3(0, 0.14, 0) * k, Vector3(0.22, 0.04, 0.22) * k, iron, Vector3(0, 0.3, 0), 0.01)
	for q in 4:
		var a := 0.3 + PI * 0.25 + q * PI * 0.5
		cyl(lc + Vector3(cos(a) * 0.14, 0, sin(a) * 0.14) * k, 0.012 * k, 0.012 * k, 0.28 * k, iron, 4)
	torus(lc + Vector3(0, 0.29, 0) * k, 0.03 * k, 0.045 * k, iron, Vector3(PI * 0.5, 0, 0), 8)
	var glass := BoxMesh.new()
	glass.size = Vector3(0.2, 0.27, 0.2)
	_vc(faces, glass, Transform3D(Basis(Vector3.UP, 0.3).scaled(Vector3.ONE * k), lc), Color(1.0, 0.74, 0.32, ph), Vector2(5.0, 0))
	lamp(lc + Vector3(0, 0.2, 0.5), Color(1.0, 0.65, 0.3), 3.2, 6.5)
	_warm.append(Vector4(lc.x, lc.y, lc.z + 0.15, 4.2))
	_crow(S.call(Vector3(-1.02, 2.58, 0.02)), k, 0.15)

func _torus_mesh(r_in: float, r_out: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r_in
	t.outer_radius = r_out
	t.rings = 14
	t.ring_segments = 6
	return t

## A crow: plump body, round head with a glinting eye, a stout beak, folded
## wings with a blue-black sheen and a fanned tail, perched on two thin legs.
func _crow(at: Vector3, s: float, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var lo := Color("#0E0C14")
	var hi := Color("#2E2A40")
	var X := func(v: Vector3, sc: Vector3, rot: Basis) -> Transform3D: return Transform3D(b * rot * Basis.from_scale(sc * s), at + b * (v * s))
	_pkit(_sphere(0.16, 10), X.call(Vector3(0, 0.1, 0), Vector3(1.45, 1.0, 0.95), Basis(Vector3(0, 0, 1), 0.25)), lo, hi, at.y, at.y + 0.3 * s, 6.0)
	_pkit(_sphere(0.1, 10), X.call(Vector3(0.2, 0.24, 0), Vector3.ONE, Basis()), lo, hi, at.y, at.y + 0.35 * s, 6.0)
	for sz in [-1.0, 1.0]:
		_pkit(_sphere(0.12, 8), X.call(Vector3(-0.03, 0.13, sz * 0.1), Vector3(1.5, 0.55, 0.35), Basis(Vector3(0, 0, 1), 0.3)), lo, hi.lightened(0.08), at.y, at.y + 0.3 * s, 6.0)
		cyl(at + b * (Vector3(0.02, -0.04, sz * 0.05) * s), 0.008 * s, 0.008 * s, 0.1 * s, mat(Color("#2A2620")), 4, Vector3.ZERO, false)
		ball(at + b * (Vector3(0.26, 0.27, sz * 0.07) * s), 0.016 * s, glowmat(Color(1.0, 0.85, 0.3), 2.0), Vector3.ONE, 4, Vector3.ZERO, false)
	_pkit(rbox_mesh(Vector3(0.26, 0.03, 0.14), 0.01), X.call(Vector3(-0.26, 0.06, 0), Vector3.ONE, Basis(Vector3(0, 0, 1), 0.35)), lo, hi, 0, 1, 6.0)
	var beak := CylinderMesh.new()
	beak.top_radius = 0.0
	beak.bottom_radius = 0.035
	beak.height = 0.13
	beak.radial_segments = 6
	beak.rings = 1
	_pkit(beak, X.call(Vector3(0.33, 0.23, 0), Vector3.ONE, Basis(Vector3(0, 0, 1), -PI * 0.5 - 0.15)), Color("#C88A2A"), Color("#F0B040"), 0, 1, 6.0)

## A proper wheelbarrow resting on its wheel and legs: a tapered steel tray
## with a rolled rim, red paint chipped to rust, two wooden handles with worn
## grips, a spoked wheel on a fork, and pumpkins piled in and spilling out.
func _wheelbarrow(at: Vector3) -> void:
	at.y = ground_y(at.x, at.z)
	var f := Vector3(-0.94, 0, 0.34).normalized()   # toward the wheel
	var sd := Vector3.UP.cross(f).normalized()
	var L := func(fw: float, sw: float, h: float) -> Vector3: return at + f * fw + sd * sw + Vector3.UP * h
	var paint := Color("#C8342A")
	var top := [L.call(0.38, 0.34, 0.64), L.call(0.38, -0.34, 0.64), L.call(-0.48, -0.4, 0.62), L.call(-0.48, 0.4, 0.62)]
	var bot := [L.call(0.12, 0.2, 0.3), L.call(0.12, -0.2, 0.3), L.call(-0.36, -0.26, 0.3), L.call(-0.36, 0.26, 0.3)]
	var panels := [[bot[0], bot[1], bot[2], bot[3]], [top[0], top[1], bot[1], bot[0]], [top[1], top[2], bot[2], bot[1]], [top[2], top[3], bot[3], bot[2]], [top[3], top[0], bot[0], bot[3]]]
	var ctr := Vector3.ZERO
	for v in top + bot:
		ctr += v
	ctr /= 8.0
	for pn in panels:
		var nrm: Vector3 = (pn[1] - pn[0]).cross(pn[3] - pn[0]).normalized()
		var pc: Vector3 = (pn[0] + pn[1] + pn[2] + pn[3]) * 0.25
		if nrm.dot(pc - ctr) < 0.0:
			nrm = -nrm
		for side in 2:
			var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
			for v in pn:
				var vv: Vector3 = v - nrm * (0.012 if side == 1 else 0.0)
				P.append(vv)
				N.append(nrm if side == 0 else -nrm)
				var cc := paint if side == 0 else paint.darkened(0.25)
				var cav := 1.0 if side == 0 else lerpf(0.45, 0.8, smoothstep(at.y + 0.3, at.y + 0.62, vv.y))
				C.append(_lin(cc, cav))
				U.append(Vector2(7.0, 0))
				U2.append(Vector2.ZERO)
			_padd(P, N, C, U, U2, PackedInt32Array([0, 1, 2, 0, 2, 3]))
	# rolled rim
	var rim := PackedVector3Array(); var rr := PackedFloat32Array()
	for q in 5:
		rim.append(top[q % 4] + Vector3(0, 0.01, 0))
		rr.append(0.024)
	_ptube(rim, rr, 6, paint.lightened(0.05), paint.lightened(0.05), 7.0)
	# handles
	for sw in [-1.0, 1.0]:
		var hp := PackedVector3Array([L.call(0.28, sw * 0.18, 0.27), L.call(-0.2, sw * 0.25, 0.36), L.call(-0.75, sw * 0.3, 0.48), L.call(-1.2, sw * 0.32, 0.56)])
		_ptube(hp, PackedFloat32Array([0.026, 0.03, 0.03, 0.028]), 6, Color("#6A4A30"), Color("#9A7650"), 5.0)
		_ptube(PackedVector3Array([L.call(-1.0, sw * 0.315, 0.53), L.call(-1.24, sw * 0.32, 0.565)]), PackedFloat32Array([0.034, 0.034]), 6, Color("#3A2A1E"), Color("#4A3626"), 5.0)
		# legs
		_ptube(PackedVector3Array([L.call(-0.36, sw * 0.24, 0.32), L.call(-0.42, sw * 0.27, 0.03)]), PackedFloat32Array([0.016, 0.016]), 5, Color("#7A2A22"), Color("#5A2A20"), 7.0)
		_ptube(PackedVector3Array([L.call(-0.52, sw * 0.27, 0.025), L.call(-0.32, sw * 0.27, 0.025)]), PackedFloat32Array([0.02, 0.02]), 5, Color("#4A2A22"), Color("#4A2A22"), 7.0)
		# fork from the tray to the axle
		_ptube(PackedVector3Array([L.call(0.1, sw * 0.17, 0.3), L.call(0.48, sw * 0.07, 0.2)]), PackedFloat32Array([0.016, 0.014]), 5, paint, paint, 7.0)
	# spoked wheel
	var wc: Vector3 = L.call(0.5, 0.0, 0.2)
	var tire := TorusMesh.new()
	tire.inner_radius = 0.15
	tire.outer_radius = 0.2
	tire.rings = 20
	tire.ring_segments = 8
	_pkit(tire, Transform3D(Basis(f, PI * 0.5) * Basis.from_scale(Vector3(1, 1.4, 1)), wc), Color("#1E1C1A"), Color("#3A3632"), at.y, at.y + 0.4, 6.0)
	_ptube(PackedVector3Array([wc - sd * 0.06, wc + sd * 0.06]), PackedFloat32Array([0.035, 0.035]), 8, Color("#5A5A60"), Color("#5A5A60"), 7.0)
	for q in 8:
		var a := TAU * q / 8.0
		var d := f * cos(a) + Vector3.UP * sin(a)
		_ptube(PackedVector3Array([wc + d * 0.03, wc + d * 0.15]), PackedFloat32Array([0.008, 0.008]), 4, Color("#8A8A92"), Color("#8A8A92"), 7.0)
	# pumpkins piled in and spilling out
	var g := Vector3(at.x, 0, at.z)
	var gy := at.y
	var inside := func(p: Vector3, h: float) -> Vector3: return Vector3(p.x, gy + h - ground_y(p.x, p.z), p.z)
	_pumpkin(inside.call(g - f * 0.1 + sd * 0.07, 0.31), 0.34, false)
	_pumpkin(inside.call(g + f * 0.17 - sd * 0.13, 0.36), 0.27, false)
	_pumpkin(g + f * 0.95 + sd * 0.3, 0.36, false)
	_pumpkin(g + f * 0.62 - sd * 0.45, 0.24, false)

func _barn(at: Vector3) -> void:
	var ry := 0.4
	var b := Basis(Vector3.UP, ry)
	var red := mat(Color("#B8302A"), Color("#E04A3A"), at.y, at.y + 6, 0.85)
	var white := mat(Color("#E8E4EE"), Color("#FFFFFF"), at.y, at.y + 7, 0.7)
	box(at + Vector3(0, 2.5, 0), Vector3(7, 5, 5), red, Vector3(0, ry, 0), 0.1, false)
	for k in 14:
		box(at + b * Vector3(-3.25 + k * 0.5, 2.5, 2.52), Vector3(0.05, 4.9, 0.04), mat(Color("#7A1E1E")), Vector3(0, ry, 0), 0.01, false)
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(7.8, 2.6, 5.6)
	roof.mesh = pr
	roof.material_override = mat(Color("#22202E"), Color("#3A3848"), 5.0, 7.6, 0.8)
	roof.position = at + Vector3(0, 6.3, 0)
	roof.rotation.y = ry
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(roof)
	# white trim, big doors with a white X, a lit hayloft door
	var front := at + b * Vector3(0, 0, 2.56)
	for sx in [-1.0, 1.0]:
		box(front + b * Vector3(sx * 3.45, 2.5, 0), Vector3(0.18, 5.0, 0.08), white, Vector3(0, ry, 0), 0.02, false)
	box(front + b * Vector3(0, 4.95, 0), Vector3(7.0, 0.16, 0.08), white, Vector3(0, ry, 0), 0.02, false)
	box(front + b * Vector3(0, 1.4, 0.02), Vector3(2.8, 2.8, 0.06), mat(Color("#A02A26"), Color("#C83C34"), at.y, at.y + 3, 0.85), Vector3(0, ry, 0), 0.02, false)
	for k in 2:
		var dc := front + b * Vector3(-0.7 + k * 1.4, 1.4, 0.06)
		box(dc, Vector3(1.4, 2.8, 0.05), white, Vector3(0, ry, 0), 0.01, false)
		box(dc + b * Vector3(0, 0, 0.03), Vector3(1.22, 2.62, 0.05), mat(Color("#A02A26"), Color("#C83C34"), at.y, at.y + 3, 0.85), Vector3(0, ry, 0), 0.01, false)
		for sg in [-1.0, 1.0]:
			box(dc + b * Vector3(0, 0, 0.06), Vector3(0.14, 2.85, 0.05), white, Vector3(0, ry, 0), 0.01, false).rotate_object_local(Vector3(0, 0, 1), sg * 0.46)
	box(front + b * Vector3(0, 3.9, 0.03), Vector3(1.3, 1.1, 0.05), glowmat(Color(1.0, 0.72, 0.32), 3.0), Vector3(0, ry, 0), 0.02, false)
	box(front + b * Vector3(0, 3.9, 0.06), Vector3(1.5, 0.12, 0.05), white, Vector3(0, ry, 0), 0.01, false)
	box(front + b * Vector3(0, 4.45, 0.06), Vector3(1.5, 0.12, 0.05), white, Vector3(0, ry, 0), 0.01, false)
	box(front + b * Vector3(0, 4.75, 0.5), Vector3(0.12, 0.12, 1.0), white, Vector3(0, ry, 0), 0.01, false)
	# weathervane: a rooster over an arrow on the ridge
	var iron := mat(Color("#14141C"), Color("#2A2A34"), 0, 12, 0.5)
	var top := at + Vector3(0, 7.6, 0)
	cyl(top + Vector3(0, 0.6, 0), 0.03, 0.04, 1.2, iron, 5, Vector3.ZERO, false)
	box(top + Vector3(0, 1.0, 0), Vector3(1.0, 0.04, 0.04), iron, Vector3(0, ry + 0.6, 0), 0.01, false)
	cyl(top + Vector3(0, 1.0, 0) + Basis(Vector3.UP, ry + 0.6) * Vector3(0.55, 0, 0), 0.0, 0.08, 0.16, iron, 4, Vector3(0, ry + 0.6, -PI * 0.5), false)
	ball(top + Vector3(0, 1.35, 0), 0.16, iron, Vector3(1.4, 1.0, 0.3), 8, Vector3(0, ry + 0.6, 0), false)
	ball(top + Vector3(0, 1.55, 0) + Basis(Vector3.UP, ry + 0.6) * Vector3(0.16, 0, 0), 0.08, iron, Vector3(1, 1, 0.4), 6, Vector3(0, ry + 0.6, 0), false)
	box(top + Vector3(0, 1.48, 0) + Basis(Vector3.UP, ry + 0.6) * Vector3(-0.22, 0, 0), Vector3(0.16, 0.26, 0.03), iron, Vector3(0, ry + 0.6, 0.4), 0.01, false)

func _tree(at: Vector3) -> void:
	var bark := mat(Color("#1E1A28"), Color("#3A3048"), 0, 7, 0.9)
	tube(at, [Vector3.ZERO, Vector3(0.3, 2.5, 0), Vector3(-0.2, 5.0, 0.1), Vector3(0.4, 6.5, 0)], [0.55, 0.32, 0.22, 0.1], bark, 8)
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf()
		var s := Vector3(0.0, rng.randf_range(3.0, 5.5), 0)
		tube(at + s, [Vector3.ZERO, Vector3(cos(a) * 1.0, 0.7, sin(a) * 0.6), Vector3(cos(a) * 2.0, 0.9 + rng.randf(), sin(a) * 1.0)], [0.14, 0.08, 0.03], bark, 5)
