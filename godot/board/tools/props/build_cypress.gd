## Builds assets/props/cypress.glb in Godot (no Blender needed): a swamp bald cypress
## with a fluted buttress trunk, crooked limbs, an irregular clumped crown (not stacked
## pads), hanging moss curtains and knees round the base.
## Same contract as tools/props/build_props.py: object "cypress", Y-up, base at the
## origin, COLOR_0 = sRGB colour, alpha 0 (fixed colour, no tint mask).
## Run: godot --headless --path . -s res://board/tools/props/build_cypress.gd
extends SceneTree

const OUT := "res://board/assets/props/cypress.glb"

var P := PackedVector3Array()
var N := PackedVector3Array()
var C := PackedColorArray()
var rng := RandomNumberGenerator.new()
var nz := FastNoiseLite.new()

func _init() -> void:
	rng.seed = 1913
	nz.seed = 77
	nz.frequency = 1.0
	nz.fractal_octaves = 3
	var tips := _trunk_and_limbs()
	_crown(tips)
	_moss(tips)
	_knees()
	_write()
	quit()

# ------------------------------------------------------------------ helpers

func _n3(p: Vector3, f: float) -> float:
	return nz.get_noise_3d(p.x * f, p.y * f, p.z * f)

## Adds an indexed part with smooth normals, coloured per vertex by colfn(pos, nrm).
func _part(v: PackedVector3Array, idx: PackedInt32Array, colfn: Callable, two_sided := false) -> void:
	var nrm := PackedVector3Array()
	nrm.resize(v.size())
	for i in range(0, idx.size(), 3):
		var a := v[idx[i]]
		var b := v[idx[i + 1]]
		var c := v[idx[i + 2]]
		var fn := (b - a).cross(c - a)
		nrm[idx[i]] += fn
		nrm[idx[i + 1]] += fn
		nrm[idx[i + 2]] += fn
	for i in nrm.size():
		nrm[i] = nrm[i].normalized() if nrm[i].length() > 1e-8 else Vector3.UP
	var col := PackedColorArray()
	col.resize(v.size())
	for i in v.size():
		var cc: Color = colfn.call(v[i], nrm[i])
		cc.a = 0.0
		col[i] = cc
	for i in range(0, idx.size(), 3):
		# Godot front faces are clockwise; our indices are counter-clockwise, so swap
		for k in [0, 2, 1]:
			var j := idx[i + k]
			P.append(v[j]); N.append(nrm[j]); C.append(col[j])
		if two_sided:
			for k in [0, 1, 2]:
				var j := idx[i + k]
				P.append(v[j]); N.append(-nrm[j]); C.append(col[j].darkened(0.12))

## A tube along pts with radii rad (per point), sides around; rfn(theta, t) scales radius.
func _tube(pts: Array, rad: Array, sides: int, rfn: Callable, colfn: Callable, cap_top := true) -> void:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	var n := pts.size()
	var prev_side := Vector3.RIGHT
	for i in n:
		var p: Vector3 = pts[i]
		var d: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := (prev_side - d * prev_side.dot(d))
		if side.length() < 1e-4:
			side = d.cross(Vector3.FORWARD)
		side = side.normalized()
		prev_side = side
		var up := d.cross(side).normalized()
		var t := float(i) / float(n - 1)
		for s in sides:
			var th := TAU * s / sides
			var r: float = rad[i] * rfn.call(th, t)
			v.append(p + (side * cos(th) + up * sin(th)) * r)
	for i in n - 1:
		for s in sides:
			var a := i * sides + s
			var b := i * sides + (s + 1) % sides
			var c := (i + 1) * sides + s
			var e := (i + 1) * sides + (s + 1) % sides
			idx.append_array([a, c, b, b, c, e])
	if cap_top:
		var ci := v.size()
		v.append(pts[n - 1])
		for s in sides:
			idx.append_array([(n - 1) * sides + s, ci, (n - 1) * sides + (s + 1) % sides])
	_part(v, idx, colfn)

## Icosphere (unit), subdivided sub times.
func _ico(sub: int) -> Array:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in v.size():
		v[i] = (v[i] as Vector3).normalized()
	var f: Array = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4],
		[11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for _s in sub:
		var mid := {}
		var nf: Array = []
		for tri in f:
			var m: Array = []
			for k in 3:
				var a: int = tri[k]
				var b: int = tri[(k + 1) % 3]
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not mid.has(key):
					v.append(((v[a] as Vector3) + (v[b] as Vector3)).normalized())
					mid[key] = v.size() - 1
				m.append(mid[key])
			nf.append([tri[0], m[0], m[2]])
			nf.append([tri[1], m[1], m[0]])
			nf.append([tri[2], m[2], m[1]])
			nf.append([m[0], m[1], m[2]])
		f = nf
	var idx := PackedInt32Array()
	for tri in f:
		idx.append_array([tri[0], tri[1], tri[2]])
	return [v, idx]

# ------------------------------------------------------------------ parts

func _spine(y: float) -> Vector3:
	return Vector3(0.14 * sin(y * 0.85 + 0.3) - 0.05, y, 0.09 * sin(y * 1.25 + 1.1))

func _bark(p: Vector3, n: Vector3) -> Color:
	var light := Color("#6A543C")
	var dark := Color("#33271B")
	var th := atan2(n.z, n.x)
	var ridge := 0.5 + 0.5 * cos(th * 9.0 + p.y * 1.7 + 0.6 * sin(p.y * 5.0))
	var c := light.lerp(dark, 0.25 + 0.55 * ridge * ridge)
	c = c.lerp(Color("#8A7A62"), clampf(n.y, 0.0, 1.0) * 0.25)
	# wet, dark foot and a faint moss stain on one side
	c = c.lerp(Color("#241C14"), clampf(1.0 - p.y / 0.45, 0.0, 1.0) * 0.6)
	c = c.lerp(Color("#4C5A30"), clampf(n.z * 0.8 - 0.2, 0.0, 1.0) * clampf(1.0 - abs(p.y - 1.0) / 1.2, 0.0, 1.0) * 0.45)
	return c

func _trunk_and_limbs() -> Array:
	var ys := [-0.12, 0.0, 0.12, 0.28, 0.5, 0.8, 1.2, 1.7, 2.25, 2.8, 3.25, 3.55]
	var rs := [0.42, 0.4, 0.34, 0.29, 0.23, 0.2, 0.18, 0.165, 0.145, 0.12, 0.085, 0.05]
	var pts: Array = []
	for y in ys:
		pts.append(_spine(y))
	var flute := func(th: float, t: float) -> float:
		var k := clampf(1.0 - t * 2.6, 0.0, 1.0)
		var f := 0.6 * k * k
		return 1.0 + f * (0.5 + 0.5 * cos(7.0 * th + 0.5 * sin(3.0 * th))) + 0.05 * sin(13.0 * th + t * 9.0)
	_tube(pts, rs, 14, flute, _bark)
	# crooked limbs: rise, kink, then reach out level so the crown spreads wide
	var tips: Array = []
	var nl := 7
	for k in nl:
		var a := TAU * k / nl + rng.randf_range(-0.35, 0.35)
		var y0 := 1.95 + 1.35 * float(k) / nl + rng.randf_range(-0.1, 0.1)
		var L := rng.randf_range(0.9, 1.45) * (1.15 - 0.35 * float(k) / nl)
		var o := _spine(y0)
		var d := Vector3(cos(a), 0, sin(a))
		var lp: Array = [o]
		var lr: Array = [0.085]
		for j in range(1, 5):
			var t := j / 4.0
			var q := o + d * L * t + Vector3(0, 0.42 * L * sin(t * 1.9), 0)
			q += d.cross(Vector3.UP) * 0.12 * sin(t * 5.0 + k)
			lp.append(q)
			lr.append(0.085 * (1.0 - t * 0.75))
		_tube(lp, lr, 6, func(_th, _t): return 1.0, _bark)
		tips.append(lp[4])
	tips.append(_spine(3.6) + Vector3(0, 0.15, 0))
	return tips

func _leaf(p: Vector3, n: Vector3, tone: float) -> Color:
	var top := Color("#62803A")
	var mid := Color("#36562C")
	var low := Color("#16301F")
	var up := n.y
	var c := mid.lerp(top, clampf(up, 0.0, 1.0) * 0.9) if up > 0.0 else mid.lerp(low, clampf(-up, 0.0, 1.0))
	# soft clumping and a rusty fleck here and there (bald cypress turns copper)
	var g := _n3(p, 3.2)
	c = c.lightened(0.08 * g) if g > 0.0 else c.darkened(-0.12 * g)
	c = c.lerp(Color("#8A6A2E"), clampf(_n3(p + Vector3(9, 0, 0), 1.6) - 0.35, 0.0, 1.0) * 0.5)
	return c.lerp(c * Color(1.05, 1.0, 0.85), tone)

func _crown(tips: Array) -> void:
	var ico: Array = _ico(1)
	var base_v: Array = ico[0]
	var base_i: PackedInt32Array = ico[1]
	var spots: Array = []
	for t in tips:
		spots.append([t + Vector3(0, 0.1, 0), rng.randf_range(0.48, 0.62)])
	# a broad, uneven dome over the trunk ties the limb clumps into one canopy
	var cc := _spine(3.25)
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf_range(-0.3, 0.3)
		var r := rng.randf_range(0.5, 0.8)
		spots.append([cc + Vector3(cos(a) * r, rng.randf_range(0.05, 0.4), sin(a) * r), rng.randf_range(0.5, 0.66)])
	for s in spots:
		var c: Vector3 = s[0]
		var R: float = s[1]
		var tone := rng.randf()
		for l in 2:
			var off := Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.05, 0.2), rng.randf_range(-0.4, 0.4)) * R
			var rr := R * rng.randf_range(0.75, 0.95)
			var v := PackedVector3Array()
			for b in base_v:
				var u: Vector3 = b
				var q := c + off + Vector3(u.x * rr * 1.15, u.y * rr * 0.82, u.z * rr * 1.15)
				# lumpy, leafy surface; the underside tucks in and hangs a little
				q += u * rr * 0.3 * _n3(q, 2.8)
				if u.y < -0.3:
					q.y = lerpf(q.y, c.y + off.y - rr * 0.45, 0.4)
				v.append(q)
			_part(v, base_i, func(p, n): return _leaf(p, n, tone))

func _moss(tips: Array) -> void:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for k in 16:
		var t0: Vector3 = tips[k % (tips.size() - 1)]
		var a := rng.randf() * TAU
		var base := t0 + Vector3(cos(a) * rng.randf_range(0.1, 0.45), -0.12, sin(a) * rng.randf_range(0.1, 0.45))
		var L := rng.randf_range(0.5, 1.15)
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var rows := 5
		var start := v.size()
		for j in rows:
			var t := float(j) / (rows - 1)
			var cpos := base + d * 0.05 * sin(t * 6.0 + k) + side * 0.04 * sin(t * 9.0 + k * 2) + Vector3(0, -L * t, 0)
			var w := (0.07 * pow(1.0 - t, 0.6) + 0.008) * (0.7 + 0.3 * sin(t * 17.0 + k))
			v.append(cpos - side * w)
			v.append(cpos)
			v.append(cpos + side * w)
		for j in rows - 1:
			for s in 2:
				var a0 := start + j * 3 + s
				idx.append_array([a0, a0 + 3, a0 + 1, a0 + 1, a0 + 3, a0 + 4])
	var mcol := func(p: Vector3, _n: Vector3) -> Color:
		return Color("#8C9670").lerp(Color("#5C6846"), clampf(0.5 - _n3(p, 4.0), 0.0, 1.0))
	_part(v, idx, mcol, true)

func _knees() -> void:
	for k in 4:
		var a := TAU * k / 4.0 + rng.randf_range(-0.4, 0.4)
		var r := rng.randf_range(0.75, 1.05)
		var o := Vector3(cos(a) * r, -0.08, sin(a) * r)
		var h := rng.randf_range(0.26, 0.42)
		var pts: Array = [o, o + Vector3(0.02, h * 0.4, 0), o + Vector3(0.04, h * 0.75, 0.02), o + Vector3(0.05, h * 0.95, 0.02), o + Vector3(0.05, h, 0.02)]
		_tube(pts, [0.13, 0.1, 0.075, 0.05, 0.015], 7,
			func(th, _t): return 1.0 + 0.18 * cos(th * 5.0), _bark)

# ------------------------------------------------------------------ out

func _write() -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = P
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_COLOR] = C
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mesh.surface_set_material(0, mat)
	var root := Node3D.new()
	root.name = "root"
	var mi := MeshInstance3D.new()
	mi.name = "cypress"
	mi.mesh = mesh
	root.add_child(mi)
	mi.owner = root
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(root, state)
	if err == OK:
		err = doc.write_to_filesystem(state, ProjectSettings.globalize_path(OUT))
	print("cypress: tris=%d write=%s" % [P.size() / 3, error_string(err)])
	root.free()
