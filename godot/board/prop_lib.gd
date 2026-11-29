## Modelled props (assets/props/<name>.glb, made by tools/props/build_props.py), merged
## into the world's SurfaceTools by the bake. Painted parts go to `st`, objects named
## "<name>_glow" go to `gl`. Vertex alpha is a tint mask: 1 = tint, 0.5 = tint2, 0 = fixed.
## Pure data work (GLTFDocument, no rendering), so it runs in the headless bake.
class_name PropLib
extends RefCounted

const DIR := "res://board/assets/props/"

## name -> {"paint": [PackedVector3Array pos, PackedVector3Array nrm, PackedColorArray col], "glow": [...], "tris": int}
## or null when the GLB is missing.
static var _cache := {}
## name -> instances added since the last reset_stats() (for triangle reports).
static var stats := {}

## True when the prop's GLB exists and loaded.
static func has(name: String) -> bool:
	return _entry(name) != null

## Appends the prop's triangles, transformed by xf, into st (painted) and gl (glow).
## Vertex colours are multiplied by tint (mask 1) or tint2 (mask 0.5).
static func add(st: SurfaceTool, gl: SurfaceTool, name: String, xf: Transform3D, tint: Color = Color.WHITE, tint2: Color = Color.WHITE) -> void:
	var d = _entry(name)
	if d == null:
		return
	stats[name] = int(stats.get(name, 0)) + 1
	_append(st, d.paint, xf, tint, tint2)
	if gl != null:
		_append(gl, d.glow, xf, tint, tint2)
	else:
		_append(st, d.glow, xf, tint, tint2)

static func reset_stats() -> void:
	stats.clear()

## Triangle count of a prop (painted + glow), 0 if missing.
static func tris(name: String) -> int:
	var d = _entry(name)
	return 0 if d == null else int(d.tris)

static func _append(s: SurfaceTool, part: Array, xf: Transform3D, tint: Color, tint2: Color) -> void:
	var pos: PackedVector3Array = part[0]
	if pos.is_empty():
		return
	var nrm: PackedVector3Array = part[1]
	var col: PackedColorArray = part[2]
	var nb := xf.basis.inverse().transposed()
	var plain := tint == Color.WHITE and tint2 == Color.WHITE
	for i in pos.size():
		var c := col[i]
		if not plain:
			if c.a > 0.75:
				c = Color(c.r * tint.r, c.g * tint.g, c.b * tint.b)
			elif c.a > 0.25:
				c = Color(c.r * tint2.r, c.g * tint2.g, c.b * tint2.b)
		c = Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0), 1.0)
		s.set_color(c)
		s.set_normal((nb * nrm[i]).normalized())
		s.add_vertex(xf * pos[i])

static func _entry(name: String):
	if _cache.has(name):
		return _cache[name]
	var path := DIR + name + ".glb"
	var d = null
	if FileAccess.file_exists(path):
		d = _load(path)
	else:
		push_warning("PropLib: missing %s, using the fallback shape" % path)
	_cache[name] = d
	return d

static func _load(path: String):
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_warning("PropLib: could not read %s" % path)
		return null
	var scene := doc.generate_scene(state)
	if scene == null:
		return null
	var d := {
		"paint": [PackedVector3Array(), PackedVector3Array(), PackedColorArray()],
		"glow": [PackedVector3Array(), PackedVector3Array(), PackedColorArray()],
		"tris": 0,
	}
	_collect(scene, Transform3D.IDENTITY, d, false)
	scene.free()
	d.tris = (d.paint[0].size() + d.glow[0].size()) / 3
	return d

static func _collect(n: Node, parent_xf: Transform3D, d: Dictionary, in_glow: bool) -> void:
	var xf := parent_xf
	if n is Node3D:
		xf = parent_xf * (n as Node3D).transform
	var glow := in_glow or String(n.name).ends_with("_glow")
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mesh: Mesh = (n as MeshInstance3D).mesh
		var part: Array = d.glow if glow else d.paint
		var nb := xf.basis.inverse().transposed()
		for si in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(si)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nn = a[Mesh.ARRAY_NORMAL]
			var cc = a[Mesh.ARRAY_COLOR]
			var idx = a[Mesh.ARRAY_INDEX]
			var has_n: bool = nn != null and (nn as PackedVector3Array).size() == v.size()
			var has_c: bool = cc != null and (cc as PackedColorArray).size() == v.size()
			var order := PackedInt32Array()
			if idx != null and (idx as PackedInt32Array).size() > 0:
				order = idx
			else:
				order.resize(v.size())
				for i in v.size():
					order[i] = i
			for i in order:
				part[0].append(xf * v[i])
				part[1].append((nb * (nn[i] if has_n else Vector3.UP)).normalized())
				part[2].append(cc[i] if has_c else Color.WHITE)
	for c in n.get_children():
		_collect(c, xf, d, glow)

## Bounding box of a prop (painted + glow), empty if missing.
static func aabb(name: String) -> AABB:
	var d = _entry(name)
	if d == null:
		return AABB()
	var box := AABB()
	var first := true
	for part in [d.paint, d.glow]:
		for p in part[0]:
			if first:
				box = AABB(p, Vector3.ZERO)
				first = false
			else:
				box = box.expand(p)
	return box
