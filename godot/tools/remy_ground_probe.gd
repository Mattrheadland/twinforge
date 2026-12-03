# Headless probe: Remy Roo stays on the ground in the v5 opening film (owner, Dec 3: "Remy... she
# like falls into the floor"). Plays the real film (Prologue.play, v5) and, every few frames
# while a Remy is on screen, skins her mesh on the CPU (the same bone poses the renderer uses)
# and compares her lowest point with the surface under her (a ray down through the set: the
# room's floor, the rug, the box's felt, the bed). Fails when any part of her sinks more than
# TOL below that surface while she isn't in the air on purpose. Toys in the air (a hop, the
# blast's flips) and toys laid and tucked in by hand on the bed (27, 32, 36, 37) are left out;
# a toy tipped over on the floor or the rug (Remy's flop in 9) is checked.
#   godot --headless --path godot res://tools/remy_ground_probe.tscn
#   TF_PROBE_HEROES=rex,roo   the runs (default rex, roo: a Remy run puts her on the pillow)
#   TF_CINE_ONLY=9,26         just those shots (default: every shot Remy is in)
#   TF_PROBE_DEBUG=1          print every sample
# Every other toy on screen is checked the same way (the grounding is the film's, not Remy's
# alone); TF_PROBE_REMY=1 checks Remy only.
# (a probe scene, not a -s test: the film needs the game's autoloads)
extends Node

var HEROES := ["rex", "roo"]
const TOL := 0.04          # 4 cm of a 1 m toy (a walk step dips the rest shape that much): never reads as sinking
# every toy in the film is checked the same way (TF_PROBE_REMY=1: only Remy, the owner's report)

var passed := 0
var failed := 0
var _cols := {}            # set mesh -> StaticBody3D (built once per world)

func _ready() -> void:
	_main.call_deferred()

func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)

func _main() -> void:
	if OS.get_environment("TF_PROBE_HEROES") != "":
		HEROES = Array(OS.get_environment("TF_PROBE_HEROES").split(","))
	get_tree().root.size = Vector2i(1560, 720)
	Engine.time_scale = 2.0
	for hero in HEROES:
		var before := passed + failed
		await _run(hero)
		ok(passed + failed > before + 2, hero + ": the run finished its checks")
	Engine.time_scale = 1.0
	print("remy ground probe: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)

func _player(host: Node):
	for n in host.find_children("*", "Node3D", true, false):
		if n.get_script() == preload("res://cine/cine_player.gd"):
			return n
	return null

## Remy's skinned vertices (every `step`th), in world space
static func skinned_points(a, step := 3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var mi: MeshInstance3D = a.f.mesh
	if mi == null or mi.mesh == null:
		return out
	var sk: Skeleton3D = a.f.skel
	var skin: Skin = mi.skin
	var arrs: Array = mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
	var bones = arrs[Mesh.ARRAY_BONES]
	var wts = arrs[Mesh.ARRAY_WEIGHTS]
	if sk == null or skin == null or bones == null or wts == null:
		var tf := mi.global_transform
		for i in range(0, vs.size(), step):
			out.append(tf * vs[i])
		return out
	var per: int = bones.size() / maxi(1, vs.size())
	var mats := []
	var sg := sk.global_transform
	for b in skin.get_bind_count():
		var bi: int = skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(skin.get_bind_name(b))
		mats.append(sg * sk.get_bone_global_pose(bi) * skin.get_bind_pose(b))
	for i in range(0, vs.size(), step):
		var acc := Vector3.ZERO
		var wsum := 0.0
		for j in per:
			var w: float = wts[i * per + j]
			if w <= 0.0:
				continue
			acc += (mats[bones[i * per + j]] as Transform3D) * vs[i] * w
			wsum += w
		out.append(acc / maxf(0.0001, wsum))
	return out

func _is_actor(n: Node, pl) -> bool:
	var q := n
	while q != null and q != pl.world:
		if q.get_script() == preload("res://cine/cine_actor.gd"):
			return true
		q = q.get_parent()
	return false

## static colliders for every solid set mesh (the room, the bed, the box, the board), so a ray
## can find the surface under her; actors, glows and see-through bits are left out
func _collide_set(pl) -> void:
	# things that aren't ground: the hand's shadow and the peeling shadows (decals on the felt),
	# the nets over the toys, the ropes, the storm, the rip and its hand, the doors' swirls
	var st = pl.style
	var skip := []
	for k in ["hand_shadow", "net1", "net2", "rope1", "rope2", "storm", "rip", "hand", "big_shard", "jar", "pip", "gust"]:
		var v = st.get(k)
		if v is Node:
			skip.append(v)
	for v in st.stickers + st.portals:
		skip.append(v)
	for n in pl.world.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if _cols.has(mi) or mi.mesh == null or _is_actor(mi, pl):
			continue
		var under := false
		for sk in skip:
			under = under or sk == mi or (sk as Node).is_ancestor_of(mi)
		if under:
			continue
		if mi.mesh is PlaneMesh or mi.mesh is QuadMesh:
			# floors are planes too; blobs and halos are unshaded alpha quads
			var m := mi.material_override
			if m is StandardMaterial3D and (m as StandardMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
		# light shafts, halos, glows and painted shadows are see-through shader effects, not ground
		var sm = mi.material_override if mi.material_override else (mi.mesh.surface_get_material(0) if mi.mesh.get_surface_count() > 0 else null)
		if sm is ShaderMaterial and sm.shader and ("blend_add" in sm.shader.code or "blend_mix" in sm.shader.code):
			continue
		var aabb := mi.get_aabb()
		if aabb.size.length() < 0.02:
			continue
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shp = mi.mesh.create_trimesh_shape()
		if shp == null:
			continue
		cs.shape = shp
		body.add_child(cs)
		mi.add_child(body)
		body.set_meta("mi", mi)
		_cols[mi] = body

## the top of the solid surface under p (below `top`), or -INF
func _surface(space: PhysicsDirectSpaceState3D, p: Vector3, top: float) -> float:
	var ex := []
	var from := Vector3(p.x, top, p.z)
	for k in 12:
		var q := PhysicsRayQueryParameters3D.create(from, Vector3(p.x, p.y - 2.0, p.z))
		q.exclude = ex
		q.hit_back_faces = false
		var r := space.intersect_ray(q)
		if r.is_empty():
			return -INF
		var mi: MeshInstance3D = r.collider.get_meta("mi")
		if mi.is_visible_in_tree() and (r.normal as Vector3).y > 0.3:
			if OS.get_environment("TF_PROBE_DEBUG") == "2":
				var par := mi.get_parent()
				print("  surface %.3f: %s (%s) parent %s %s aabb %s" % [(r.position as Vector3).y, mi.get_path(), mi.mesh, par.name, par.get_script().resource_path if par.get_script() else "", mi.global_transform * mi.get_aabb()])
				var mt = mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)
				print("    mat %s shader %s grand %s %s" % [mt, mt.shader.resource_path if mt is ShaderMaterial and mt.shader else "", par.get_parent().name, par.get_parent().get_script().resource_path if par.get_parent().get_script() else ""])
			return (r.position as Vector3).y
		ex.append(r.rid)
	return -INF

func _run(hero: String) -> void:
	_cols.clear()
	var host := Node.new()
	add_child(host)
	var done := [false]
	var only := OS.get_environment("TF_CINE_ONLY")
	var go := func() -> void:
		await Prologue.play(host, {"hero": hero, "v5": true, "only": only})
		done[0] = true
	go.call()
	var pl = null
	var st = null
	var t0 := Time.get_ticks_msec()
	var only_remy := OS.get_environment("TF_PROBE_REMY") != ""
	var worst := {}      # "shot key" -> [sink, t, key, surface, lowest, feet]
	var samples := 0
	var frame := 0
	var built := false
	var cost_sum := 0.0
	var cost_n := 0
	var cost_max := 0.0
	while not done[0] and Time.get_ticks_msec() - t0 < 600000:
		await get_tree().process_frame
		frame += 1
		if pl == null or not is_instance_valid(pl):
			pl = _player(host)
			if pl == null:
				continue
			st = pl.style
		if not is_instance_valid(pl) or st == null or st.bed_ids.is_empty():
			continue
		var n := int(pl._shot.get("n", 0))
		if n == 0 or frame % 2 != 0:
			continue
		if not built:
			_collide_set(pl)
			built = true
			await get_tree().physics_frame
			await get_tree().physics_frame
		# what the grounding costs a frame (every grounded toy's lift, timed here 5 times over)
		if frame % 30 == 0:
			var t_us := Time.get_ticks_usec()
			for key2 in pl.actors:
				var b = pl.actors[key2]
				if b.get_script() == preload("res://cine/cine_actor.gd") and b.ground.is_valid():
					for r in 5:
						b._ground_lift()
			var per := float(Time.get_ticks_usec() - t_us) / 5.0
			cost_sum += per
			cost_n += 1
			cost_max = maxf(cost_max, per)
		var space: PhysicsDirectSpaceState3D = pl.get_world_3d().direct_space_state
		var cam: Camera3D = pl.get_viewport().get_camera_3d()
		for key in pl.actors:
			var a = pl.actor(key)
			if a == null or a.get_script() != preload("res://cine/cine_actor.gd") or str(key).begins_with("sil"):
				continue
			if not a.is_visible_in_tree() or a.shrink < 0.95:
				continue
			if only_remy and str(a.id) != "roo":
				continue
			# only where she can be seen (inside the camera's view)
			# (her middle along her own up, so a toy tipped over or lifted still counts; or her feet)
			if cam == null or cam.is_position_behind(a.global_position):
				continue
			var mid: Vector3 = a.global_transform * Vector3(0, a.height() * 0.5, 0)
			if not cam.is_position_in_frustum(mid) and not cam.is_position_in_frustum(a.global_position):
				continue
			# in the air on purpose (a hop, a leap, a flight): nothing to stand on
			if a.hop_y > 0.01 or not a.is_processing():
				continue
			var pts := skinned_points(a, 3 if str(a.id) == "roo" else 8)
			if pts.is_empty():
				continue
			var low := INF
			var lowp := Vector3.ZERO
			for q in pts:
				if q.y < low:
					low = q.y
					lowp = q
			var feet: Vector3 = a.at
			var surf := _surface(space, feet, feet.y + 0.3)
			if surf == -INF:
				continue
			# only where the film stands its toys on the set (the floor, the rug, the box): on
			# the bed it lays and tucks them by hand (27, 32, 36, 37; the tester's renders show
			# them on the pillow, the probe's numbers there come from their rotation)
			var gfl: float = st.floor_at(feet) if st.has_method("floor_at") else surf
			if gfl == -INF:
				continue
			# flying (27's blast flips them over the box wall): its feet well above the ground
			if feet.y > gfl + 0.25:   # (where the shot puts it, before the grounding lift)
				continue
			# the surface right under her lowest point counts too (a tumble over a step)
			var s2 := _surface(space, lowp, feet.y + 0.3)
			var sink := maxf(surf - low, (s2 - low) if s2 != -INF else -INF)
			samples += 1
			var wk := "%02d %s" % [n, key]
			var w = worst.get(wk, [-INF, 0.0, ""])
			if sink > float(w[0]):
				worst[wk] = [sink, float(pl._t), key, surf, low, feet, str(a.id)]
			if OS.get_environment("TF_PROBE_DEBUG") != "":
				print("%s shot %d t %.2f %s feet %s surf %.3f low %.3f sink %.3f spin %.2f/%.2f lift %.3f lowp %s" % [hero, n, pl._t, key, feet, surf, low, sink, a.spin_x, a.spin_z, a.lift, lowp])
				if OS.get_environment("TF_PROBE_DEBUG") == "3":
					print("    yaw %.2f low in yaw frame %s, in body frame %s" % [a.yaw, Basis(Vector3.UP, a.yaw).inverse() * (lowp - a.global_position), a.global_transform.affine_inverse() * lowp])
	print("%s: grounding costs %.0f us a frame on average, %.0f us at most (this machine)" % [hero, cost_sum / maxf(1.0, cost_n), cost_max])
	ok(done[0], hero + ": the film played to the end")
	ok(samples > 0, hero + ": toys were sampled on screen (%d samples)" % samples)
	var remy_seen := false
	var shots := worst.keys()
	shots.sort()
	for wk in shots:
		var w: Array = worst[wk]
		var who := str(w[6])
		remy_seen = remy_seen or who == "roo"
		print("%s shot %s (%s): worst sink %.3f m at t %.2f (surface %.3f, lowest %.3f, feet %s)" % [hero, wk, who, w[0], w[1], w[3], w[4], w[5]])
		ok(float(w[0]) <= TOL, "%s: shot %s (%s) stays on the surface (sinks %.3f m at %.2f s)" % [hero, wk, who, w[0], w[1]])
	ok(remy_seen, hero + ": Remy was sampled on screen")
	host.queue_free()
	await get_tree().process_frame
