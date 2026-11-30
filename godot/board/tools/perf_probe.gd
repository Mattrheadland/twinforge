## Board render probe: draws, objects and primitives (visible + shadow) and a relative
## frame time per world, seen through the real gameplay follow camera (fov 52, CAM_OFFSET
## over several spaces of each world).
## Frame time is wall clock and CPU time of the process (llvmpipe renders on the CPU, so
## CPU ms per frame stays comparable when other jobs share the machine).
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --disable-vsync --path . -s res://board/tools/perf_probe.gd -- [frames_per_view] [worlds e.g. 0,1,2,3,4] [views_per_world] [width]
extends SceneTree

const CAM_OFFSET := Vector3(0, 7.2, 9.6)
const CAM_LOOK := Vector3(0, 0.6, -1.6)
var VIEWS_PER_WORLD := 4

var world: BoardWorld
var cam: Camera3D
var views: Array = []   # [world index, pos, look]
var frame := 0
var idx := 0
var settle := 6
var per_view := 40
var t0 := 0
var c0 := 0
var acc := {}           # world index -> {draws, objs, prims, sdraws, sprims, ms, n}

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		per_view = int(args[0])
	var only: Array = []
	if args.size() > 1:
		for s in args[1].split(","):
			only.append(int(s))
	if args.size() > 2:
		VIEWS_PER_WORLD = int(args[2])
	var wpx := 1280
	if args.size() > 3:
		wpx = int(args[3])
	root.size = Vector2i(wpx, wpx * 9 / 16)
	var board := BoardData.build("rex")
	world = BoardWorld.new()
	root.add_child(world)
	world.setup(board)
	world.set_open("lilies", true, true)
	cam = Camera3D.new()
	cam.fov = 52
	cam.far = 600
	root.add_child(cam)
	cam.current = true
	for wi in BoardData.WORLD_DEFS.size():
		if not only.is_empty() and not (wi in only):
			continue
		var ids: Array = []
		for sp in board.spaces:
			if sp.world == wi:
				ids.append(sp.id)
		for k in VIEWS_PER_WORLD:
			var sp: Dictionary = board.spaces[ids[int(float(k) / VIEWS_PER_WORLD * ids.size())]]
			views.append([wi, sp.pos + CAM_OFFSET, sp.pos + CAM_LOOK])
		acc[wi] = {"draws": 0.0, "objs": 0.0, "prims": 0.0, "sdraws": 0.0, "sprims": 0.0, "ms": 0.0, "cpu": 0.0, "n": 0}

func _place() -> void:
	var v: Array = views[idx]
	cam.position = v[1]
	cam.look_at(v[2], Vector3.UP)
	world.follow(cam)

func _process(_dt: float) -> bool:
	if views.is_empty():
		return true
	if frame == 0:
		_place()
	frame += 1
	if frame == settle:
		t0 = Time.get_ticks_usec()
		c0 = _cpu_ticks()
	elif frame == settle + per_view:
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / per_view
		var cpu := (_cpu_ticks() - c0) * 10.0 / per_view
		var vp := root.get_viewport_rid()
		var a: Dictionary = acc[views[idx][0]]
		var RS := RenderingServer
		a.draws += RS.viewport_get_render_info(vp, RS.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RS.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		a.objs += RS.viewport_get_render_info(vp, RS.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RS.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)
		a.prims += RS.viewport_get_render_info(vp, RS.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RS.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		a.sdraws += RS.viewport_get_render_info(vp, RS.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RS.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		a.sprims += RS.viewport_get_render_info(vp, RS.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RS.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		print("PROBE world%d view%d draws %d in frustum: %s" % [views[idx][0], idx % VIEWS_PER_WORLD, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), _frustum_census()])
		a.ms += ms
		a.cpu += cpu
		a.n += 1
		idx += 1
		frame = 0
		if idx >= views.size():
			_report()
			return true
	return false

## What the camera frustum holds, by kind (AABB test, as the renderer culls).
func _frustum_census() -> String:
	var planes := cam.get_frustum()
	var counts := {}
	var stack: Array = [world]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if not (n is GeometryInstance3D) or not (n as Node3D).is_visible_in_tree():
			continue
		var gi := n as GeometryInstance3D
		var box: AABB = gi.global_transform * gi.get_aabb()
		var inside := true
		for pl in planes:
			# the box corner furthest along the plane normal must be behind (inside) the plane
			var far := Vector3(box.end.x if pl.normal.x > 0 else box.position.x, box.end.y if pl.normal.y > 0 else box.position.y, box.end.z if pl.normal.z > 0 else box.position.z)
			var near := Vector3(box.position.x if pl.normal.x > 0 else box.end.x, box.position.y if pl.normal.y > 0 else box.end.y, box.position.z if pl.normal.z > 0 else box.end.z)
			if pl.distance_to(near) > 0.0:
				inside = false
				break
		if not inside:
			continue
		var kind := gi.get_class()
		if gi is MultiMeshInstance3D:
			kind = "mapfx" if gi.get_parent().name == "MapFx" else "scatter"
		elif gi is MeshInstance3D:
			var mat: Material = gi.material_override
			if mat is ShaderMaterial:
				kind = (mat as ShaderMaterial).shader.resource_path.get_file().get_basename()
			else:
				kind = "mesh"
		counts[kind] = int(counts.get(kind, 0)) + 1
	return str(counts)

## user + system clock ticks (1/100 s) of this process, from /proc/self/stat
func _cpu_ticks() -> int:
	var f := FileAccess.open("/proc/self/stat", FileAccess.READ)
	if f == null:
		return 0
	var line := f.get_line()
	if not line.contains(") "):
		return 0
	var parts := line.split(") ")[1].split(" ")
	return int(parts[11]) + int(parts[12])

func _report() -> void:
	var tot_ms := 0.0
	var tot_cpu := 0.0
	for wi in acc:
		var a: Dictionary = acc[wi]
		var n: float = a.n
		tot_ms += a.ms / n
		tot_cpu += a.cpu / n
		print("PROBE world%d draws %d objs %d prims %d | shadow draws %d prims %d | %.1f ms/frame wall, %.1f cpu-ms/frame" % [wi, a.draws / n, a.objs / n, a.prims / n, a.sdraws / n, a.sprims / n, a.ms / n, a.cpu / n])
	print("PROBE mean %.1f ms/frame wall, %.1f cpu-ms/frame" % [tot_ms / acc.size(), tot_cpu / acc.size()])
