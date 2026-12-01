extends SceneTree
# Run: TF_WEB_TEST=1 xvfb-run -a godot --rendering-driver opengl3 --resolution 874x402 --path . -s res://board/tools/free_look_test.gd -- OUTDIR
# Free look on the board: drag anywhere, pinch zooms at the fingers, two-finger pan, edges.
# Input events land a frame later, so each step acts and the next step checks.
var t := 0.0
var started := false
var bg = null
var step := 0
var wait := 0.0
var out := ""
var fails := 0
var m := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else ""
func _find(n: Node):
	if n.has_method("start_board"): return n
	for c in n.get_children():
		var r = _find(c)
		if r: return r
	return null
func chk(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func shot(name: String) -> void:
	var rs := RenderingServer
	print("VIEW %-10s draws=%d fps=%d cam=%s dist=%.1f" % [name, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Engine.get_frames_per_second(), str(bg.cam.global_position.snapped(Vector3.ONE * 0.1)), bg.roam_dist])
	if out != "" and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
# test positions are in the board's own (viewport) pixels; events go in as window pixels
func _w(p: Vector2) -> Vector2: return root.get_final_transform() * p
func touch(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = _w(p); e.pressed = on
	Input.parse_input_event(e)
func drag(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = _w(p); e.relative = root.get_final_transform().basis_xform(rel)
	Input.parse_input_event(e)
# n finger swipes of `by` pixels each, starting at a minus half
func swipe(a: Vector2, by: Vector2, n: int) -> void:
	for r in n:
		var s := a - by * 0.5
		touch(0, s, true)
		for k in 10: drag(0, s + by * (k + 1) / 10.0, by / 10.0)
		touch(0, s + by, false)
func inb(c: Vector3) -> bool:
	var E: float = bg.ROAM_EDGE + 0.01
	return c.x >= bg.roam_min.x - E and c.x <= bg.roam_max.x + E and c.z >= bg.roam_min.z - E and c.z <= bg.roam_max.z + E
func _process(dt: float) -> bool:
	if not started:
		started = true
		var prog = root.get_node("Progress")
		prog.state = prog.new_state()
		var gm = root.get_node_or_null("Game")
		if gm: gm.set("query", str(gm.get("query")) + "&nostory")
		change_scene_to_file("res://board/board_game.tscn")
		return false
	t += dt
	if bg == null:
		bg = _find(root); return false
	if t < 6.0 or t < wait: return false
	if step == 0 and bg.busy and t < 120.0: return false
	if step == 0 and not m.has("w"):
		m.w = 1; wait = t + 2.0; return false
	var vp := root.get_visible_rect().size
	var mid := vp * 0.5
	wait = t + 0.25
	match step:
		0:
			chk(not bg.busy, "turn waiting for roll")
			shot("follow")
			bg._on_map()
			chk(bg.cam_mode == "roam" and bg.hud.map_btn.text == "Back", "Map opens free look, button says Back")
			wait = t + 4.0
		1:
			shot("overview")
			var zc: float = (bg.roam_min.z + bg.roam_max.z) * 0.5
			var a: Vector2 = bg.cam.unproject_position(Vector3(bg.roam_min.x + 3.0, 0, zc))
			var b: Vector2 = bg.cam.unproject_position(Vector3(bg.roam_max.x - 3.0, 0, zc))
			chk(a.x > 0.0 and b.x < vp.x, "whole board fits on screen (first x=%.0f, last x=%.0f of %.0f)" % [a.x, b.x, vp.x])
			m.c0 = bg.roam_center
			m.p0 = mid + Vector2(160, 60)
			m.g0 = bg._roam_ground(m.p0)
			touch(0, m.p0, true)
			for k in 2: drag(0, m.p0 - Vector2((k + 1) * 50, 0), Vector2(-50, 0))
			touch(0, m.p0 - Vector2(100, 0), false)
		2:
			chk(absf(bg.roam_center.x - m.c0.x) > 1.5, "zoomed right out, a drag moves the view (%.1f)" % (bg.roam_center.x - m.c0.x))
			var g1: Vector3 = bg._roam_ground(m.p0 - Vector2(100, 0))
			chk(m.g0.distance_to(g1) < 0.3, "the board stays under the finger (%.2f)" % m.g0.distance_to(g1))
			m.q = Vector2(vp.x * 0.27, vp.y * 0.58)
			m.gq = bg._roam_ground(m.q)
			touch(0, m.q - Vector2(60, 0), true)
			touch(1, m.q + Vector2(60, 0), true)
			for k in 24:
				drag(0, m.q - Vector2(60 + (k + 1) * 14, 0), Vector2(-14, 0))
				drag(1, m.q + Vector2(60 + (k + 1) * 14, 0), Vector2(14, 0))
			touch(0, m.q, false); touch(1, m.q, false)
			wait = t + 2.5
		3:
			chk(bg.roam_dist < bg.roam_far * 0.45, "pinch apart zooms in (now %.1f of %.1f)" % [bg.roam_dist, bg.roam_far])
			chk(bg._roam_ground(m.q).distance_to(m.gq) < 0.5, "pinch zooms at the fingers, not the centre (moved %.2f)" % bg._roam_ground(m.q).distance_to(m.gq))
			var sp: Vector2 = bg.cam.unproject_position(m.gq)
			chk(sp.distance_to(m.q) < 40.0, "on screen the pinched spot is still under the fingers (%.0f px off)" % sp.distance_to(m.q))
			shot("pinch_left")
			m.c1 = bg.roam_center
			touch(0, mid - Vector2(100, 0), true); touch(1, mid + Vector2(100, 0), true)
			for k in 8:
				drag(0, mid - Vector2(100, -(k + 1) * 30), Vector2(0, 30))
				drag(1, mid + Vector2(100, (k + 1) * 30), Vector2(0, 30))
			touch(0, mid, false); touch(1, mid, false)
		4:
			chk(bg.roam_center.z < m.c1.z - 1.0, "two fingers sliding down pan the view (z %.1f -> %.1f)" % [m.c1.z, bg.roam_center.z])
			m.dirs = [Vector2(-60, 0), Vector2(60, 0), Vector2(0, -60), Vector2(0, 60)]
			m.di = 0
		5, 6, 7, 8:
			if step > 5:
				chk(inb(bg.roam_center), "a long drag %s stops just past the board's edge (%s)" % [str(m.dirs[step - 6]), str(bg.roam_center.snapped(Vector3.ONE * 0.1))])
			var dirv: Vector2 = m.dirs[step - 5]
			swipe(mid, dirv * 10.0, 40)
		9:
			chk(inb(bg.roam_center), "a long drag %s stops just past the board's edge (%s)" % [str(m.dirs[3]), str(bg.roam_center.snapped(Vector3.ONE * 0.1))])
			# reach the far east end of the board
			swipe(mid, Vector2(-600, 0), 40)
			wait = t + 2.0
		10:
			chk(bg.roam_center.x > bg.roam_max.x - 1.0, "can roam to the far end of the board (x=%.1f of %.1f)" % [bg.roam_center.x, bg.roam_max.x])
			shot("zoom_east")
			touch(0, mid - Vector2(800, 0), true)
			touch(1, mid + Vector2(800, 0), true)
			for k in 38: drag(1, mid + Vector2(800 - (k + 1) * 40, 0), Vector2(-40, 0))
			touch(0, mid, false); touch(1, mid, false)
			wait = t + 2.5
		11:
			chk(bg.roam_dist >= bg.roam_far - 0.5, "pinch together zooms back out to the whole board (%.1f)" % bg.roam_dist)
			var zc2: float = (bg.roam_min.z + bg.roam_max.z) * 0.5
			var a2: Vector2 = bg.cam.unproject_position(Vector3(bg.roam_min.x + 3.0, 0, zc2))
			var b2: Vector2 = bg.cam.unproject_position(Vector3(bg.roam_max.x - 3.0, 0, zc2))
			chk(a2.x > -vp.x * 0.05 and b2.x < vp.x * 1.05, "zoomed back out, the whole board is on screen again (x %.0f to %.0f)" % [a2.x, b2.x])
			shot("out_again")
			m.c2 = bg.roam_center
			var rb: Rect2 = bg.hud.roll_btn.get_global_rect()
			touch(2, rb.get_center(), true)
			drag(2, rb.get_center() + Vector2(80, 0), Vector2(80, 0))
			touch(2, rb.get_center(), false)
		12:
			chk(bg.roam_center == m.c2, "drag that starts on a button leaves the view alone")
			bg._on_map()
			chk(bg.cam_mode == "follow" and bg.hud.map_btn.text == "Map", "Back returns to the toy, button says Map")
			wait = t + 2.5
		13:
			shot("back")
			bg._on_map()
			wait = t + 1.0
		14:
			bg._on_roll()
			chk(bg.cam_mode != "roam" and bg.hud.map_btn.text == "Map", "ROLL from free look snaps back to the toy")
			wait = t + 1.0
		15:
			if bg.busy:
				bg._on_map()
				chk(bg.cam_mode != "roam", "Map is ignored while the toy is moving")
		16:
			print("ROAM_DONE fails=%d" % fails)
			return true
	step += 1
	return false
