## The Bedroom for the Epilogue film ("Morning"): the game's own room (scenes/battle/arenas/bedroom.gd:
## walls, window, string lights, rug, bed, bookshelf, nightstand) the morning after, with:
##   - a sunrise in the window (a painted sky in front of the night glass, behind the window bars:
##     gold at the horizon, peach, then soft blue; the low sun with its glow; a far line of hills
##     and rooftops; thin clouds) and a few birds that fly across it (set_birds),
##   - warm gold light shafts and motes (the arena's own shafts, re-coloured in theme()),
##   - the top of the bookshelf dressed as "the shelf": two books lying flat, the place where the
##     jar stands (JAR_AT),
##   - a small new door in the back wall between the bed and the toy box, hidden until the film
##     shows it (door_show), with light leaking round its edges, under it and through its star
##     window (door_glow), a soft pool on the floor and a few motes drifting out.
## Built with its own id ("bedroom-morning") so the web merge cache never mixes this room with the
## fight arena's or the Chapter 1 film's.
extends "res://scenes/battle/arenas/bedroom.gd"

const SKY_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform vec2 sun_at = vec2(0.66, 0.2);    // uv x across, height up from the bottom (0..1)
uniform float aspect = 1.235;             // the window's width / height
uniform float rise = 1.0;                 // 0 dawn grey .. 1 full sunrise
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float y = 1.0 - UV.y;
	vec3 gold = vec3(1.0, 0.66, 0.34);
	vec3 peach = vec3(1.0, 0.83, 0.66);
	vec3 blue = vec3(0.58, 0.76, 0.96);
	vec3 c = mix(gold, peach, smoothstep(0.08, 0.42, y));
	c = mix(c, blue, smoothstep(0.42, 1.0, y));
	vec2 q = vec2(UV.x * aspect, y);
	vec2 s = vec2(sun_at.x * aspect, sun_at.y);
	float d = distance(q, s);
	// the low sun: a wide warm bloom, a tighter gold glow, soft rays, then the disc (warm, never
	// pure white, so it glows without glaring)
	c += vec3(1.0, 0.7, 0.4) * exp(-d * 3.4) * 0.22;
	c += vec3(1.0, 0.82, 0.5) * exp(-d * 10.0) * 0.35;
	float ang = atan(q.y - s.y, q.x - s.x);
	float rays = 0.5 + 0.5 * sin(ang * 14.0 + 0.6) * sin(ang * 5.0 + 1.9);
	c += vec3(1.0, 0.8, 0.5) * rays * exp(-d * 4.5) * smoothstep(0.08, 0.16, d) * 0.14;
	// the disc on top, brighter than its glow (added, not mixed, so it never reads as a grey coin)
	c += vec3(0.95, 0.78, 0.45) * smoothstep(0.072, 0.06, d);
	// thin clouds, lit gold from below
	float cl = vnoise(vec2(UV.x * 5.0 + 3.1, y * 16.0)) * vnoise(vec2(UV.x * 2.0, y * 5.0 + 7.0));
	float band = smoothstep(0.35, 0.75, y) * (1.0 - smoothstep(0.75, 0.95, y));
	c = mix(c, vec3(1.0, 0.9, 0.82), smoothstep(0.32, 0.5, cl) * band * 0.55);
	// far hills and rooftops along the bottom
	float hill = 0.11 + 0.035 * sin(UV.x * 7.0 + 1.3) + 0.02 * sin(UV.x * 17.0);
	float roofs = 0.0;
	float cx = fract(UV.x * 6.0);
	float house = step(0.2, cx) * step(cx, 0.75) * step(0.5, hash(vec2(floor(UV.x * 6.0), 2.0)));
	roofs = house * (0.17 - abs(cx - 0.475) * 0.25);
	float ground = max(hill, roofs);
	vec3 far = mix(vec3(0.52, 0.42, 0.5), vec3(0.62, 0.5, 0.52), y * 4.0);
	c = mix(c, far, smoothstep(ground + 0.004, ground - 0.004, y));
	c = mix(vec3(0.62, 0.66, 0.78), c, rise);
	ALBEDO = c * 0.9;   // a touch under white, so the morning exposure keeps the colours rich
}
"""

const DOOR_AT := Vector3(-6.0, 0.0, -9.79)   # the bottom middle of the little door, just proud of the skirting (front -9.82)
const DOOR_W := 0.66
const DOOR_H := 1.12                          # to the top of the arch
const MAGIC := Color(0.62, 0.86, 1.0)
const SHELF_AT := Vector3(10.6, 0, -8.6)      # the arena's bookshelf (rotated -0.45 about Y)
const SHELF_RY := -0.45

var sky: MeshInstance3D
var birds: Array = []        # [node, start, end, height wobble, phase, delay]
var bird_root: Node3D
var WIN := Vector3.ZERO      # the window's centre (from _window)
var door: Node3D             # the whole little door, hidden until the film shows it
var door_leaf: Node3D
var door_back: MeshInstance3D   # the light behind the leaf, showing round its edges
var door_halo: MeshInstance3D
var door_strip: MeshInstance3D
var door_star: MeshInstance3D
var door_pool: MeshInstance3D
var door_light: OmniLight3D
var door_motes: CPUParticles3D
var _halo_m: StandardMaterial3D
var _strip_m: StandardMaterial3D
var _pool_m: StandardMaterial3D
var JAR_AT := Vector3.ZERO   # where the jar stands on the shelf (world)
var SHELF_F := Vector3.ZERO  # the way the shelf faces (world, flat)

func _init(_arena_id := "") -> void:
	super("bedroom-morning")

func theme() -> Dictionary:
	var t: Dictionary = super()
	var sh: Dictionary = t.shafts.duplicate()
	sh.col = Color(1.0, 0.8, 0.52)
	sh.alpha = 0.16
	sh.count = 7
	t.shafts = sh
	t.amb = Color("#C8A890")
	t.amb_e = 0.55
	t.fog = Color(0.42, 0.34, 0.3)
	t.motes = [{"amount": 70, "col": Color(1.0, 0.88, 0.62), "energy": 1.8, "size": 0.03, "box": Vector3(9, 3.0, 5), "pos": Vector3(1.0, 2.8, -4.0), "turb_max": 0.04}]
	return t

func _window(at: Vector3) -> void:
	super(at)
	WIN = at
	# the sunrise, in front of the night glass and its moon, behind the bars (bars face at +0.2)
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SKY_SHADER
	m.shader = sh
	sky = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(4.2, 3.4)
	sky.mesh = q
	sky.material_override = m
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.set_meta("keep", true)
	add_child(sky)
	sky.position = at + Vector3(0, 0, 0.16)
	# birds: little dark silhouettes, wings beating, crossing the panes
	bird_root = Node3D.new()
	bird_root.name = "birds"
	add_child(bird_root)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = Color(0.22, 0.17, 0.2)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var paths := [
		[Vector2(-2.0, 0.55), Vector2(2.0, 0.95), 0.10, 0.0, 0.0],
		[Vector2(-2.0, 0.75), Vector2(2.0, 1.15), 0.08, 1.7, 0.06],
		[Vector2(-2.0, 0.35), Vector2(2.0, 0.7), 0.12, 3.1, 0.14],
		[Vector2(2.0, 1.2), Vector2(-2.0, 0.9), 0.07, 0.9, 0.45],
	]
	for pth in paths:
		var b := Node3D.new()
		bird_root.add_child(b)
		var s: float = 0.11 if pth[0].x < 0.0 else 0.08
		for side: float in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var wm := PrismMesh.new()
			wm.size = Vector3(s, s * 0.22, 0.004)
			w.mesh = wm
			w.material_override = bm
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var hinge := Node3D.new()
			hinge.name = "L" if side < 0.0 else "R"
			b.add_child(hinge)
			hinge.add_child(w)
			w.position = Vector3(side * s * 0.5, 0, 0)
			w.rotation.z = side * 0.25
		birds.append([b, pth[0], pth[1], pth[2], pth[3], pth[4]])
		b.visible = false

## The sun climbing over the far hills, k 0..1 (just peeking .. clear of the hills)
func set_sun(k: float) -> void:
	if sky and sky.material_override is ShaderMaterial:
		(sky.material_override as ShaderMaterial).set_shader_parameter("sun_at", Vector2(0.66, lerpf(0.12, 0.22, k)))

## The birds across the window, k 0..1 (each starts a little after the one before)
func set_birds(k: float) -> void:
	for bd in birds:
		var b: Node3D = bd[0]
		var u := clampf((k - float(bd[5])) / 0.55, 0.0, 1.0)
		b.visible = u > 0.0 and u < 1.0
		var a: Vector2 = bd[1]
		var e: Vector2 = bd[2]
		var pt := a.lerp(e, u)
		pt.y += sin(u * 9.0 + float(bd[4])) * float(bd[3])
		b.position = WIN + Vector3(pt.x, pt.y - 0.2, 0.18)
		var flap := sin(k * 90.0 + float(bd[4]) * 3.0) * 0.6
		(b.get_node("L") as Node3D).rotation.z = flap
		(b.get_node("R") as Node3D).rotation.z = -flap

func dress() -> void:
	super()
	_shelf_top()
	_little_door()

# ------------------------------------------------------------------ the shelf

func _shelf_top() -> void:
	var b := Basis(Vector3.UP, SHELF_RY)
	SHELF_F = b * Vector3(0, 0, 1)
	var top := 5.67
	var c1 := Color("#2F7DE1")
	var c2 := Color("#E8443A")
	box(SHELF_AT + b * Vector3(-1.05, top + 0.06, 0.12), Vector3(0.95, 0.12, 0.68), mat(c1.darkened(0.15), c1, top, top + 0.2, 0.7), Vector3(0, SHELF_RY + 0.08, 0), 0.03)
	box(SHELF_AT + b * Vector3(-1.08, top + 0.17, 0.13), Vector3(0.78, 0.1, 0.56), mat(c2.darkened(0.15), c2, top, top + 0.3, 0.7), Vector3(0, SHELF_RY - 0.12, 0), 0.03)
	# page edges on the books' long sides
	box(SHELF_AT + b * Vector3(-1.05, top + 0.06, 0.465), Vector3(0.88, 0.09, 0.01), mat(Color("#F4ECDC")), Vector3(0, SHELF_RY + 0.08, 0), 0.0)
	JAR_AT = SHELF_AT + b * Vector3(-1.08, top + 0.22, 0.13)
	# a little toy rocket standing at the other end of the shelf top, for company
	var red := mat(Color("#E8443A"), Color("#FF6A5A"), top, top + 0.7, 0.5)
	var cream := mat(Color("#F4ECDC"))
	var rk := SHELF_AT + b * Vector3(0.95, top, 0.05)
	cyl(rk + Vector3(0, 0.28, 0), 0.1, 0.12, 0.4, cream, 14)
	cyl(rk + Vector3(0, 0.6, 0), 0.0, 0.1, 0.24, red, 14)
	for k in 3:
		var a := TAU * k / 3.0
		box(rk + Vector3(cos(a) * 0.13, 0.13, sin(a) * 0.13), Vector3(0.05, 0.22, 0.12), red, Vector3(0, -a, 0), 0.01)
	ball(rk + Vector3(0, 0.36, 0) + b * Vector3(0, 0, 0.11), 0.045, mat(Color("#2F7DE1")), Vector3(1, 1, 0.5), 10)

# ------------------------------------------------------------------ the little new door

func _little_door() -> void:
	door = Node3D.new()
	door.name = "little_door"
	add_child(door)
	door.position = DOOR_AT
	door.visible = false
	var wood := mat(Color("#8A5A36"), Color("#B07A4E"), 0, 1.2, 0.6)
	var dark := mat(Color("#5A3A24"), Color("#6E4A30"), 0, 1.2, 0.7)
	var frame := mat(Color("#E8D8B4"), Color("#FFF2D8"), 0, 1.3, 0.5)
	var gold := mat(Color("#C8963A"), Color("#F0C468"), 0, 1.3, 0.3)
	var r := DOOR_W * 0.5
	var leg := DOOR_H - r
	var made: Array = []
	# the frame: two jambs and an arch of short bevelled pieces, a step at the bottom
	for sx: float in [-1.0, 1.0]:
		made.append(box(Vector3(sx * (r + 0.06), leg * 0.5, -0.04), Vector3(0.1, leg, 0.28), frame, Vector3.ZERO, 0.02))
	for i in 9:
		var a0 := PI * i / 9.0
		var a1 := PI * (i + 1) / 9.0
		var am := (a0 + a1) * 0.5
		var rr := r + 0.06
		made.append(box(Vector3(cos(am) * rr, leg + sin(am) * rr, -0.04), Vector3(0.1, rr * (a1 - a0) + 0.02, 0.28), frame, Vector3(0, 0, am), 0.02))
	made.append(box(Vector3(0, 0.025, 0.09), Vector3(DOOR_W + 0.3, 0.05, 0.16), frame, Vector3.ZERO, 0.015))
	# the glow behind the leaf: an arch a little bigger than the leaf, so a bright line of light
	# leaks all round its edges (unshaded; door_glow drives it with the strip under the door)
	_strip_m = StandardMaterial3D.new()
	_strip_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_strip_m.albedo_color = Color(MAGIC.r * 2.0, MAGIC.g * 2.0, MAGIC.b * 2.0)
	door_back = MeshInstance3D.new()
	door_back.mesh = _arch_mesh(r + 0.012, leg - 0.05, 0.01)
	door_back.material_override = _strip_m
	door_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(door_back)
	door_back.position = Vector3(0, 0.05, 0.0)
	# the leaf, on its own pivot (hinged on the left) so it could swing: one arched slab, inset from
	# the frame so the light shows round it; planks, iron straps and a knob
	var li := r - 0.016
	door_leaf = Node3D.new()
	door.add_child(door_leaf)
	door_leaf.position = Vector3(-r, 0, 0.04)
	var slab := MeshInstance3D.new()
	slab.mesh = _arch_mesh(li, leg - 0.05, 0.05)
	slab.material_override = wood
	door_leaf.add_child(slab)
	slab.position = Vector3(r, 0.05, 0)
	var lf: Array = []
	# plank grooves, up to just under the arch's curve
	for k in [-1, 1]:
		var gx: float = k * li * 0.34
		var top_y: float = leg + sqrt(maxf(0.0, li * li - gx * gx)) - 0.035
		lf.append(box(Vector3(r + gx, (0.08 + top_y) * 0.5, 0.027), Vector3(0.012, top_y - 0.08, 0.006), dark, Vector3.ZERO, 0.0))
	for hy in [0.24, leg - 0.1]:
		lf.append(box(Vector3(0.11, hy, 0.03), Vector3(0.18, 0.05, 0.012), dark, Vector3.ZERO, 0.005))
	lf.append(ball(Vector3(DOOR_W - 0.12, leg * 0.48, 0.05), 0.035, gold, Vector3.ONE, 10))
	for n in lf:
		_into(n, door_leaf)
	for n in made:
		_into(n, door)
	# the star window, glowing from behind
	door_star = MeshInstance3D.new()
	door_star.mesh = _star_mesh(0.09, 0.04)
	door_star.material_override = _strip_m
	door_leaf.add_child(door_star)
	door_star.position = Vector3(r, leg + 0.06, 0.029)
	# light under the door
	door_strip = MeshInstance3D.new()
	var sq := BoxMesh.new()
	sq.size = Vector3(DOOR_W - 0.04, 0.018, 0.02)
	door_strip.mesh = sq
	door_strip.material_override = _strip_m
	door.add_child(door_strip)
	door_strip.position = Vector3(0, 0.055, 0.075)
	# the glow leaking round the edges (an additive halo behind the leaf, bigger than it)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 64
	gt.height = 64
	_halo_m = StandardMaterial3D.new()
	_halo_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo_m.albedo_texture = gt
	_halo_m.albedo_color = Color(MAGIC, 0.0)
	door_halo = MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(DOOR_W * 2.4, DOOR_H * 1.9)
	door_halo.mesh = hq
	door_halo.material_override = _halo_m
	door_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(door_halo)
	door_halo.position = Vector3(0, DOOR_H * 0.5, 0.012)
	# a soft pool of that light on the floor in front
	_pool_m = _halo_m.duplicate() as StandardMaterial3D
	door_pool = MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(1.6, 1.1)
	door_pool.mesh = pq
	door_pool.material_override = _pool_m
	door_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(door_pool)
	door_pool.rotation.x = -PI * 0.5
	door_pool.position = Vector3(0, 0.012, 0.6)
	door_light = OmniLight3D.new()
	door_light.light_color = MAGIC
	door_light.light_energy = 0.0
	door_light.omni_range = 1.8
	door_light.omni_attenuation = 1.3
	door_light.shadow_enabled = false
	door.add_child(door_light)
	door_light.position = Vector3(0, 0.55, 0.35)
	door_motes = CPUParticles3D.new()
	door_motes.amount = 18
	door_motes.lifetime = 2.2
	door_motes.emitting = false
	door_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	door_motes.emission_box_extents = Vector3(r, 0.02, 0.05)
	door_motes.direction = Vector3(0, 1, 1)
	door_motes.spread = 35.0
	door_motes.initial_velocity_min = 0.08
	door_motes.initial_velocity_max = 0.2
	door_motes.gravity = Vector3(0, 0.04, 0)
	var mq := QuadMesh.new()
	mq.size = Vector2(0.025, 0.025)
	var mm := _halo_m.duplicate() as StandardMaterial3D
	mm.albedo_color = Color(MAGIC.r * 1.6, MAGIC.g * 1.6, MAGIC.b * 1.6, 1.0)
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mq.material = mm
	door_motes.mesh = mq
	door.add_child(door_motes)
	door_motes.position = Vector3(0, 0.08, 0.12)
	door_glow(0.0)

## move a piece the kit made on the arena under `parent`, keeping its transform as local to
## `parent` (the door's pieces are laid out in the door's own space; it also keeps them out of
## the web merge, which only bakes the arena's direct children)
func _into(n: Node3D, parent: Node3D) -> void:
	var xf: Transform3D = n.transform
	remove_child(n)
	parent.add_child(n)
	n.transform = xf

## An arched slab (door space: x across, y up from 0, z out): straight sides `leg` high under a
## half-circle of radius `hw`, `depth` thick, centred on z 0; smooth-ish curve (20 segments)
func _arch_mesh(hw: float, leg: float, depth: float) -> ArrayMesh:
	var outline := PackedVector2Array()
	outline.append(Vector2(hw, 0.0))
	for i in 21:
		var a := PI * i / 20.0
		outline.append(Vector2(cos(a) * hw, leg + sin(a) * hw))
	outline.append(Vector2(-hw, 0.0))
	var zf := depth * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector2(0.0, leg * 0.5)
	var n := outline.size()
	for i in n:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % n]
		# front and back faces (a fan from inside the arch; the outline is convex)
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(Vector3(c.x, c.y, zf))
		st.add_vertex(Vector3(a.x, a.y, zf))
		st.add_vertex(Vector3(b.x, b.y, zf))
		st.set_normal(Vector3(0, 0, -1))
		st.add_vertex(Vector3(c.x, c.y, -zf))
		st.add_vertex(Vector3(b.x, b.y, -zf))
		st.add_vertex(Vector3(a.x, a.y, -zf))
		# the edge
		var e := (b - a)
		var nn := Vector3(e.y, -e.x, 0).normalized()
		st.set_normal(nn)
		st.add_vertex(Vector3(a.x, a.y, zf))
		st.add_vertex(Vector3(a.x, a.y, -zf))
		st.add_vertex(Vector3(b.x, b.y, zf))
		st.add_vertex(Vector3(b.x, b.y, zf))
		st.add_vertex(Vector3(a.x, a.y, -zf))
		st.add_vertex(Vector3(b.x, b.y, -zf))
	return st.commit()

func _star_mesh(ro: float, ri: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, 1))
	for i in 10:
		var a0 := PI * 0.5 + TAU * i / 10.0
		var a1 := PI * 0.5 + TAU * (i + 1) / 10.0
		var r0 := ro if i % 2 == 0 else ri
		var r1 := ri if i % 2 == 0 else ro
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(cos(a1) * r1, sin(a1) * r1, 0))
		st.add_vertex(Vector3(cos(a0) * r0, sin(a0) * r0, 0))
	return st.commit()

## The door appears (k 0..1: hidden .. there): it grows out of the wall a little
func door_show(k: float) -> void:
	door.visible = k > 0.01
	door.scale = Vector3(lerpf(0.86, 1.0, k), lerpf(0.86, 1.0, k), 1.0)

## The light behind the door, 0 (dark) .. 1 (glowing) .. higher for a pulse
func door_glow(k: float) -> void:
	var g := maxf(0.0, k)
	_halo_m.albedo_color = Color(MAGIC, clampf(0.8 * g, 0.0, 1.0))
	_pool_m.albedo_color = Color(MAGIC, clampf(0.35 * g, 0.0, 0.6))
	_strip_m.albedo_color = Color(MAGIC.r * (0.4 + 1.8 * g), MAGIC.g * (0.4 + 1.8 * g), MAGIC.b * (0.4 + 1.8 * g))
	door_light.light_energy = 1.4 * g
	door_motes.emitting = g > 0.3

## the door's face, for cameras (world)
func door_mid() -> Vector3:
	return DOOR_AT + Vector3(0, DOOR_H * 0.5, 0.05)
