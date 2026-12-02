## The Haunted Forest for the Chapter 5 film ("The Haunted Forest", locked script scene ch5): the
## game's own Haunted Forest arena (scenes/battle/arenas/haunted_forest.gd: the huge dead oak with
## the glowing carved face, the gnarled side trees, lamp posts, mushroom clusters, the far pine
## rows under a blue moon), built with its own id ("haunted-forest-film") so the web merge cache
## never mixes it into the fight arena's.
##
## What the film adds, all kept out of the merge so a shot can show or move it:
##   - two NETS hanging from the oak's limbs on short ropes (a closed bag of the Hunter's teal
##     net, two Props.Net domes with fewer, thinner, softer cords so the toy inside reads through
##     them), one off the left limb and one off the low right limb. The rope
##     ties onto the limb the arena itself grew (the limbs are caught as the oak is built), so a
##     net always hangs from wood. A toy stands inside each (the style puts it there:
##     net_inside(i)); swing and wriggle them with set_swing() and wobble().
##   - the FAR VIEW, hidden until shot 4's crane clears the treetops: a dark mountain with a
##     zigzag path of little warm lanterns climbing it into a heap of storm clouds (lightning from
##     Props.Storm), a dark bridge arcing off the top lined with big dead star-lights
##     (Props.BridgeLamps, all out, cold grey), and far off at its end the purple rip into the
##     Gloom (CineWorlds.ShadowRift) in a wide violet glow.
##     far_view(true) shows it and opens the fog out so it reads; far_view(false) puts it back.
## Everything else is laid out exactly as in the fight arena: the arena's random numbers run
## untouched (the film's pieces use their own).
extends "res://scenes/battle/arenas/haunted_forest.gd"

const Props := preload("res://cine/cine_props.gd")
const Worlds := preload("res://cine/cine_worlds.gd")

## where the crane in shot 4 ends (the far view is laid out to read from here)
const FAR_CAM := Vector3(0.5, 14.5, -4.0)
const MOUNT_AT := Vector3(-6.0, 0.0, -55.0)
const MOUNT_H := 27.0
const RIFT_AT := Vector3(30.0, 30.0, -85.0)
const RIFT_R := 6.5
## where the moon goes while the far view shows: up and left, clear of the peak and the bridge
## (the arena's own moon sat right between them and read as a second glowing thing to follow)
const FAR_MOON := Vector3(-0.47, 0.342, -0.814)
const NET_R := 0.58
const LAMP_S := 22.0       # the bridge's star-lights, scaled up to read from the forest
## the net's cord, opened up so the toy inside reads through it on a phone (Props.Net's own
## cord is a dense, bright 26 x 9 mesh made for throwing over toys on the floor; a bag up a tree
## seen from below needs fewer, thinner, dimmer cords and a slim rim)
const CORD_CELLS := Vector2(18.0, 6.0)
const CORD_W := 0.045
const CORD_E := 0.95

## the storm's cloud puffs round the peak: [offset from the peak, radius]
const CLOUDS := [[Vector3(-7.0, -1.5, 2.0), 3.2], [Vector3(-3.5, 0.5, 3.0), 3.8], [Vector3(0.5, 1.5, 3.5), 4.2],
	[Vector3(4.5, 0.0, 2.5), 3.6], [Vector3(8.0, -1.0, 1.0), 3.0], [Vector3(-10.0, 1.5, -1.0), 3.4],
	[Vector3(11.0, 1.0, -2.0), 3.2], [Vector3(-5.0, 4.0, 0.0), 4.0], [Vector3(2.0, 5.0, -1.0), 4.6],
	[Vector3(7.5, 4.0, -2.0), 3.6], [Vector3(-1.5, 7.5, -3.0), 4.2], [Vector3(-9.0, 5.5, -3.0), 3.2],
	[Vector3(10.5, 5.5, -4.0), 3.0], [Vector3(-4.0, -3.5, 4.0), 2.4], [Vector3(3.0, -3.0, 4.5), 2.6],
	[Vector3(0.0, -4.5, 3.0), 2.0], [Vector3(6.5, -3.5, 3.0), 2.2], [Vector3(-7.5, -4.0, 2.5), 2.0]]
## Props.halo's glow with the fog off (cine/shaders/halo.gdshader, plus fog_disabled)
const GLOW_NOFOG := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.35);
uniform float energy = 1.0;
uniform float rays = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, length(MODEL_MATRIX[2].xyz), 0), vec4(0, 0, 0, 1));
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = color * energy * pow(max(0.0, 1.0 - r), 2.2);
}
"""

var limbs: Array = []      # the oak's five big limbs (world points), caught as the arena grows them
var nets: Array = []       # [{pivot, bag, up, dn, r}]: index 0 the left limb, 1 the low right limb
var far: Node3D            # the far view (shot 4)
var storm                  # Props.Storm over the mountain
var rift                   # CineWorlds.ShadowRift
var star_lamps             # Props.BridgeLamps along the bridge (all out)
var rift_glow: MeshInstance3D   # the violet glow round the rip (reads at 70 m)
var peak := Vector3.ZERO   # the mountain's top (the bridge starts here)
var _in_oak := false
var _fr := RandomNumberGenerator.new()

## Same night; a little more firefly life near the team (the oak's glow stays the light source).
func theme() -> Dictionary:
	var t := super.theme()
	var m: Array = t["motes"].duplicate(true)
	m.append({"amount": 30, "col": Color(1.0, 0.86, 0.45), "energy": 4.5, "size": 0.05, "box": Vector3(6, 2.4, 5), "pos": Vector3(0.4, 2.6, -6.5)})
	t["motes"] = m
	return t

func _oak(at: Vector3) -> void:
	_in_oak = true
	super._oak(at)
	_in_oak = false

## The arena's own limb builder, unchanged; the oak's five big limbs (8 steps, 7 sides: the
## twigs and buttress roots it grows are thinner and shorter) are kept so the nets hang from them.
func _branch(acc: Dictionary, from: Vector3, dir: Vector3, ln: float, r0: float, r1: float, sides := 7, wander := 0.35, steps := 7) -> PackedVector3Array:
	var pts := super._branch(acc, from, dir, ln, r0, r1, sides, wander, steps)
	if _in_oak and steps == 8 and sides == 7:
		limbs.append(pts)
	return pts

func dress() -> void:
	super.dress()
	_fr.seed = 5150
	_nets()
	_far_view()

# ------------------------------------------------------------------ the nets

func _limb_pt(li: int, k: int, fallback: Vector3) -> Vector3:
	if li < limbs.size():
		var pts: PackedVector3Array = limbs[li]
		if pts.size() > 0:
			return pts[mini(k, pts.size() - 1)]
	return fallback

func _nets() -> void:
	var rope_m := mat(Color("#2A2E38"), Color("#5A6270"), 0, 8, 0.8)
	# [limb, point along it, its radius there (the oak's limbs taper from r0 to 0.06), fallback]
	var ties := [[0, 5, lerpf(0.36, 0.06, 5.0 / 8.0), Vector3(-1.3, 5.9, -10.2)], [4, 6, lerpf(0.26, 0.06, 6.0 / 8.0), Vector3(2.6, 4.5, -10.8)]]
	var drops := [1.25, 1.0]
	for i in 2:
		var T_: Array = ties[i]
		var spot := _limb_pt(T_[0], T_[1], T_[3])
		var lr: float = T_[2]
		_wraps(spot, _limb_dir(T_[0], T_[1]), lr, rope_m)
		var pivot := Node3D.new()
		pivot.set_meta("keep", true)
		pivot.name = "net_%d" % i
		pivot.position = spot - Vector3(0, lr * 0.8, 0)   # the rope hangs off the limb's underside
		add_child(pivot)
		var drop: float = drops[i]
		var bag := Node3D.new()
		bag.position = Vector3(0, -drop - NET_R * 0.75, 0)
		pivot.add_child(bag)
		var up = Props.Net.new()
		up.build(NET_R)
		bag.add_child(up)
		var dn = Props.Net.new()
		dn.build(NET_R)
		dn.rotation.x = PI          # the bottom of the bag, gathered to a knot underneath
		dn.rim.visible = false
		bag.add_child(dn)
		_open_cord(up)
		_open_cord(dn)
		# the rope from the limb down to the bag's knot, and a few wraps round the limb
		var rope := MeshInstance3D.new()
		var rc := CylinderMesh.new()
		rc.top_radius = 0.024
		rc.bottom_radius = 0.024
		rc.height = drop
		rc.radial_segments = 6
		rc.rings = 1
		rope.mesh = rc
		rope.material_override = rope_m
		rope.position = Vector3(0, -drop * 0.5, 0)
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(rope)
		nets.append({"pivot": pivot, "bag": bag, "up": up, "dn": dn, "r": NET_R})

## fewer, thinner, softer cords and a slim rim (see CORD_CELLS)
func _open_cord(n) -> void:
	var m: ShaderMaterial = n.dome.material_override
	m.set_shader_parameter("cells", CORD_CELLS)
	m.set_shader_parameter("width", CORD_W)
	m.set_shader_parameter("energy", CORD_E)
	m.set_shader_parameter("cord", Color(0.22, 0.78, 0.72))
	var tm := TorusMesh.new()
	tm.inner_radius = NET_R - 0.022
	tm.outer_radius = NET_R + 0.022
	tm.rings = 32
	tm.ring_segments = 6
	n.rim.mesh = tm
	var knot: Node = n.get_node_or_null("knot")
	if knot:
		(knot as Node3D).scale = Vector3.ONE * 0.6

## the limb's direction at point k (along its length)
func _limb_dir(li: int, k: int) -> Vector3:
	if li < limbs.size():
		var pts: PackedVector3Array = limbs[li]
		if pts.size() > 2:
			var a := pts[clampi(k - 1, 0, pts.size() - 1)]
			var b := pts[clampi(k + 1, 0, pts.size() - 1)]
			if a.distance_to(b) > 0.01:
				return (b - a).normalized()
	return Vector3.RIGHT

## three turns of rope round the limb where a net is tied (they stay put while the net swings)
func _wraps(at: Vector3, dir: Vector3, lr: float, m: Material) -> void:
	var holder := Node3D.new()
	holder.set_meta("keep", true)
	holder.position = at
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	holder.basis = Basis(side, dir, side.cross(dir).normalized()).orthonormalized()
	add_child(holder)
	for k in 3:
		var wrap := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = lr + 0.005
		tm.outer_radius = lr + 0.05
		tm.rings = 16
		tm.ring_segments = 6
		wrap.mesh = tm
		wrap.material_override = m
		wrap.position = Vector3(0, (k - 1) * 0.065, 0)   # along the limb (the torus's axis is the limb)
		wrap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(wrap)

## the middle of net `i` (world)
func net_center(i: int) -> Vector3:
	var n: Dictionary = nets[i]
	return (n.bag as Node3D).global_position

## where a toy's feet go inside net `i` (world): low in the bag, so it sits curled up in it
func net_inside(i: int) -> Vector3:
	var n: Dictionary = nets[i]
	return (n.bag as Node3D).global_transform * Vector3(0, -NET_R * 0.62, 0)

## the point where net `i`'s rope ties onto its limb (world)
func net_top(i: int) -> Vector3:
	return (nets[i].pivot as Node3D).global_position

## swing net `i` on its rope: `a` radians (a little sideways and a little toward the camera)
func set_swing(i: int, a: float) -> void:
	(nets[i].pivot as Node3D).rotation = Vector3(a * 0.45, 0.0, a)

## the toy inside struggling: the mesh bulges and twists (0 still .. 1 hard)
func wobble(i: int, w: float) -> void:
	nets[i].up.wobble = w
	nets[i].dn.wobble = w

func show_net(i: int, on: bool) -> void:
	(nets[i].pivot as Node3D).visible = on

# ------------------------------------------------------------------ the far view (shot 4)

func _far_view() -> void:
	far = Node3D.new()
	far.name = "far_view"
	far.set_meta("keep", true)
	far.visible = false
	add_child(far)
	# the mountain: a big lumpy cone, moonlit along its top, with a smaller peak behind it
	var rock_m := mat(Color("#0E0E1E"), Color("#4A5492"), 2.0, MOUNT_H, 0.95)
	_mount(MOUNT_AT, 1.2, 21.0, MOUNT_H, rock_m, 2)
	_mount(MOUNT_AT + Vector3(-12.0, 0.0, -7.0), 0.8, 13.0, 17.0, rock_m, 5)
	_mount(MOUNT_AT + Vector3(9.0, 0.0, -4.0), 0.6, 10.0, 11.0, rock_m, 7)
	peak = MOUNT_AT + Vector3(0, MOUNT_H - 0.6, 0)
	# the path: little warm lanterns zigzagging up the face that looks toward the forest
	var lamp_m := glowmat(Color(1.0, 0.72, 0.32), 5.0)
	var face_az := atan2(FAR_CAM.x - MOUNT_AT.x, FAR_CAM.z - MOUNT_AT.z)
	var legs := [[7.0, 11.5, -0.55, 0.45], [11.5, 15.5, 0.45, -0.4], [15.5, 20.0, -0.4, 0.3], [20.0, 25.0, 0.3, -0.05]]
	for L in legs:
		for k in 6:
			var u := float(k) / 6.0
			var y: float = lerpf(L[0], L[1], u)
			var az: float = face_az + lerpf(L[2], L[3], u)
			var r := lerpf(21.0, 1.2, y / MOUNT_H) + 0.35
			_far_part(_sphere(0.3, 8), lamp_m, MOUNT_AT + Vector3(sin(az) * r, y, cos(az) * r))
	# storm clouds round the top: a slow dark swirl with lightning (Props.Storm), and heavy cloud
	# banks that hide the very top of the path
	storm = Props.Storm.new()
	far.add_child(storm)
	storm.build(10.0)
	storm.position = peak + Vector3(0, 6.0, 0)
	storm.grow = 1.0
	# (its flat swirl disc read as a dark saucer from the forest: the cloud mass below does the
	# storm's look, the Storm itself only throws the lightning and its flash)
	storm.disc.visible = false
	# the storm clouds: one heaped mass of lumpy puffs swallowing the peak (the lantern path climbs
	# into it, the bridge leaves out of it), dark underneath and moonlit along the tops. Merged
	# into one mesh: one draw call.
	var st := SurfaceTool.new()
	for k in CLOUDS.size():
		var c: Array = CLOUDS[k]
		var r: float = c[1]
		var xf := Transform3D(Basis(Vector3.UP, _fr.randf() * TAU).scaled(Vector3(r * 1.25, r * 0.72, r)), c[0] as Vector3)
		st.append_from(lumpy(_sphere(1.0, 14), 0.3, 1.7, k % 6), 0, xf)
	var clouds := MeshInstance3D.new()
	clouds.mesh = st.commit()
	clouds.material_override = mat(Color("#141026"), Color("#8A82C8"), peak.y - 3.0, peak.y + 9.0, 1.0)
	clouds.position = peak
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.add_child(clouds)
	# the bridge: a dark arc of rock and old iron off the top, toward the rip
	var start := peak + Vector3(1.0, 0.4, -0.5)
	var end := RIFT_AT + Vector3(-RIFT_R * 0.55, -RIFT_R * 0.35, 1.0)
	var pts := []
	var radii := []
	var lamp_pts := []
	for k in 15:
		var u := float(k) / 14.0
		var q := start.lerp(end, u)
		q.y += 9.0 * 4.0 * u * (1.0 - u)
		pts.append(q - start)
		radii.append(lerpf(1.6, 1.0, u))
		if k > 0 and k < 14:
			lamp_pts.append(q + Vector3(0, 2.8, 0))
	# dark stone, its top edge catching the rip's violet so the arc reads against the night sky
	var bridge_m := mat(Color("#1A1428"), Color("#6A5A9A"), start.y, start.y + 6.5, 0.8)
	var b := MeshInstance3D.new()
	b.mesh = _tube(PackedVector3Array(pts), PackedFloat32Array(radii), 8)
	b.material_override = bridge_m
	b.position = start
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.add_child(b)
	# dead star-lights along it: big enough to read as stars from the forest, every one out
	# (cold, pale grey-blue: a lamp that should be shining and isn't)
	var lamps_holder := Node3D.new()
	lamps_holder.scale = Vector3.ONE * LAMP_S
	far.add_child(lamps_holder)
	var local_pts := []
	for q: Vector3 in lamp_pts:
		local_pts.append(q / LAMP_S)
	star_lamps = Props.BridgeLamps.new()
	lamps_holder.add_child(star_lamps)
	star_lamps.build(local_pts)
	star_lamps.all_lit(false)
	var dead_m := mat(Color("#6A7090"), Color("#AAB2D4"), 0.0, 1.0, 0.6, Color("#7A84B0"), 0.6)
	for bulb: MeshInstance3D in star_lamps.bulbs:
		bulb.material_override = dead_m
	# the rip into the Gloom, turned to face the forest
	rift = Worlds.ShadowRift.new()
	far.add_child(rift)
	rift.build(RIFT_R)
	rift.position = RIFT_AT
	rift.basis = Basis.looking_at(RIFT_AT - FAR_CAM, Vector3.UP)
	rift.open = 1.0
	rift.light.omni_range = RIFT_R * 3.0
	# a wide violet glow round it, so from 70 m it reads as a tear glowing in the sky and not a
	# dark ball
	# (Props.halo takes the depth fog, which this far out paints its whole quad as a pale square;
	# this one is the same glow with the fog off)
	rift_glow = Props.halo(far, RIFT_AT + (FAR_CAM - RIFT_AT).normalized() * 1.5, RIFT_R * 5.0, Color(0.62, 0.3, 1.0), 0.75)
	var gsh := Shader.new()
	gsh.code = GLOW_NOFOG
	(rift_glow.material_override as ShaderMaterial).shader = gsh

func _mount(at: Vector3, rt: float, rb: float, h: float, m: Material, variant: int) -> void:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = 28
	c.rings = 12
	var mi := _far_part(lumpy(c, h * 0.06, 0.09, variant), m, at + Vector3(0, h * 0.5 - 1.0, 0))
	mi.rotation.y = _fr.randf() * TAU

func _far_part(mesh: Mesh, m: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.add_child(mi)
	return mi

## Show or hide the far view. On, the depth fog opens out (it starts thickening at 20 m and is
## full at 150 m, a little lighter) so the mountain, the bridge and the rip read at 50 to 75 m;
## off, the fight arena's fog comes back exactly.
func far_view(on: bool) -> void:
	far.visible = on
	if sky_mat:
		sky_mat.set_shader_parameter("sun_dir", FAR_MOON if on else T.get("sky", {}).get("sun_dir", Vector3(0.17, 0.12, -0.98)))
	if on:
		env.fog_depth_begin = 20.0
		env.fog_depth_end = 150.0
		env.fog_density = 0.55
	else:
		env.fog_depth_begin = T.get("fog_begin", 17.0)
		env.fog_depth_end = T.get("fog_end", 60.0)
		env.fog_density = T.get("fog_amt", 0.5)

## a lightning strike from the storm onto the mountain's top, seen from `cam`
func lightning(cam: Camera3D) -> void:
	if storm and far.visible:
		storm.strike(peak + Vector3(_fr.randf_range(-2.0, 2.0), 0.5, 0), cam)
