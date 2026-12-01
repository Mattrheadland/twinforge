# Each attack's own look (characters thread, Nov 30: "I don't want every attack
# to look the same and have the same little glowing orb blast"). Two halves:
# - props: the thing a move throws or fires, built from simple shapes in toy
#   colours (a pumpkin, an anchor, a cannonball, an acorn, a bone, a bubble, a
#   music note, a potion bottle...), so a throw reads as what it is
# - hits: the effect where a move lands, one shape per kind of hit (a splash
#   with a water crown, a comic POW star, three claw marks, lightning, goo,
#   feathers, chunks of pumpkin, sound rings...), on top of the fight's light,
#   shake and hit-stop
# Everything is unshaded additive ribbons, lit toy-plastic meshes and pooled
# bursts: no new lights, no screen copies, and every piece is built once in the
# fight's warm-up (warm) so nothing compiles mid-fight on the phone.
class_name AttackFx

const STREAKS := preload("res://shaders/movefx/streaks.gdshader")
static var _c := {}   # meshes, materials and textures, built once

# ---------------------------------------------------------------- materials
static func _cache(key: String, make: Callable) -> Variant:
	if not _c.has(key):
		_c[key] = make.call()
	return _c[key]

## Toy plastic: lit, a little glossy, an optional glow.
static func plastic(col: Color, rough := 0.45, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	return _cache("pl%s%.2f%.2f%.2f" % [col.to_html(), rough, metal, glow], func():
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = glow
		return m)

## Unshaded additive glow (energy, magic, sparks).
static func glow(col: Color, energy := 3.0) -> StandardMaterial3D:
	return _cache("gl%s%.2f" % [col.to_html(), energy], func():
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.no_depth_test = false
		m.albedo_color = Color(col.r * energy, col.g * energy, col.b * energy, 1.0)
		return m)

## A see-through tinted skin (bubbles, glass), lit so it catches highlights.
static func glass(col: Color, a := 0.35) -> StandardMaterial3D:
	return _cache("gs%s%.2f" % [col.to_html(), a], func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(col.r, col.g, col.b, a)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.metallic_specular = 1.0
		m.rim_enabled = true
		m.rim = 1.0
		m.rim_tint = 0.3
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 0.35
		m.cull_mode = BaseMaterial3D.CULL_BACK
		return m)

## A flat decal on the floor (puddles, paw prints, goo, scorch rings).
static func decal_mat(col: Color, add := false) -> StandardMaterial3D:
	return _cache("dc%s%s" % [col.to_html(), add], func():
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if add:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = col
		m.albedo_texture = _soft()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m)

static func _soft() -> Texture2D:
	return _cache("softdot", func():
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		return t)

## A soap-bubble ring with a highlight, for bubble bursts.
static func _ring_tex() -> Texture2D:
	return _cache("ringtex", func():
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var dx := (x + 0.5) / n * 2.0 - 1.0
				var dy := (y + 0.5) / n * 2.0 - 1.0
				var r := sqrt(dx * dx + dy * dy)
				var rim := clampf(1.0 - absf(r - 0.82) / 0.13, 0.0, 1.0)
				var fill := 0.12 * clampf(1.0 - r, 0.0, 1.0) * (1.0 if r < 0.9 else 0.0)
				var hl := clampf(1.0 - Vector2(dx + 0.35, dy + 0.35).length() / 0.22, 0.0, 1.0)
				var a := clampf(rim * rim + fill + hl, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		return ImageTexture.create_from_image(img))

# ---------------------------------------------------------------- meshes
static func _sphere(r: float, h_k := 1.0, seg := 14) -> SphereMesh:
	return _cache("sp%.3f%.2f%d" % [r, h_k, seg], func():
		var s := SphereMesh.new()
		s.radius = r
		s.height = r * 2.0 * h_k
		s.radial_segments = seg
		s.rings = max(4, seg / 2)
		return s)

static func _cyl(top: float, bot: float, h: float, seg := 12) -> CylinderMesh:
	return _cache("cy%.3f%.3f%.3f%d" % [top, bot, h, seg], func():
		var c := CylinderMesh.new()
		c.top_radius = top
		c.bottom_radius = bot
		c.height = h
		c.radial_segments = seg
		c.rings = 1
		return c)

static func _box(sz: Vector3) -> BoxMesh:
	return _cache("bx%s" % str(sz), func():
		var b := BoxMesh.new()
		b.size = sz
		return b)

static func _torus(r_in: float, r_out: float) -> TorusMesh:
	return _cache("to%.3f%.3f" % [r_in, r_out], func():
		var t := TorusMesh.new()
		t.inner_radius = r_in
		t.outer_radius = r_out
		t.rings = 20
		t.ring_segments = 8
		return t)

static func _quad(w: float, h: float, face_y := false) -> QuadMesh:
	return _cache("qd%.3f%.3f%s" % [w, h, face_y], func():
		var q := QuadMesh.new()
		q.size = Vector2(w, h)
		if face_y:
			q.orientation = PlaneMesh.FACE_Y
		return q)

## A comic impact star: n spikes, flat in XY.
static func _star(n: int, r_in: float, r_out: float) -> ArrayMesh:
	return _cache("st%d%.2f%.2f" % [n, r_in, r_out], func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in n * 2:
			var a0 := TAU * i / (n * 2)
			var a1 := TAU * (i + 1) / (n * 2)
			var r0 := r_out if i % 2 == 0 else r_in
			var r1 := r_out if (i + 1) % 2 == 0 else r_in
			# jitter the spikes so it reads hand-drawn
			r0 *= 0.85 + 0.3 * fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
			r1 *= 0.85 + 0.3 * fposmod(sin((i + 1) % (n * 2) * 12.9898) * 43758.5453, 1.0)
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3.ZERO)
			st.add_vertex(Vector3(cos(a0), sin(a0), 0) * r0)
			st.add_vertex(Vector3(cos(a1), sin(a1), 0) * r1)
		return st.commit())

## A jagged lightning ribbon from the origin along +X (length 1), flat in XY.
static func _bolt(variant: int, w := 0.08) -> ArrayMesh:
	return _cache("bolt%d%.3f" % [variant, w], func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7919 * (variant + 1)
		var pts := [Vector3.ZERO]
		var n := 9
		for i in range(1, n):
			pts.append(Vector3(float(i) / n, rng.randf_range(-0.09, 0.09), 0))
		pts.append(Vector3(1, 0, 0))
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var d := (b - a).normalized()
			var nn := Vector3(-d.y, d.x, 0) * w * 0.5
			var u0 := float(i) / (pts.size() - 1)
			var u1 := float(i + 1) / (pts.size() - 1)
			var q := [[a - nn, Vector2(u0, 0)], [a + nn, Vector2(u0, 1)], [b - nn, Vector2(u1, 0)], [b + nn, Vector2(u1, 1)]]
			for k in [0, 1, 3, 0, 3, 2]:
				st.set_uv(q[k][1])
				st.set_normal(Vector3.BACK)
				st.add_vertex(q[k][0])
		return st.commit())

# ---------------------------------------------------------------- nodes
static func node(fx: Fx, mesh: Mesh, m: Material, pos: Vector3, life: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(mi)
	mi.global_position = pos
	if life > 0.0:
		fx._free_later(mi, life)
	return mi

static func face(n: Node3D, cam: Camera3D, roll := 0.0) -> void:
	var to := cam.global_position - n.global_position
	n.basis = Basis.looking_at(-to, Vector3.UP) * Basis(Vector3.BACK, roll)

## Fade a glow material's copy out over dur, then free the node.
static func _fade_out(n: MeshInstance3D, dur: float, delay := 0.0, grow := 1.0) -> void:
	var m: StandardMaterial3D = (n.material_override as StandardMaterial3D).duplicate()
	n.material_override = m
	var c0: Color = m.albedo_color
	var tw := n.create_tween().set_parallel(true)
	tw.tween_method(func(v: float): m.albedo_color = Color(c0.r * v, c0.g * v, c0.b * v, c0.a * v), 1.0, 0.0, dur).set_delay(delay)
	if grow != 1.0:
		tw.tween_property(n, "scale", n.scale * grow, dur + delay).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

# ---------------------------------------------------------------- props
## The thing a move throws or fires, as a node the kit flies to the target.
## Lives until the caller frees it.
## Props whose parts move on their own (wings) keep one node per part.
const LIVE_PARTS := ["parrot", "bat"]

static func prop(fx: Fx, kind: String, col: Color) -> Node3D:
	var root := Node3D.new()
	fx.add_child(root)
	# every other prop is baked once into a single mesh (one surface per material),
	# so a three-part note costs one draw, not three
	var bake_key := "prop:%s:%s" % [kind, col.to_html()]
	if _c.has(bake_key):
		_one(root, _c[bake_key])
		return root
	var add := func(mesh: Mesh, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos
		mi.rotation = rot
		mi.scale = sc
		root.add_child(mi)
		return mi
	match kind:
		"pumpkin":
			add.call(_sphere(0.22, 0.78), plastic(Color("#FF7A1A"), 0.5))
			for i in 4:   # ribs
				add.call(_sphere(0.12, 1.4, 10), plastic(Color("#F06A10"), 0.55), Vector3(cos(i * PI / 2) * 0.13, 0, sin(i * PI / 2) * 0.13))
			add.call(_cyl(0.025, 0.035, 0.12, 6), plastic(Color("#3E7D2A"), 0.7), Vector3(0, 0.2, 0), Vector3(0, 0, 0.3))
			add.call(_box(Vector3(0.09, 0.06, 0.02)), glow(Color("#FFD23F"), 2.5), Vector3(0.0, 0.02, 0.22))   # the grin glows
		"cannonball":
			add.call(_sphere(0.17), plastic(Color("#2B2D33"), 0.3, 0.7))
			add.call(_cyl(0.012, 0.012, 0.1, 5), plastic(Color("#6B4A2A"), 0.8), Vector3(0, 0.19, 0))
			add.call(_sphere(0.045), glow(Color("#FFB347"), 4.0), Vector3(0, 0.25, 0))   # lit fuse
		"anchor":
			var iron := plastic(Color("#A8B4C4"), 0.3, 0.85, 0.2)
			add.call(_cyl(0.035, 0.035, 0.62, 8), iron)
			add.call(_box(Vector3(0.34, 0.05, 0.05)), iron, Vector3(0, 0.2, 0))
			add.call(_torus(0.05, 0.08), iron, Vector3(0, 0.36, 0), Vector3(PI / 2, 0, 0))
			for sgn in [-1.0, 1.0]:
				add.call(_box(Vector3(0.26, 0.06, 0.06)), iron, Vector3(sgn * 0.11, -0.27, 0), Vector3(0, 0, sgn * 0.55))
				add.call(_cyl(0.0, 0.06, 0.12, 4), iron, Vector3(sgn * 0.23, -0.17, 0), Vector3(0, 0, -sgn * 0.4))
		"acorn":
			add.call(_sphere(0.1, 1.25), plastic(Color("#C8853A"), 0.4), Vector3(0, -0.03, 0))
			add.call(_sphere(0.11, 0.7), plastic(Color("#6B4423"), 0.85), Vector3(0, 0.06, 0))
			add.call(_cyl(0.012, 0.018, 0.07, 5), plastic(Color("#4A2E17"), 0.9), Vector3(0, 0.13, 0))
		"bone":
			var ivory := plastic(Color("#F2EAD8"), 0.5)
			add.call(_cyl(0.035, 0.035, 0.42, 8), ivory, Vector3.ZERO, Vector3(0, 0, PI / 2))
			for sx in [-0.22, 0.22]:
				for sy in [-0.045, 0.045]:
					add.call(_sphere(0.055), ivory, Vector3(sx, sy, 0))
		"bubble":
			add.call(_sphere(0.2, 1.0, 16), glass(Color("#8FE3FF"), 0.28))
			add.call(_sphere(0.045), glow(Color(1, 1, 1), 2.0), Vector3(-0.08, 0.09, 0.14))
		"mud":
			add.call(_sphere(0.2, 0.75), plastic(Color("#6B4A2B"), 0.9))
			add.call(_sphere(0.1, 0.8), plastic(Color("#5A3C22"), 0.9), Vector3(0.12, 0.07, 0.05))
			add.call(_sphere(0.08, 0.8), plastic(Color("#7A5634"), 0.9), Vector3(-0.1, -0.06, 0.07))
		"pebble":
			add.call(MoveFx._rock(), plastic(Color("#8C8378"), 0.85), Vector3.ZERO, Vector3(0.4, 0.8, 0.2), Vector3.ONE * 0.7)
		"rock":
			add.call(MoveFx._rock(), plastic(Color("#6F675E"), 0.9), Vector3.ZERO, Vector3(0.4, 0.8, 0.2), Vector3.ONE * 1.3)
		"potion":
			add.call(_sphere(0.13), glass(col, 0.55))
			add.call(_sphere(0.1), glow(col, 1.6))
			add.call(_cyl(0.04, 0.05, 0.12, 8), glass(col, 0.55), Vector3(0, 0.15, 0))
			add.call(_cyl(0.045, 0.04, 0.05, 8), plastic(Color("#8B5A2B"), 0.8), Vector3(0, 0.23, 0))
		"seed":
			add.call(_sphere(0.06, 1.5, 8), plastic(Color("#9CCB4A"), 0.4), Vector3.ZERO, Vector3(0, 0, PI / 2))
		"note":
			var gold := plastic(Color("#FFC914"), 0.25, 0.5, 0.6)
			add.call(_sphere(0.08, 0.7), gold, Vector3(0, 0, 0), Vector3(0, 0, 0.5))
			add.call(_box(Vector3(0.025, 0.3, 0.025)), gold, Vector3(0.07, 0.15, 0))
			add.call(_box(Vector3(0.11, 0.035, 0.025)), gold, Vector3(0.12, 0.28, 0), Vector3(0, 0, -0.5))
		"bolt":   # a plasma dart: long, bright core, a fin ring
			add.call(_sphere(0.07, 3.2), glow(col.lightened(0.5), 3.5), Vector3.ZERO, Vector3(0, 0, PI / 2))
			add.call(_sphere(0.12, 2.0), glow(col, 1.4), Vector3.ZERO, Vector3(0, 0, PI / 2))
			add.call(_torus(0.07, 0.1), glow(col, 2.0), Vector3(-0.1, 0, 0), Vector3(0, 0, PI / 2))
		"shadow":   # a ball of dark smoke with a violet rim, not a glowing orb
			add.call(_sphere(0.2), plastic(Color("#1A0F24"), 1.0))
			add.call(_torus(0.2, 0.26), glow(Color("#8A5CD8"), 2.0), Vector3.ZERO, Vector3(PI / 2, 0, 0))
			add.call(_torus(0.17, 0.22), glow(Color("#B48CFF"), 1.5), Vector3.ZERO, Vector3(0.3, 0, PI / 2))
		"bat":   # a little shadow bat: round body, pointed ears, glowing eyes, wings hinged at the body
			var dark := plastic(Color("#2A1840"), 0.6)
			var skin := plastic(Color("#5A2E8C"), 0.55, 0.0, 0.45)
			add.call(_sphere(0.09, 1.15), dark)
			for sz in [-1.0, 1.0]:
				add.call(_cyl(0.0, 0.03, 0.08, 4), dark, Vector3(0.03, 0.1, sz * 0.045))
				add.call(_sphere(0.02), glow(Color("#E6FF5A"), 4.0), Vector3(0.08, 0.03, sz * 0.035))
				# the hinge sits on the body; the wing's two panels hang off it so a flap swings the whole wing
				var hinge: MeshInstance3D = add.call(_sphere(0.025), dark, Vector3(-0.01, 0.03, sz * 0.07))
				hinge.set_meta("wing", sz)
				for seg in [[Vector3(0.0, 0.0, sz * 0.08), Vector3(0.11, 0.012, 0.15), 0.0], [Vector3(-0.03, 0.0, sz * 0.2), Vector3(0.09, 0.012, 0.12), -sz * 0.5]]:
					var pm := MeshInstance3D.new()
					pm.mesh = _box(seg[1])
					pm.material_override = skin
					pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					pm.position = seg[0]
					pm.rotation = Vector3(0, float(seg[2]), 0)
					hinge.add_child(pm)
		"pincer":   # a giant crab claw, wide open like a C: palm with bumps, two hooked jaws with pale tips
			var shell := plastic(Color("#F04A30"), 0.3, 0.0, 0.2)
			var tip := plastic(Color("#FFE8D0"), 0.35)
			add.call(_sphere(0.15, 1.2), shell, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(1.25, 1.0, 0.8))
			add.call(_cyl(0.06, 0.08, 0.2, 8), shell, Vector3(0, 0.34, 0))   # wrist
			for k in 3:
				add.call(_sphere(0.03), tip, Vector3(-0.08 + 0.08 * k, 0.22, 0.1))
			for sg in [-1.0, 1.0]:
				add.call(_cyl(0.045, 0.08, 0.3, 8), shell, Vector3(sg * 0.15, -0.08, 0), Vector3(0, 0, sg * 0.75))
				add.call(_cyl(0.0, 0.05, 0.2, 8), tip, Vector3(sg * 0.22, -0.3, 0), Vector3(0, 0, PI - sg * 0.6))
		"drip":   # a fat drop of gloom: dark violet glass with a pale glint, no rings
			add.call(_sphere(0.11, 1.0), glass(Color("#4B2470"), 0.75), Vector3(0, -0.02, 0))
			add.call(_cyl(0.0, 0.08, 0.16, 10), glass(Color("#4B2470"), 0.75), Vector3(0, 0.1, 0))
			add.call(_sphere(0.03), glow(Color("#D9C2FF"), 2.5), Vector3(0.04, 0.02, 0.06))
		"thorn":
			var bark := plastic(Color("#5A3A24"), 0.85)
			add.call(_cyl(0.0, 0.05, 0.34, 5), bark, Vector3.ZERO, Vector3(0, 0, -PI / 2))
			add.call(_cyl(0.0, 0.03, 0.1, 4), plastic(Color("#7BAA3A"), 0.6), Vector3(0.0, 0.05, 0), Vector3(0, 0, -0.6))
		"ember":
			add.call(_sphere(0.12), glow(Color("#FFB347"), 3.0))
			add.call(_sphere(0.18, 1.2), glow(Color("#FF5A1A"), 1.0), Vector3(-0.04, 0.03, 0))
		"barrel":   # a depth charge: drum with bands and a fin
			add.call(_cyl(0.16, 0.16, 0.34, 12), plastic(Color("#2F5D7C"), 0.5, 0.4))
			for y in [-0.12, 0.12]:
				add.call(_cyl(0.17, 0.17, 0.04, 12), plastic(Color("#C9A227"), 0.3, 0.8), Vector3(0, y, 0))
			add.call(_sphere(0.04), glow(Color("#FF3B3B"), 3.0), Vector3(0, 0.19, 0))
		"star":
			add.call(_star(5, 0.11, 0.26), glow(Color("#FFE36A"), 3.0))
			add.call(_star(5, 0.06, 0.14), glow(Color(1, 1, 1), 3.0), Vector3(0, 0, 0.01))
		"parrot":
			var green := plastic(Color("#2E9E44"), 0.4)
			add.call(_sphere(0.13, 1.35), green, Vector3.ZERO, Vector3(0, 0, -1.2))
			add.call(_sphere(0.08), green, Vector3(0.13, 0.05, 0))
			add.call(_cyl(0.0, 0.035, 0.08, 6), plastic(Color("#F2C230"), 0.4), Vector3(0.22, 0.03, 0), Vector3(0, 0, -PI / 2))
			add.call(_sphere(0.022), plastic(Color("#111111"), 0.2), Vector3(0.16, 0.08, 0.06))
			add.call(_box(Vector3(0.16, 0.02, 0.1)), plastic(Color("#D7263D"), 0.5), Vector3(-0.15, 0.0, 0), Vector3(0, 0, 0.25))   # tail
			for sz in [-1.0, 1.0]:
				var w: MeshInstance3D = add.call(_box(Vector3(0.18, 0.02, 0.22)), plastic(Color("#2F7FD0"), 0.5), Vector3(0, 0.04, sz * 0.13))
				w.set_meta("wing", sz)
		"firefly":
			add.call(_sphere(0.05), glow(Color("#F7FF7A"), 4.0))
			add.call(_sphere(0.1), glow(Color("#C8FF3A"), 0.8))
		"water":   # a water slug for the cannons: a fat drop with a white cap
			add.call(_sphere(0.14, 1.6), glass(Color("#4EA8DE"), 0.55), Vector3.ZERO, Vector3(0, 0, PI / 2))
			add.call(_sphere(0.08), glow(Color("#CFF4FF"), 1.6), Vector3(0.06, 0, 0))
		"leaf":   # two crossed blades so it reads from any angle, a bright vein and a stem
			var green := plastic(Color("#6CC23A"), 0.5, 0.0, 0.35)
			add.call(_sphere(0.1, 0.35), green, Vector3.ZERO, Vector3(PI / 2, 0, 0), Vector3(1.7, 1.0, 1.0))
			add.call(_sphere(0.1, 0.35), green, Vector3.ZERO, Vector3(0, 0, 0), Vector3(1.7, 1.0, 1.0))
			add.call(_box(Vector3(0.3, 0.012, 0.012)), glow(Color("#D8FF7A"), 1.6))
			add.call(_cyl(0.008, 0.012, 0.08, 4), plastic(Color("#5A3A24"), 0.8), Vector3(-0.2, 0, 0), Vector3(0, 0, PI / 2))
		_:
			add.call(_sphere(0.14), plastic(col, 0.4, 0.0, 0.5))
	if kind in LIVE_PARTS:
		# the body bakes into one mesh; the flapping wings stay their own nodes
		var body := Node3D.new()
		for ch in root.get_children():
			if not ch.has_meta("wing"):
				ch.reparent(body, false)
		var bk := bake_key + ":body"
		if not _c.has(bk):
			_c[bk] = _bake(body)
		body.free()
		var mi := MeshInstance3D.new()
		mi.mesh = _c[bk]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		root.move_child(mi, 0)
		return root
	if root.get_child_count() < 2:
		return root
	var baked := _bake(root)
	_c[bake_key] = baked
	for ch in root.get_children():
		root.remove_child(ch)
		ch.free()
	_one(root, baked)
	return root

## Merge a prop's parts into one ArrayMesh, one surface per material.
static func _bake(root: Node3D) -> ArrayMesh:
	var groups := {}   # material -> SurfaceTool
	var order := []
	for ch in root.get_children():
		var mi := ch as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var m: Material = mi.material_override
		if not groups.has(m):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[m] = st
			order.append(m)
		for si in mi.mesh.get_surface_count():
			(groups[m] as SurfaceTool).append_from(mi.mesh, si, mi.transform)
	var am := ArrayMesh.new()
	for m in order:
		(groups[m] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, m)
	return am

static func _one(root: Node3D, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

# ---------------------------------------------------------------- hits
## One move's hit where it lands. s scales it (bigger answers, bigger hits).
static func hit(b: Node, kind: String, at: Vector3, col: Color, s := 1.0, foot := Vector3.ZERO) -> void:
	var fx: Fx = b.fx
	var cam: Camera3D = b.cam
	match kind:
		"chomp":
			MoveFx._bite(fx, cam, at, Color(1.0, 0.95, 0.85).lerp(col, 0.3), s)
			fx.burst(at, {"amount": 10, "life": 0.5, "speed": 3.0, "size": 1.0, "quad": 0.45, "star": true, "energy": 3.0, "gravity": Vector3(0, -3, 0),
				"cols": [Color(1, 1, 1, 1), Color(1, 1, 0.9, 1), Color(1, 1, 1, 0)]})
		"whap":   # a wide low swipe arc and a puff of dust where it connects
			var m := MoveFx._swoosh_mat(fx, col.lightened(0.2), 5.0, 0.8)
			var mi := MoveFx._node(fx, MoveFx._arc(1.6 * s, PI * 0.95, PI * 0.05, 0.5 * s), m, at + Vector3(0, -0.35, 0.2), 0.6)
			mi.basis = Basis(Vector3.RIGHT, -1.15)
			MoveFx._sweep(mi, m, 0.14, 0.0, 0.05, 0.25)
			fx.dust(Vector3(at.x, 0.05, at.z), 18)
			_pow(b, at, Color(1, 1, 1), col, 0.9 * s, 7)
			_ring(b, at, col.lightened(0.3), 1.8 * s, 0.3)
		"pow":   # a comic impact star
			_pow(b, at, Color(1, 1, 1), col, 1.0 * s, 9)
			_rays(b, at, Color(1, 1, 1), 1.6 * s, 8)
		"ram":   # charge hit: big star, speed rays, a shockwave ring
			_pow(b, at, Color(1, 1, 0.9), col, 1.3 * s, 11)
			_rays(b, at, col.lightened(0.4), 2.4 * s, 12)
			_ring(b, at, col, 2.4 * s, 0.35)
			fx.dust(Vector3(at.x, 0.05, at.z), 24)
		"slash":
			var m := MoveFx._swoosh_mat(fx, col, 5.5, 0.45)
			var mi := MoveFx._node(fx, MoveFx._arc(1.35 * s, 2.5, -0.9, 0.6 * s), m, at + Vector3(0, 0.1, 0.2), 0.6)
			MoveFx._face(mi, cam, -0.35)
			MoveFx._sweep(mi, m, 0.12, 0.0, 0.06, 0.24)
			_glint(b, at + Vector3(0.1, 0.3, 0.3), 0.8 * s)
		"x_slash":
			for k in 2:
				var m := MoveFx._swoosh_mat(fx, col if k == 0 else col.lightened(0.35), 5.5, 0.45)
				var mi := MoveFx._node(fx, MoveFx._arc(1.3 * s, 2.4, -0.8, 0.5 * s), m, at + Vector3(0, 0.1, 0.2 + k * 0.02), 0.7)
				MoveFx._face(mi, cam, 0.8 if k == 0 else -0.8 + PI)
				MoveFx._sweep(mi, m, 0.12, 0.09 * k, 0.06, 0.24)
			_glint(b, at + Vector3(0, 0.1, 0.35), 1.0 * s)
		"sweep":   # a flat full-width sweep (halberd, branch)
			var m := MoveFx._swoosh_mat(fx, col, 5.0, 0.6)
			var mi := MoveFx._node(fx, MoveFx._arc(1.5 * s, PI * 1.05, -PI * 0.05, 0.4 * s), m, at + Vector3(0, -0.1, 0.0), 0.6)
			mi.basis = Basis(Vector3.RIGHT, -1.35)
			MoveFx._sweep(mi, m, 0.16, 0.0, 0.05, 0.25)
			_pow(b, at, Color(1, 1, 1), col, 0.8 * s, 7)
		"claw":   # three parallel rakes
			for k in 3:
				var m := MoveFx._swoosh_mat(fx, col, 5.0, 0.5)
				var mi := MoveFx._node(fx, MoveFx._streak(1.5 * s, 0.13 * s), m, at + Vector3((k - 1) * 0.22, -0.7 * s, 0.35), 0.6)
				MoveFx._face(mi, cam, 0.45)
				mi.position += mi.basis.x * (k - 1) * 0.22
				MoveFx._sweep(mi, m, 0.1, 0.03 * k, 0.08, 0.25)
			fx.burst(at, {"amount": 18, "life": 0.5, "speed": 4.0, "size": 0.7, "trail": true, "trail_life": 0.08, "energy": 4.0, "gravity": Vector3(0, -6, 0),
				"cols": [Color(1, 1, 1, 1), col, Color(col, 0)]})
		"splash":
			_splash(b, at, col, s)
		"dome":   # a big see-through bubble of sound swells around them, wobbles, and pops
			var d := node(b.fx, _sphere(1.0, 1.0, 24), glass(col.lightened(0.3), 0.3), at, 0.9)
			d.scale = Vector3.ONE * 0.2
			var tw: Tween = d.create_tween()
			tw.tween_property(d, "scale", Vector3(1.25, 1.1, 1.25) * s, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(d, "scale", Vector3(1.05, 1.3, 1.05) * s, 0.12)
			tw.tween_property(d, "scale", Vector3(1.6, 1.6, 1.6) * s, 0.1)
			tw.tween_callback(func():
				if is_instance_valid(d): d.visible = false
				b.fx.burst(at, {"amount": 40, "life": 0.6, "speed": 6.0 * s, "size": 0.8, "trail": true, "trail_life": 0.07, "energy": 3.0, "gravity": Vector3.ZERO, "damp": 2.0,
					"cols": [Color(1, 1, 1, 1), col.lightened(0.3), Color(col, 0)]}))
			b.fx.ground_ring(Vector3(foot.x, 0.02, foot.z), col, 3.4 * s)
		"geyser":   # a column of water bursts up under them, then crashes down
			_geyser(b, Vector3(foot.x, 0.0, foot.z), s)
		"bubbles":
			_bubbles(b, at, 26, s)
			_ring(b, at, Color("#8FE3FF"), 1.6 * s, 0.4)
		"boom":   # a cannonball going off: fireball, black smoke, bits
			fx.burst(at, {"amount": 26, "life": 0.55, "speed": 3.5, "size": 2.2, "quad": 0.9, "energy": 2.6, "gravity": Vector3(0, 1.0, 0), "damp": 3.0,
				"cols": [Color(1, 0.95, 0.7, 1), Color(1, 0.5, 0.1, 1), Color(0.4, 0.1, 0.0, 0)], "offs": [0.0, 0.35, 1.0]})
			fx.smoke(at, Color(0.12, 0.11, 0.13), 16, 2.0)
			fx.debris(at, 14)
			_ring(b, at, Color(1, 0.7, 0.3), 2.8 * s, 0.35)
		"pumpkin":
			_chunks(b, at, Color("#FF7A1A"), 36, 0.07, false, false, Vector3.ZERO, Color("#FFF1C1"))   # rind and seeds, one emitter
			fx.burst(at, {"amount": 14, "life": 0.7, "speed": 2.5, "size": 1.6, "quad": 0.8, "energy": 2.0, "damp": 2.5, "gravity": Vector3(0, 0.5, 0),
				"cols": [Color(1, 0.85, 0.4, 1), Color(1, 0.5, 0.1, 0.8), Color(0.5, 0.2, 0.0, 0)]})
			_pow(b, at, Color(1, 0.95, 0.6), Color("#FF7A1A"), 0.8 * s, 8)
		"clang":   # metal on metal: white-blue sparks, a hard ring
			fx.burst(at, {"amount": 40, "life": 0.6, "speed": 9.0, "size": 0.8, "trail": true, "trail_life": 0.06, "energy": 6.0, "bounce": true,
				"cols": [Color(1, 1, 1, 1), Color(0.75, 0.88, 1.0, 1), Color(0.4, 0.5, 0.9, 0)]})
			_ring(b, at, Color(0.8, 0.9, 1.0), 1.8 * s, 0.25)
			_glint(b, at + Vector3(0, 0.2, 0.3), 1.0 * s)
		"anchor":
			MoveFx._quake(fx, foot, at, Color("#8E9AAE"), s)
			hit(b, "clang", at, col, s)
			fx.dust(Vector3(foot.x, 0.05, foot.z), 30)
		"quake":
			MoveFx._quake(fx, foot, at, col, s)
			fx.ground_ring(Vector3(foot.x, 0.02, foot.z), col, 4.5 * s)
			fx.dust(Vector3(foot.x, 0.05, foot.z), 26)
		"notes":
			_notes(b, at, col, 6, s)
			_ring(b, at, Color("#FFC914"), 2.0 * s, 0.45)
			_ring(b, at, Color("#FFC914"), 2.8 * s, 0.55, 0.12)
		"zap":
			_zap(b, at, col, 4, s)
			fx.burst(at, {"amount": 30, "life": 0.4, "speed": 7.0, "size": 0.6, "trail": true, "trail_life": 0.05, "energy": 6.0, "gravity": Vector3.ZERO,
				"cols": [Color(1, 1, 1, 1), col, Color(col, 0)]})
		"hex":
			MoveFx._spiral(fx, foot, col, 0.7 * s)
			fx.burst(at, {"amount": 20, "life": 1.0, "speed": 1.6, "size": 1.4, "quad": 0.6, "energy": 2.5, "gravity": Vector3(0, 1.2, 0), "damp": 1.2, "turb": 1.0,
				"cols": [Color(col, 0), col, Color(0.6, 0.3, 0.9, 0)], "offs": [0.0, 0.2, 1.0]})
			fx.stars(at, 10)
		"goo":
			_chunks(b, at, col, 18, 0.07, true)
			_decal(b, Vector3(foot.x, 0.03, foot.z + 0.3), col.darkened(0.2), 1.6 * s, 1.6)
			_bubbles(b, at, 12, s)
			fx.burst(at, {"amount": 14, "life": 1.0, "speed": 1.2, "size": 1.8, "quad": 0.8, "add": false, "energy": 1.0, "gravity": Vector3(0, 0.8, 0), "damp": 1.5,
				"cols": [Color(col, 0), Color(col.r, col.g, col.b, 0.6), Color(col, 0)], "offs": [0.0, 0.2, 1.0]})
		"fire":
			fx.burst(at, {"amount": 34, "life": 0.8, "speed": 3.0, "size": 1.8, "quad": 0.7, "energy": 3.0, "gravity": Vector3(0, 3.5, 0), "damp": 2.0, "turb": 0.8,
				"cols": [Color(1, 0.95, 0.6, 1), Color(1, 0.45, 0.08, 1), Color(0.5, 0.05, 0.0, 0)], "offs": [0.0, 0.3, 1.0]})
			fx.burst(at, {"amount": 24, "life": 1.2, "speed": 4.5, "size": 0.6, "trail": true, "trail_life": 0.1, "energy": 5.0, "gravity": Vector3(0, -2.0, 0),
				"cols": [Color(1, 0.9, 0.5, 1), Color(1, 0.4, 0.05, 1), Color(0.4, 0.05, 0, 0)]})
			fx.smoke(at, Color(0.18, 0.12, 0.12), 10, 1.6)
		"shadow":
			fx.burst(at, {"amount": 22, "life": 1.1, "speed": 2.5, "size": 2.0, "quad": 0.9, "add": false, "energy": 1.0, "damp": 2.5, "turb": 1.0, "spin": 60.0, "gravity": Vector3(0, 0.6, 0),
				"cols": [Color(0.1, 0.03, 0.15, 0.0), Color(0.12, 0.04, 0.2, 0.85), Color(0.05, 0.0, 0.1, 0.0)], "offs": [0.0, 0.15, 1.0]})
			fx.burst(at, {"amount": 26, "life": 0.7, "speed": 5.0, "size": 0.7, "trail": true, "trail_life": 0.08, "energy": 5.0, "gravity": Vector3.ZERO,
				"cols": [Color(0.9, 0.8, 1, 1), Color("#8A5CD8"), Color(0.3, 0.1, 0.5, 0)]})
			_ring(b, at, Color("#8A5CD8"), 2.2 * s, 0.4)
		"feathers":
			_chunks(b, at, Color("#2E9E44"), 22, 0.065, false, true, Vector3.ZERO, Color("#F5F1E6"))   # green and white, one emitter
			_pow(b, at, Color(1, 1, 1), Color("#2E9E44"), 0.7 * s, 7)
		"wood":   # splinters and a few leaves
			_chunks(b, at, Color("#7A5230"), 18, 0.06, false, false, Vector3(0.035, 0.035, 0.16))
			fx.leaves(at, 12)
			_pow(b, at, Color(1, 0.95, 0.8), col, 0.8 * s, 7)
		"roots":
			var rs := fx.roots(Vector3(foot.x, 0, 0), 5)
			for r in rs: fx._free_later(r, 1.1)
			fx.dust(Vector3(foot.x, 0.05, foot.z), 28)
			fx.debris(Vector3(foot.x, 0.3, foot.z), 12)
		"thorns":
			MoveFx._spikes(fx, foot, b.F["hero"].facing, Color("#7BAA3A"), 0.6 * s)
			fx.burst(at, {"amount": 20, "life": 0.6, "speed": 5.0, "size": 0.6, "trail": true, "trail_life": 0.06, "energy": 4.0,
				"cols": [Color(1, 1, 0.8, 1), Color("#9CCB4A"), Color(0.2, 0.4, 0.1, 0)]})
		"glare":   # a flash of lantern light with rays
			MoveFx._nova(fx, cam, at, col, 0.8 * s)
			_rays(b, at, Color(1, 0.95, 0.7), 2.8 * s, 14)
		"stars":
			fx.burst(at, {"amount": 26, "life": 1.2, "speed": 5.0, "size": 1.6, "quad": 0.5, "star": true, "energy": 4.0, "gravity": Vector3(0, -3.0, 0), "damp": 1.0, "spin": 240.0,
				"cols": [Color(1, 1, 0.9, 1), Color("#FFE36A"), Color(1, 0.6, 0.1, 0)], "offs": [0.0, 0.4, 1.0]})
			_pow(b, at, Color(1, 1, 0.95), Color("#FFC914"), 1.1 * s, 5)
			_ring(b, at, Color("#FFE36A"), 2.4 * s, 0.4)
		"gravity":   # purple pull: particles sucked in, then a ring
			var p := fx.burst(at, {"amount": 50, "life": 0.6, "explode": 0.6, "speed": 0.1, "shape_r": 1.6, "size": 0.6, "trail": true, "trail_life": 0.08, "energy": 5.0, "gravity": Vector3.ZERO,
				"cols": [Color(col, 0), col.lightened(0.3), Color(1, 1, 1, 1)], "offs": [0.0, 0.4, 1.0]})
			(p.process_material as ParticleProcessMaterial).radial_velocity_min = -3.0
			(p.process_material as ParticleProcessMaterial).radial_velocity_max = -2.2
			_ring(b, at, col, 1.8 * s, 0.4, 0.3)
		"plasma":
			_zap(b, at, col, 2, 0.8 * s)
			_ring(b, at, col, 1.8 * s, 0.3)
			_ring(b, at, col.lightened(0.4), 1.1 * s, 0.25, 0.08)
			fx.burst(at, {"amount": 24, "life": 0.5, "speed": 6.0, "size": 0.7, "trail": true, "trail_life": 0.05, "energy": 6.0, "gravity": Vector3.ZERO,
				"cols": [Color(1, 1, 1, 1), col, Color(col, 0)]})
		"meteor":
			hit(b, "fire", at, Color("#FF7A1A"), s)
			MoveFx._quake(fx, foot, at, Color("#FF7A1A"), s)
			fx.debris(at, 16)
		"howl":
			_waves(b, at, col, 3, s)
			fx.leaves(at, 16)
		"bark":
			_waves(b, at, col, 2, 0.8 * s)
			_pow(b, at, Color(1, 1, 1), col, 0.6 * s, 6)
		"mud":
			_chunks(b, at, Color("#6B4A2B"), 20, 0.08, true)
			_decal(b, Vector3(foot.x, 0.03, foot.z + 0.3), Color(0.33, 0.22, 0.12, 0.9), 1.8 * s, 1.8)
			fx.burst(at, {"amount": 12, "life": 0.6, "speed": 3.0, "size": 1.4, "quad": 0.6, "add": false, "energy": 1.0, "gravity": Vector3(0, -6, 0),
				"cols": [Color(0.4, 0.27, 0.15, 1), Color(0.35, 0.23, 0.12, 0.9), Color(0.3, 0.2, 0.1, 0)]})
		"bone":
			_chunks(b, at, Color("#F2EAD8"), 14, 0.05)
			_pow(b, at, Color(1, 1, 1), Color("#F2EAD8"), 0.8 * s, 7)
			fx.dust(Vector3(at.x, 0.05, at.z), 14)
		"acorn":
			_chunks(b, at, Color("#8B5A2B"), 14, 0.05)
			_pow(b, at, Color(1, 0.95, 0.8), Color("#C8853A"), 0.7 * s, 7)
			fx.leaves(at, 8)
		"paws":   # glowing paw prints stamp the floor
			for k in 3:
				var p := Vector3(foot.x + randf_range(-0.7, 0.7), 0.03, foot.z + randf_range(-0.3, 0.5))
				var sz := 1.2 * s * (1.6 if k == 0 else 1.0)
				b.later(0.05 * k, func(): _paw(b, p, Color("#FFC914"), sz))
			_pow(b, at, Color(1, 1, 0.9), col, 0.8 * s, 7)
		"leaves":
			fx.leaves(at, 30)
			MoveFx._spiral(fx, foot, Color("#7BC043"), 0.6 * s)
		"sand":
			fx.burst(at + Vector3(0, -0.8, 0), {"amount": 30, "life": 1.2, "speed": 4.0, "dir": Vector3.UP, "spread": 45.0, "size": 1.4, "quad": 0.6, "add": false, "energy": 1.0, "gravity": Vector3(0, -6, 0),
				"cols": [Color(0.93, 0.82, 0.55, 1), Color(0.85, 0.72, 0.45, 0.9), Color(0.8, 0.68, 0.4, 0)]})
			fx.dust(Vector3(foot.x, 0.05, foot.z), 24)
			MoveFx._quake(fx, foot, at, Color("#E8C27A"), 0.7 * s)
		"bonk":   # a comic bonk: star plus a circle of little stars
			_pow(b, at + Vector3(0, 0.3, 0), Color(1, 1, 1), col, 0.9 * s, 8)
			fx.stars(at + Vector3(0, 0.4, 0), 16)
		"spring":   # boing rings
			_ring(b, at, col, 1.4 * s, 0.3)
			_ring(b, at, col.lightened(0.3), 2.2 * s, 0.35, 0.08)
			fx.ground_ring(Vector3(foot.x, 0.02, foot.z), col, 3.0 * s)
			_pow(b, at, Color(1, 1, 1), col, 0.8 * s, 8)
		"fireflies":
			fx.burst(at, {"amount": 40, "life": 1.2, "speed": 3.0, "size": 1.0, "quad": 0.25, "energy": 5.0, "gravity": Vector3(0, 0.5, 0), "turb": 2.0, "damp": 1.0,
				"cols": [Color(1, 1, 0.7, 1), Color("#C8FF3A"), Color(0.5, 0.8, 0.1, 0)]})
			_glint(b, at, 0.8 * s)
		"gloom":   # a dark splat and dripping goo, no ring: the shadow hit owns the ring
			fx.burst(at, {"amount": 18, "life": 1.0, "speed": 2.0, "size": 1.8, "quad": 0.9, "add": false, "energy": 1.0, "damp": 2.5, "turb": 0.8, "spin": 40.0, "gravity": Vector3(0, 0.4, 0),
				"cols": [Color(0.1, 0.03, 0.15, 0.0), Color(0.16, 0.05, 0.26, 0.85), Color(0.05, 0.0, 0.1, 0.0)], "offs": [0.0, 0.15, 1.0]})
			fx.ground_ring(Vector3(foot.x, 0.02, foot.z), Color("#6A3CB0"), 1.6 * s)
			fx.burst(at + Vector3(0, 0.6, 0), {"amount": 20, "life": 0.5, "speed": 6.0, "dir": Vector3.DOWN, "spread": 20.0, "size": 0.6, "trail": true, "trail_life": 0.08, "energy": 3.0,
				"cols": [Color(0.7, 0.6, 1, 1), Color(0.4, 0.2, 0.7, 1), Color(0.2, 0.1, 0.4, 0)]})
		"wind":
			_wind(b, at, col, s)
		_:
			_pow(b, at, Color(1, 1, 1), col, 1.0 * s, 8)

# ---------------------------------------------------------------- pieces
## A comic impact star facing the camera: white core, coloured rim, pops and fades.
static func _pow(b: Node, at: Vector3, core: Color, rim: Color, s: float, n: int) -> void:
	var fx: Fx = b.fx
	var outer := node(fx, _star(n, 0.38, 0.95), glow(rim, 2.2), at + Vector3(0, 0, 0.35), 0.5)
	face(outer, b.cam, randf() * TAU)
	outer.scale = Vector3.ONE * 0.2 * s
	var inner := node(fx, _star(n, 0.25, 0.6), glow(core, 2.6), at + Vector3(0, 0, 0.37), 0.5)
	face(inner, b.cam, randf() * TAU)
	inner.scale = Vector3.ONE * 0.2 * s
	for mi in [outer, inner]:
		var tw: Tween = mi.create_tween()
		tw.tween_property(mi, "scale", Vector3.ONE * s, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_fade_out(mi, 0.22, 0.12, 1.25)

## Straight speed rays bursting out from the hit.
static func _rays(b: Node, at: Vector3, col: Color, ln: float, n: int) -> void:
	for i in n:
		var m := MoveFx._swoosh_mat(b.fx, col, 4.5, 0.6)
		var ray := MoveFx._node(b.fx, MoveFx._streak(ln * randf_range(0.7, 1.1), 0.08), m, at + Vector3(0, 0, 0.3), 0.5)
		MoveFx._face(ray, b.cam, TAU * i / n + randf_range(-0.15, 0.15))
		ray.basis = ray.basis * Basis(Vector3.BACK, PI)
		MoveFx._sweep(ray, m, 0.18, 0.0, 0.02, 0.18)

## A ring facing the camera that grows and fades.
static func _ring(b: Node, at: Vector3, col: Color, size: float, life: float, delay := 0.0) -> void:
	# head just past the end, long tail: the whole ring draws (head 3 / tail 2
	# put every pixel past the tail, so it never showed)
	# kept as an accent: these sizes were picked while the ring was invisible,
	# so at full size every hit wore the same big halo
	size *= 0.55
	var m := MoveFx._swoosh_mat(b.fx, col, 2.6, 3.0)
	m.set_shader_parameter("head", 1.05)
	var r := MoveFx._node(b.fx, MoveFx._arc(1.0, 0.0, TAU, 0.11, 40), m, at + Vector3(0, 0, 0.3), life + delay + 0.1)
	MoveFx._face(r, b.cam)
	r.scale = Vector3.ONE * 0.15
	var tw := r.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(r, "scale", Vector3.ONE * size, life).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(v: float): m.set_shader_parameter("alpha", v), 1.0, 0.0, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

## A white four-point twinkle.
static func _glint(b: Node, at: Vector3, s: float) -> void:
	var g := node(b.fx, _star(4, 0.07, 0.55), glow(Color(1, 1, 1), 3.0), at, 0.35)
	face(g, b.cam, 0.0)
	g.scale = Vector3.ONE * 0.1 * s
	var tw := g.create_tween()
	tw.tween_property(g, "scale", Vector3.ONE * s, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(g, "scale", Vector3.ONE * 0.01, 0.2)

## Pieces flung from the hit: chunks, seeds, goo, feathers, splinters.
static func _chunks(b: Node, at: Vector3, col: Color, n: int, size: float, round := false, flat := false, box := Vector3.ZERO, mix := Color(0, 0, 0, 0)) -> void:
	var key := "chunk%s%s%s%.3f%s" % [round, flat, str(box), size, ""]
	var mesh: Mesh = _cache(key, func():
		var mm: Mesh
		if flat:
			mm = QuadMesh.new()
			(mm as QuadMesh).size = Vector2(size * 1.0, size * 2.6)
		elif round:
			mm = SphereMesh.new()
			(mm as SphereMesh).radius = size
			(mm as SphereMesh).height = size * 1.6
			(mm as SphereMesh).radial_segments = 8
			(mm as SphereMesh).rings = 4
		elif box != Vector3.ZERO:
			mm = BoxMesh.new()
			(mm as BoxMesh).size = box
		else:
			mm = BoxMesh.new()
			(mm as BoxMesh).size = Vector3(size, size * 0.7, size * 0.85)
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mm.surface_set_material(0, m)
		return mm)
	b.fx.burst(at, {"amount": n, "life": 1.4 if not flat else 2.4, "speed": 6.0 if not flat else 3.5, "dir": Vector3.UP, "spread": 70.0, "size": 1.3, "mesh": mesh,
		"bounce": not flat, "spin": 500.0, "gravity": Vector3(0, -9.0 if not flat else -1.4, 0), "damp": 0.0 if not flat else 1.5, "turb": 0.0 if not flat else 1.2,
		"cols": [Color.WHITE, Color.WHITE, Color.WHITE], "offs": [0.0, 0.5, 1.0],
		"initial_cols": [col, col.lightened(0.15), col.darkened(0.15)] if mix.a == 0.0 else [col, col.darkened(0.15), mix, mix],
		"initial_offs": [0.0, 0.5, 1.0] if mix.a == 0.0 else [0.0, 0.58, 0.62, 1.0]})

static func _bubbles(b: Node, at: Vector3, n: int, s: float) -> void:
	var fx: Fx = b.fx
	var key := "bubbles"
	if not _c.has(key):
		var q := QuadMesh.new()
		q.size = Vector2(0.3, 0.3)
		q.material = fx.arena.billboard_mat(Color(0.85, 0.97, 1.0, 1.0), 1.4, false, _ring_tex())
		_c[key] = q
	fx.burst(at, {"amount": n, "life": 1.3, "speed": 2.4 * s, "size": 1.2, "mesh": _c[key], "gravity": Vector3(0, 1.6, 0), "damp": 1.4, "turb": 0.8, "shape_r": 0.25,
		"cols": [Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)], "offs": [0.0, 0.1, 1.0]})

## Water: drops, a rising crown, a puddle ring on the floor, bubbles.
static func _geyser(b: Node, base: Vector3, s: float) -> void:
	var fx: Fx = b.fx
	var water := Color("#5CC8FF")
	var h := 3.2 * s
	var col := node(fx, _cyl(0.32, 0.5, 1.0, 18), glass(water, 0.55), base, 1.3)
	var core := node(fx, _cyl(0.14, 0.22, 1.0, 12), glow(Color("#DFF8FF"), 1.4), base, 1.3)
	for n: MeshInstance3D in [col, core]:
		n.scale = Vector3(s, 0.01, s)
		var tw: Tween = n.create_tween()
		tw.tween_method(func(v: float):
			if is_instance_valid(n):
				n.scale = Vector3(s * (1.0 + 0.15 * sin(v * 9.0)), maxf(0.01, v * h), s)
				n.global_position = base + Vector3(0, v * h * 0.5, 0), 0.0, 1.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.35)
		tw.tween_method(func(v: float):
			if is_instance_valid(n):
				n.scale = Vector3(s * (1.0 + v * 0.8), maxf(0.01, (1.0 - v) * h), s * (1.0 + v * 0.8))
				n.global_position = base + Vector3(0, (1.0 - v) * h * 0.5, 0), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fx.burst(base + Vector3(0, h, 0), {"amount": 46, "life": 1.1, "speed": 5.0 * s, "dir": Vector3.UP, "spread": 50.0, "size": 1.0, "trail": true, "trail_life": 0.1, "energy": 3.0, "gravity": Vector3(0, -11.0, 0),
		"cols": [Color(1, 1, 1, 1), water, Color(0.2, 0.5, 0.9, 0)]})
	b.fx.ground_ring(base + Vector3(0, 0.03, 0), water, 3.6 * s)
	_decal(b, base + Vector3(0, 0.03, 0.2), Color(0.45, 0.8, 1.0, 0.75), 2.4 * s, 1.4, true)

static func _splash(b: Node, at: Vector3, col: Color, s: float) -> void:
	var fx: Fx = b.fx
	var water := Color("#5CC8FF")
	fx.burst(at, {"amount": 50, "life": 1.0, "speed": 7.0 * s, "dir": Vector3.UP, "spread": 65.0, "size": 0.9, "trail": true, "trail_life": 0.09, "energy": 3.0, "gravity": Vector3(0, -12.0, 0),
		"cols": [Color(1, 1, 1, 1), water, Color(0.2, 0.5, 0.9, 0)]})
	fx.burst(at, {"amount": 22, "life": 0.7, "speed": 3.0, "size": 2.0, "quad": 0.7, "energy": 1.6, "damp": 3.0, "gravity": Vector3(0, -2.0, 0),
		"cols": [Color(0.9, 0.98, 1, 0.9), Color(0.6, 0.85, 1, 0.6), Color(0.4, 0.7, 1, 0)]})
	# the crown: a short cylinder wall of water that shoots up and opens
	var crown := node(fx, _cyl(0.55, 0.4, 0.7, 20), glass(water, 0.45), Vector3(at.x, 0.3, at.z), 0.8)
	crown.scale = Vector3(0.4, 0.05, 0.4) * s
	var tw := crown.create_tween()
	tw.tween_property(crown, "scale", Vector3(1.4, 1.3, 1.4) * s, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(crown, "scale", Vector3(1.9, 0.05, 1.9) * s, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_decal(b, Vector3(at.x, 0.03, at.z + 0.2), Color(0.45, 0.8, 1.0, 0.75), 2.2 * s, 1.2, true)
	b.fx.ground_ring(Vector3(at.x, 0.03, at.z), water, 3.2 * s)
	_bubbles(b, at, 10, s)

## A flat stain on the floor that fades.
static func _decal(b: Node, at: Vector3, col: Color, size: float, life: float, add := false) -> void:
	var d := node(b.fx, _quad(1.0, 1.0, true), decal_mat(col, add), at, life + 0.1)
	d.scale = Vector3.ONE * 0.3 * size
	d.rotation.y = randf() * TAU
	var m: StandardMaterial3D = (d.material_override as StandardMaterial3D).duplicate()
	d.material_override = m
	var tw := d.create_tween()
	tw.tween_property(d, "scale", Vector3(size, 1, size * 0.8), 0.15).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(life * 0.5)
	tw.tween_method(func(v: float): m.albedo_color = Color(col.r, col.g, col.b, col.a * v), 1.0, 0.0, life * 0.4)

## One paw print: five pads merged into a single flat mesh (one draw).
static func _paw_mesh() -> ArrayMesh:
	return _cache("pawmesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in [[Vector2(0, 0.05), 0.24], [Vector2(-0.17, -0.17), 0.11], [Vector2(-0.06, -0.25), 0.11], [Vector2(0.06, -0.25), 0.11], [Vector2(0.17, -0.17), 0.11]]:
			var c: Vector2 = p[0]
			var r: float = p[1]
			var q := [Vector3(c.x - r, 0, c.y - r), Vector3(c.x + r, 0, c.y - r), Vector3(c.x + r, 0, c.y + r), Vector3(c.x - r, 0, c.y + r)]
			var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
			for i in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_uv(uv[i])
				st.add_vertex(q[i])
		return st.commit())

static func _paw(b: Node, at: Vector3, col: Color, size := 1.2) -> void:
	var m: StandardMaterial3D = decal_mat(col, true).duplicate()
	var d := node(b.fx, _paw_mesh(), m, at, 1.4)
	d.rotation.y = randf_range(-0.5, 0.5)
	d.scale = Vector3.ONE * size * 0.25
	var tw := d.create_tween()
	tw.tween_property(d, "scale", Vector3.ONE * size, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_method(func(v: float): m.albedo_color = Color(col.r * v, col.g * v, col.b * v, v), 1.0, 0.0, 0.5)

static func _notes(b: Node, at: Vector3, col: Color, n: int, s: float) -> void:
	# every note of one hit in a single MultiMesh: one draw call, not n
	var src := prop(b.fx, "note", col)
	var mesh: Mesh = (src.get_child(0) as MeshInstance3D).mesh
	src.free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.fx.add_child(mmi)
	mmi.global_transform = Transform3D(Basis(), at)
	var to_cam: Vector3 = b.cam.global_position - at
	var face_b := Basis.looking_at(-to_cam, Vector3.UP)
	var looks := []
	var dirs := []
	for i in n:
		looks.append(face_b * Basis(Vector3.BACK, randf_range(-0.4, 0.4)) * Basis.from_scale(Vector3.ONE * randf_range(0.8, 1.3) * s))
		dirs.append(Vector3(cos(TAU * i / n), sin(TAU * i / n) * 0.8 + 0.4, 0.3) * 1.5 * s)
	var place := func(u: float):
		if not is_instance_valid(mmi): return
		var t := minf(u / 0.9, 1.0)
		var out := 1.0 - (1.0 - t) * (1.0 - t)   # quad ease-out, as before
		var shrink := lerpf(1.0, 0.01, clampf((u - 0.6) / 0.35, 0.0, 1.0))
		for i in n:
			mm.set_instance_transform(i, Transform3D((looks[i] as Basis).scaled_local(Vector3.ONE * shrink), (dirs[i] as Vector3) * out))
	place.call(0.0)
	mmi.create_tween().tween_method(place, 0.0, 1.0, 1.0)
	b.later(1.0, mmi.queue_free)

## Lightning: jagged ribbons from just above the hit into it, flickering.
static func _zap(b: Node, at: Vector3, col: Color, n: int, s: float) -> void:
	for i in n:
		var a := randf() * TAU
		var from := at + Vector3(cos(a), sin(a), 0) * 1.3 * s
		var l := zap_line(b, from, at, col, 0.25, i % 4)
		l.scale.y = s

## One lightning ribbon from a to b that flickers and fades. Returns it.
static func zap_line(b: Node, a: Vector3, to: Vector3, col: Color, life: float, variant := 0, w := 0.1) -> MeshInstance3D:
	var fx: Fx = b.fx
	var mi := node(fx, _bolt(variant, w), glow(col.lightened(0.35), 4.0), a, life + 0.05)
	var d := to - a
	var x := d.normalized()
	var zc: Vector3 = (b.cam.global_position - a).normalized()
	var y := zc.cross(x).normalized()
	var z := x.cross(y).normalized()
	mi.basis = Basis(x * d.length(), y, z)
	var m: StandardMaterial3D = (mi.material_override as StandardMaterial3D).duplicate()
	mi.material_override = m
	var c0 := m.albedo_color
	var tw := mi.create_tween()
	for k in 3:
		tw.tween_callback(func(): m.albedo_color = c0)
		tw.tween_interval(life / 6.0)
		tw.tween_callback(func(): m.albedo_color = c0 * 0.25)
		tw.tween_interval(life / 6.0)
	return mi

## Sound waves: arcs that roll out from the hit point toward the camera side.
static func _waves(b: Node, at: Vector3, col: Color, n: int, s: float) -> void:
	for i in n:
		_ring(b, at, col, (1.8 + i * 0.8) * s, 0.45, 0.08 * i)

## Wind: long streaks blowing across, with leaves.
static func _wind(b: Node, at: Vector3, col: Color, s: float) -> void:
	# eight streaks in one mesh (one draw call), each sweeping 0.03 s after the last
	var fx: Fx = b.fx
	var basis := Basis(Vector3.BACK, -PI / 2 if b.F["hero"].global_position.x < at.x else PI / 2)
	var ln := 2.4 * s
	var w := 0.1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var xf := Transform3D(basis, Vector3(randf_range(-1.6, 0.4), randf_range(-0.9, 0.9), randf_range(-0.3, 0.5)))
		var v := [[Vector3(-w * 0.5, ln, 0), Vector2(0, 0)], [Vector3(w * 0.5, ln, 0), Vector2(0, 1)],
			[Vector3(-w * 0.5, 0, 0), Vector2(1, 0)], [Vector3(w * 0.5, 0, 0), Vector2(1, 1)]]
		for k in [0, 1, 3, 0, 3, 2]:
			st.set_uv(v[k][1])
			st.set_uv2(Vector2(0.03 * i, 0.0))
			st.set_normal(Vector3.BACK)
			st.add_vertex(xf * (v[k][0] as Vector3))
	var m := ShaderMaterial.new()
	m.shader = STREAKS
	m.set_shader_parameter("noise_tex", fx.noise_tex)
	m.set_shader_parameter("col", Color(0.85, 0.95, 1.0).lerp(col, 0.3))
	m.set_shader_parameter("energy", 3.0)
	m.set_shader_parameter("tail", 0.8)
	m.set_shader_parameter("dur", 0.25)
	m.set_shader_parameter("hold", 0.02)
	m.set_shader_parameter("fade", 0.2)
	var mi := MoveFx._node(fx, st.commit(), m, at, 0.75)
	mi.create_tween().tween_method(func(v: float): m.set_shader_parameter("t", v), 0.0, 0.75, 0.75)
	fx.leaves(at, 18)

# ---------------------------------------------------------------- warm-up
## Build every prop and hit once behind the battle's warm-up cover.
static func warm(b: Node) -> void:
	var fx: Fx = b.fx
	var at := Vector3(0, 1.2, 0.5)
	var col := Color(1.0, 0.55, 0.15)
	for k in ["pumpkin", "cannonball", "anchor", "acorn", "bone", "bubble", "mud", "pebble", "rock", "potion", "seed", "note", "bolt", "shadow",
			"thorn", "ember", "barrel", "star", "parrot", "firefly", "water", "leaf", "bat", "drip", "pincer"]:
		var p := prop(fx, k, col)
		p.global_position = at
		b.later(0.3, p.queue_free)
	for k in HIT_KINDS:
		hit(b, k, at, col, 1.0, Vector3(0, 0, 0.5))
	zap_line(b, at + Vector3(-1, 1, 0), at, col, 0.2)
	fx.debris(at, 4)   # Root Grab / ground cracks build these on first use
	fx.dust(at, 4)

const HIT_KINDS := ["chomp", "whap", "pow", "ram", "slash", "x_slash", "sweep", "claw", "splash", "bubbles", "boom", "pumpkin", "clang", "anchor",
	"quake", "notes", "zap", "hex", "goo", "fire", "shadow", "feathers", "wood", "roots", "thorns", "glare", "stars", "gravity", "plasma", "meteor",
	"howl", "bark", "mud", "bone", "acorn", "paws", "leaves", "sand", "bonk", "spring", "fireflies", "gloom", "wind", "geyser", "dome"]
