## Lists what the board world draws: every mesh and multimesh with its triangles,
## vertices, whether it is indexed, shadow casting and material, plus lights and particles.
## Run: godot --headless --path . -s res://board/tools/render_inventory.gd
extends SceneTree

func _initialize() -> void:
	await process_frame
	var board := BoardData.build("rex")
	var world := BoardWorld.new()
	root.add_child(world)
	world.setup(board)
	var tot_tris := 0
	var tot_shadow := 0
	var rows: Array = []
	for n in _all(world):
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			var s := _mesh_stats(mi.mesh)
			var mat: Material = mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)
			var cs := mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rows.append("MESH %-28s tris %7d verts %7d idx %s surf %d shadow %s mat %s aabb %s" % [_label(mi), s.tris, s.verts, s.indexed, mi.mesh.get_surface_count(), cs, _mat(mat), mi.get_aabb().size.round()])
			tot_tris += s.tris
			if cs:
				tot_shadow += s.tris
		elif n is MultiMeshInstance3D:
			var mmi := n as MultiMeshInstance3D
			var mm := mmi.multimesh
			var s := _mesh_stats(mm.mesh)
			var cs := mmi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rows.append("MULTI %-27s inst %5d x tris %5d = %7d verts/inst %5d idx %s shadow %s mat %s" % [_label(mmi), mm.instance_count, s.tris, mm.instance_count * s.tris, s.verts, s.indexed, cs, _mat(mmi.material_override)])
			tot_tris += mm.instance_count * s.tris
			if cs:
				tot_shadow += mm.instance_count * s.tris
		elif n is CPUParticles3D:
			var p := n as CPUParticles3D
			rows.append("PART %-28s amount %d mesh tris %d" % [_label(p), p.amount, _mesh_stats(p.mesh).tris if p.mesh else 0])
		elif n is Light3D:
			rows.append("LIGHT %s shadow %s" % [n.get_class(), (n as Light3D).shadow_enabled])
	for r in rows:
		print(r)
	print("TOTAL tris %d, shadow-casting tris %d, nodes %d" % [tot_tris, tot_shadow, rows.size()])
	quit()

func _all(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out

func _label(n: Node) -> String:
	var p := str(n.get_path()).replace("/root/", "")
	if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as MeshInstance3D).mesh.resource_path != "":
		p = (n as MeshInstance3D).mesh.resource_path.get_file()
	return p.right(28)

func _mat(m: Material) -> String:
	if m == null:
		return "-"
	if m is ShaderMaterial:
		return (m as ShaderMaterial).shader.resource_path.get_file()
	if m is StandardMaterial3D:
		var sm := m as StandardMaterial3D
		return "std%s" % ("/alpha" if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else "")
	return m.get_class()

func _mesh_stats(m: Mesh) -> Dictionary:
	var tris := 0
	var verts := 0
	var indexed := true
	if m == null:
		return {"tris": 0, "verts": 0, "indexed": false}
	if not (m is ArrayMesh):
		# primitive meshes: build arrays
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			verts += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var idx = a[Mesh.ARRAY_INDEX]
			tris += (idx.size() if idx != null else verts) / 3
		return {"tris": tris, "verts": verts, "indexed": true}
	var am := m as ArrayMesh
	for s in am.get_surface_count():
		var vc := am.surface_get_array_len(s)
		var ic := am.surface_get_array_index_len(s)
		verts += vc
		if ic > 0:
			tris += ic / 3
		else:
			indexed = false
			tris += vc / 3
	return {"tris": tris, "verts": verts, "indexed": indexed}
