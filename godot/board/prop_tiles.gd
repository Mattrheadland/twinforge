## A world's baked props as ground tiles instead of one island-sized mesh. Each tile has
## its corners welded (a third to a half of the vertices to shade) and distance LODs, so
## the renderer skips the tiles a camera or a shadow split doesn't see and draws far ones
## lighter. Up close every triangle is still there, so the look is unchanged.
## The bake (board/tools/bake.gd) writes props_tiles_N.res; board_world.gd draws them.
class_name PropTiles
extends RefCounted

const CELL := 9.0   # metres per tile side
const PATH := "res://board/baked/props_tiles_%d.res"

## Bake: split a world's prop mesh and save the tiles (a MeshLibrary, one item per tile).
static func save(src: ArrayMesh, wi: int) -> int:
	var lib := MeshLibrary.new()
	var tiles := split(src)
	for i in tiles.size():
		lib.create_item(i)
		lib.set_item_mesh(i, tiles[i])
	ResourceSaver.save(lib, PATH % wi, ResourceSaver.FLAG_COMPRESS)
	return tiles.size()

## Game: one MeshInstance3D per tile, all with the world's prop material, casting shadows.
static func attach(wi: int, mat: Material, parent: Node3D) -> void:
	var lib := load(PATH % wi) as MeshLibrary
	if lib == null:
		push_warning("PropTiles: no baked tiles for world %d" % wi)
		return
	for id in lib.get_item_list():
		var mi := MeshInstance3D.new()
		mi.mesh = lib.get_item_mesh(id)
		mi.material_override = mat
		parent.add_child(mi)

## The tile meshes for one baked prop mesh (one surface, triangles).
static func split(src: ArrayMesh, lods := true) -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = []
	if src == null or src.get_surface_count() == 0:
		return out
	var a: Array = src.surface_get_arrays(0)
	var vtx: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var tri_n := (idx.size() if idx.size() > 0 else vtx.size()) / 3
	var box := src.get_aabb()
	var nx := maxi(1, ceili(box.size.x / CELL))
	var nz := maxi(1, ceili(box.size.z / CELL))
	var buckets := {}
	for t in tri_n:
		var i0 := idx[t * 3] if idx.size() > 0 else t * 3
		var i1 := idx[t * 3 + 1] if idx.size() > 0 else t * 3 + 1
		var i2 := idx[t * 3 + 2] if idx.size() > 0 else t * 3 + 2
		var c := (vtx[i0] + vtx[i1] + vtx[i2]) / 3.0
		var cx := clampi(int((c.x - box.position.x) / CELL), 0, nx - 1)
		var cz := clampi(int((c.z - box.position.z) / CELL), 0, nz - 1)
		var key := cz * nx + cx
		if not buckets.has(key):
			buckets[key] = PackedInt32Array()
		var b: PackedInt32Array = buckets[key]
		b.append(i0); b.append(i1); b.append(i2)
		buckets[key] = b
	var keys := buckets.keys()
	keys.sort()
	for key in keys:
		out.append(_build(a, buckets[key], lods))
	return out

# One tile: weld identical corners (same position, normal, tangent and colour), then LODs.
static func _build(a: Array, corners: PackedInt32Array, lods: bool) -> ArrayMesh:
	var vtx: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var tan: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var ov := PackedVector3Array(); var on := PackedVector3Array(); var ot := PackedFloat32Array()
	var oc := PackedColorArray(); var ou := PackedVector2Array(); var oi := PackedInt32Array()
	var seen := {}
	for i in corners:
		var key := [vtx[i], nrm[i] if nrm.size() else Vector3.ZERO, col[i] if col.size() else Color(),
			Vector4(tan[i * 4], tan[i * 4 + 1], tan[i * 4 + 2], tan[i * 4 + 3]) if tan.size() else Vector4(),
			uv[i] if uv.size() else Vector2.ZERO]
		var j: int = seen.get(key, -1)
		if j < 0:
			j = ov.size()
			seen[key] = j
			ov.append(vtx[i])
			if nrm.size(): on.append(nrm[i])
			if col.size(): oc.append(col[i])
			if uv.size(): ou.append(uv[i])
			if tan.size():
				for k in 4: ot.append(tan[i * 4 + k])
		oi.append(j)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = ov
	if on.size(): arr[Mesh.ARRAY_NORMAL] = on
	if ot.size(): arr[Mesh.ARRAY_TANGENT] = ot
	if oc.size(): arr[Mesh.ARRAY_COLOR] = oc
	if ou.size(): arr[Mesh.ARRAY_TEX_UV] = ou
	arr[Mesh.ARRAY_INDEX] = oi
	if not lods:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()
