# Headless probe: how the safe toys get to the kid in the v5 opening film (tester notes, Dec 2
# 15:55 UTC). Plays shots 27 and 32 of the real film (Prologue.play, style_v5_film.gd) for
# several heroes and watches every frame:
#   27  the blast flips Battle Rex, Ragin' Rockfish, Spooky Tree and your toy (if it's someone
#       else) out of the box; by the end of the shot each lies on the kid's pillow where it
#       landed. A Wanda run flips her off the forge with them (never left at the forge); a Remy
#       run's Remy was already bounced out in 26, so he isn't launched, he only lands, first.
#   32  they start where they landed, the kid turned away; by the end the kid has rolled over
#       and hugged them, and each sits tucked in its place under the arm.
#       The hug reads (second tester, Dec 2): on 32's last frame, through the shot's own camera,
#       the kid's arm (forearm, cuff, hand) is in front of every toy (nearer the camera), your toy
#       is the front-most and no other toy covers it, its head clears the arm, and Spooky Tree is
#       never hidden behind Battle Rex.
#       The desk lamp on the nightstand (its bright shade) is never in frame in 32.
# Also: the toys keep their roster sizes (the bed is one scale of the box, never resized).
#   godot --headless --path godot res://tools/pillow_probe.tscn
# (a probe scene, not a -s test: the film needs the game's autoloads)
extends Node

var HEROES := ["rex", "witch", "roo", "payne", "arthur"]
const STARTERS := ["rex", "rockfish", "tree"]

var passed := 0
var failed := 0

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
	get_tree().root.size = Vector2i(1560, 720)   # the phone's landscape shape (the film's frame)
	Engine.time_scale = 3.0   # film time runs 3x (the voice clip still plays in real time)
	for hero in HEROES:
		await _run(hero)
	Engine.time_scale = 1.0
	var src := FileAccess.get_file_as_string("res://cine/styles/style_v5_film.gd")
	ok(src.contains("if not wanda_on_pillow:\n\t\t\t\tput(w, WANDA_AT"), "27 puts Wanda at the forge only when she isn't the toy on the pillow")
	print("pillow probe: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)

func _player(host: Node):
	for n in host.find_children("*", "Node3D", true, false):
		if n.get_script() == preload("res://cine/cine_player.gd"):
			return n
	return null

## the screen rect of a toy through camera cam: the corners of a box round it (its height, a
## little over half as wide and deep), posed as the toy is (feet, turn, lean)
func _rect(cam: Camera3D, a) -> Rect2:
	var H: float = a.height()
	var w := H * 0.28
	var bs := Basis.from_euler(Vector3(a.spin_x, a.yaw, a.spin_z))
	var r := Rect2()
	var first := true
	for c in 8:
		var lp := Vector3(w if c & 1 else -w, H if c & 2 else 0.0, w if c & 4 else -w)
		var q: Vector2 = cam.unproject_position(a.at + bs * lp)
		if first:
			r = Rect2(q, Vector2.ZERO)
			first = false
		else:
			r = r.expand(q)
	return r

## the bedroom's desk lamp on the nightstand right of the bed (the arena set): its shade and
## bulb, and the box round its head and stem
const LAMP_PTS := [Vector3(-5.305, 2.742, -5.24), Vector3(-6.0, 2.55, -5.75), Vector3(-5.925, 2.075, -5.725)]
const LAMP_HEAD := AABB(Vector3(-5.92, 2.32, -5.80), Vector3(1.04, 1.05, 0.84))

func _lamp_in_frame(host: Node) -> bool:
	var cams := host.find_children("*", "Camera3D", true, false)
	if cams.is_empty():
		return false
	var cam := cams[0] as Camera3D
	var vs := cam.get_viewport().get_visible_rect().size
	var pts: Array = LAMP_PTS.duplicate()
	for c in 8:
		pts.append(LAMP_HEAD.get_endpoint(c))
	for q3 in pts:
		if cam.is_position_behind(q3):
			continue
		var q := cam.unproject_position(q3)
		# (with a margin of 8% of the width each side, for wider screens than the phone's)
		if q.x > -0.08 * vs.x and q.x < 1.08 * vs.x and q.y > 0.0 and q.y < vs.y:
			if OS.get_environment("TF_PROBE_DEBUG") != "":
				print("lamp in frame: cam ", cam.global_position, " pt ", q3, " at ", q, " of ", vs)
			return true
	return false

## the share of a covered by b
func _overlap(a: Rect2, b: Rect2) -> float:
	var i := a.intersection(b)
	return 0.0 if a.get_area() <= 0.0 else i.get_area() / a.get_area()

## 32's last frame through the film camera: each toy's depth (its middle) and screen rect, how
## deep the kid's forearm and hand are, and how high on screen the arm's top edge comes
func _hug_view(host: Node, st) -> Dictionary:
	var cams := host.find_children("*", "Camera3D", true, false)
	if cams.is_empty():
		return {}
	var cam := cams[0] as Camera3D
	var fw := -cam.global_basis.z
	var dep := []
	var rects := []
	for i in st.bed_ids.size():
		var b = st._bed(i)
		var mid: Vector3 = b.at + Basis.from_euler(Vector3(b.spin_x, b.yaw, b.spin_z)) * Vector3(0, b.height() * 0.5, 0)
		dep.append(snappedf((mid - cam.global_position).dot(fw), 0.01))
		rects.append(_rect(cam, b))
	var arm_top := INF
	for n in [st.arm_fore, st.arm_cuff]:
		var tf: Transform3D = n.global_transform
		for e in [-0.5, 0.0, 0.5]:
			var q: Vector2 = cam.unproject_position(tf.origin + tf.basis.y * e + Vector3(0, 0.13, 0))
			arm_top = minf(arm_top, q.y)
	return {"depth": dep, "rect": rects, "arm_top": arm_top,
		"arm_depth": (st.arm_fore.global_position - cam.global_position).dot(fw),
		"hand_depth": (st.kid_hand.global_position - cam.global_position).dot(fw),
		"size": host.get_viewport().get_visible_rect().size}

func _run(hero: String) -> void:
	var host := Node.new()
	add_child(host)
	var done := [false]
	var go := func() -> void:
		await Prologue.play(host, {"hero": hero, "v5": true, "only": "27,32"})
		done[0] = true
	go.call()
	var pl = null
	var st = null
	var last := 0
	var t0 := Time.get_ticks_msec()
	var end27 := {}          # bed key -> [visible, at, spin_z] on the last frame of 27
	var start32 := {}
	var end32 := {}
	var kid_start := -1.0
	var kid_end := -1.0
	var quilt_end := false
	var sleeper_end := false
	var wanda_forge := false # Wanda seen at the forge in 27 or 32
	var flip_first := {}     # flip key -> where it was first seen
	var land_order := []     # bed indices in the order they appear on the pillow in 27
	var sizes := {}
	var hug := {}            # 32's last frame, seen through the film camera (see _hug_view)
	var lamp_seen := -1.0    # the first moment in 32 the desk lamp is in frame
	while not done[0] and Time.get_ticks_msec() - t0 < 90000:
		await get_tree().process_frame
		if pl == null or not is_instance_valid(pl):
			pl = _player(host)
			if pl == null:
				continue
			st = pl.style
		if not is_instance_valid(pl) or st == null or st.bed_ids.is_empty():
			continue
		var n := int(pl._shot.get("n", 0))
		var nb: int = st.bed_ids.size()
		if sizes.is_empty() and pl.actor("flip0") != null:
			for i in nb:
				sizes[i] = [st._bed(i).height(), pl.actor("flip%d" % i).height()]
		var w = pl.actor("witch")
		if (n == 27 or n == 32) and w.visible and (w.at as Vector3).distance_to(st.WANDA_AT) < 0.4:
			wanda_forge = true
		if n == 27:
			for i in nb:
				var b = st._bed(i)
				end27[i] = [b.visible, b.at, b.spin_z]
				if b.visible and not i in land_order:
					land_order.append(i)
				var f = pl.actor("flip%d" % i)
				if f.visible and not flip_first.has(i):
					flip_first[i] = f.at
		if n == 32:
			var snap := {}
			for i in nb:
				var b = st._bed(i)
				snap[i] = [b.visible, b.at, b.spin_z]
			if last != 32:
				start32 = snap
				kid_start = st.kid_k
			end32 = snap
			kid_end = st.kid_k
			quilt_end = st.hero_quilt.visible
			sleeper_end = st.sleeper.visible
			hug = _hug_view(host, st)
			if lamp_seen < 0.0 and _lamp_in_frame(host):
				lamp_seen = float(pl._t)
		last = n
	ok(done[0], hero + ": shots 27 and 32 played to the end")
	ok(st != null, hero + ": the film built")
	if st == null:
		return
	var ids: Array = st.bed_ids
	ok(str(ids[0]) == hero, hero + ": your toy is the first on the bed")
	for s in STARTERS:
		ok(s in ids, "%s: %s is on the pillow" % [hero, s])
	ok(ids.size() == (3 if hero in STARTERS else 4), hero + ": the three starters plus your toy, if it's someone else")
	# 27: everyone ends on the pillow where they landed
	for i in ids.size():
		var e = end27.get(i, [false, Vector3.INF, 0.0])
		ok(e[0] and (e[1] as Vector3).distance_to(st.LAND[i]) < 0.05 and absf(float(e[2]) - float(st.LAND_SPIN[i])) < 0.05,
			"%s: 27 ends with %s lying on the pillow where it landed" % [hero, ids[i]])
	ok(land_order.size() == ids.size(), hero + ": every toy lands on the pillow in 27")
	if hero == "roo":
		ok(not flip_first.has(0), "roo: Remy isn't launched from the box in 27 (the Boom bounced him out in 26)")
		ok(land_order.size() > 0 and land_order[0] == 0, "roo: Remy lands first")
	else:
		ok(flip_first.has(0), hero + ": your toy is flipped out of the box in 27")
		ok(land_order.size() > 0 and land_order[-1] == 0, hero + ": your toy lands last (the last bump)")
	for i in range(1, ids.size()):
		ok(flip_first.has(i), "%s: %s is flipped out of the box in 27" % [hero, ids[i]])
	# the launch camera sees the three spots by the left wall (and the hero's spot in front of
	# them); a starter never cowers anywhere else, and no two toys share a spot
	var spots_ok := true
	for i in flip_first:
		var at: Vector3 = flip_first[i]
		if str(ids[i]) in STARTERS:
			var near := false
			for f in st.FLIP_FROM:
				near = near or at.distance_to(f) < 0.05
			spots_ok = spots_ok and near
		for j in flip_first:
			if j != i:
				spots_ok = spots_ok and at.distance_to(flip_first[j]) > 0.5
	ok(spots_ok, hero + ": in 27 every toy cowers in its own spot in the launch camera's view")
	if hero == "witch":
		ok(flip_first.has(0) and (flip_first[0] as Vector3).distance_to(st.WANDA_AT) < 0.05, "witch: the blast flips Wanda off the forge")
		ok(not wanda_forge, "witch: Wanda is never left at the forge after the Boom (27, 32)")
	else:
		ok(wanda_forge, hero + ": Wanda stays at her forge in 27 (the Hunter nets her in 29)")
	# 32: they start where they landed, the kid turned away; the kid rolls over and hugs them in
	for i in ids.size():
		var s0 = start32.get(i, [false, Vector3.INF, 0.0])
		ok(s0[0] and (s0[1] as Vector3).distance_to(st.LAND[i]) < 0.05, "%s: 32 starts with %s where it landed" % [hero, ids[i]])
		var s1 = end32.get(i, [false, Vector3.INF, 0.0])
		var to: Dictionary = st._tuck_spot(i)
		ok(s1[0] and (s1[1] as Vector3).distance_to(to.at) < 0.05 and absf(float(s1[2]) - float(to.spin)) < 0.05,
			"%s: 32 ends with %s tucked in under the kid's arm" % [hero, ids[i]])
	ok(kid_start == 0.0, hero + ": 32 starts with the kid turned away")
	ok(absf(kid_end - 1.0) < 0.001 and sleeper_end and quilt_end, hero + ": 32 ends with the kid rolled over, hugging them")
	# the hug reads: arm in front, your toy front and clear, Tree not behind Rex
	if OS.get_environment("TF_PROBE_DEBUG") != "":
		print(hero, " hug ", hug)
	ok(not hug.is_empty(), hero + ": 32's last frame seen through the film camera")
	if not hug.is_empty():
		var dep: Array = hug.depth
		var arm_ok := true
		for i in ids.size():
			arm_ok = arm_ok and hug.arm_depth < dep[i] - 0.05 and hug.hand_depth < dep[i] + 0.25
		ok(arm_ok, "%s: the kid's arm comes round in front of the toys (arm %.2f, hand %.2f, toys %s)" % [hero, hug.arm_depth, hug.hand_depth, dep])
		var front := true
		for i in range(1, ids.size()):
			front = front and dep[0] < dep[i] - 0.2
		ok(front, "%s: your toy is the front-most in the hug (%s)" % [hero, dep])
		var cover := 0.0
		for i in range(1, ids.size()):
			if dep[i] < dep[0]:
				cover = maxf(cover, _overlap(hug.rect[0], hug.rect[i]))
		ok(cover < 0.02, "%s: no toy covers yours in the hug (%.2f)" % [hero, cover])
		var bi: int = ids.find("rex")
		if ids.size() > 3:
			# a four-toy run: Rex in the middle of the row behind, offset so the two never stack
			var r0: Rect2 = hug.rect[0]
			var rb: Rect2 = hug.rect[bi]
			var off := absf(r0.get_center().x - rb.get_center().x) / maxf(1.0, minf(r0.size.x, rb.size.x))
			ok(off > 0.3, "%s: Rex isn't stacked right behind your toy (offset %.2f of a toy's width)" % [hero, off])
		ok((hug.rect[0] as Rect2).position.y < hug.arm_top - 0.12 * (hug.rect[0] as Rect2).size.y, "%s: your toy's head clears the kid's arm" % hero)
		var ti: int = ids.find("tree")
		var ri: int = ids.find("rex")
		var tc := _overlap(hug.rect[ti], hug.rect[ri]) if dep[ri] < dep[ti] else 0.0
		ok(tc < 0.12, "%s: Spooky Tree isn't hidden behind Battle Rex in the hug (%.2f of Tree covered)" % [hero, tc])
		var on_screen := true
		for i in ids.size():
			var r: Rect2 = hug.rect[i]
			# (inside the film's letterbox bars: about an eighth of the height top and bottom)
			on_screen = on_screen and r.position.x > 0.0 and r.end.x < hug.size.x and r.position.y > hug.size.y * 0.125
		ok(on_screen, hero + ": every toy is fully in frame (sides and top) in the hug")
	ok(lamp_seen < 0.0, "%s: the desk lamp is never in frame in 32 (seen at %.2f s)" % [hero, lamp_seen])
	# sizes: the bed is one scale of the box, and the toys keep their roster order
	var same := not sizes.is_empty()
	for i in sizes:
		same = same and absf(sizes[i][0] / sizes[i][1] - st.BED_K) < 0.01
	ok(same, hero + ": every toy on the bed is the same scale of its size in the box")
	var rex_i: int = ids.find("rex")
	for i in sizes:
		if i != rex_i and str(ids[i]) in ["rockfish", "tree", "arthur", "roo", "witch"]:
			ok(sizes[i][0] < sizes[rex_i][0], "%s: %s is smaller than Battle Rex (roster)" % [hero, ids[i]])
	host.queue_free()
	await get_tree().process_frame
