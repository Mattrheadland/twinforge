# Headless check of the rigged toy GLBs (no import step: loads them with
# GLTFDocument at runtime). For each toy: bone names/parents, AABB in meters,
# and a CPU skinning test that turns each bone 20 degrees and reports which
# vertices move, compared with that joint's box in godot/tools/rigs.json.
#   godot --headless --path godot -s res://tests/rig_check/check.gd
extends SceneTree

const IDS := ["battle-rex", "spooky-tree", "billy-bass", "czernobog", "ragin-rockfish", "remy-roo", "wanda-wickwhistle", "young-arthur"]
const JOINT_OF := {"head": "head", "jaw": "jaw", "arm_front": "armF", "arm_back": "armB", "tail": "tail"}
const FALL := 10.0  # rig_export.py seam blend width, rig units (cm)

func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var r = _find(c, cls)
		if r:
			return r
	return null

static func load_toy(id: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var path := ProjectSettings.globalize_path("res://models/%s.rigged.glb" % id)
	if doc.append_from_file(path, st) != OK:
		return null
	return doc.generate_scene(st)

func _initialize() -> void:
	var rigs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/rigs.json"))
	var bad := 0
	for id in IDS:
		var scene := load_toy(id)
		if scene == null:
			print(id, ": FAILED TO LOAD"); bad += 1; continue
		root.add_child(scene)
		var skel: Skeleton3D = _find(scene, "Skeleton3D")
		var mi: MeshInstance3D = _find(scene, "MeshInstance3D")
		var names := []
		for i in skel.get_bone_count():
			var p := skel.get_bone_parent(i)
			names.append(skel.get_bone_name(i) + ("<" + skel.get_bone_name(p) if p >= 0 else ""))
		var aabb := mi.get_aabb()
		print("%s: %d bones %s | AABB size m %s | surfaces %d" % [id, skel.get_bone_count(), names, aabb.size.snapped(Vector3.ONE * 0.001), mi.mesh.get_surface_count()])
		var arr := mi.mesh.surface_get_arrays(0)
		var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var B: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var W: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := B.size() / V.size()
		var skin: Skin = mi.skin
		var bind_bone := []
		for b in skin.get_bind_count():
			var bn := skin.get_bind_bone(b)
			if bn < 0:
				bn = skel.find_bone(skin.get_bind_name(b))
			bind_bone.append(bn)
		var joints: Dictionary = rigs[id]["joints"]
		for bi in skel.get_bone_count():
			var bname := skel.get_bone_name(bi)
			if bname == "body" or not JOINT_OF.has(bname):  # chest (motion pass) has no joint box
				continue
			# rotate bone bi by 20 deg about z; every descendant follows (poses composed
			# here from the bone rests, so the result doesn't wait on a skeleton update)
			var posed := []
			for i in skel.get_bone_count():
				var loc := skel.get_bone_rest(i)
				if i == bi:
					loc.basis = Basis(Quaternion(Vector3(0, 0, 1), deg_to_rad(20.0))) * loc.basis
				var par := skel.get_bone_parent(i)
				posed.append(posed[par] * loc if par >= 0 else loc)
			var xf := []
			for b in skin.get_bind_count():
				var bn: int = bind_bone[b]
				xf.append(posed[bn] * skin.get_bind_pose(b))
			var moved := 0; var inside := 0
			var lo := Vector3.ONE * 1e9; var hi := -Vector3.ONE * 1e9
			var j: Dictionary = joints[JOINT_OF[bname]]
			var blo := Vector3(j.box[0][0], j.box[0][1], j.box[0][2]) - Vector3.ONE * FALL
			var bhi := Vector3(j.box[1][0], j.box[1][1], j.box[1][2]) + Vector3.ONE * FALL
			if bname == "head" and joints.has("jaw"):  # the jaw rides on the head
				var jj: Dictionary = joints["jaw"]
				blo = blo.min(Vector3(jj.box[0][0], jj.box[0][1], jj.box[0][2]) - Vector3.ONE * FALL)
				bhi = bhi.max(Vector3(jj.box[1][0], jj.box[1][1], jj.box[1][2]) + Vector3.ONE * FALL)
			for vi in V.size():
				var v := V[vi]
				var s := Vector3.ZERO
				for k in per:
					var w := W[vi * per + k]
					if w > 0.0:
						s += w * (xf[B[vi * per + k]] * v)
				if s.distance_to(v) > 0.005:
					moved += 1
					var c := v * 100.0
					lo = lo.min(c); hi = hi.max(c)
					if c.x >= blo.x and c.y >= blo.y and c.z >= blo.z and c.x <= bhi.x and c.y <= bhi.y and c.z <= bhi.z:
						inside += 1
			var frac: float = float(inside) / max(1, moved)
			if moved == 0 or frac < 0.999:
				bad += 1
			print("   %-9s moved %5d verts, %5.1f%% inside joint box(+falloff); moved region cm %s..%s" % [bname, moved, frac * 100.0, lo.round(), hi.round()])
		scene.queue_free()
	print("RIG_CHECK ", "OK" if bad == 0 else "PROBLEMS: %d" % bad)
	quit()
