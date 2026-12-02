## The prologue's set (Style A, cine/styles/style_a.gd builds on it): the game's real Bedroom arena
## (its room, bed, rug, window and string lights), with the toy box, the TwinForge, the
## Forge Star and the Star Bridge door built in front of the back wall, the toys'
## board-night game on the rug, and the cast: the five toys of board night plus the
## Galactic Hunter. Each style subclass sets the light, writes its own shots, and calls
## the shared beats here (the die throw, the coin sneak, the scatter) with its own camera.
extends RefCounted

const Props := preload("res://cine/cine_props.gd")

var p            # the cine player
var arena: Node3D
var box          # Props.ToyBox
var game         # Props.BoardNight
var storm        # Props.Storm
var jar          # Props.Jar
var portals: Array = []
var we: WorldEnvironment

# where things stand (world space)
var BOX_AT := Vector3(0, 0, -6.3)
var MAT := Vector3(0, 0, -0.4)
var SPOTS := {
	"rex": MAT + Vector3(-2.7, 0, -0.9),
	"rockfish": MAT + Vector3(2.6, 0, -1.0),
	"crookhook": MAT + Vector3(3.0, 0, 1.3),
	"roo": MAT + Vector3(-2.3, 0, 1.6),
	"witch": MAT + Vector3(-0.3, 0, -2.75),
}
# sizes in the bedroom: every toy is toy-sized here (the story's twin rule), so the
# fight scale's big gaps are eased; the Hunter stays the biggest
var SIZES := {"rex": 0.9, "rockfish": 0.78, "crookhook": 0.7, "roo": 0.55, "witch": 0.72, "payne": 0.92}
var RIM := Vector3(1.3, 1.47, -4.12)      # the Hunter's spot on the box's front rim
var DOOR_FLOOR := Vector3(2.4, 0.24, -8.0)
var die_land := Vector3(0.9, 0.31, -0.2)    # where the die comes to rest (board-local)
var coin_walk := Vector3(-0.7, 0, 1.55)     # where Crookhook stops by the coins (board-local)
var die_hold := Vector3(-2.0, 1.25, -0.6)   # the die in Rex's hands (board-local)

func build(player) -> void:
	if not is_instance_valid(player):
		return
	p = player
	we = WorldEnvironment.new()
	p.world.add_child(we)
	arena = Arenas.make("bedroom")
	p.world.add_child(arena)
	arena.build(we)
	await p.get_tree().process_frame
	if not is_instance_valid(p):   # the board's watchdog took the film down while this waited
		return
	box = Props.ToyBox.new()
	box.position = BOX_AT
	p.world.add_child(box)
	box.build(true, true)   # a real Star Bridge door with deep space behind it
	game = Props.BoardNight.new()
	game.position = MAT
	p.world.add_child(game)
	game.build()
	storm = Props.Storm.new()
	storm.position = BOX_AT + Vector3(0, 4.6, 0.6)
	p.world.add_child(storm)
	storm.build(4.2)
	storm.grow = 0.0
	var blob: Texture2D = arena.soft_dot(128)
	for id in SPOTS:
		var a = p.add_actor(id, id, SIZES[id], blob)
		a.place(SPOTS[id])
		a.face(MAT)
	var h = p.add_actor("payne", "payne", SIZES.payne, null)
	h.place(DOOR_FLOOR, -PI * 0.5)
	h.visible = false
	jar = Props.Jar.new()
	h.add_child(jar)
	jar.visible = false
	# rim light for the toys (the arena lights only its fighters on that layer)
	var rc: Color = arena.T.get("rim", Color(1.0, 0.86, 0.7))
	for k in p.actors:
		arena._rim_layer(p.actors[k], Color(rc.r, rc.g, rc.b, float(arena.T.get("rim_take", 0.0))))
	var cols := [Color(0.35, 0.95, 0.5), Color(0.35, 0.7, 1.0), Color(1.0, 0.6, 0.25)]
	for i in 3:
		var po = Props.Portal.new()
		po.build(cols[i], 1.15)
		p.world.add_child(po)
		portals.append(po)
	if OS.get_environment("TF_CINE_LOG") != "":
		for k in p.actors:
			print("cine actor %s height %.2f" % [k, p.actors[k].height()])
	await style_light()
	if not is_instance_valid(p):   # the board's watchdog took the film down while this waited
		return

## Styles override: light and grade.
func style_light() -> void:
	pass

func shots(_p) -> Array:
	return []

# ------------------------------------------------------------------ shared beats

## Where the Hunter's jar sits: in his front hand, held out in front of him.
func hold_jar(on: bool) -> void:
	jar.visible = on
	jar.position = Vector3(0.62, 1.62, 0.42)
	jar.scale = Vector3.ONE * 0.9

## The opening state: lid shut, toys asleep inside the box (hidden), star whole.
func reset_all() -> void:
	box.lid_open = 0.0
	box.door_open = 0.0
	box.crack.visible = true
	box.crack_light.visible = true
	box.star.bright = 1.0
	storm.grow = 0.0
	for po in portals:
		po.open = 0.0
	for id in SPOTS:
		var a = p.actor(id)
		a.place(SPOTS[id])
		a.face(MAT)
		a.visible = false
	p.actor("payne").visible = false
	game.die.position = Vector3(0, 0.31, 0)
	game.die.rotation = Vector3.ZERO

## Previews that start mid-way (TF_CINE_FROM): put the story where shot n expects it.
func jump_state(n: int) -> void:
	reset_all()
	if n >= 4:
		party_state()
	if n >= 6:
		box.door_open = 1.0
		for id in SPOTS:
			p.actor(id).turn_toward(DOOR_FLOOR, 0.01)
	if n >= 8:
		storm.grow = 1.0
		p.actor("payne").visible = true
	if n >= 10:
		box.star.bright = 0.22

## Board night: everyone in place around the game, lid open, star shining.
func party_state() -> void:
	box.lid_open = 1.0
	box.crack.visible = false
	box.crack_light.visible = false
	for id in SPOTS:
		var a = p.actor(id)
		a.place(SPOTS[id])
		a.face(MAT)
		a.visible = true
		a.walk_anim = not a.proc
	game.die.position = die_hold   # in Rex's hands
	game.die.rotation = Vector3(0.3, 0.4, 0)

## Rex lobs the giant die; it bonks Rockfish and drops on the board.
func die_throw(t0: float, ev: Array) -> void:
	var rex = p.actor("rex")
	var fish = p.actor("rockfish")
	ev.append([t0, func():
		rex.pose_to({"p_arm_f": -0.6, "p_arm_b": -0.4, "p_lean": -0.25, "p_squash": -0.08}, 0.35, 0.15, 0.2)])
	ev.append([t0 + 0.55, func():
		rex.pose_to({"p_arm_f": 1.4, "p_arm_b": 1.1, "p_lean": 0.3}, 0.15, 0.3, 0.4)
		p.sfx("whoosh")
		var d: Node3D = game.die
		var from := d.position
		var to: Vector3 = fish.at - game.position + Vector3(0, fish.height() * 0.95, 0)
		var tw: Tween = d.create_tween()
		tw.tween_method(func(k: float):
			var q := from.lerp(to, k)
			q.y += 1.6 * 4.0 * k * (1.0 - k)
			d.position = q
			d.rotation = Vector3(k * 7.0, k * 5.0, k * 3.0), 0.0, 1.0, 0.62)])
	ev.append([t0 + 1.17, func():
		fish.bonk(0.9)
		p.sfx("hit")
		p.sfx_file("jump", 1.5, 0.5)
		fish.pose_to({"p_dizzy": 1.0}, 0.1, 1.2, 0.5)
		var d: Node3D = game.die
		var from := d.position
		var to := die_land
		var tw: Tween = d.create_tween()
		tw.tween_method(func(k: float):
			var q := from.lerp(to, k)
			q.y = lerpf(from.y, to.y, k) + 0.8 * 4.0 * k * (1.0 - k)
			d.position = q
			d.rotation = Vector3(7.0 + k * 4.0, 5.0 + k * 2.0, 3.0 - k), 0.0, 1.0, 0.55)
		tw.tween_callback(func():
			d.rotation = Vector3(0, 0.6, 0)
			p.sfx("land")
			p.sfx_file("block", 1.3, 0.4))])

## Capt'n Crookhook tiptoes to the coins and pockets one.
func coin_sneak(t0: float, ev: Array) -> void:
	var ck = p.actor("crookhook")
	ev.append([t0, func():
		ck.pose_to({"p_lean": 0.25, "p_squash": -0.06, "p_arm_f": 0.5}, 0.4)
		ck.walk_to(game.position + coin_walk, 1.5)])
	ev.append([t0 + 1.7, func():
		var c: Node3D = game.coins[game.coins.size() - 1]
		p.sfx("coin")
		var tw: Tween = c.create_tween()
		tw.tween_property(c, "position", c.position + Vector3(0.3, 1.0, 0.25), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "scale", Vector3.ONE * 0.01, 0.2).set_delay(0.5)
		ck.pose_to({"p_arm_f": 1.2, "p_look": 0.7, "p_lean": 0.0}, 0.2, 0.8, 0.4)])
	ev.append([t0 + 2.6, func():
		ck.pose_to({"p_look": -0.6}, 0.25, 0.4, 0.3)])

## Remy Roo chases his own tail: spins with little hops.
func tail_chase(t0: float, dur: float, ev: Array) -> void:
	var roo = p.actor("roo")
	ev.append([t0, func():
		roo.p_excite = 1.0
		var tw: Tween = roo.create_tween()
		tw.tween_property(roo, "yaw", roo.yaw + TAU * 3.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func(): roo.p_excite = 0.0)
		for i in int(dur / 0.45):
			var th: Tween = roo.create_tween()
			th.tween_interval(i * 0.45)
			th.tween_callback(func(): roo.hop(0.18, 0.3))])

func all_laugh(t0: float, ev: Array) -> void:
	ev.append([t0, func():
		for id in SPOTS:
			var a = p.actor(id)
			a.turn_toward(MAT + Vector3(0, 0, 0.6), 0.5)
			a.laugh(1.8 + randf() * 0.4)
		p.sfx("cheer")])

## The Hunter's arrival: he steps out of the door onto the box floor.
func hunter_step(t0: float, ev: Array) -> void:
	var h = p.actor("payne")
	ev.append([t0, func():
		if OS.get_environment("TF_CINE_LOG") == "2": print("   hunter_step fired")
		h.place(DOOR_FLOOR + Vector3(0, 0, -0.5), -PI * 0.5)
		h.visible = true
		h.walk_to(DOOR_FLOOR + Vector3(0, 0, 0.6), 0.9, false)])
	ev.append([t0 + 0.75, func():
		p.sfx_file("land", 0.55, 0.9)
		p.shake(0.25)])

## Everyone turns to look at the door.
func all_look_door(t0: float, ev: Array) -> void:
	ev.append([t0, func():
		for id in SPOTS:
			var a = p.actor(id)
			var tw: Tween = a.create_tween()
			tw.tween_interval(randf() * 0.35)
			tw.tween_callback(func():
				a.turn_toward(DOOR_FLOOR, 0.5)
				a.gasp(1.4))])

## A toy is pulled off its feet and tumbles into a world door.
func tumble(id: String, door: Node3D, dur: float, kind: String) -> void:
	var a = p.actor(id)
	a.no_steps()
	a.p_tremble = 0.4
	a.pose_to({"p_arm_out": 1.0, "p_arm_f": 1.2, "p_arm_b": 1.2, "p_jaw": 0.7, "p_head": 0.3}, 0.2)
	var from: Vector3 = a.at
	var to: Vector3 = door.global_position - Vector3(0, a.height() * 0.4, 0)
	var tw: Tween = a.create_tween()
	tw.tween_method(func(k: float):
		var q := from.lerp(to, k)
		q.y = lerpf(from.y, to.y, k) + 1.4 * sin(k * PI)
		a.at = q
		match kind:
			"spin":
				a.spin_z = k * TAU * 2.0
				a.yaw = k * TAU * 1.5
			"twirl":
				a.yaw = k * TAU * 5.0
			"flip":
				a.spin_z = -k * TAU * 2.5
		a.shrink = 1.0 - smoothstep(0.75, 1.0, k), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		a.visible = false
		p.sfx("pop")
		var dt: Tween = door.create_tween()
		dt.tween_property(door, "open", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN).set_delay(0.25))
	p.sfx("whooshBig")

## Lightning from the storm to a point, with the room flashing.
func bolt(to: Vector3, power := 1.0) -> void:
	storm.strike(to, p.cam)
	p.flash(0.35 * power, 0.35, Color(0.85, 0.8, 1.0))
	p.sfx("thunder")
	p.shake(0.5 * power)
