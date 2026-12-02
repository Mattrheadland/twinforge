## The Fishing Pier at nightfall, for the Chapter 3 arrival film (cine/styles/arrival_ch3.gd). The
## game's own Fishing Pier (scenes/battle/arenas/fishing_pier.gd) with the sun gone down:
##   - a blue-hour sky going to night, the last ember of the sunset low on the right, a moon
##     high on the left laying a cold glint path on the water, stars; the lighthouse beam turning
##     and the harbour town gone dusky in the haze
##   - LANTERNS lit all along the boardwalk: on posts over the back rail, at the guard post by
##     the mouth of the narrow pier, down both sides of the narrow pier and one at its very end
##     over William Bassford's spot. They hang from hooks and swing (Lantern below; the film
##     sways them harder in a gust)
##   - the GUARD POST: a little plank sentry box with a tin roof and a lantern, and a striped
##     barrier pole down across the mouth of the narrow pier
##   - the Hunter's leavings on the deck: the dragged fishing net and its rope trail to the edge
##     (the open treasure chest, the coin and Crookhook's floating hat are film props below, so
##     the film can move them)
## Film props that move are classes here too, so the film only places and drives them: Lantern,
## TreasureChest, StarCoin, TricornHat (floats), Splash (a fish leaping out of the water) and
## Bubble (a Bubble Crab's bubble that pops).
extends "res://scenes/battle/arenas/fishing_pier.gd"

const LANTERN_COL := Color(1.0, 0.7, 0.36)
const MOON := Vector3(-0.38, 0.42, -0.82)

# marks the film reads (world space; the deck is y 0, the sea WY)
var guard_at := Vector3(3.35, 0, -4.55)        # the sentry box, beside the mouth of the narrow pier
var gate_at := Vector3(-1.0, 0, -5.55)         # the middle of the barrier across the pier's mouth
var chest_at := Vector3(-6.2, 0, -1.55)        # where the emptied treasure chest stands
var net_at := Vector3(-5.0, 0, -0.8)           # the net the Hunter dragged off it
var bass_at := Vector3(1.85, 0, -14.15)        # Bassford's spot at the end of the pier, by the end lantern (clear of the hut's floats)
var end_lamp_at := Vector3(1.4, 2.55, -14.45)  # that lantern's hook
var lamp_hooks: Array = []                     # [hook position, with a light?] for every lantern on a post

func theme() -> Dictionary:
	var t: Dictionary = super.theme()
	# nightfall: a deep blue zenith, an indigo horizon with the last ember of the sunset low on
	# the right, a moon high on the left
	t["sky"] = {"zenith": Color("#060A26"), "horizon": Color("#3A2E70"), "below": Color("#141A40"),
		"sun_dir": MOON, "sun_col": Color(0.86, 0.92, 1.0), "sun_size": 0.9986,
		"halo": 0.8, "clouds": 0.36, "cloud_col": Color("#3E3C86"), "cloud_shade": Color("#14163E"), "stars": 0.9}
	t["fog"] = Color("#1A1E4C")
	t["fog_amt"] = 0.62
	t["fog_begin"] = 16.0
	t["fog_end"] = 90.0
	t["fog_sky"] = 0.14
	t["amb"] = Color("#5260B0")
	t["amb_e"] = 0.3
	t["sun"] = Color(0.6, 0.7, 1.0)
	t["sun_e"] = 1.1
	t["sun_rot"] = Vector3(-38, -32, 0)
	t["fill"] = Color(0.5, 0.56, 1.0)
	t["fill_e"] = 0.3
	t["rim"] = LANTERN_COL                  # the lanterns behind the toys
	t["rim_e"] = 2.6
	t["exposure"] = 1.05
	t["glow_th"] = 0.9
	t["glow"] = 0.6
	t["contrast"] = 1.12
	t["sat"] = 1.05
	t["stage"] = {"c": Vector3(0, 0, -4.0), "r": Vector2(12.0, 30.0), "dark": 0.3, "tint": Color(0.66, 0.7, 1.0)}
	# a few warm motes round the lanterns, a little cold sea spray further out
	t["motes"] = [{"amount": 20, "col": Color(1.0, 0.82, 0.55), "energy": 1.8, "size": 0.03, "box": Vector3(10, 2.0, 12), "pos": Vector3(-1, 1.6, -7), "turb_max": 0.04}]
	return t

## the sea at night: dark blue, the moon's cold glint path in place of the sunset's
func _sea() -> void:
	super._sea()
	water_mat.set_shader_parameter("deep", Color("#070E26"))
	water_mat.set_shader_parameter("shallow", Color("#14304A"))
	water_mat.set_shader_parameter("sky", Color("#4A4C96"))
	water_mat.set_shader_parameter("sun_dir", MOON)
	water_mat.set_shader_parameter("sun_col", Color(0.75, 0.82, 1.0))
	water_mat.set_shader_parameter("glint", 4.0)

## the backdrop (cliffs, town, lighthouse) gone dusky: its hand-lit haze retinted for night
func _far_commit() -> void:
	super._far_commit()
	var mi: MeshInstance3D = null
	for c in get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override is ShaderMaterial and ((c as MeshInstance3D).material_override as ShaderMaterial).shader == FAR_SH:
			mi = c
	if mi == null:
		return
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("sun_dir", MOON)
	m.set_shader_parameter("sun_col", Color(0.5, 0.56, 0.86))
	m.set_shader_parameter("sky_lo", Color(0.12, 0.13, 0.3))
	m.set_shader_parameter("sky_hi", Color(0.2, 0.18, 0.42))
	m.set_shader_parameter("haze_sun", Color(0.3, 0.3, 0.6))
	m.set_shader_parameter("haze_far", Color(0.16, 0.17, 0.4))

func dress() -> void:
	super.dress()
	_guard_post(guard_at)
	_barrier()
	_lantern_posts()
	_dragged_net()

# ------------------------------------------------------------------ the guard post

## a little plank sentry box, open at the front, with a sloped tin roof and a bell
func _guard_post(at: Vector3) -> void:
	var w := 1.25
	var d := 1.05
	var h := 2.15
	var plank := [mat(Color("#4A3A2A"), Color("#7A6448"), at.y, at.y + h, 0.88), mat(Color("#544232"), Color("#866E50"), at.y, at.y + h, 0.88)]
	var trim := mat(Color("#B8AE98"), Color("#E8E0CC"), at.y, at.y + h, 0.75)
	box(at + Vector3(0, 0.05, 0), Vector3(w + 0.1, 0.1, d + 0.1), plank[0], Vector3.ZERO, 0.02)
	# upright boards on the back and both sides, each a touch different
	var n := 6
	for i in n:
		var x := -w * 0.5 + (i + 0.5) * w / n
		box(at + Vector3(x, h * 0.5, -d * 0.5), Vector3(w / n - 0.012, h, 0.06), plank[i % 2], Vector3(0, 0, rng.randf_range(-0.01, 0.01)), 0.012)
	for sx in [-1.0, 1.0]:
		for i in 5:
			var z := -d * 0.5 + (i + 0.5) * d / 5.0
			box(at + Vector3(sx * w * 0.5, h * 0.5, z), Vector3(0.06, h, d / 5.0 - 0.012), plank[(i + 1) % 2], Vector3.ZERO, 0.012)
		box(at + Vector3(sx * w * 0.5, h * 0.5, d * 0.5), Vector3(0.12, h + 0.04, 0.12), trim, Vector3.ZERO, 0.02)
	# a waist-high shelf across the front with a tin mug, and a stool inside
	box(at + Vector3(0, 1.0, d * 0.5 - 0.05), Vector3(w, 0.06, 0.28), trim, Vector3.ZERO, 0.015)
	cyl(at + Vector3(0.35, 1.09, d * 0.5 - 0.05), 0.05, 0.05, 0.12, mat(Color("#6A7078"), Color("#A8B0B8"), 0, 3, 0.35), 10)
	cyl(at + Vector3(-0.1, 0.32, -0.1), 0.2, 0.2, 0.05, plank[1], 12)
	for k in 3:
		var a := TAU * k / 3.0
		cyl(at + Vector3(-0.1 + cos(a) * 0.13, 0.15, -0.1 + sin(a) * 0.13), 0.025, 0.025, 0.3, plank[0], 5)
	# the sloped tin roof (high at the front), ridged
	var tin := mat(Color("#6A7480"), Color("#98A2AC"), at.y + h, at.y + h + 0.5, 0.45)
	var rust := mat(Color("#6A3E24"), Color("#9A5E34"), at.y + h, at.y + h + 0.5, 0.8)
	var tilt := 0.22
	box(at + Vector3(0, h + 0.12, 0.04), Vector3(w + 0.4, 0.04, d + 0.45), tin, Vector3(-tilt, 0, 0), 0.01)
	for k in 9:
		var x := -(w + 0.4) * 0.5 + (k + 0.5) * (w + 0.4) / 9.0
		cyl(at + Vector3(x, h + 0.15, 0.04), 0.022, 0.022, d + 0.45, rust if rng.randf() < 0.25 else tin, 5, Vector3(PI * 0.5 - tilt, 0, 0))
	# a little brass bell on a bracket at the corner, and a coil of rope at the foot
	var brass := mat(Color("#8A6A2A"), Color("#E0B850"), 0, 3, 0.3)
	box(at + Vector3(w * 0.5 + 0.18, h - 0.25, d * 0.5), Vector3(0.36, 0.04, 0.04), mat(Color("#2A2A2A")), Vector3.ZERO, 0.01)
	cyl(at + Vector3(w * 0.5 + 0.32, h - 0.38, d * 0.5), 0.02, 0.09, 0.18, brass, 12)
	rope_coil(at + Vector3(-w * 0.5 - 0.35, 0, 0.35), 0.7, Color("#C8A878"))
	# its lantern hangs off the front of the roof
	lamp_hooks.append([at + Vector3(-0.3, h + 0.02, d * 0.5 + 0.18), true])

## a red-and-white barrier pole down across the mouth of the narrow pier
func _barrier() -> void:
	var red := mat(Color("#A8281E"), Color("#E04634"), 0.6, 1.2, 0.6)
	var white := mat(Color("#C8C2B4"), Color("#F4F0E6"), 0.6, 1.2, 0.6)
	var post := mat(Color("#3A3028"), Color("#5E5040"), 0, 1.2, 0.85)
	var x0 := 1.55
	var x1 := -3.45
	var y := 0.92
	var z := gate_at.z
	# the hinge post with its counterweight, and a forked rest at the far end
	box(Vector3(x0, 0.6, z), Vector3(0.18, 1.2, 0.18), post, Vector3.ZERO, 0.02)
	box(Vector3(x0 + 0.35, y, z), Vector3(0.36, 0.2, 0.2), mat(Color("#2A2A30"), Color("#44444C"), 0, 1.5, 0.4), Vector3.ZERO, 0.03)
	for sx in [-1.0, 1.0]:
		box(Vector3(x1, 0.5, z + sx * 0.08), Vector3(0.1, 1.0, 0.06), post, Vector3.ZERO, 0.015)
	var segs := 10
	for k in segs:
		var xa := lerpf(x0, x1, float(k) / segs)
		var xb := lerpf(x0, x1, float(k + 1) / segs)
		cyl(Vector3((xa + xb) * 0.5, y, z), 0.055, 0.055, absf(xb - xa) + 0.004, red if k % 2 == 0 else white, 10, Vector3(0, 0, PI * 0.5))

## lanterns on posts: over the back rail, down both sides of the narrow pier, at its end
func _lantern_posts() -> void:
	var wood := mat(Color("#3A2E24"), Color("#6A5640"), 0, 2.8, 0.88)
	var iron := mat(Color("#1E1E24"), Color("#3A3A44"), 0, 3, 0.45)
	# on the back rail's posts (they top out at 1.1), arms toward the deck
	for xb in [[-9.6, false], [-6.8, true], [4.8, true], [7.6, false]]:
		_post(Vector3(float(xb[0]), 1.0, -5.85), 1.65, Vector3(0, 0, 0.55), wood, iron, bool(xb[1]))
	# down both sides of the narrow pier, arms over the walkway
	_post(Vector3(-2.68, 0, -8.0), 2.6, Vector3(0.5, 0, 0), wood, iron, false)
	_post(Vector3(0.68, 0, -10.4), 2.6, Vector3(-0.5, 0, 0), wood, iron, true)
	_post(Vector3(-2.68, 0, -12.6), 2.6, Vector3(0.5, 0, 0), wood, iron, false)
	# the end of the pier: a taller post at the landing's corner, its lantern over Bassford
	_post(Vector3(2.15, 0, -14.45), 2.75, end_lamp_at - Vector3(2.15, 0, -14.45) - Vector3(0, 2.75 - 0.08, 0), wood, iron, true)

## one post with an arm and a brace; the lantern's hook goes on the list for the film
func _post(foot: Vector3, h: float, arm: Vector3, wood: Material, iron: Material, lit: bool) -> void:
	cyl(foot + Vector3(0, h * 0.5, 0), 0.07, 0.085, h, wood, 8)
	var top := foot + Vector3(0, h - 0.08, 0)
	var al := Vector2(arm.x, arm.z).length()
	var yaw := atan2(arm.x, arm.z)
	box(top + Vector3(arm.x * 0.5, 0, arm.z * 0.5), Vector3(0.07, 0.07, al + 0.1), wood, Vector3(0, yaw, 0), 0.015)
	# a diagonal brace under the arm
	var b0 := foot + Vector3(0, h - 0.5, 0)
	var b1 := top + arm * 0.55
	var bd := b1 - b0
	var bb := Basis.looking_at(bd.normalized(), Vector3.UP if absf(bd.normalized().y) < 0.95 else Vector3.RIGHT)
	_place(_box_mesh(Vector3(0.045, 0.045, bd.length())), wood, (b0 + b1) * 0.5, bb.get_euler())
	# an iron hook at the arm's end and a cap on the post
	cyl(top + arm + Vector3(0, -0.04, 0), 0.012, 0.012, 0.09, iron, 4)
	cyl(foot + Vector3(0, h + 0.02, 0), 0.0, 0.1, 0.1, iron, 8)
	lamp_hooks.append([top + arm + Vector3(0, -0.08, 0), lit])

func _box_mesh(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm

## the net the Hunter dragged off the chest, and its rope trailing over the edge into the sea
func _dragged_net() -> void:
	net_pile(net_at, 0.85)
	var rope := mat(Color("#7A6448"), Color("#C8B088"), -0.6, 0.4, 0.95)
	tube(net_at + Vector3(0.2, 0.05, 0.2), [Vector3.ZERO, Vector3(0.9, -0.03, 0.9), Vector3(1.9, -0.03, 2.3), Vector3(2.4, -0.04, 3.5), Vector3(2.55, -0.25, 4.15), Vector3(2.6, -0.85, 4.25)],
		[0.03, 0.03, 0.03, 0.028, 0.026, 0.024], rope, 6)
	# a few torn strands caught on the deck between the chest and the net
	for k in 4:
		var a := rng.randf() * TAU
		var p0 := chest_at.lerp(net_at, 0.3 + k * 0.15) + Vector3(rng.randf_range(-0.2, 0.2), 0.012, rng.randf_range(-0.2, 0.2))
		cyl(p0, 0.008, 0.008, 0.35, rope, 4, Vector3(PI * 0.5, a, 0), false)

# ------------------------------------------------------------------ film props

## A hanging lantern: a hook ring, a short chain, a pointed cap, warm glass in an iron frame. It
## swings from its hook (`sway` scales it; the film raises it in a gust). With a light, it lights
## the boards round it. `power` dims or brightens the glass and the light together.
class Lantern extends Node3D:
	var pivot: Node3D
	var glass_m: StandardMaterial3D
	var light: OmniLight3D
	var sway := 1.0
	var t := 0.0
	var ph := 0.0
	var power := 1.0:
		set(v):
			power = v
			if glass_m:
				glass_m.emission_energy_multiplier = 3.0 * v
			if light:
				light.light_energy = 1.5 * v

	func build(col: Color, with_light: bool, s := 1.0, light_range := 4.2) -> void:
		ph = randf() * TAU
		pivot = Node3D.new()
		add_child(pivot)
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color("#22222A")
		iron.metallic = 0.55
		iron.roughness = 0.45
		glass_m = StandardMaterial3D.new()
		glass_m.albedo_color = col
		glass_m.emission_enabled = true
		glass_m.emission = col
		glass_m.emission_energy_multiplier = 3.0
		glass_m.roughness = 0.2
		_part(TorusMesh.new(), iron, Vector3(0, -0.03, 0), Vector3(PI * 0.5, 0, 0), Vector3(0.05, 0.05, 0.05) * s, {"inner_radius": 0.6, "outer_radius": 1.0})
		_cyl(iron, Vector3(0, -0.1, 0), 0.008, 0.008, 0.12, s)
		_cyl(iron, Vector3(0, -0.21, 0), 0.025, 0.13, 0.1, s)
		_cyl(iron, Vector3(0, -0.27, 0), 0.13, 0.13, 0.025, s)
		_cyl(glass_m, Vector3(0, -0.41, 0), 0.095, 0.095, 0.25, s)
		for k in 4:
			var a := TAU * k / 4.0 + PI * 0.25
			_cyl(iron, Vector3(cos(a) * 0.105, -0.41, sin(a) * 0.105), 0.01, 0.01, 0.27, s)
		_cyl(iron, Vector3(0, -0.555, 0), 0.12, 0.11, 0.03, s)
		var fin := SphereMesh.new()
		fin.radius = 0.025 * s
		fin.height = 0.05 * s
		_part(fin, iron, Vector3(0, -0.59, 0) * s, Vector3.ZERO, Vector3.ONE, {})
		if with_light:
			light = OmniLight3D.new()
			light.light_color = col
			light.omni_range = light_range
			light.omni_attenuation = 1.3
			light.light_energy = 1.5
			light.shadow_enabled = false
			pivot.add_child(light)
			light.position = Vector3(0, -0.41, 0) * s

	func _cyl(m: Material, pos: Vector3, rt: float, rb: float, h: float, s: float) -> void:
		var c := CylinderMesh.new()
		c.top_radius = rt * s
		c.bottom_radius = rb * s
		c.height = h * s
		c.radial_segments = 8
		c.rings = 1
		_part(c, m, pos * s, Vector3.ZERO, Vector3.ONE, {})

	func _part(mesh: Mesh, m: Material, pos: Vector3, rot: Vector3, scl: Vector3, props: Dictionary) -> void:
		for k in props:
			mesh.set(k, props[k])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos
		mi.rotation = rot
		mi.scale = scl
		pivot.add_child(mi)

	func _process(dt: float) -> void:
		t += dt
		pivot.rotation.z = sin(t * 1.6 + ph) * 0.08 * sway
		pivot.rotation.x = sin(t * 1.05 + ph * 1.7) * 0.05 * sway

## The Hunter's emptied treasure chest: planked, iron-strapped, gold corners and lock plate, a
## domed lid standing open on its hinges, nothing inside but the dark lining. Pale scrapes across
## its front where the net dragged at it. `lid` is the lid's opening (radians; the film creaks it
## in the wind).
class TreasureChest extends Node3D:
	var lid_pivot: Node3D
	var lid := 1.95:
		set(v):
			lid = v
			if lid_pivot:
				lid_pivot.rotation.x = -v
	const W := 1.0
	const D := 0.62
	const H := 0.5

	func build(wood: Material, wood2: Material, iron: Material, gold: Material, dark: Material, scrape: Material) -> void:
		# the body: planks on each face over a dark inside
		_b(Vector3(0, 0.03, 0), Vector3(W, 0.06, D), dark, self)
		for i in 3:
			var y := 0.06 + (i + 0.5) * (H - 0.06) / 3.0
			var m: Material = wood if i % 2 == 0 else wood2
			for sz in [-1.0, 1.0]:
				_b(Vector3(0, y, sz * (D * 0.5 - 0.025)), Vector3(W, (H - 0.06) / 3.0 - 0.012, 0.05), m, self)
			for sx in [-1.0, 1.0]:
				_b(Vector3(sx * (W * 0.5 - 0.025), y, 0), Vector3(0.05, (H - 0.06) / 3.0 - 0.012, D - 0.1), m, self)
		_b(Vector3(0, 0.08, 0), Vector3(W - 0.1, 0.02, D - 0.1), dark, self)
		# iron straps round the body, gold corners, the lock plate with its hasp hanging open
		for sx in [-0.28, 0.28]:
			_b(Vector3(sx, H * 0.5, D * 0.5 + 0.006), Vector3(0.07, H, 0.012), iron, self)
			_b(Vector3(sx, H * 0.5, -D * 0.5 - 0.006), Vector3(0.07, H, 0.012), iron, self)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_b(Vector3(sx * (W * 0.5 - 0.02), H * 0.5, sz * (D * 0.5 - 0.02)), Vector3(0.07, H + 0.01, 0.07), gold, self)
		_b(Vector3(0, H - 0.1, D * 0.5 + 0.012), Vector3(0.16, 0.16, 0.02), gold, self)
		_b(Vector3(0, H - 0.12, D * 0.5 + 0.024), Vector3(0.025, 0.05, 0.01), dark, self)
		_b(Vector3(0, H - 0.2, D * 0.5 + 0.03), Vector3(0.06, 0.12, 0.012), gold, self, Vector3(0.25, 0, 0))
		# the net's pale scrapes across the front and the top edge
		for k in 5:
			var x := -0.38 + k * 0.17
			_b(Vector3(x, 0.24 + (k % 2) * 0.06, D * 0.5 + 0.03), Vector3(0.24, 0.012, 0.004), scrape, self, Vector3(0, 0, 0.55 + 0.1 * (k % 3)))
		# the domed lid on its hinges at the back, half a barrel of planks
		lid_pivot = Node3D.new()
		add_child(lid_pivot)
		lid_pivot.position = Vector3(0, H, -D * 0.5)
		var n := 6
		var r := D * 0.5
		for i in n:
			var a0 := PI * float(i) / n
			var a1 := PI * float(i + 1) / n
			var am := (a0 + a1) * 0.5
			var c := Vector3(0, sin(am) * r * 0.62, D * 0.5 - cos(am) * r)
			var m: Material = wood if i % 2 == 0 else wood2
			_b(c, Vector3(W, 0.04, 2.0 * r * sin((a1 - a0) * 0.5) + 0.01), m, lid_pivot, Vector3(-am + PI * 0.5, 0, 0))
		for sx in [-1.0, 1.0]:
			_b(Vector3(sx * (W * 0.5 - 0.01), r * 0.28, D * 0.5), Vector3(0.03, r * 0.6, D - 0.02), wood2, lid_pivot)
		for sx in [-0.28, 0.28]:
			_b(Vector3(sx, r * 0.66, D * 0.5), Vector3(0.075, 0.02, D * 0.75), iron, lid_pivot)
		lid = lid

	func _b(pos: Vector3, size: Vector3, m: Material, parent: Node3D, rot := Vector3.ZERO) -> void:
		var bm := BoxMesh.new()
		bm.size = size
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = m
		mi.position = pos
		mi.rotation = rot
		parent.add_child(mi)

## One gold coin with the Galactic Hunter's star stamped proud on it, lying on the boards; a
## glint the film flashes so it catches the eye.
class StarCoin extends Node3D:
	var glint: MeshInstance3D
	var shine := 0.0:
		set(v):
			shine = v
			if glint:
				glint.visible = v > 0.01
				glint.scale = Vector3.ONE * (0.3 + v)
				(glint.material_override as StandardMaterial3D).albedo_color.a = clampf(v, 0.0, 1.0)

	func build(r: float, star_col: Color) -> void:
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color("#E8B83A")
		gold.metallic = 0.85
		gold.roughness = 0.3
		gold.emission_enabled = true
		gold.emission = Color("#6A4A10")
		gold.emission_energy_multiplier = 0.4
		var rim := CylinderMesh.new()
		rim.top_radius = r
		rim.bottom_radius = r
		rim.height = r * 0.2
		rim.radial_segments = 20
		_mi(rim, gold, Vector3(0, r * 0.1, 0))
		var face := StandardMaterial3D.new()
		face.albedo_color = Color("#B88A20")
		face.metallic = 0.8
		face.roughness = 0.4
		var inner := CylinderMesh.new()
		inner.top_radius = r * 0.8
		inner.bottom_radius = r * 0.8
		inner.height = r * 0.04
		inner.radial_segments = 20
		_mi(inner, face, Vector3(0, r * 0.21, 0))
		var sm := StandardMaterial3D.new()
		sm.albedo_color = star_col
		sm.metallic = 0.6
		sm.roughness = 0.25
		sm.emission_enabled = true
		sm.emission = star_col
		sm.emission_energy_multiplier = 0.8
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mi(_star(r * 0.66, r * 0.28, r * 0.08), sm, Vector3(0, r * 0.23, 0))
		glint = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(r * 5.0, r * 5.0)
		glint.mesh = q
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		gm.albedo_color = Color(1.0, 0.92, 0.6, 0.0)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		gm.albedo_texture = gt
		glint.material_override = gm
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glint.position = Vector3(0, r * 0.4, 0)
		add_child(glint)
		shine = 0.0

	func _mi(mesh: Mesh, m: Material, pos: Vector3) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.position = pos
		add_child(mi)

	## a five-pointed star, `ro` to the tips, `ri` to the notches, `th` thick, lying flat
	static func _star(ro: float, ri: float, th: float) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts: Array[Vector3] = []
		for k in 10:
			var a := PI * 0.5 + TAU * k / 10.0
			var rr := ro if k % 2 == 0 else ri
			pts.append(Vector3(cos(a) * rr, 0, -sin(a) * rr))
		var top := Vector3(0, th, 0)
		for k in 10:
			var a: Vector3 = pts[k]
			var b: Vector3 = pts[(k + 1) % 10]
			# a low faceted pyramid on top, so the points catch the light
			st.set_normal((b - a).cross(top - a).normalized())
			st.add_vertex(a)
			st.add_vertex(top)
			st.add_vertex(b)
		st.generate_normals()
		return st.commit()

## Capt'n Crookhook's tricorn hat floating on the water: a black felt crown, three brims turned
## up, gold braid on their edges, a little white skull and crossbones on the front, a red plume.
## It bobs and rocks on the swell (`at` is where it floats; the film drifts it along).
class TricornHat extends Node3D:
	var at := Vector3.ZERO
	var water_y := -0.6
	var t := 0.0
	var ph := 0.0
	var body: Node3D

	func build(s: float) -> void:
		ph = randf() * TAU
		body = Node3D.new()
		add_child(body)
		var felt := StandardMaterial3D.new()
		felt.albedo_color = Color("#3A2C28")
		felt.roughness = 0.8
		# a cool moonlit rim, so the black felt reads against the night water
		felt.rim_enabled = true
		felt.rim = 0.6
		felt.rim_tint = 0.3
		var braid := StandardMaterial3D.new()
		braid.albedo_color = Color("#E0B040")
		braid.metallic = 0.7
		braid.roughness = 0.35
		braid.emission_enabled = true
		braid.emission = Color("#E0B040")
		braid.emission_energy_multiplier = 0.35
		var bone := StandardMaterial3D.new()
		bone.albedo_color = Color("#EEE8DA")
		bone.roughness = 0.6
		bone.emission_enabled = true
		bone.emission = Color("#EEE8DA")
		bone.emission_energy_multiplier = 0.25
		var plume := StandardMaterial3D.new()
		plume.albedo_color = Color("#C8282E")
		plume.roughness = 0.8
		plume.emission_enabled = true
		plume.emission = Color("#C8282E")
		plume.emission_energy_multiplier = 0.3
		var crown := CylinderMesh.new()
		crown.top_radius = 0.15 * s
		crown.bottom_radius = 0.19 * s
		crown.height = 0.17 * s
		crown.radial_segments = 14
		_mi(crown, felt, Vector3(0, 0.1 * s, 0), Vector3.ZERO, Vector3(1, 1, 0.9))
		var disc := CylinderMesh.new()
		disc.top_radius = 0.27 * s
		disc.bottom_radius = 0.27 * s
		disc.height = 0.02 * s
		disc.radial_segments = 3
		_mi(disc, felt, Vector3(0, 0.02 * s, 0), Vector3(0, PI / 6.0, 0), Vector3.ONE)
		# three brims turned up round the crown, a triangle with a point at the front
		for k in 3:
			var a := PI * 0.5 + TAU * k / 3.0   # brims at the back and both sides: the point (and skull) faces +Z
			var c := Vector3(cos(a), 0, -sin(a)) * 0.2 * s
			var yaw := a - PI * 0.5
			var brim := BoxMesh.new()
			brim.size = Vector3(0.42 * s, 0.16 * s, 0.02 * s)
			var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.3)
			_mib(brim, felt, c + Vector3(0, 0.1 * s, 0), rot)
			var bd := BoxMesh.new()
			bd.size = Vector3(0.43 * s, 0.022 * s, 0.03 * s)
			_mib(bd, braid, c + rot * Vector3(0, 0.08 * s, 0.002) + Vector3(0, 0.1 * s, 0), rot)
		# skull and crossbones on the front point's brims (it faces +Z)
		var sk := SphereMesh.new()
		sk.radius = 0.035 * s
		sk.height = 0.07 * s
		_mi(sk, bone, Vector3(0, 0.15 * s, 0.17 * s), Vector3.ZERO, Vector3(1, 0.9, 0.5))
		for sx in [-1.0, 1.0]:
			var cb := BoxMesh.new()
			cb.size = Vector3(0.11 * s, 0.014 * s, 0.01 * s)
			_mi(cb, bone, Vector3(0, 0.1 * s, 0.175 * s), Vector3(-0.3, 0, sx * 0.7), Vector3.ONE)
		var pl := SphereMesh.new()
		pl.radius = 0.05 * s
		pl.height = 0.1 * s
		_mi(pl, plume, Vector3(-0.1 * s, 0.22 * s, -0.08 * s), Vector3(0.5, 0, 0.9), Vector3(0.6, 3.2, 0.3))

	func _mi(mesh: Mesh, m: Material, pos: Vector3, rot: Vector3, scl: Vector3) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.position = pos
		mi.rotation = rot
		mi.scale = scl
		body.add_child(mi)

	func _mib(mesh: Mesh, m: Material, pos: Vector3, b: Basis) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.transform = Transform3D(b, pos)
		body.add_child(mi)

	func _process(dt: float) -> void:
		t += dt
		position = Vector3(at.x, water_y + 0.02 + sin(t * 1.4 + ph) * 0.035, at.z)
		body.rotation = Vector3(sin(t * 1.1 + ph) * 0.09, rotation.y * 0.0 + sin(t * 0.3) * 0.15, sin(t * 1.3 + ph * 0.6) * 0.08)

## A fish leaping out of the water: a ring of foam spreading on the surface and a crown of
## droplets thrown up and falling back. `go()` plays it once at its position.
class Splash extends Node3D:
	var ring: MeshInstance3D
	var ring_m: StandardMaterial3D
	var drops: Array = []

	func build(s := 1.0) -> void:
		ring_m = StandardMaterial3D.new()
		ring_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_m.albedo_color = Color(0.82, 0.9, 1.0, 0.0)
		var tm := TorusMesh.new()
		tm.inner_radius = 0.8 * s
		tm.outer_radius = 1.0 * s
		tm.rings = 18
		tm.ring_segments = 4
		ring = MeshInstance3D.new()
		ring.mesh = tm
		ring.material_override = ring_m
		ring.scale = Vector3(0.2, 0.05, 0.2)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.75, 0.86, 1.0)
		dm.emission_enabled = true
		dm.emission = Color(0.4, 0.5, 0.8)
		dm.roughness = 0.1
		for k in 9:
			var d := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.035 * s
			sm.height = 0.07 * s
			sm.radial_segments = 6
			sm.rings = 3
			d.mesh = sm
			d.material_override = dm
			d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			d.visible = false
			add_child(d)
			drops.append(d)

	func go(s := 1.0) -> void:
		var tw := create_tween().set_parallel(true)
		ring.scale = Vector3(0.15, 0.05, 0.15) * s
		ring_m.albedo_color.a = 0.75
		tw.tween_property(ring, "scale", Vector3(0.75, 0.05, 0.75) * s, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(ring_m, "albedo_color:a", 0.0, 0.9)
		for k in drops.size():
			var d: MeshInstance3D = drops[k]
			var a := TAU * k / drops.size() + randf_range(-0.2, 0.2)
			var out := Vector3(cos(a), 0, sin(a)) * randf_range(0.25, 0.45) * s
			var up := randf_range(0.35, 0.7) * s
			d.position = Vector3.ZERO
			d.visible = true
			var dt := create_tween()
			dt.tween_method(func(k2: float): d.position = out * k2 + Vector3(0, up * 4.0 * k2 * (1.0 - k2), 0), 0.0, 1.0, 0.55)
			dt.tween_callback(func(): d.visible = false)

## A Bubble Crab's bubble: a thin soapy sphere with a bright rim, wobbling as it drifts; `pop()`
## bursts it into a puff of sparkle.
class Bubble extends Node3D:
	var ball: MeshInstance3D
	var m: StandardMaterial3D
	var t := 0.0
	var r := 0.12
	var popped := false

	func build(radius: float) -> void:
		r = radius
		m = StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.75, 0.92, 1.0, 0.16)
		m.metallic = 0.4
		m.roughness = 0.05
		m.rim_enabled = true
		m.rim = 1.0
		m.rim_tint = 0.2
		m.emission_enabled = true
		m.emission = Color(0.35, 0.55, 0.85)
		m.emission_energy_multiplier = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var sm := SphereMesh.new()
		sm.radius = radius
		sm.height = radius * 2.0
		sm.radial_segments = 16
		sm.rings = 8
		ball = MeshInstance3D.new()
		ball.mesh = sm
		ball.material_override = m
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ball)
		# a little window highlight so it reads as a bubble on a phone
		var hl := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = radius * 0.18
		hs.height = radius * 0.36
		hl.mesh = hs
		var hm := StandardMaterial3D.new()
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.albedo_color = Color(1, 1, 1)
		hl.material_override = hm
		hl.position = Vector3(-0.45, 0.5, 0.55) * radius
		hl.scale = Vector3(1.0, 0.6, 0.4)
		ball.add_child(hl)

	func _process(dt: float) -> void:
		t += dt
		if not popped:
			ball.scale = Vector3(1.0 + sin(t * 9.0) * 0.04, 1.0 - sin(t * 9.0) * 0.04, 1.0 + cos(t * 7.0) * 0.03)

	func pop() -> void:
		if popped:
			return
		popped = true
		var tw := create_tween().set_parallel(true)
		tw.tween_property(ball, "scale", Vector3.ONE * 1.5, 0.08)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.08)
		tw.chain().tween_callback(func(): ball.visible = false)
