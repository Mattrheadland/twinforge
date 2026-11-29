## Soft shading for the code-built minion figures (board/minions.gd).
## The parts are built as flat triangles (one normal and one colour per face);
## this welds corners that sit at the same spot and averages their normals, so
## curved shapes read round instead of faceted. Corners whose faces meet at a
## sharp angle keep separate normals (claw tips, sword edges, hat brims stay
## crisp), and colours are averaged only between near-identical colours, so the
## per-ring shade bands blend while eyes, sashes and markings keep their edges.
class_name MinionSmooth
extends RefCounted

const CREASE_DEG := 62.0   # faces meeting sharper than this keep a hard edge
const COL_NEAR := 0.16     # colours closer than this blend across a corner

static func arrays(arr: Array) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var count := v.size()
	if count == 0 or n.size() != count:
		return arr
	var has_c := c.size() == count
	var cos_lim := cos(deg_to_rad(CREASE_DEG))
	# per face: area-weighted normal (a big face pulls the shading more than a
	# sliver) and its unit direction, wound the way the part was built
	var tris := count / 3
	var fa := PackedVector3Array()
	var fu := PackedVector3Array()
	fa.resize(tris)
	fu.resize(tris)
	for t in tris:
		var a := v[t * 3]
		var w := (v[t * 3 + 2] - a).cross(v[t * 3 + 1] - a)
		if w.dot(n[t * 3]) < 0.0:
			w = -w
		fa[t] = w
		fu[t] = w.normalized()
	# bucket corners by position (one int key per 0.5 mm cell)
	var groups := {}
	for i in count:
		var p := v[i]
		var key: int = (roundi(p.x * 2000.0) + 1048576) * 4398046511104 + (roundi(p.y * 2000.0) + 1048576) * 2097152 + (roundi(p.z * 2000.0) + 1048576)
		var g = groups.get(key)
		if g == null:
			groups[key] = [i]
		else:
			g.append(i)
	var out_n := n.duplicate()
	var out_c := c.duplicate() if has_c else c
	for g: Array in groups.values():
		var gs := g.size()
		if gs < 2:
			continue
		for i: int in g:
			var ni := fu[i / 3]
			var ci := c[i] if has_c else Color()
			var sum := Vector3.ZERO
			var cs := Color(0, 0, 0, 0)
			var cn := 0
			for j: int in g:
				if fu[j / 3].dot(ni) < cos_lim:
					continue
				sum += fa[j / 3]
				if has_c:
					var cj := c[j]
					if absf(ci.r - cj.r) + absf(ci.g - cj.g) + absf(ci.b - cj.b) < COL_NEAR:
						cs += cj
						cn += 1
			if sum != Vector3.ZERO:
				out_n[i] = sum.normalized()
			if cn > 1:
				out_c[i] = cs / float(cn)
	arr[Mesh.ARRAY_NORMAL] = out_n
	if has_c:
		arr[Mesh.ARRAY_COLOR] = out_c
	return arr
