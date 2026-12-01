# Each toy's super move as its own little scene (Matt, Nov 30: no more shared
# glowing ball and beam). Every scene builds up, lands its hits with the toy's
# own effects, and finishes on battle._impact so damage words, health bars,
# hit-stop and the camera work the same as before.
class_name AttackSpecials

static func play(b: Node, att: String, def: String, move: Dictionary, dmg: Dictionary, apply: Callable, col: Color) -> void:
	var toy := String(b.info[att].id)
	b.set_shot("charge", att)
	b.word(String(move.get("name", "SUPER MOVE")).to_upper() + "!", b._head(att), col, 0.9, 1.3)
	var ctx := {"b": b, "att": att, "def": def, "move": move, "dmg": dmg, "apply": apply, "col": col,
		"hits": int(max(1, int(move.get("hits", 1))))}
	match toy:
		"rex": await _rex(ctx)
		"tree": await _tree(ctx)
		"rockfish": await _rockfish(ctx)
		"arthur": await _arthur(ctx)
		"witch": await _witch(ctx)
		"nightwing": await _nightwing(ctx)
		"roo": await _roo(ctx)
		"bass": await _bass(ctx)
		"crookhook": await _crookhook(ctx)
		"jackknife": await _jackknife(ctx)
		"wolfgang": await _wolfgang(ctx)
		"payne": await _payne(ctx)
		_:
			if MINIONS.has(toy):
				await _minion(ctx, MINIONS[toy])
	b.cue(att, "end")
	await b.wait(0.45)

## Each super lands with its own sound word instead of a random WHAP/BAM.
## Plain letters only: the hit-word font has nothing else.
const SUPER_WORDS := {"rex": "KA-BOOM!", "tree": "CRUNCH!", "rockfish": "SPLOOSH!", "arthur": "SHING!",
	"witch": "HEXED!", "nightwing": "KRAKOOM!", "roo": "STOMP!", "bass": "BOOGIE!", "crookhook": "KABLAM!",
	"jackknife": "SPLAT!", "wolfgang": "WHOOSH!", "payne": "ZZZAP!", "rexlet": "RAWR!", "sprout": "SWISH!",
	"minnow": "GUSH!", "squire": "TA-DA!", "frog": "RIBBIT!", "imp": "POOF!", "bones": "CLATTER!",
	"squirrel": "THWACK!", "crab": "SNIP!"}

# ---------------------------------------------------------------- helpers
## The big finishing hit, with the move's own effects.
static func _finish(c: Dictionary, kinds: Array, extra := 0.0) -> void:
	var b: Node = c.b
	var mv: Dictionary = (c.move as Dictionary).duplicate()
	mv["afx"] = kinds
	mv["sig"] = ""
	mv["super"] = true
	var toy := String(b.info[c.att].id)
	if String(mv.get("word", "")) == "" and SUPER_WORDS.has(toy):
		mv["word"] = SUPER_WORDS[toy]
	b.set_shot("react", c.def)
	b._impact(c.def, c.col, 2.0 + extra, c.dmg, mv)
	c.apply.call()

## A lighter hit on the way to the finish.
static func _tap(c: Dictionary, kinds: Array, s := 1.0) -> void:
	var b: Node = c.b
	var def: String = c.def
	var at: Vector3 = b._center(def) + Vector3(randf_range(-0.3, 0.1) * b.F[def].facing, randf_range(-0.3, 0.3), 0.2)
	for k in kinds:
		AttackFx.hit(b, k, at, c.col, 0.75 * s, b.F[def].global_position)
	b.F[def].flash = 0.8
	b.F[def].hit(0.5)
	b.shake = maxf(b.shake, 0.15)
	if not b.cue(c.att, "each"):
		Sound.sfx("softHit")

static func _foot(c: Dictionary, side := "def") -> Vector3:
	var b: Node = c.b
	var p: Vector3 = b.F[c[side]].global_position
	return Vector3(p.x, 0.03, p.z)

static func _charge_up(c: Dictionary, keys: Array, sound := true) -> float:
	var b: Node = c.b
	if sound and not b.cue(c.att, "charge"):
		Sound.sfx("charge")
	return AttackKit.pose(b, c.att, keys)

static func _pose(c: Dictionary, keys: Array) -> float:
	return AttackKit.pose(c.b, c.att, keys)

static func _scorch(c: Dictionary, size := 2.2) -> void:
	var b: Node = c.b
	if c.dmg.get("blocked", false):
		return
	var sc: Node3D = b.fx.scorch(Vector3(b.F[c.def].global_position.x - 0.4 * b.F[c.def].facing, 0, 0), size)
	b.later(4.0, func(): if is_instance_valid(sc): sc.queue_free())

## A soft additive flash facing the camera (no real light: the phone budget
## allows none beyond the one each hit already has).
static func _glow_light(b: Node, at: Vector3, col: Color, energy: float, life: float) -> void:
	var size := clampf(energy * 0.35, 1.2, 4.0)
	var n := AttackFx.node(b.fx, AttackFx._quad(1.0, 1.0), AttackFx.decal_mat(Color(col, 0.85), true), at, life + 0.05)
	AttackFx.face(n, b.cam)
	n.scale = Vector3.ONE * size
	AttackFx._fade_out(n, life, 0.0, 1.3)

# ---------------------------------------------------------------- the eight
## Rex Cannon: a deep breath that sucks in embers, then a roaring flame stream.
static func _rex(c: Dictionary) -> void:
	var b: Node = c.b
	var att: String = c.att
	var fx: Fx = b.fx
	_charge_up(c, [[0.55, {"lean": 0.35, "head": -0.3, "jaw": 0.3, "squash": 0.12, "arm_out": 0.6, "fwd": -0.2}],
		[0.25, {"lean": -0.45, "head": 0.55, "jaw": 1.0, "squash": 0.18, "arm_out": 0.9, "fwd": -0.25}, "snap"],
		[0.85, {"lean": -0.25, "head": 0.25, "jaw": 1.0, "squash": 0.05, "arm_out": 0.7, "fwd": -0.35}],
		[0.5, {}]])
	# embers rush into the open mouth
	for k in 8:
		b.later(0.06 * k, func():
			var m: Vector3 = b._muzzle(att)
			var from := m + Vector3(randf_range(-1.4, 1.4), randf_range(-0.6, 1.4), randf_range(-0.8, 0.8))
			var e := AttackFx.prop(fx, "ember", c.col)
			AttackKit._fly(b, e, from, m, 0.3, "line", Vector3.ZERO, "fire").connect(func(): if is_instance_valid(e): e.queue_free(), CONNECT_ONE_SHOT))
	await b.wait(0.8)
	b.set_shot("fire", att)
	b.cue(att, "fire")
	Sound.sfx("boom")
	# the flame stream, aimed a little ahead so it rolls on to them
	var target: Vector3 = b._center(c.def)
	for k in 9:
		b.later(0.055 * k, func():
			var m: Vector3 = b._muzzle(att)
			var dir := (target - m).normalized()
			fx.burst(m, {"amount": 22, "life": 0.45, "speed": 11.0, "dir": dir, "spread": 7.0, "size": 2.0, "quad": 0.7, "energy": 3.5, "gravity": Vector3(0, 1.5, 0), "damp": 1.2,
				"cols": [Color(1, 1, 0.8, 1), Color(1, 0.55, 0.1, 1), Color(0.5, 0.06, 0, 0)], "offs": [0.0, 0.3, 1.0]}))
	_glow_light(b, b._muzzle(att), Color(1, 0.55, 0.15), 10.0, 0.8)
	await b.wait(0.2)
	_tap(c, ["fire"])
	await b.wait(0.25)
	_finish(c, ["fire", "boom"])
	_scorch(c, 2.4)
	await b.wait(0.4)

## Haunted Forest: ghosts swirl up, then roots burst from the floor three times.
static func _tree(c: Dictionary) -> void:
	var b: Node = c.b
	var fx: Fx = b.fx
	_charge_up(c, [[0.45, {"arm_f": 2.4, "arm_b": 2.4, "arm_out": 0.6, "lean": -0.3, "head": 0.4, "squash": 0.1}],
		[0.5, {"arm_f": 2.6, "arm_b": 2.6, "arm_out": 0.7, "lean": -0.35, "head": 0.5, "squash": 0.12}],
		[0.15, {"arm_f": -0.8, "arm_b": -0.8, "lean": 0.55, "squash": -0.2}, "in"],
		[1.2, {"arm_f": -0.7, "arm_b": -0.7, "lean": 0.5, "squash": -0.15}],
		[0.45, {}]])
	var gh := fx.ghosts(b._center(c.def), 2.6)
	await b.wait(1.1)
	b.set_shot("react", c.def)
	var n := maxi(3, int(c.hits))
	for k in n:
		var at := _foot(c) + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.3, 0.3))
		fx.dust(at, 18)
		fx.ground_ring(at, c.col, 2.2, 0.5)
		Sound.sfx("land")
		if k < n - 1:
			AttackFx.hit(b, "roots", b._center(c.def), c.col, 0.8, at)
			_tap(c, ["thorns"], 0.8)
			await b.wait(0.3)
	_finish(c, ["roots", "gloom"])
	await b.wait(0.5)
	if is_instance_valid(gh): gh.emitting = false

## Tidal Rage: summons the tide, four waves crash over the foe.
static func _rockfish(c: Dictionary) -> void:
	var b: Node = c.b
	var fx: Fx = b.fx
	var att: String = c.att
	_charge_up(c, [[0.5, {"arm_f": 2.6, "arm_b": 2.6, "arm_out": 0.5, "lean": -0.3, "squash": 0.12}],
		[0.4, {"arm_f": 2.8, "arm_b": 2.8, "arm_out": 0.6, "lean": -0.35, "squash": 0.14, "hop": 0.15}],
		[0.15, {"arm_f": 0.8, "arm_b": 0.8, "lean": 0.45, "squash": -0.12}, "in"],
		[0.6, {"arm_f": 1.0, "arm_b": 1.0, "lean": 0.3}],
		[0.4, {}]])
	# water pulls up off the floor around him
	var base := _foot(c, "att")
	for k in 3:
		b.later(0.2 * k, func():
			fx.burst(base, {"amount": 30, "life": 0.6, "speed": 4.0, "dir": Vector3.UP, "spread": 25.0, "size": 0.7, "quad": 0.22, "energy": 2.0, "gravity": Vector3(0, -7, 0),
				"cols": [Color(0.9, 1, 1, 1), Color(0.4, 0.8, 1, 1), Color(0.2, 0.5, 1, 0)]})
			fx.ground_ring(base, Color("#5FC8FF"), 2.5, 0.5))
	await b.wait(1.05)
	b.set_shot("react", c.def)
	# two warning swells, then the big one curls over and crashes down
	var n := maxi(3, int(c.hits))
	for k in n:
		var last := k == n - 1
		await _wave(b, att, c.def, 1.35 if last else 0.6 + 0.15 * k, last)
		if not last:
			_tap(c, ["splash"])
			await b.wait(0.05)
	_finish(c, ["splash", "bubbles"])
	await b.wait(0.4)

## A curling wall of water: one mesh, one draw. Local +x is the way it rolls,
## floor at y = 0. Deep blue at the base, light at the top, white foam lip.
static func _wave_mesh() -> ArrayMesh:
	return AttackFx._cache("tidalwave", func():
		var prof := [Vector2(-1.0, 0.0), Vector2(-0.6, 0.15), Vector2(-0.25, 0.6), Vector2(0.0, 1.2), Vector2(0.15, 1.7),
			Vector2(0.35, 2.0), Vector2(0.6, 2.05), Vector2(0.8, 1.85), Vector2(0.85, 1.6)]
		var zs := 8
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var grid := []
		for zi in zs + 1:
			var z := lerpf(-1.6, 1.6, float(zi) / zs)
			var taper := 1.0 - 0.4 * pow(z / 1.6, 2.0)
			var row := []
			for qi in prof.size():
				var q: Vector2 = prof[qi]
				row.append(Vector3(q.x * (0.8 + 0.2 * taper), q.y * taper, z))
			grid.append(row)
		var np := prof.size()
		for zi in zs:
			for qi in np - 1:
				var quad := [[zi, qi], [zi + 1, qi], [zi + 1, qi + 1], [zi, qi], [zi + 1, qi + 1], [zi, qi + 1]]
				for v in quad:
					var t := float(v[1]) / (np - 1)
					var c := Color(0.06, 0.28, 0.75, 0.92).lerp(Color(0.45, 0.82, 1.0, 0.9), t)
					if v[1] >= np - 3:
						c = Color(0.92, 0.98, 1.0, 0.95)
					st.set_color(c)
					st.set_uv(Vector2(float(v[0]) / zs, t))
					st.add_vertex(grid[v[0]][v[1]])
		st.generate_normals()
		var mesh := st.commit()
		return mesh)

static func _wave_mat() -> StandardMaterial3D:
	return AttackFx._cache("tidalwavemat", func():
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.15
		m.metallic_specular = 0.9
		m.emission_enabled = true
		m.emission = Color(0.2, 0.5, 0.9)
		m.emission_energy_multiplier = 0.6
		return m)

## A wall of water rises in front of att, rolls over to def and, if crash,
## curls over and smashes down on them.
static func _wave(b: Node, att: String, def: String, size: float, crash: bool) -> void:
	var fx: Fx = b.fx
	var a: Vector3 = b.F[att].global_position + Vector3(b.F[att].facing * 0.6, 0.0, 0)
	var to: Vector3 = b.F[def].global_position - Vector3(signf(b.F[def].global_position.x - a.x) * 0.4, 0, 0)
	a.y = 0.02
	to.y = 0.02
	var dir := signf(to.x - a.x)
	var m: StandardMaterial3D = _wave_mat().duplicate()
	var w := AttackFx.node(fx, _wave_mesh(), m, a, 1.6)
	w.rotation.y = 0.0 if dir > 0 else PI
	w.scale = Vector3(size, 0.15 * size, size)
	var roll := 0.55 if crash else 0.4
	var tw := w.create_tween()
	tw.tween_property(w, "scale:y", size, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(u: float):
		if not is_instance_valid(w): return
		w.global_position = a.lerp(to, u)
		if int(u * 6.0) != int((u - 0.09) * 6.0):
			fx.burst(w.global_position + Vector3(dir * 0.5 * size, 1.9 * size, 0), {"amount": 8, "life": 0.5, "speed": 2.5, "dir": Vector3(dir, 1, 0), "spread": 40.0,
				"size": 0.7, "quad": 0.22, "energy": 2.0, "shape_r": 1.2 * size, "gravity": Vector3(0, -8, 0),
				"cols": [Color(1, 1, 1, 1), Color(0.6, 0.9, 1, 1), Color(0.3, 0.6, 1, 0)]}), 0.0, 1.0, roll).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	# it curls over and collapses on them
	tw.tween_property(w, "rotation:z", -0.9 * dir if crash else -0.4 * dir, 0.22).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(w, "scale:y", 0.25 * size, 0.25).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.3)
	if not b.cue(att, "each"):
		Sound.move("splashSmall")
	await b.wait(roll + 0.15)
	fx.burst(to + Vector3(0, 0.4, 0), {"amount": 26 if crash else 12, "life": 0.8, "speed": 5.0 * size, "dir": Vector3.UP, "spread": 60.0, "size": 0.8,
		"quad": 0.24, "energy": 2.0, "gravity": Vector3(0, -9, 0), "shape_r": 0.8 * size,
		"cols": [Color(1, 1, 1, 1), Color(0.55, 0.88, 1, 1), Color(0.3, 0.6, 1, 0)]})
	fx.ground_ring(to, Color("#7FD6FF"), 2.0 * size, 0.45)
	if crash:
		b.shake = maxf(b.shake, 0.6)

## Sacred Slice (was Sword in the Stone): a beam of light from the sky, a giant sword plunges
## down onto them and golden stone spikes burst up.
static func _arthur(c: Dictionary) -> void:
	var b: Node = c.b
	var fx: Fx = b.fx
	_charge_up(c, [[0.5, {"arm_f": 2.8, "lean": -0.3, "head": 0.5, "squash": 0.12}],
		[0.7, {"arm_f": 2.9, "lean": -0.35, "head": 0.55, "squash": 0.14, "hop": 0.12}],
		[0.15, {"arm_f": -0.3, "lean": 0.6, "squash": -0.15}, "in"],
		[0.6, {"arm_f": -0.2, "lean": 0.5}],
		[0.4, {}]])
	var foot := _foot(c)
	# reticle of light on the floor, then the pillar
	fx.ground_ring(foot, Color("#FFE27A"), 3.0, 1.0)
	var sky := foot + Vector3(0, 9, 0)
	var pillar: MeshInstance3D = fx.beam(sky, foot, Color("#FFE9A0"), 0.06)
	_glow_light(b, foot + Vector3(0, 2, 0), Color(1, 0.9, 0.6), 6.0, 1.4)
	await b.wait(0.9)
	b.set_shot("react", c.def)
	b.cue(c.att, "fire")
	var sword := _sword(fx)
	sword.global_position = foot + Vector3(0, 8, 0)
	var fall := sword.create_tween()
	fall.tween_property(sword, "global_position", foot + Vector3(0, 1.0, 0), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall.finished
	b.shake = maxf(b.shake, 0.6)
	MoveFx._spikes(fx, foot, b.F[c.att].facing, Color("#FFD34D"), 1.2)
	_finish(c, ["slash", "stars", "quake"])
	await b.wait(0.6)
	var out := sword.create_tween().set_parallel(true)
	out.tween_property(sword, "scale", Vector3(0.01, 0.01, 0.01), 0.3)
	if is_instance_valid(pillar):
		out.tween_property(pillar, "scale", Vector3(0.05, 1, 0.05), 0.3)
	await out.finished
	sword.queue_free()
	if is_instance_valid(pillar): pillar.queue_free()

static func _sword(fx: Fx) -> Node3D:
	var root := Node3D.new()
	fx.add_child(root)
	var steel := AttackFx.plastic(Color("#DDE6F2"), 0.18, 0.85, 0.15)
	var gold := AttackFx.plastic(Color("#F2C14E"), 0.3, 0.7, 0.1)
	for part in [[AttackFx._box(Vector3(0.28, 2.2, 0.06)), steel, Vector3(0, -0.2, 0)],
			[AttackFx._box(Vector3(0.9, 0.14, 0.16)), gold, Vector3(0, 0.95, 0)],
			[AttackFx._cyl(0.07, 0.07, 0.55), Color("#6B3B1F"), Vector3(0, 1.3, 0)],
			[AttackFx._sphere(0.12), gold, Vector3(0, 1.62, 0)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.material_override = part[1] if part[1] is Material else AttackFx.plastic(part[1], 0.6)
		mi.position = part[2]
		root.add_child(mi)
	var tip := MeshInstance3D.new()
	tip.mesh = AttackFx._cyl(0.0, 0.14, 0.35, 4)
	tip.material_override = steel
	tip.position = Vector3(0, -1.47, 0)
	tip.rotation.x = PI
	root.add_child(tip)
	root.scale = Vector3.ONE * 1.3
	return root

## Potion Storm: a twirl, then six potions rain down and shatter.
static func _witch(c: Dictionary) -> void:
	var b: Node = c.b
	var fx: Fx = b.fx
	_charge_up(c, [[0.7, {"yaw": TAU, "arm_out": 1.0, "arm_f": 1.6, "hop": 0.5}, "lin"],
		[0.2, {"yaw": TAU, "arm_f": 2.8, "arm_b": 2.4, "lean": -0.3, "hop": 0.4}],
		[0.6, {"yaw": TAU, "arm_f": 2.6, "arm_b": 2.2, "lean": -0.25, "hop": 0.3}],
		[0.4, {"yaw": TAU}]])
	await b.wait(0.85)
	b.set_shot("react", c.def)
	var cols := [Color("#7CFF6B"), Color("#C66BFF"), Color("#FF6BB5"), Color("#6BD8FF"), Color("#FFD36B"), Color("#7CFF6B")]
	var n := 6
	var foot := _foot(c)
	for k in n:
		var to := foot + Vector3((k - 2.5) * 0.3, 0.5 + randf_range(0.0, 0.8), randf_range(-0.3, 0.3))
		var p := AttackFx.prop(fx, "potion", cols[k])
		p.scale = Vector3.ONE * 1.4
		var is_last := k == n - 1
		var col: Color = cols[k]
		AttackKit._fly(b, p, to + Vector3(-0.6, 6.0, 0), to, 0.4, "line", Vector3(4, 0, 9), "sparkle", 0.13 * k).connect(func():
			if is_instance_valid(p): p.queue_free()
			if not is_last:
				AttackFx.hit(b, "goo", to, col, 0.7, foot)
				b.F[c.def].flash = 0.6
				if not b.cue(c.att, "each"): Sound.sfx("pop"), CONNECT_ONE_SHOT)
	await b.wait(0.4 + 0.13 * (n - 1))
	_finish(c, ["hex", "goo"])
	await b.wait(0.3)

## Midnight Storm: wings spread, the sky cracks, five lightning bolts strike.
static func _nightwing(c: Dictionary) -> void:
	var b: Node = c.b
	var fx: Fx = b.fx
	_charge_up(c, [[0.5, {"arm_f": 2.8, "arm_b": 2.8, "arm_out": 1.0, "lean": -0.35, "head": 0.5, "hop": 0.4, "squash": 0.15}, "out"],
		[0.8, {"arm_f": 2.9, "arm_b": 2.9, "arm_out": 1.1, "lean": -0.4, "head": 0.55, "hop": 0.6, "squash": 0.15}],
		[0.2, {"arm_f": 0.5, "arm_b": 0.5, "lean": 0.5, "hop": 0.0, "squash": -0.15}, "in"],
		[0.5, {}]])
	# dark clouds gather over the foe
	var foot := _foot(c)
	for k in 4:
		b.later(0.15 * k, func():
			fx.burst(foot + Vector3(randf_range(-1, 1), 5.2, randf_range(-0.5, 0.5)), {"amount": 6, "life": 1.4, "speed": 0.3, "size": 3.0, "quad": 1.0, "add": false, "energy": 1.0, "gravity": Vector3.ZERO,
				"cols": [Color(0.15, 0.1, 0.25, 0), Color(0.12, 0.08, 0.2, 0.85), Color(0.1, 0.05, 0.18, 0)], "offs": [0.0, 0.3, 1.0]}))
	await b.wait(1.0)
	b.set_shot("react", c.def)
	var n := maxi(5, int(c.hits))
	for k in n:
		var to: Vector3 = b._center(c.def) + Vector3(randf_range(-0.5, 0.5), randf_range(-0.4, 0.4), randf_range(-0.3, 0.3))
		var top := to + Vector3(randf_range(-1.2, 1.2), 5.5, 0)
		AttackFx.zap_line(b, top, to, Color("#B98CFF"), 0.25, k % 3, 0.22)
		AttackFx.zap_line(b, top, to, Color(1, 1, 1), 0.18, (k + 1) % 3, 0.08)
		_glow_light(b, to, Color(0.8, 0.7, 1.0), 12.0, 0.25)
		Sound.sfx("thunder")
		if k < n - 1:
			_tap(c, ["zap"])
			await b.wait(0.2)
	_finish(c, ["zap", "shadow", "fire"])
	_scorch(c, 2.0)
	await b.wait(0.4)

## Power Paws: Remy bounds over and stamps five giant glowing paw prints.
static func _roo(c: Dictionary) -> void:
	var b: Node = c.b
	var ct := AttackKit._ctx(b, c.att, c.def)
	var g: float = ct.gap
	await b.wait(0.0)
	_charge_up(c, [[0.4, {"squash": -0.3, "lean": 0.5, "head": 0.3, "tail": 1.0}],
		[0.25, {"squash": 0.2, "hop": 0.6, "head": 0.4, "tail": -1.0}, "out"],
		[0.2, {"squash": -0.2, "hop": 0.0, "tail": 1.0}, "in"]])
	await b.wait(0.85)
	b.set_shot("react", c.def)
	var n := maxi(5, int(c.hits))
	var keys: Array = []
	for k in n:
		keys.append([0.14, {"hop": 0.9, "fwd": g * 0.9, "lean": -0.1, "arm_f": 2.2, "squash": 0.15}, "out"])
		keys.append([0.1, {"hop": 0.0, "fwd": g, "lean": 0.5, "arm_f": -0.3, "squash": -0.25}, "in"])
	keys.append([0.45, {}])
	_pose(c, keys)
	var foot := _foot(c)
	for k in n:
		await b.wait(0.24)
		b.shake = maxf(b.shake, 0.25)
		# a giant glowing paw print slams down on each stamp, walking across them
		AttackFx._paw(b, foot + Vector3((k - n * 0.5) * 0.35 * b.F[c.att].facing, 0.03, randf_range(-0.3, 0.4)), Color("#FFC914"), 2.6)
		b.fx.dust(foot, 12)
		if k < n - 1:
			_tap(c, ["pow"])
	_finish(c, ["paws", "stars"])
	await b.wait(0.5)

## Fresh Batteries: crackles with new power, then three big note blasts.
static func _bass(c: Dictionary) -> void:
	var b: Node = c.b
	var att: String = c.att
	_charge_up(c, [[0.25, {"squash": 0.12, "jaw": 0.6, "hop": 0.1}],
		[0.15, {"squash": -0.1, "jaw": 0.0, "roll": 0.15}],
		[0.15, {"squash": 0.12, "jaw": 0.8, "roll": -0.15, "hop": 0.15}],
		[0.15, {"squash": -0.1, "jaw": 0.1, "roll": 0.15}],
		[0.3, {"squash": 0.15, "jaw": 1.0, "head": 0.3, "hop": 0.2}],
		[0.2, {"tail": 1.0, "jaw": 0.9}],
		[0.2, {"tail": -1.0, "jaw": 0.3}],
		[0.2, {"tail": 1.0, "jaw": 0.9}],
		[0.4, {}]])
	# electric arcs crackle over him
	for k in 6:
		b.later(0.13 * k, func():
			var ctr: Vector3 = b._center(att)
			var a := ctr + Vector3(randf_range(-0.8, 0.8), randf_range(-0.6, 0.8), randf_range(-0.4, 0.4))
			AttackFx.zap_line(b, a, ctr + (ctr - a) * 0.6, Color("#FFE24D"), 0.15, k % 3, 0.06)
			if k % 2 == 0: Sound.sfx("pop"))
	await b.wait(0.85)
	b.set_shot("fire", att)
	var n := maxi(3, int(c.hits))
	for k in n:
		var from: Vector3 = b._head(att) - Vector3(0, 0.4, 0)
		for j in 2:
			AttackKit._roll_ring(b, from, b._center(c.def), Color("#FFC914"), 0.3, 0.07 * j)
		AttackFx.hit(b, "notes", from, Color("#FFC914"), 0.6, b.F[att].global_position)
		await b.wait(0.3)
		if k < n - 1:
			b.set_shot("react", c.def)
			_tap(c, ["notes", "zap"])
			await b.wait(0.12)
	_finish(c, ["notes", "zap", "quake"])
	await b.wait(0.3)

# ---------------------------------------------------------------- the four
## Cannon Broadside: the ship's guns fire from off screen, cannonballs rain in.
static func _crookhook(c: Dictionary) -> void:
	var b: Node = c.b
	var fx: Fx = b.fx
	var att: String = c.att
	_charge_up(c, [[0.3, {"arm_f": 2.4, "lean": -0.2, "head": 0.3, "jaw": 0.8}],
		[0.6, {"arm_f": 2.5, "lean": -0.25, "head": 0.35, "jaw": 0.6}],
		[0.12, {"arm_f": 1.8, "lean": 0.35, "twist": 0.6, "jaw": 1.0}, "in"],
		[1.3, {"arm_f": 1.7, "lean": 0.3, "twist": 0.5, "jaw": 0.4}],
		[0.4, {}]])
	await b.wait(0.95)
	b.set_shot("react", c.def)
	var n := maxi(4, int(c.hits))
	var facing: float = b.F[att].facing
	for k in n:
		var to: Vector3 = b._center(c.def) + Vector3(randf_range(-0.5, 0.4), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
		var from: Vector3 = b.F[att].global_position + Vector3(-facing * 7.0, 3.0 + k * 0.4, -1.5)
		# muzzle flash off screen lights up the scene
		_glow_light(b, b.F[att].global_position + Vector3(-facing * 3.0, 2.0, 0), Color(1, 0.7, 0.3), 5.0, 0.2)
		if not b.cue(att, "each"):
			Sound.sfx("boom")
		var ball := AttackFx.prop(fx, "cannonball", c.col)
		ball.scale = Vector3.ONE * 1.6
		var arrive := AttackKit._fly(b, ball, from, to, 0.42, "lob", Vector3(5, 3, 2), "smoke")
		var is_last := k == n - 1
		arrive.connect(func():
			if is_instance_valid(ball): ball.queue_free()
			if not is_last:
				_tap(c, ["boom"])
				b.shake = maxf(b.shake, 0.3), CONNECT_ONE_SHOT)
		await b.wait(0.42 if is_last else 0.22)
	_finish(c, ["boom", "splash"])
	_scorch(c, 2.2)
	await b.wait(0.4)

## Pumpkin Bomb Barrage: a giggle, then five pumpkins lobbed one after another.
static func _jackknife(c: Dictionary) -> void:
	var b: Node = c.b
	var fx: Fx = b.fx
	var att: String = c.att
	_charge_up(c, [[0.2, {"roll": 0.2, "head": 0.3, "jaw": 0.8, "hop": 0.15}],
		[0.2, {"roll": -0.2, "head": 0.3, "jaw": 0.2}],
		[0.2, {"roll": 0.2, "head": 0.35, "jaw": 0.9, "hop": 0.15}],
		[0.2, {"roll": 0.0, "head": 0.0, "jaw": 0.0}]])
	await b.wait(0.8)
	b.set_shot("fire", att)
	var n := maxi(5, int(c.hits))
	var keys: Array = []
	for k in n:
		keys.append([0.1, {"twist": -0.9, "arm_f": -1.2 if k % 2 == 0 else 0.4, "arm_b": 0.4 if k % 2 == 0 else -1.2, "lean": -0.2}])
		keys.append([0.08, {"twist": 0.8, "arm_f": 2.2 if k % 2 == 0 else 0.4, "arm_b": 0.4 if k % 2 == 0 else 2.2, "lean": 0.3}, "in"])
	keys.append([0.4, {}])
	_pose(c, keys)
	for k in n:
		await b.wait(0.18)
		var to: Vector3 = b._center(c.def) + Vector3(randf_range(-0.4, 0.3), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3))
		var p := AttackFx.prop(fx, "pumpkin", c.col)
		p.scale = Vector3.ONE * 1.5
		var is_last := k == n - 1
		if k == 0:
			b.cue(att, "fire")
		var arrive := AttackKit._fly(b, p, b._muzzle(att), to, 0.5, "lob", Vector3(4, 2, 10), "")
		if is_last:
			await arrive
			if is_instance_valid(p): p.queue_free()
		else:
			arrive.connect(func():
				if is_instance_valid(p): p.queue_free()
				_tap(c, ["pumpkin"]), CONNECT_ONE_SHOT)
	_finish(c, ["pumpkin", "boom"])
	_scorch(c, 2.0)
	await b.wait(0.3)

## Huff & Puff: a huge breath in, then three gusts that blow the foe back.
static func _wolfgang(c: Dictionary) -> void:
	var b: Node = c.b
	var fx: Fx = b.fx
	var att: String = c.att
	var def: String = c.def
	_charge_up(c, [[0.7, {"squash": 0.3, "lean": -0.3, "head": 0.4, "arm_out": 1.0, "jaw": 0.2}],
		[0.25, {"squash": 0.32, "lean": -0.35, "head": 0.45, "arm_out": 1.1}]])
	await b.wait(0.95)
	b.set_shot("fire", att)
	var n := maxi(3, int(c.hits))
	for k in n:
		_pose(c, [[0.08, {"squash": -0.2, "lean": 0.4, "head": -0.1, "jaw": 1.0, "fwd": -0.1}, "in"],
			[0.22, {"squash": -0.1, "lean": 0.3, "jaw": 0.8}],
			[0.14, {"squash": 0.2, "lean": -0.2, "head": 0.3, "jaw": 0.1}] if k < n - 1 else [0.4, {}]])
		var m: Vector3 = b._muzzle(att)
		var dir: Vector3 = (b._center(def) - m).normalized()
		fx.burst(m, {"amount": 40, "life": 0.45, "speed": 12.0, "dir": dir, "spread": 14.0, "size": 0.9, "trail": true, "trail_life": 0.1, "energy": 1.5, "gravity": Vector3.ZERO, "damp": 2.0,
			"cols": [Color(1, 1, 1, 0.9), Color(0.85, 0.95, 1, 0.6), Color(0.8, 0.9, 1, 0)]})
		AttackKit._roll_ring(b, m, b._center(def), Color(0.9, 0.97, 1.0), 0.25, 0.0)
		Sound.sfx("whooshBig")
		await b.wait(0.22)
		b.set_shot("react", def)
		b.swing(def, "recoil", 0.0, 0.01, 0.08, 0.15, 0.35)
		if k < n - 1:
			_tap(c, ["wind"])
			await b.wait(0.22)
	_twister(b, _foot(c), Color(0.85, 0.97, 1.0), float(b.info[def].height))
	_finish(c, ["wind", "leaves", "pow"])
	await b.wait(0.4)

## A little whirlwind spun up around the foe: five swirling wind bands that
## climb and widen, leaves caught in it. Five draws, gone in a second.
static func _twister(b: Node, foot: Vector3, col: Color, h := 1.2) -> void:
	var fx: Fx = b.fx
	var s := clampf(h, 0.7, 2.2)   # sized to the foe: a fish gets a small one
	for k in 5:
		var m := MoveFx._swoosh_mat(fx, col, 3.5, 1.0)
		var r := (0.3 + 0.12 * k) * s
		var band := MoveFx._node(fx, MoveFx._arc(r, 0.0, TAU * 0.7, (0.1 + 0.02 * k) * s, 24), m, foot + Vector3(0, (0.08 + 0.22 * k) * s, 0), 1.1)
		band.rotation = Vector3(PI * 0.5, randf() * TAU, 0)
		var y0 := band.global_position.y
		var tw := band.create_tween().set_parallel(true)
		tw.tween_property(band, "rotation:y", band.rotation.y + TAU * 2.2, 1.0)
		tw.tween_property(band, "global_position:y", y0 + 0.3 * s, 1.0).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float): m.set_shader_parameter("head", v), 0.0, 1.8, 0.6)
		tw.tween_method(func(v: float): m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.35).set_delay(0.65)
	fx.leaves(foot + Vector3(0, 0.8, 0), 18)

## Orbital Strike: a target locks on, then four beams drop from orbit.
static func _payne(c: Dictionary) -> void:
	var b: Node = c.b
	var fx: Fx = b.fx
	_charge_up(c, [[0.35, {"arm_f": 2.0, "lean": 0.1, "head": 0.6, "twist": 0.3}],
		[0.8, {"arm_f": 2.0, "lean": 0.05, "head": 0.65, "twist": 0.3}],
		[0.15, {"arm_f": 1.6, "lean": 0.3, "head": 0.0, "twist": 0.5}, "in"],
		[1.1, {"arm_f": 1.5, "lean": 0.25, "twist": 0.4}],
		[0.4, {}]])
	var foot := _foot(c)
	# a red target locks on, shrinking in
	for k in 3:
		b.later(0.2 * k, func(): fx.ground_ring(foot, Color("#FF3B3B"), 3.5 - k * 0.8, 0.5))
	var ret := AttackFx.node(fx, AttackFx._torus(0.92, 1.0), AttackFx.glow(Color("#FF4646"), 3.0), foot + Vector3(0, 0.04, 0), 2.0)
	ret.scale = Vector3.ONE * 1.6
	ret.create_tween().tween_property(ret, "scale", Vector3.ONE * 0.8, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.sfx("warn")
	await b.wait(1.0)
	b.set_shot("react", c.def)
	var n := maxi(4, int(c.hits))
	for k in n:
		var to := foot + Vector3(randf_range(-0.45, 0.45), 0.0, randf_range(-0.3, 0.3))
		var beam: MeshInstance3D = fx.beam(to + Vector3(0, 12, 0), to, Color("#8CE8FF"), 0.16 if k == n - 1 else 0.1)
		_glow_light(b, to + Vector3(0, 0.6, 0), Color(0.6, 0.9, 1.0), 10.0, 0.3)
		fx.ground_ring(to, Color("#8CE8FF"), 2.4, 0.4)
		b.later(0.18, func():
			if is_instance_valid(beam):
				var tw := beam.create_tween()
				tw.tween_property(beam, "scale", Vector3(0.05, 1, 0.05), 0.15)
				tw.tween_callback(beam.queue_free))
		if k < n - 1:
			_tap(c, ["plasma"])
			Sound.sfx("boom")
			await b.wait(0.22)
	if is_instance_valid(ret): AttackFx._fade_out(ret, 0.3)
	_finish(c, ["plasma", "meteor"])
	_scorch(c, 2.4)
	await b.wait(0.4)

# ---------------------------------------------------------------- minions
## Board minions: a short charge-up and a recipe, with a bigger finish.
const MINIONS := {
	"rexlet": {"motion": "roar", "reach": "wave", "n": 3, "fx": ["bark", "stars"]},
	"sprout": {"motion": "twirl_cast", "reach": "swarm", "prop": "leaf", "n": 10, "fx": ["leaves", "wind"], "ring": true, "scale": 1.5, "spin": Vector3(3, 9, 2)},
	"minnow": {"motion": "drop_on", "reach": "melee", "fx": ["geyser", "bubbles"]},
	"squire": {"motion": "trumpet", "reach": "wave", "n": 3, "fx": ["notes", "bark"]},
	"frog": {"motion": "puff_roar", "reach": "wave", "n": 1, "fx": ["dome", "mud"]},
	"imp": {"motion": "dance", "reach": "swarm", "prop": "bat", "n": 6, "fx": ["gloom", "bonk"], "scale": 1.6, "spin": Vector3.ZERO},
	"bones": {"motion": "dance", "reach": "sky", "prop": "bone", "n": 6, "fx": ["bone", "bonk"], "spin": Vector3(0, 0, 18), "scale": 2.2, "drop_h": 6.5},
	"squirrel": {"motion": "summon", "reach": "sky", "prop": "acorn", "n": 8, "fx": ["acorn", "bonk"], "scale": 2.6, "drop_h": 6.5, "spin": Vector3(4, 6, 2)},
	"crab": {"motion": "crab_dance", "reach": "sky", "prop": "pincer", "n": 1, "fx": ["claw", "sand"], "scale": 4.0, "drop_h": 6.5, "spin": Vector3(0, 0, 0)},
}

static func _minion(c: Dictionary, r: Dictionary) -> void:
	var b: Node = c.b
	var att: String = c.att
	b.cue(att, "charge")
	# a quick bounce of excitement before the move
	_pose(c, [[0.15, {"squash": -0.25}], [0.18, {"hop": 0.5, "squash": 0.2}, "out"], [0.15, {"hop": 0.0, "squash": -0.2}, "in"], [0.2, {}]])
	_glow_light(b, b._center(att), c.col, 4.0, 0.6)
	await b.wait(0.7)
	var rr := r.duplicate()
	rr["quiet"] = true   # play() already called out the super's name
	var mname := String(r.motion)
	var custom := _minion_motion(mname, AttackKit._ctx(b, att, c.def))
	if not custom.is_empty():
		rr["motion"] = "_custom"
		rr["keys"] = custom
	var mv: Dictionary = (c.move as Dictionary).duplicate()
	if String(mv.get("word", "")) == "":
		mv["word"] = SUPER_WORDS.get(String(b.info[att].id), "")
	await _run_custom(b, att, c.def, mv, rr, c.dmg, c.apply, 1.8)

static func _minion_motion(name: String, ct: Dictionary) -> Dictionary:
	var g: float = ct.gap
	match name:
		"drop_on":   # leap sky-high and splash down on them
			return {"keys": [[0.2, {"squash": -0.3}], [0.35, {"hop": 2.6, "pitch": -0.5, "squash": 0.2, "fwd": g * 0.6}, "out"],
				[0.18, {"hop": 0.0, "pitch": -1.2, "fwd": g}, "in"], [0.3, {"pitch": -0.6, "fwd": g * 0.8}], [0.35, {}]], "hits": [0.73]}
		"trumpet":   # lift the trumpet and blow
			return {"keys": [[0.25, {"arm_f": 1.8, "arm_b": 1.6, "head": 0.3, "lean": -0.2}], [0.1, {"arm_f": 1.8, "arm_b": 1.6, "head": 0.1, "lean": 0.25, "squash": 0.12}, "in"],
				[0.6, {"arm_f": 1.8, "arm_b": 1.6, "lean": 0.2, "squash": 0.1}], [0.3, {}]], "hits": [0.35]}
		"puff_roar":   # throat puffs up big, then a huge ribbit
			return {"keys": [[0.4, {"squash": 0.35, "head": 0.2}], [0.1, {"squash": -0.2, "lean": 0.35, "jaw": 1.0}, "in"],
				[0.5, {"squash": -0.1, "lean": 0.3, "jaw": 0.8}], [0.3, {}]], "hits": [0.5]}
		"crab_dance":   # side to side, claws up
			return {"keys": [[0.12, {"yaw": 0.5, "arm_f": 2.0, "arm_b": 2.0, "hop": 0.15, "fwd": 0.2}], [0.12, {"yaw": -0.5, "arm_f": 1.4, "arm_b": 1.4, "hop": 0.0, "fwd": -0.2}],
				[0.12, {"yaw": 0.5, "arm_f": 2.0, "arm_b": 2.0, "hop": 0.15, "fwd": 0.2}], [0.12, {"yaw": 0.0, "arm_f": 2.2, "arm_b": 2.2, "hop": 0.0, "fwd": 0.0, "lean": 0.3}],
				[0.35, {}]], "hits": [0.48]}
	return {}

## AttackKit.run, but with a motion handed in as keys.
static func _run_custom(b: Node, att: String, def: String, move: Dictionary, r: Dictionary, dmg: Dictionary, apply: Callable, power: float) -> void:
	if r.get("motion") != "_custom":
		await AttackKit.run(b, att, def, move, r, dmg, apply, power)
		return
	var col := Color(move.get("color", "#FF7A1A"))
	var mo: Dictionary = r.keys
	var mv := move.duplicate()
	mv["afx"] = r.get("fx", ["pow"])
	mv["sig"] = ""
	b.set_shot("attack", att)   # pull back so the hit on the other side is in frame
	AttackKit.pose(b, att, mo.keys)
	var hits: Array = mo.hits
	await b.wait(float(hits[0]))
	var spent: float = await AttackKit._deliver(b, att, def, r, col, power, mv, dmg, apply, true, 0, 1)
	var total := 0.0
	for k in mo.keys:
		total += float(k[0])
	await b.wait(clampf(total - float(hits[0]) - spent, 0.25, 0.8))

static func warm(b: Node) -> void:
	var s := _sword(b.fx)
	s.global_position = Vector3(0, -5, 0)
	b.later(0.2, s.queue_free)
	var wave := AttackFx.node(b.fx, _wave_mesh(), _wave_mat(), Vector3(0, -5, 0), 0.2)   # Rockfish's tidal wave
	wave.scale = Vector3.ONE * 0.1
	var ret := AttackFx.node(b.fx, AttackFx._torus(0.92, 1.0), AttackFx.glow(Color("#FF4646"), 3.0), Vector3(0, -5, 0), 0.2)
	ret.scale = Vector3.ONE * 0.1
