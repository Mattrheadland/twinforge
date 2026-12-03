## The Epilogue film ("Morning", card `epilogue`, after the finale), on the arrival film base
## (cine/styles/arrival_set.gd) in the bedroom the morning after (cine/sets/bedroom_morning.gd):
##   1. Sunrise through the window, birds crossing the panes, the chapter title. CUT to the bed:
##      a warm patch of sun across the quilt, the blanket stirs (the kid is never shown: the quilt
##      is pulled right up). Emma: "In the morning, every toy was home." The blanket rolls over.
##   2. Inside the toy box, lid open, morning light: every toy in its spot (yours among them, and
##      Jack-Knife and Wolfgang home from the forest). CLOSE on Battle Rex: he winks (a head tilt
##      and a twinkle; the rig has no eyelids). At the TwinForge, Wanda hums and polishes a brand
##      new toy on the anvil; it gleams. (Soft music.)
##   3. The shelf: Tiny Czernobog in his jar on top of the bookcase. One eye glows, a tiny sting,
##      the jar rattles... and the eye flicks off. (Playing as Czernobog: an empty jar, a tiny
##      purple glint, the sting, gone.)
##   4. The bedroom wall between the bed and the toy box: a small new door flickers into being,
##      light leaking round its edges. Pip floats in, looks at it, turns to us and whispers:
##      "Psst. A new door. More worlds are waiting!" The door pulses brighter.
##   5. The camera pulls back and up from the door to the whole sunny room. End card:
##      "The End... for now." (sting), fade.
## Light: the Ch4 render notes (too dark, Pip too big) apply: a bright warm morning (exposure
## 1.15, warm ambient), Pip at half size and half glow.
extends "res://cine/styles/arrival_set.gd"

const TBDress := preload("res://cine/sets/toybox_dress.gd")
const BIRDS := "res://cine/audio/birds_morning.mp3"
const STING_TINY := "res://cine/audio/sting_tiny.mp3"
const STING_END := "res://cine/audio/sting_end.mp3"
const END_TEXT := "The End... for now."
const PIP_SCALE := 0.5
const PIP_GLOW := 0.5
const SUN := Color(1.0, 0.8, 0.56)

const BOX_AT := Vector3(0, 0, -6.3)
const MAT := Vector3(0, 0, -0.4)
const WANDA_AT := Vector3(-0.5, 0.73, -6.9)     # on the forge's plinth, beside the right anvil
const ANVIL_TOP := Vector3(-0.92, 1.25, -6.7)   # the right anvil's face, at its horn end (by Wanda's hands)
# where each toy stands in the box (box space; the floor is at 0.24), clear of the felt hills,
# the forge and the Star Bridge door's path
const BOX_SPOTS := {
	"rex": Vector3(1.45, 0.24, 0.15),
	# Roo a step in from the front-left corner (the box-wide opening had it cut off at the left)
	"roo": Vector3(0.8, 0.24, 0.5),
	"jackknife": Vector3(0.75, 0.24, -0.75),
	"crookhook": Vector3(3.15, 0.24, 0.85),
	"rockfish": Vector3(2.65, 0.24, -0.25),
	"wolfgang": Vector3(1.85, 0.24, -1.2),
	# Spooky Tree home too ("every toy was home"): beside the forge plinth's step, between Roo and
	# Jack-Knife, so the box-wide opening sees it between Roo and Rex; a step forward into the
	# morning light, turned to the camera (TREE_LOOK) so its glowing face reads
	"tree": Vector3(0.0, 0.24, -0.05),
}
const EXTRA_SPOT := Vector3(1.2, 0.24, -1.5)  # your toy, when it isn't one of the above (back row, seen past Rex)
const TREE_LOOK := Vector3(2.4, 0.24, 1.9)   # box space: where Spooky Tree's face turns (the box-wide's camera)
const SIZES := {"tree": 1.0, "rex": 0.9, "rockfish": 0.78, "crookhook": 0.7, "roo": 0.55, "witch": 0.72, "jackknife": 0.72,
	"wolfgang": 0.82, "payne": 0.92, "nightwing": 0.95}
const NEW_TOYS := ["arthur", "squire", "bass"]  # the brand new toy on the anvil (first one there)
# the kid in the bed (the arena's bed: quilt top 1.47, pillow at z -9.4)
const LUMP := Vector3(-9.95, 1.5, -7.0)
const HEAD := Vector3(-9.85, 1.96, -9.0)
const QUILT_AT := Vector3(-9.6, 1.55, -7.6)
const WIN := Vector3(5.5, 5.2, -9.95)
const SUNRISE_CAM := Vector3(5.6, 4.75, -6.7)   # shot 1's opener: inside the room, under the window
const SUN_POOL := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;
uniform vec3 col = vec3(1.0, 0.7, 0.38);
uniform vec3 center = vec3(0.0);
uniform float radius = 1.5;
uniform float strength = 0.5;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float d = length((wp - center).xz / vec2(1.0, 0.75));
	float a = (1.0 - smoothstep(radius * 0.35, radius, d)) * clamp(wn.y * 1.4, 0.0, 1.0) * strength;
	ALBEDO = col * a;
}
"""

## The quilt: soft cotton, not the carved toy look (no facets): a cream gradient, gentle puffs
## between diamond quilting seams (in the mound's own space, so the pattern rides the roll-over)
const QUILT := """shader_type spatial;
uniform vec3 base : source_color = vec3(0.89, 0.84, 0.75);
uniform vec3 top : source_color = vec3(0.96, 0.93, 0.86);
uniform float y0 = 1.2;
uniform float y1 = 2.3;
uniform float cells = 3.0;
varying vec3 lp;
varying float wy;
void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * sc;
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	vec3 c = mix(base, top, clamp((wy - y0) / max(0.001, y1 - y0), 0.0, 1.0));
	vec2 q = vec2(lp.x + lp.z, lp.x - lp.z) * cells;
	vec2 f = abs(fract(q) - 0.5);
	float m = max(f.x, f.y);
	float w = max(fwidth(m), 0.002) * 1.5;
	float seam = smoothstep(0.5 - w - 0.02, 0.5 - 0.005, m);
	c *= (0.95 + 0.05 * (1.0 - m * 2.0)) * (1.0 - 0.07 * seam);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
"""

var box                    # Props.ToyBox
var game                   # Props.BoardNight
var dress_                 # TBDress.ToyDress
var jar                    # Props.Jar
var sleeper                # Props.Sleeper
var toys := {}             # id -> actor (every toy in the box, yours included)
var hero_a
var wanda
var new_toy                # the brand new toy on the anvil
var new_id := ""
var tiny                   # Tiny Czernobog in the jar (null when you play as Czernobog)
var tiny_eye: Array = []
var glint_jar: MeshInstance3D   # the purple glint in the empty jar (playing as Czernobog)
var sun_patch: SpotLight3D
var shelf_key: OmniLight3D
var _star_m: StandardMaterial3D
var PIP_D := Vector3.ZERO  # Pip by the little door
var _shimmer: Tween

func _init() -> void:
	ARENA_ID = "bedroom"
	ARENA_SCRIPT = "res://cine/sets/bedroom_morning.gd"

func _id_at(k: String) -> Vector3:
	return BOX_AT + (BOX_SPOTS[k] if BOX_SPOTS.has(k) else EXTRA_SPOT)

# ------------------------------------------------------------------ the set

func dress() -> void:
	_no_bear()
	box = Props.ToyBox.new()
	box.position = BOX_AT
	p.world.add_child(box)
	box.build(true, true)
	game = Props.BoardNight.new()
	game.position = MAT
	p.world.add_child(game)
	game.build()
	dress_ = TBDress.ToyDress.new()
	p.world.add_child(dress_)
	dress_.build(box, game, p.world)
	dress_.music_box.global_position = Vector3(3.75, 0.0, 2.1)
	dress_.music_box.rotation.y = 0.54
	_clear_box_floor()
	box.lid_open = 1.0
	box.door_open = 0.0
	box.crack.visible = false
	box.crack_light.visible = false
	box.star.bright = 1.0
	# the toys, home: the box's six, Wanda at the forge, your toy among them
	var ids: Array = BOX_SPOTS.keys()
	ids.append("witch")
	if not (hero in ids):
		ids.append(hero)
	for id: String in ids:
		if not _can(id):
			continue
		var a = add_toy(id, id, float(SIZES.get(id, 0.75)))
		toys[id] = a
	hero_a = toys.get(hero)
	wanda = toys.get("witch")
	for id: String in NEW_TOYS:
		if id != hero and _can(id) and not toys.has(id):
			new_id = id
			break
	if new_id != "":
		new_toy = add_toy("new_toy", new_id, 0.4)
	# the shelf: the jar on the bookcase, Tiny Czernobog inside (or empty, playing as him)
	jar = Props.Jar.new()
	p.world.add_child(jar)
	jar.global_position = arena.JAR_AT
	jar.scale = Vector3.ONE * 0.9
	jar.swirl.visible = false
	jar.light.light_energy = 0.0
	jar.light.omni_range = 1.4
	if hero != "nightwing" and _can("nightwing"):
		tiny = add_toy("tiny_czernobog", "nightwing", 0.36)
		tiny_eye = glow_eyes_on_bone(tiny, "head", [Vector3(0.17, 1.64, 0.08)], 0.07)
	glint_jar = _glint_mesh(0.11)
	var gm := (glint_jar.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	gm.albedo_color = Color(0.8, 0.32, 1.3, 1.0)   # a purple glint (added light: kept under white so it stays purple), its own material (the twinkles stay gold)
	glint_jar.material_override = gm
	p.world.add_child(glint_jar)
	glint_jar.global_position = arena.JAR_AT + Vector3(0, 0.26, 0)
	glint_jar.visible = false
	# the kid asleep under the quilt (never a face: the quilt's pulled right up, the arm tucked in)
	var quilt := ShaderMaterial.new()
	quilt.shader = Shader.new()
	quilt.shader.code = QUILT
	sleeper = Props.Sleeper.new()
	p.world.add_child(sleeper)
	sleeper.build(LUMP, HEAD, LUMP + Vector3(0.2, 0.2, -1.2), LUMP + Vector3(0.3, 0.05, -0.2), quilt, false)
	sleeper.arm.visible = false
	var fold = Props.add_ball(sleeper, QUILT_AT, 1.0, quilt, 20)
	# smooth, rounded cloth up close (the shared Sleeper's spheres are sized for a far view)
	for mi: MeshInstance3D in [sleeper.mound, sleeper.head, fold]:
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 56
		sm.rings = 28
		mi.mesh = sm
	fold.scale = Vector3(0.9, 0.2, 0.8)
	sleeper.visible = false
	pip.scale = Vector3.ONE * PIP_SCALE
	PIP_D = arena.DOOR_AT + Vector3(0.62, 0.62, 0.42)

## The arena's teddy bear sits where the kid lies (as in the opening)
func _no_bear() -> void:
	for node in arena.occluders.get("bear", []):
		node.visible = false
	var at := Vector3(-8.25, 2.05, -7.5)
	for mi in arena.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is SphereMesh and (mi as Node3D).global_position.distance_to(at) < 1.0:
			(mi as Node3D).visible = false

## The room's blocks and floor toys inside the toy box's footprint come out (as in the opening),
## and the stack of letter blocks by the bed's foot, where the little door appears in the wall
const BOX_LO := Vector3(-4.45, 0.01, -2.25)
const BOX_HI := Vector3(4.45, 3.0, 2.25)
const DOOR_LO := Vector3(-6.9, 0.01, -9.8)    # world space, between the bed and the toy box, in
const DOOR_HI := Vector3(-4.55, 2.6, -6.45)    # front of the skirting and behind the nightstand

func _clear_box_floor() -> void:
	_clear(box.global_transform.affine_inverse(), BOX_LO, BOX_HI)
	_clear(Transform3D.IDENTITY, DOOR_LO, DOOR_HI)

func _clear(inv: Transform3D, lo: Vector3, hi: Vector3) -> void:
	for m in arena.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or _ours(mi):
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		if ab.size.length() > 3.0:
			continue
		var c: Vector3 = inv * ab.get_center()
		if c.x > lo.x and c.x < hi.x and c.z > lo.z and c.z < hi.z and c.y < hi.y:
			mi.visible = false
	for m in arena.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.visible and mi.mesh is ArrayMesh and not _ours(mi):
			_cut_inside(mi, inv, lo, hi)

## the morning set's own pieces (the little door, the jar's shelf-top things) stay
func _ours(n: Node) -> bool:
	return arena.door != null and arena.door.is_ancestor_of(n)

## the web build merges the room's static meshes: cut the triangles that sit wholly inside
func _cut_inside(mi: MeshInstance3D, inv: Transform3D, lo: Vector3, hi: Vector3) -> void:
	var src := mi.mesh as ArrayMesh
	var xf: Transform3D = inv * mi.global_transform
	var out := ArrayMesh.new()
	var cut := 0
	for si in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] != null:
			idx = arr[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx.resize(verts.size())
			for i in verts.size():
				idx[i] = i
		var keep := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			if _inside(xf * verts[idx[t]], lo, hi) and _inside(xf * verts[idx[t + 1]], lo, hi) and _inside(xf * verts[idx[t + 2]], lo, hi):
				cut += 1
				continue
			keep.append(idx[t])
			keep.append(idx[t + 1])
			keep.append(idx[t + 2])
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(src.surface_get_primitive_type(si), arr)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
	if cut > 0:
		mi.mesh = out

static func _inside(q: Vector3, lo: Vector3, hi: Vector3) -> bool:
	return q.x > lo.x and q.x < hi.x and q.y > lo.y and q.y < hi.y and q.z > lo.z and q.z < hi.z

## Morning: the low sun through the window, a warm room, the lamps off. Bright enough to read on a
## phone (the Ch4 render notes).
func style_light() -> void:
	var env: Environment = arena.env
	env.tonemap_exposure = 1.25
	env.ambient_light_color = Color(0.98, 0.86, 0.76)
	env.ambient_light_energy = 1.0
	arena.sun.light_color = SUN
	arena.sun.light_energy = 1.5
	arena.sun.global_basis = Basis.looking_at(Vector3(-0.5, -0.42, 0.76).normalized(), Vector3.UP)
	if arena.fill:
		arena.fill.light_color = Color(0.72, 0.82, 1.0)
		arena.fill.light_energy = 0.35
	# the night lamps are off now
	# (hidden, not just dimmed: a dark light still counts against the Compatibility renderer's
	# per-mesh light limit and would crowd out the morning's own lights)
	for l in arena.lamps:
		(l[0] as OmniLight3D).light_energy = 0.0
		(l[0] as OmniLight3D).visible = false
	for sp in arena.find_children("*", "SpotLight3D", true, false):
		(sp as Node3D).visible = false
	# a long beam of low sun from the window across the room onto the kid's quilt
	sun_patch = SpotLight3D.new()
	sun_patch.light_color = SUN
	sun_patch.light_energy = 4.5
	sun_patch.spot_range = 22.0
	sun_patch.spot_angle = 10.0
	sun_patch.spot_attenuation = 0.4
	sun_patch.shadow_enabled = false
	p.world.add_child(sun_patch)
	var from := WIN + Vector3(-0.4, -0.6, 0.4)
	sun_patch.global_transform = Transform3D(Basis.looking_at((LUMP + Vector3(0.3, 0.3, 0.2) - from).normalized(), Vector3.UP), from)
	# the patch itself: a soft warm pool of sun across the foot of the quilt, drawn as a thin
	# additive shell over the quilt mound (lit only on its upward faces), so it reads on every
	# renderer and breathes with the mound
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SUN_POOL
	sm.set_shader_parameter("col", Vector3(1.0, 0.7, 0.38))
	sm.set_shader_parameter("center", Vector3(-9.5, 1.9, -6.3))
	sm.set_shader_parameter("radius", 1.5)
	sm.set_shader_parameter("strength", 0.85)
	var shell := MeshInstance3D.new()
	shell.mesh = sleeper.mound.mesh
	shell.material_override = sm
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.scale = Vector3.ONE * 1.012
	sleeper.mound.add_child(shell)
	# a soft key on the jar up on the bookcase
	shelf_key = OmniLight3D.new()
	shelf_key.light_color = SUN
	shelf_key.light_energy = 1.1
	shelf_key.omni_range = 3.2
	shelf_key.omni_attenuation = 1.3
	shelf_key.shadow_enabled = false
	p.world.add_child(shelf_key)
	shelf_key.global_position = arena.JAR_AT + arena.SHELF_F * 0.9 + Vector3(0.3, 0.6, 0)

# ------------------------------------------------------------------ staging

func clear_stage() -> void:
	kill_tweens()
	for id in toys:
		var a = toys[id]
		a.visible = false
		a.p_tremble = 0.0
	if new_toy:
		new_toy.visible = false
	if tiny:
		tiny.visible = false
	_tiny_eye(0.0)
	glint_jar.visible = false
	jar.visible = false
	jar.wobble = 0.0
	jar.light.light_energy = 0.0
	sleeper.visible = false
	box.lid.visible = true
	sleeper.mound.rotation = Vector3.ZERO
	sleeper.head.position = HEAD
	pip.visible = false
	pip.scale = Vector3.ONE * PIP_SCALE
	arena.door_show(0.0)
	arena.door_glow(0.0)
	arena.set_birds(0.0)
	arena.set_sun(1.0)

## every toy on its spot in the box, facing the room (Wanda at the forge, the new toy on the anvil)
func toys_home() -> void:
	for id in toys:
		var a = toys[id]
		if a == wanda:
			put(a, WANDA_AT, ANVIL_TOP)
		else:
			var at := _id_at(id)
			put(a, at, BOX_AT + TREE_LOOK if id == "tree" else at + Vector3(-0.15, 0, 3.0))
	if new_toy:
		put(new_toy, ANVIL_TOP + Vector3(0, 0.02, 0), Vector3(0.1, 1.0, -4.7))

func jar_up() -> void:
	jar.visible = true
	jar.cork.visible = true
	jar.light.light_energy = 0.15
	if tiny:
		put(tiny, arena.JAR_AT + Vector3(0, 0.02, 0), arena.JAR_AT + arena.SHELF_F * 3.0)
		tiny.pose_to({"p_head": -0.05, "p_arm_out": 0.15}, 0.01)

func _tiny_eye(k: float) -> void:
	for e in tiny_eye:
		var n := e as Node3D
		n.scale = Vector3(0.5, 1.0, 0.8) * maxf(0.01, k)
		n.get_parent().visible = k > 0.01   # the eye and its halo ride one attachment

func _stir(big: bool) -> void:
	var m: MeshInstance3D = sleeper.mound
	var t: Tween = tw(m)
	if big:
		# rolls over under the quilt: the lump rocks and settles, the head slides along the pillow
		t.tween_property(m, "rotation:z", -0.09, 0.6).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(sleeper.head, "position", HEAD + Vector3(0.22, 0.04, 0.1), 0.6).set_trans(Tween.TRANS_SINE)
		t.tween_property(m, "rotation:z", 0.03, 0.9).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(sleeper.head, "position", HEAD + Vector3(0.18, 0.0, 0.06), 0.9).set_trans(Tween.TRANS_SINE)
	else:
		t.tween_property(m, "rotation:z", 0.05, 0.35).set_trans(Tween.TRANS_SINE)
		t.tween_property(m, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_SINE)

## a twinkle: a little four-point star that pops, turns and goes (the wink, the gleam)
func twinkle(at: Vector3, size := 0.12) -> void:
	var g := _glint_mesh(size)
	p.world.add_child(g)
	g.global_position = at
	g.scale = Vector3.ONE * 0.01
	var t: Tween = g.create_tween()   # not film-owned: it always finishes and frees itself
	t.tween_property(g, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(g, "rotation:z", 0.8, 0.45)
	t.tween_property(g, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(g.queue_free)

func _glint_mesh(size: float) -> MeshInstance3D:
	if _star_m == null:
		_star_m = StandardMaterial3D.new()
		_star_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_star_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_star_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_star_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_star_m.billboard_keep_scale = true
		_star_m.no_depth_test = true
		_star_m.albedo_color = Color(1.6, 1.45, 1.1, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, 1))
	for i in 8:
		var a0 := TAU * i / 8.0
		var a1 := TAU * (i + 1) / 8.0
		var r0 := size if i % 2 == 0 else size * 0.18
		var r1 := size * 0.18 if i % 2 == 0 else size
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(cos(a1) * r1, sin(a1) * r1, 0))
		st.add_vertex(Vector3(cos(a0) * r0, sin(a0) * r0, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _star_m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## a toy's head, from its rig (for the wink's twinkle); its middle when it has no head bone
func head_of(a) -> Vector3:
	for sk in (a as Node3D).find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D
		var bi := s.find_bone("head")
		if bi >= 0:
			return s.global_transform * s.get_bone_global_pose(bi).origin
	return (a.at as Vector3) + Vector3(0, a.height() * 0.8, 0)   # its "at" mark (a walking node lags its model)

## Wanda polishing the new toy: a rubbing arm, a little hum in the head
func polish() -> void:
	if wanda == null:
		return
	wanda.face(ANVIL_TOP)
	wanda.pose_to({"p_lean": 0.18, "p_head": -0.12}, 0.3)
	var t: Tween = tw(wanda).set_loops()
	t.tween_property(wanda, "p_arm_f", 0.85, 0.26).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(wanda, "p_twist", 0.08, 0.26).set_trans(Tween.TRANS_SINE)
	t.tween_property(wanda, "p_arm_f", 0.45, 0.26).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(wanda, "p_twist", -0.05, 0.26).set_trans(Tween.TRANS_SINE)
	var h: Tween = tw(wanda).set_loops()
	h.tween_property(wanda, "p_head", -0.02, 0.55).set_trans(Tween.TRANS_SINE)
	h.tween_property(wanda, "p_head", -0.16, 0.55).set_trans(Tween.TRANS_SINE)

## the little door's flicker: on, off, on, as if it isn't sure it's there yet
func door_flicker(t0: float, ev: Array) -> void:
	var seq := [[0.0, 0.35, 0.5], [0.12, 0.0, 0.0], [0.24, 0.7, 0.8], [0.34, 0.15, 0.3], [0.46, 1.0, 1.0], [0.6, 0.6, 1.0], [0.72, 1.0, 1.0]]
	for s: Array in seq:
		var sh_k: float = s[2]
		var gl_k: float = s[1]
		ev.append([t0 + float(s[0]), func():
			arena.door_show(sh_k)
			arena.door_glow(gl_k)])

## after the door is there: a gentle shimmer that never quite settles
func door_shimmer() -> void:
	if _shimmer and _shimmer.is_valid():
		_shimmer.kill()
	var t: Tween = tw(arena).set_loops()
	_shimmer = t
	t.tween_method(arena.door_glow, 1.0, 0.82, 0.7).set_trans(Tween.TRANS_SINE)
	t.tween_method(arena.door_glow, 0.82, 1.08, 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_method(arena.door_glow, 1.08, 1.0, 0.6).set_trans(Tween.TRANS_SINE)

func shot(from_pos: Vector3, look: Vector3, fov: float, push := 0.05, move := 1.2, fov_to := -1.0) -> Dictionary:
	return {"from": {"pos": from_pos, "look": look, "fov": fov},
		"to": {"pos": from_pos.lerp(look, push), "look": look, "fov": fov_to if fov_to > 0.0 else fov - 1.5}, "move": move, "ease": "out"}

# ------------------------------------------------------------------ the shots

func shots(_pl) -> Array:
	var S := []
	var cut_in := {"kind": "cut"}
	var bed_cam := shot(Vector3(-6.0, 2.55, -3.3), Vector3(-9.7, 1.75, -7.6), 40.0, 0.05, 0.7)

	# 1. Sunrise through the window (birds), the title. CUT to the bed: the sun across the quilt,
	#    the blanket stirs. "In the morning, every toy was home." The blanket rolls over.
	# (the second tester, Dec 2: from across the room the open toy-box lid filled the left of the
	# frame as a blurry polka-dot panel and the block castle's red roofs poked in at the bottom
	# right. Now the camera stands well inside the room, close under the window at its height, so
	# the panes, the hills and the rising sun fill the frame from curtain to curtain; the castle
	# sits out of frame below and right, and the lid, which still crossed the left edge, is
	# hidden for this shot only)
	var s1 := {"n": 1, "in": {"kind": "dip", "dur": 0.5, "open": 1.6},
		"setup": func():
			clear_stage()
			box.lid.visible = false
			arena.set_sun(0.0)
			sleeper.visible = true,
		"music": {"track": MUSIC, "fade": 3.0, "vol": 0.35},
		"cam": shot(SUNRISE_CAM, WIN + Vector3(0.2, -0.45, 0), 46.0, 0.12, 3.2),
		"ev": [
			[0.1, func(): p.sfx_file(BIRDS, 1.0, 0.55)],
			[0.25, func(): tw(arena).tween_method(arena.set_birds, 0.0, 1.0, 5.6)],
			[0.1, func(): tw(arena).tween_method(arena.set_sun, 0.0, 1.0, 4.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)],
			[0.5, func(): title_card(1.4)],
			[4.3, func(): _stir(false)],
		],
		"line_at": 5.1, "hold": hold_for(1, 2.0), "tap_after": 1.0}
	cut(s1, 3.8, bed_cam)
	after_line(s1, 0.3, func(): _stir(true))
	S.append(s1)

	# 2. Inside the toy box: every toy in its spot. CLOSE on Rex: a wink. At the TwinForge, Wanda
	#    polishes a brand new toy; it gleams. (Soft music.)
	# the forge, looking down onto the anvil so the new toy clearly stands on its face
	var FORGE_CAM := shot(BOX_AT + Vector3(-0.5, 1.95, 1.6), ANVIL_TOP + Vector3(0.1, 0.08, 0), 38.0, 0.05, 1.2)
	var rex = toys.get("rex")
	var rex_at := _id_at("rex")
	var s2 := {"n": 2, "in": cut_in,
		"setup": func():
			clear_stage()
			toys_home()
			polish(),
		"cam": {"from": {"pos": BOX_AT + Vector3(2.9, 0.78, 1.95), "look": BOX_AT + Vector3(1.4, 0.55, -0.1), "fov": 46.0},
			"to": {"pos": BOX_AT + Vector3(1.0, 0.85, 1.95), "look": BOX_AT + Vector3(1.6, 0.5, -0.2), "fov": 45.0},
			"move": 3.2, "ease": "inout"},
		"ev": [],
		"len": 10.0, "line": false}
	# (each set-up holds long enough to read: the wide 2.8 s, Rex 2.6 s, the forge 4.6 s)
	if rex:
		cut(s2, 2.8, shot(Vector3(rex_at.x + 0.4, 0.95, -4.25), rex_at + Vector3(0, 0.66, 0), 48.0, 0.05, 1.0))
		# three-quarters on to us, so the wink reads on his face, not the top of his helmet
		s2.ev.append([2.9, func(): rex.face(rex_at + Vector3(0.95, 0, 1.3))])
		s2.ev.append([3.5, func():
			# the wink: a tilt of the head and a twinkle by his eye, a little "ting"
			rex.pose_to({"p_head": 0.12, "p_twist": 0.22, "p_lean": 0.05}, 0.12, 0.45, 0.3)
			var cam_p: Vector3 = p.cam.global_position
			var hd := head_of(rex)
			twinkle(hd + (cam_p - hd).normalized() * 0.18 + Vector3(0, 0.1, 0), 0.1)
			p.sfx_file(SPARKLE, 1.6, 0.4)])
	cut(s2, 5.4, FORGE_CAM)
	# Spooky Tree's top branch poked into the forge close-up's corner: it steps out of that cut
	# (it's back on its spot in shot 5)
	s2.ev.append([5.4, func():
		var tr = toys.get("tree")
		if tr and tr != hero_a:
			tr.visible = false])
	if new_toy:
		s2.ev.append([7.4, func():
			twinkle(ANVIL_TOP + Vector3(0.0, 0.32, 0.12), 0.14)
			p.sfx_file(SPARKLE, 1.25, 0.45)])
		s2.ev.append([7.75, func():
			new_toy.pose_to({"p_head": 0.3, "p_excite": 0.8, "p_arm_out": 0.4}, 0.2, 0.5, 0.3)
			new_toy.hop(0.08, 0.22)])
	s2.ev.append([8.0, func():
		if wanda:
			kill_tweens()
			wanda.pose_to({"p_arm_f": 0.2, "p_lean": 0.05, "p_head": 0.18, "p_excite": 0.6, "p_twist": 0.0}, 0.3, 1.0, 0.5)])
	S.append(s2)

	# 3. The shelf: Tiny Czernobog in his jar. One eye glows, a tiny sting, the jar rattles... and
	#    the eye flicks off. (Playing as Czernobog: an empty jar, a tiny purple glint, gone.)
	# a little above the jar, looking down onto the shelf top: the string lights' wire and bulbs
	# stay up behind the cork instead of crossing the jar, and the books it stands on show
	var jside: Vector3 = arena.SHELF_F.cross(Vector3.UP).normalized()
	var jcam := shot(arena.JAR_AT + arena.SHELF_F * 1.75 + Vector3(0, 0.95, 0) - jside * 0.2, arena.JAR_AT + Vector3(0, 0.38, 0), 40.0, 0.1, 2.0)
	var s3 := {"n": 3, "in": cut_in,
		"setup": func():
			clear_stage()
			jar_up(),
		"cam": jcam,
		"ev": [],
		"len": 5.8, "line": false}
	if tiny:
		s3.ev.append([2.4, func():
			p.sfx_file(STING_TINY, 1.0, 0.45)
			var t: Tween = tw(tiny)
			t.tween_method(_tiny_eye, 0.0, 1.35, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_method(_tiny_eye, 1.35, 1.0, 0.2)
			tw(jar.light).tween_property(jar.light, "light_energy", 0.9, 0.2)])
		s3.ev.append([2.75, func():
			tiny.pose_to({"p_head": 0.1, "p_lean": 0.12}, 0.15, 0.5, 0.3)
			var t: Tween = tw(jar)
			for i in 4:
				t.tween_property(jar, "wobble", 0.05 * (1.0 if i % 2 == 0 else -1.0), 0.07)
			t.tween_property(jar, "wobble", 0.0, 0.07)])
		s3.ev.append([3.75, func():
			var t: Tween = tw(tiny)
			t.tween_method(_tiny_eye, 1.0, 0.0, 0.08)
			tw(jar.light).tween_property(jar.light, "light_energy", 0.15, 0.1)])
	else:
		s3.ev.append([2.4, func():
			p.sfx_file(STING_TINY, 1.0, 0.45)
			glint_jar.visible = true
			glint_jar.scale = Vector3.ONE * 0.01
			var t: Tween = tw(glint_jar)
			t.tween_property(glint_jar, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(glint_jar, "rotation:z", 0.9, 0.9)
			t.tween_interval(0.45)
			t.tween_property(glint_jar, "scale", Vector3.ONE * 0.01, 0.35)
			t.tween_callback(func(): glint_jar.visible = false)
			tw(jar.light).tween_property(jar.light, "light_energy", 0.7, 0.15)])
		s3.ev.append([3.3, func(): tw(jar.light).tween_property(jar.light, "light_energy", 0.15, 0.3)])
	S.append(s3)

	# 4. The bedroom wall: a small new door flickers into being. Pip floats in, looks, turns to us:
	#    "Psst. A new door. More worlds are waiting!" The door pulses brighter.
	var dm: Vector3 = arena.door_mid()
	var dcam_pos := Vector3(-5.45, 1.0, -7.2)
	var s4 := {"n": 4, "in": cut_in,
		"setup": func():
			clear_stage(),
		"cam": shot(dcam_pos, dm + Vector3(0.18, 0.04, 0), 45.0, 0.08, 1.4),
		"ev": [
			[0.35, func(): p.sfx_file(SPARKLE, 0.8, 0.5)],
			[1.25, func(): door_shimmer()],
			[1.4, func():
				# Pip floats in from the right, a little glow, and looks at the door
				pip_at(PIP_D + Vector3(0.7, 0.25, 0.3), dm, PIP_GLOW)
				pip.light.omni_range = 1.4
				tw(pip).tween_property(pip, "at", PIP_D, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)],
			[2.35, func():
				pip_turn(dcam_pos, 0.3)
				pip.squint = 0.25],
		],
		"line_at": 3.2, "hold": hold_for(4, 2.0), "tap_after": 1.0}
	door_flicker(0.4, s4.ev)
	after_line(s4, 0.25, func():
		pip.squint = 0.0
		pip_turn(dm, 0.3)
		if _shimmer and _shimmer.is_valid():
			_shimmer.kill()
		var t: Tween = tw(arena)
		t.tween_method(arena.door_glow, 1.0, 1.7, 0.25)
		t.tween_method(arena.door_glow, 1.7, 1.0, 0.6)
		t.tween_callback(door_shimmer)
		p.sfx_file(SPARKLE, 1.05, 0.45))
	S.append(s4)

	# 5. Back and up from the door to the whole sunny room. "The End... for now." (sting), fade.
	var s5 := {"n": 5, "in": cut_in,
		"setup": func():
			clear_stage()
			toys_home()
			sleeper.visible = true
			jar_up()
			arena.door_show(1.0)
			arena.door_glow(1.0)
			door_shimmer()
			pip_at(PIP_D, dm + Vector3(0, 0, 2.0), PIP_GLOW)
			pip.light.omni_range = 1.4
			arena.set_birds(1.0),
		"cam": {"from": {"pos": dcam_pos + Vector3(0.0, 0.2, 0.1), "look": dm + Vector3(0.18, 0.04, 0), "fov": 45.0},
			"to": {"pos": Vector3(-3.0, 4.4, 4.8), "look": Vector3(-1.0, 1.9, -7.2), "fov": 54.0},
			# up first, clear of the nightstand's lamp and the toy box's corner, then back
			"via": {"pos": Vector3(-5.4, 3.6, -4.0), "look": Vector3(-4.5, 1.2, -8.5)},
			"move": 5.6, "ease": "inout"},
		"ev": [
			[1.1, func():
				LOOK.chapter_title(p, "", END_TEXT, 3.9)
				p.sfx_file(STING_END, 1.0, 0.6)
				p.music_level(0.55, 1.0)],
			[5.7, func(): p.fade_to(1.0, 1.6)],
		],
		"len": 7.5, "line": false}
	S.append(s5)
	return S
