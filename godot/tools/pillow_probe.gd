# Headless probe: how the safe toys get to the kid in the v5 opening film (tester notes, Dec 2
# 15:55 UTC). Plays shots 27 and 32 of the real film (Prologue.play, style_v5_film.gd) for
# several heroes and watches every frame:
#   27  the blast flips Battle Rex, Ragin' Rockfish, Spooky Tree and your toy (if it's someone
#       else) out of the box; by the end of the shot each lies on the kid's pillow where it
#       landed. A Wanda run flips her off the forge with them (never left at the forge); a Remy
#       run's Remy was already bounced out in 26, so he isn't launched, he only lands, first.
#   32  they start where they landed, the kid turned away; by the end the kid has rolled over
#       and hugged them, and each sits tucked in its place under the arm.
# Also: the toys keep their roster sizes (the bed is one scale of the box, never resized).
#   godot --headless --path godot res://tools/pillow_probe.tscn
# (a probe scene, not a -s test: the film needs the game's autoloads)
extends Node

const HEROES := ["rex", "witch", "roo", "payne", "arthur"]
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
