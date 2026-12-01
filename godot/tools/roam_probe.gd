# Dev (graphics thread): draws, primitives and frame time of the board at the
# follow camera, the Map overview (whole board) and half-way zooms.
#   xvfb-run -a -s "-screen 0 1000x600x24" godot --rendering-driver opengl3 --resolution 874x402 --path . -s res://tools/roam_probe.gd
extends SceneTree

var rs = RenderingServer

func _initialize() -> void:
	_go.call_deferred()

func _sample(label: String, n := 30) -> void:
	var dr := []
	var pr := []
	var ms := []
	var last := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var now := Time.get_ticks_usec()
		ms.append((now - last) / 1000.0)
		last = now
		dr.append(rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		pr.append(rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	ms.sort()
	print("ROAM %-14s draws=%d..%d prims=%dk frame_med=%.0fms" % [label, dr.min(), dr.max(), int(pr.max() / 1000), ms[ms.size() / 2]])

func _tris(m: Mesh) -> int:
	if m == null:
		return 0
	var n := 0
	for si in m.get_surface_count():
		var a := m.surface_get_arrays(si)
		var idx = a[Mesh.ARRAY_INDEX]
		if idx != null and idx.size() > 0:
			n += idx.size() / 3
		else:
			n += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n

var _tri_cache := {}
func _breakdown(label: String, top: Node, cam: Camera3D) -> void:
	var planes := cam.get_frustum()
	var groups := {}
	var total := 0
	for n in top.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var aabb := g.global_transform * g.get_aabb()
		var inside := true
		for pl in planes:
			# aabb fully outside this plane?
			var c := aabb.get_center()
			var e := aabb.size * 0.5
			var r := absf(pl.normal.x) * e.x + absf(pl.normal.y) * e.y + absf(pl.normal.z) * e.z
			if pl.distance_to(c) > r:
				inside = false
				break
		if not inside:
			continue
		var t := 0
		var draws := 1
		if g is MeshInstance3D:
			var m: Mesh = (g as MeshInstance3D).mesh
			if m:
				if not _tri_cache.has(m): _tri_cache[m] = _tris(m)
				t = _tri_cache[m]
				draws = m.get_surface_count()
		elif g is MultiMeshInstance3D:
			var mm: MultiMesh = (g as MultiMeshInstance3D).multimesh
			if mm and mm.mesh:
				if not _tri_cache.has(mm.mesh): _tri_cache[mm.mesh] = _tris(mm.mesh)
				var cnt := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
				t = _tri_cache[mm.mesh] * cnt
				draws = mm.mesh.get_surface_count()
		else:
			continue
		var key := String(g.get_parent().name).substr(0, 20) + "/" + String(g.name).substr(0, 24)
		key = key.rstrip("0123456789@")
		if OS.get_environment("ROAM_BREAK") == "2":
			var rp := ""
			if g is MeshInstance3D and (g as MeshInstance3D).mesh: rp = (g as MeshInstance3D).mesh.resource_path.get_file() + ":" + (g as MeshInstance3D).mesh.resource_name
			elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh.mesh: rp = (g as MultiMeshInstance3D).multimesh.mesh.resource_path.get_file() + ":" + (g as MultiMeshInstance3D).multimesh.mesh.resource_name
			var lods := 0
			if g is MeshInstance3D and (g as MeshInstance3D).mesh is ArrayMesh:
				lods = RenderingServer.mesh_get_surface_count((g as MeshInstance3D).mesh.get_rid())
			key = String(g.get_path()).get_slice("/", 4) + ">" + rp.substr(0, 40) + " cast=" + str(g.cast_shadow)
		if not groups.has(key): groups[key] = [0, 0, 0, g.visibility_range_end]
		groups[key][0] += t
		groups[key][1] += draws
		groups[key][2] += 1
		total += t
	var rows := []
	for k in groups: rows.append([groups[k][0], k])
	rows.sort()
	rows.reverse()
	print("BREAK %s total_tris=%dk" % [label, total / 1000])
	for r in rows.slice(0, 18):
		var gr = groups[r[1]]
		print("  %-46s tris=%6dk draws=%3d n=%3d vis_end=%.0f" % [r[1], r[0] / 1000, gr[1], gr[2], gr[3]])

func _go() -> void:
	for i in 6:
		await process_frame
	var game = root.get_node("Game")
	game.goto("board", {})
	var bg = null
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500000:
		var sc = game.current
		if sc and is_instance_valid(sc):
			bg = sc.get_node_or_null("BoardGame")
			if bg and bg.get("warmed") and bg.get("token") != null:
				break
		await process_frame
	print("WARM_DONE ms=%d warmed=%s" % [Time.get_ticks_msec() - t0, str(bg.get("warmed"))])
	await create_timer(1.0).timeout
	for i in 30:
		await process_frame
	var live_stages := 0
	for v in root.find_children("*", "SubViewport", true, false):
		if (v as SubViewport).render_target_update_mode == SubViewport.UPDATE_ALWAYS: live_stages += 1
	print("ALWAYS_VIEWPORTS=", live_stages)
	if OS.get_environment("ROAM_BREAK") != "":
		_breakdown("follow", game.current, bg.cam)
		bg._start_roam()
		for i in 240:
			await process_frame
		_breakdown("overview", game.current, bg.cam)
		quit()
		return
	await _sample("follow")
	bg._start_roam()
	for i in 240:   # the 2 s glide out
		await process_frame
	await _sample("overview")
	for k in [0.75, 0.5, 0.3]:
		bg.roam_dist = bg.roam_far * k
		bg._clamp_roam()
		for i in 120:
			await process_frame
		await _sample("zoom%.2f" % k)
	quit()
