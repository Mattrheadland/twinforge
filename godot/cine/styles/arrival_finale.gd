## The Finale, "Every Toy Is Home" (locked script scene `finale`, eleven shots), in the Style A
## film look. Plays in place of the old finale story card (Arrival.play from board_game).
##
## Four stages, one film world (each shot shows one, go() switches):
##   summit   the far end of the Star Bridge (the opening's SpaceSet: the landing pad, the
##            bridge running down to the toy box, the Hunter's ship parked by the pad), with the
##            Gloom's grey rock spilling out of the last open rip and Czernobog, giant, on it
##   gloom    the Gloom (cine/sets/gloom.gd): the Gloom Forge, Wanda chained by its anvil, the
##            Gloom Zoo's wall of cages
##   home     the bedroom and the toy box with the TwinForge and the Forge Star
##   montage  the other four worlds' own arenas (castle, pier, bog, forest), for shot 4
##
## Shot by shot (the picture tells the story; the lines sit on top of it):
##  1. (music only) Under the title, the Star Bridge: the Forge Star's light pours up it and
##     Czernobog staggers back in it, steaming, eyes flaring; the toys hold their ground.
##  2. Far off on Mount Gloom the starlight lands: a gold seam climbs the Gloom Forge and it
##     splits in two with a boom. CLOSE: Wanda's chains glow gold and snap into flying links.
##  3. Wanda, free, dusts off her hat and grins.  WANDA: Ha! Starlight never did like chains.
##  4. Five worlds, five quick cuts: the last Shadow Twins pop into gold sparkles, pop, pop, pop.
##  5. The Gloom Zoo: Wanda zaps, every cage swings open, a rainbow streams up out of the Gloom
##     and the toys ride it home with Wanda at the front. The toy box: the rainbow pours into the
##     TwinForge and out they pop, Wanda first; a big cheer.
##  6. Czernobog shrinks, down, down, down.  PIP: Is he... shrinking?  Down to toy size.
##  7. Pip drops a jar over him; he taps the glass, grumpy.  PIP: Gotcha.  Behind them the rip
##     zips shut and the colour floods back into the sky.
##  8. Back at the TwinForge Wanda hammers the anvils and forges a glowing star engine.
##     WANDA: There. A real way home. For real this time.  It flies out of the Star Bridge door,
##     up the bridge and into the Hunter's ship, whose engines flare gold.
##  9. The Hunter in the doorway looks up at the stars, then turns and looks down at the toys.
##     HUNTER: Home can wait. Somebody has to guard this bridge.
## 10. Remy licks his hand; the Hunter almost smiles.  HUNTER: Fine. You can help.
## 11. Everyone together in front of the toy box under the blazing Forge Star, Wanda too.
##     PIP: We did it! Every toy is home!  Fade.
##
## Playing as: Czernobog (nightwing) sees the last giant SHADOW shrink and pop in shot 6 (the rip
## closes there; shot 7 is skipped, nothing is jarred); Wanda (witch) skips 2 and 3, isn't on the
## rainbow, and Pip says shot 8's line; the Hunter (payne) plays it as written, as the hero.
## Acting is timed to a shot's start or to the END of its line (after_line), never to a word.
extends "res://cine/styles/arrival_set.gd"

const FX := preload("res://cine/sets/finale_props.gd")
const Gloom := preload("res://cine/sets/gloom.gd")
const Space := preload("res://cine/cine_space.gd")
const GFX := preload("res://cine/cine_gloomfx.gd")
const TBDress := preload("res://cine/sets/toybox_dress.gd")
const GLOOM_MUSIC := "res://cine/audio/gloom_reverse.mp3"
const GOLD := Color(1.0, 0.8, 0.45)
const DIP5 := {"kind": "dip", "dur": 0.5}
const CUT := {"kind": "cut"}
## every toy's height in this film (a toy is about 1.5 m; Remy dog-size)
const HEIGHTS := {"rex": 1.71, "rockfish": 1.48, "tree": 1.8, "roo": 1.04, "arthur": 1.4, "bass": 0.8,
	"crookhook": 1.33, "jackknife": 1.45, "wolfgang": 1.62, "witch": 1.39, "payne": 1.75, "nightwing": 1.75}
const CAST := ["rex", "rockfish", "tree", "roo", "arthur", "bass", "crookhook", "jackknife", "wolfgang", "witch", "payne"]
const WORLDS := ["home", "castle", "fishing-pier", "bog-shack", "haunted-forest"]
const CRITTERS := {"home": ["rexlet", "rexlet", "rexlet"], "castle": ["squire", "squirrel", "squire"],
	"fishing-pier": ["crab", "minnow", "crab"], "bog-shack": ["frog", "sprout", "frog"], "haunted-forest": ["imp", "bones", "imp"]}
const ZOO_KINDS := ["rexlet", "squirrel", "squire", "minnow", "crab", "frog", "sprout", "imp", "bones"]
const GIANT_TALL := 11.0
const TINY := 0.85
const P_FIELDS := ["p_lean", "p_squash", "p_jaw", "p_head", "p_arm_f", "p_arm_b", "p_arm_out", "p_twist", "p_tail",
	"p_look", "p_excite", "p_tremble", "p_dizzy", "laughing", "hop_y", "spin_x", "spin_z"]

# ------------------------------------------------------------------ marks (world space)
# home: the toy box at BOX_AT (inside x -4.45..4.45, z -8.6..-4.0, floor 0.24), the forge's
# plinth round (-1.7, -6.7) r 1.3 (top 0.73) with its two anvils, the Star Bridge door at x 2.4
var BOX_AT := Vector3(0, 0, -6.3)
var MAT := Vector3(0, 0, -0.4)
var WANDA_AT := Vector3(-0.5, 0.73, -6.9)
var ANVIL_TOP := Vector3(-1.08, 1.25, -6.7)
var FORGE_TOP := Vector3(-1.7, 0.75, -6.7)
var ENGINE_HOVER := Vector3(-1.08, 1.95, -6.62)
var DOOR_IN := Vector3(2.4, 0.24, -7.95)
var RIM_Y := 1.47
# summit (SpaceSet-local; sp() makes it world): the pad at the origin, the rip behind it
var SP := Vector3(0, 0, 700)
var GZ_AT := Vector3(0, 0, -8.5)
var TINY_AT := Vector3(0, 0.02, -2.0)
var SHIP_AT := Vector3(-6.2, 1.3, 2.2)
var TEAM_AT := [Vector3(0.3, 0.02, 0.5), Vector3(-1.3, 0.02, 0.9), Vector3(1.55, 0.02, 1.0), Vector3(-0.55, 0.02, 1.65)]
# the Gloom (forge-local through fg(), set-local through gl())
var WG := Vector3(0.75, 0, 7.15)         # Wanda by the anvil (forge-local)
var ANCHOR := Vector3(1.25, 0.55, 6.95)  # the chain's ring on the anvil (forge-local)
var ZOO_AT := Vector3(1.0, 0, 9.0)       # the zoo wall (gloom-local, facing +Z)
var ZOO_FRONT := Vector3(1.0, 0, 11.6)   # Wanda in front of it
var MONT_AT := {"castle": Vector3(0, 0, -1500), "fishing-pier": Vector3(0, 0, -1800),
	"bog-shack": Vector3(0, 0, -2100), "haunted-forest": Vector3(0, 0, -2400)}
# where the toys pop out to in the box (shot 5)
var LAND_AT := [Vector3(-3.6, 0.24, -5.0), Vector3(1.0, 0.24, -6.4), Vector3(-3.7, 0.24, -7.6), Vector3(3.4, 0.24, -6.3),
	Vector3(0.2, 0.24, -7.8), Vector3(3.5, 0.24, -5.0), Vector3(-0.4, 0.24, -4.7), Vector3(2.3, 0.24, -5.3)]
# watching Wanda at the forge (shot 8)
var BOX8 := [Vector3(0.6, 0.24, -5.3), Vector3(1.4, 0.24, -6.3), Vector3(2.6, 0.24, -5.2), Vector3(3.6, 0.24, -6.2),
	Vector3(3.7, 0.24, -4.8), Vector3(0.3, 0.24, -7.7), Vector3(1.5, 0.24, -4.6), Vector3(-0.2, 0.24, -4.55)]
# looking up at the Hunter in the doorway (shot 9)
var BOX9 := [Vector3(-0.5, 0.24, -5.1), Vector3(0.3, 0.24, -6.4), Vector3(-0.2, 0.24, -7.75), Vector3(-3.5, 0.24, -5.2),
	Vector3(-3.6, 0.24, -7.5), Vector3(0.2, 0.24, -4.55), Vector3(-1.3, 0.24, -4.6), Vector3(-3.0, 0.24, -4.5)]
# the group on the rug in front of the box (shot 11): front row first
var GROUP := [Vector3(0, 0, -1.35), Vector3(-1.75, 0, -1.6), Vector3(1.75, 0, -1.6), Vector3(-3.35, 0, -1.95), Vector3(3.35, 0, -1.95),
	Vector3(-2.5, 0, -2.95), Vector3(-0.85, 0, -2.95), Vector3(0.85, 0, -2.95), Vector3(2.5, 0, -2.95), Vector3(-4.1, 0, -3.0), Vector3(4.1, 0, -3.0)]

# ------------------------------------------------------------------ the set
var box             # Props.ToyBox
var game            # Props.BoardNight (put away: this isn't board night)
var dress_n         # TBDress.ToyDress
var gloom           # Gloom.GloomSet
var space = null    # (Gloom.world_on looks for these; the summit is our own)
var cockpit = null
var summit_set      # Space.SpaceSet
var summit          # FX.Summit
var summit_env: Environment
var summit_light: DirectionalLight3D   # the Forge Star's light pouring up the bridge
var rip             # GFX.GloomRip
var gz_root: Node3D # Czernobog's pivot (his Gloom.Giant), scaled as he shrinks
var giant
var fs              # FX.ForgeSplit
var chains          # FX.Chains
var zoo             # FX.ZooWall
var riders: Array = []   # a toy in every cage (Minions figures), riding the rainbow home
var rb1             # FX.Rainbow up out of the Gloom
var rb2             # FX.Rainbow down into the TwinForge
var jar             # FX.GlassJar
var engine          # FX.StarEngine
var hammer: Node3D
var ingot: MeshInstance3D
var tongue: MeshInstance3D
var h_eyes: Array = []   # the Hunter's visor glows ([holder, eye, eye, glow])
var arm_att: BoneAttachment3D
var mont := {}           # world id -> its arena
var mont_env := {}
var crit := {}           # world id -> [Critter]
var cast := {}           # toy id -> actor
var hero_a
var team: Array = []     # the four at the summit (hero first)
var landers: Array = []  # the rest of the cast, who come home through the TwinForge
var stage := ""

func _init() -> void:
	ARENA_ID = "bedroom"

# ------------------------------------------------------------------ build

func dress() -> void:
	# home: the toy box with the TwinForge, its Star Bridge door onto deep space
	box = Props.ToyBox.new()
	box.position = BOX_AT
	p.world.add_child(box)
	box.build(true, true)
	game = Props.BoardNight.new()
	game.position = MAT
	p.world.add_child(game)
	game.build()
	dress_n = TBDress.ToyDress.new()
	p.world.add_child(dress_n)
	dress_n.build(box, game, p.world)
	game.visible = false
	_clear_box_floor()
	box.lid_open = 1.0
	box.crack.visible = false
	box.crack_light.visible = false
	# the other four worlds, each in its own arena far off (only one shows at a time)
	for id in MONT_AT:
		var a: Node3D = Arenas.make(id)
		p.world.add_child(a)
		a.position = MONT_AT[id]
		a.build(we)
		mont[id] = a
		mont_env[id] = we.environment
		a.visible = false
	we.environment = arena.env
	_summit()
	_gloom()
	_cast()
	_props()
	_critters()
	go("home")

func _summit() -> void:
	summit_set = Space.SpaceSet.new()
	p.world.add_child(summit_set)
	summit_set.global_position = SP
	summit_set.build()
	summit_set.key.light_energy = 0.8
	summit = FX.Summit.new()
	summit_set.add_child(summit)
	summit.build(Vector3(0, 0, -7.5))
	summit.steam.position = GZ_AT + Vector3(0, 5.0, 0.6)
	summit.aim_beam(sp(Vector3(0, -6.0, 38.0)), sp(GZ_AT + Vector3(0, 6.5, 0)))
	rip = GFX.GloomRip.new()
	summit_set.add_child(rip)
	rip.position = Vector3(0, 7.5, -16.0)
	rip.scale = Vector3.ONE * 6.5
	rip.build()
	rip.open = 1.0
	summit_light = DirectionalLight3D.new()
	summit_light.light_color = Color(1.0, 0.8, 0.48)
	summit_light.light_energy = 0.3
	summit_light.shadow_enabled = false
	p.world.add_child(summit_light)
	summit_light.look_at_from_position(Vector3.ZERO, Vector3(0.08, -0.32, -1.0), Vector3.UP)
	summit_env = arena.env.duplicate()
	summit_env.fog_enabled = false
	summit_env.ambient_light_color = Color(0.36, 0.38, 0.56)
	summit_env.ambient_light_energy = 0.4
	summit_env.tonemap_exposure = 1.0
	summit_env.adjustment_enabled = true
	summit_env.adjustment_saturation = 0.42
	summit_env.glow_enabled = true
	summit_set.visible = false

func _gloom() -> void:
	gloom = Gloom.make(p.world)
	# Czernobog leaves the Gloom for the bridge (his own pivot, so he can shrink)
	gz_root = Node3D.new()
	gz_root.name = "Czernobog"
	p.world.add_child(gz_root)
	giant = gloom.giant
	giant.reparent(gz_root, false)
	giant.position = Vector3.ZERO
	giant.face_dir(Vector3(0, 0, 1))
	gz_root.visible = false
	var forge: Node3D = gloom.get_node("Forge")
	fs = FX.ForgeSplit.new()
	forge.add_child(fs)
	fs.build(forge, gloom.iron_m, gloom.fire_m)
	gloom._mats.append_array(fs.mats)   # the halves take the forge's fake light too
	chains = FX.Chains.new()
	gloom.add_child(chains)
	chains.position = gloom.to_local(fg(WG))
	chains.build(0.4, [0.62, 0.86], gloom.to_local(fg(ANCHOR)) - chains.position, 0.07)
	zoo = FX.ZooWall.new()
	gloom.add_child(zoo)
	zoo.position = ZOO_AT
	zoo.build()
	for i in zoo.spots.size():
		var holder := Node3D.new()
		gloom.add_child(holder)
		var fig: Node3D = Minions.build(ZOO_KINDS[i % ZOO_KINDS.size()])
		holder.add_child(fig)
		fig.scale = Vector3.ONE * 0.72
		riders.append(holder)
	rb1 = FX.Rainbow.new()
	gloom.add_child(rb1)
	rb1.build([ZOO_FRONT + Vector3(0, 0.3, -0.5), Vector3(1.4, 2.2, 13.0), Vector3(2.2, 5.5, 14.2), Vector3(3.6, 10.0, 13.0),
		Vector3(5.5, 16.0, 9.0), Vector3(8.0, 24.0, 3.0), Vector3(11.0, 36.0, -4.0), Vector3(13.0, 52.0, -10.0)], Vector3(0, 0.2, 1).normalized(), 1.1)
	rb1.visible = false
	rb2 = FX.Rainbow.new()
	p.world.add_child(rb2)
	rb2.build([Vector3(-4.2, 9.0, -3.2), Vector3(-3.6, 6.6, -4.4), Vector3(-2.9, 4.5, -5.6), Vector3(-2.2, 2.8, -6.4), Vector3(-1.7, 1.4, -6.7)],
		Vector3(1.0, 0.3, 1.0).normalized(), 0.62)
	rb2.visible = false

func _cast() -> void:
	for id in CAST:
		if _can(id):
			cast[id] = add_toy(id, id, HEIGHTS[id])
	if cast.has(hero):
		p.actors["hero"] = cast[hero]
		hero_a = cast[hero]
	else:
		hero_a = add_hero(float(HEIGHTS.get(hero, 1.6)))
	for k in ["hero", "arthur", "payne", "roo", "rex", "rockfish", "tree", "crookhook"]:
		var a = hero_a if k == "hero" else cast.get(k)
		if a != null and not a in team:
			team.append(a)
		if team.size() >= 4:
			break
	for a in everyone():
		if not a in team and a != cast.get("witch") and a != cast.get("payne"):
			landers.append(a)

func _props() -> void:
	var w = cast.get("witch")
	if w:
		hammer = Props.make_hammer()
		w.add_child(hammer)
		hammer.position = Vector3(0.12, 0.95, 0.16)
		hammer.rotation = Vector3(0, 0, -1.2)
		hammer.visible = false
	ingot = Props.add_box(p.world, ANVIL_TOP + Vector3(0, 0.05, 0), Vector3(0.24, 0.1, 0.15), Props.glow_mat(Color(1.0, 0.55, 0.15), 2.0))
	ingot.visible = false
	jar = FX.GlassJar.new()
	p.world.add_child(jar)
	jar.build(1.1)
	jar.visible = false
	engine = FX.StarEngine.new()
	p.world.add_child(engine)
	engine.build(0.55)
	engine.visible = false
	if cast.has("roo"):
		tongue = _tongue(cast.roo)

func _critters() -> void:
	for wid in WORLDS:
		var list: Array = []
		for id in CRITTERS[wid]:
			var h := 0.72 if wid == "home" else 0.95
			var c = shadow_critter(id, h, Vector3(0, 0.765, 0.25), 0.088)
			list.append(c)
		crit[wid] = list

## Remy's tongue, on his head bone (out only for the lick)
func _tongue(a) -> MeshInstance3D:
	var sks: Array = a.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk: Skeleton3D = sks[0]
	var bi := sk.find_bone("head")
	if bi < 0:
		return null
	var ba := BoneAttachment3D.new()
	ba.bone_name = "head"
	sk.add_child(ba)
	var rest_inv := sk.get_bone_global_rest(bi).affine_inverse()
	var t := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.055
	cm.height = 0.26
	cm.radial_segments = 10
	cm.rings = 3
	t.mesh = cm
	t.material_override = Props.shiny(Color("#F27A9A"), 0.0, 0.35, Color("#FF6F96"), 0.25)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var holder := Node3D.new()
	ba.add_child(holder)
	# lying along his snout (model +X), drooping a little, flattened
	holder.transform = rest_inv * Transform3D(Basis(Vector3(0, 0, 1), -PI * 0.5 - 0.35), Vector3(1.0, 1.55, 0))
	holder.add_child(t)
	t.position = Vector3(0, 0.1, 0)
	t.scale = Vector3(1.0, 1.0, 0.45)
	holder.scale = Vector3.ONE * 0.001
	return t

## The Hunter's visor glows and his front arm (built once the rig has posed, so the sizes are
## right): his eyes squint for the almost-smile
func _hunter_bits() -> void:
	var h = cast.get("payne")
	if h == null or not h_eyes.is_empty():
		return
	var att: Node3D = null
	var k := 1.0
	var off := Vector3.ZERO
	if h.f != null and "P" in h.f and h.f.P.has("head"):
		att = h.f.P.head
		off = Vector3(0.11, 0.09, 0.0) * h.height() / maxf(0.0001, att.global_basis.get_scale().x)
		k = 1.0 / maxf(0.0001, att.global_basis.get_scale().x)
	else:
		for s in h.find_children("*", "Skeleton3D", true, false):
			var sk := s as Skeleton3D
			if sk.find_bone("head") >= 0:
				var ba := BoneAttachment3D.new()
				ba.bone_name = "head"
				sk.add_child(ba)
				att = ba
			if sk.find_bone("arm_front") >= 0 and arm_att == null:
				arm_att = BoneAttachment3D.new()
				arm_att.bone_name = "arm_front"
				sk.add_child(arm_att)
		if att == null:
			return
		att.force_update_transform()
		k = 1.0 / maxf(0.0001, att.global_basis.get_scale().x)
		off = Vector3(0.11, 0.09, 0.0) * h.height() * k
	var holder := Node3D.new()
	att.add_child(holder)
	holder.position = off
	var col := Color(1.0, 0.5, 0.28)
	var e1 := Props.halo(holder, Vector3(0.006, 0, 0.045) * k, 0.07 * k, col, 1.5, 0.0)
	var e2 := Props.halo(holder, Vector3(0.006, 0, -0.045) * k, 0.07 * k, col, 1.5, 0.0)
	var g := Props.halo(holder, Vector3.ZERO, 0.2 * k, col, 0.5, 1.0)
	h_eyes = [holder, e1, e2, g]

## the end of the Hunter's front arm (his hand), world
func hunter_hand() -> Vector3:
	var h = cast.get("payne")
	if arm_att and is_instance_valid(arm_att):
		return arm_att.global_transform * (Vector3(0.05, -0.82, 0.0) / maxf(0.00001, arm_att.global_basis.get_scale().x))
	return h.global_position + Vector3(0, h.height() * 0.5, 0) if h else Vector3.ZERO

func hunter_eyes(squint: float, glow: float) -> void:
	if h_eyes.is_empty():
		return
	for i in [1, 2]:
		var e: MeshInstance3D = h_eyes[i]
		e.scale = Vector3(1.0, lerpf(1.0, 0.4, squint), 1.0)
		(e.material_override as ShaderMaterial).set_shader_parameter("energy", 1.5 * glow)
	(h_eyes[3].material_override as ShaderMaterial).set_shader_parameter("energy", 0.5 * glow)

## The bedroom arena's own floor clutter pokes up through the toy box's floor where the box
## stands: hide any small prop inside the box's walls, and cut what's merged into big meshes.
func _clear_box_floor() -> void:
	var inv: Transform3D = box.global_transform.affine_inverse()
	for m in arena.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		if ab.size.length() > 3.0:
			continue
		var c: Vector3 = inv * ab.get_center()
		if absf(c.x) < 4.45 and absf(c.z) < 2.25:
			mi.visible = false
	for m in arena.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.visible and mi.mesh is ArrayMesh:
			_cut_inside_box(mi, inv)

func _cut_inside_box(mi: MeshInstance3D, inv: Transform3D) -> void:
	var src := mi.mesh as ArrayMesh
	var xf: Transform3D = inv * mi.global_transform
	var out := ArrayMesh.new()
	var cut_n := 0
	for si in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(verts.size())
			for i in verts.size():
				idx[i] = i
		var keep := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			var inside := true
			for q in 3:
				var v: Vector3 = xf * verts[idx[t + q]]
				if not (absf(v.x) < 4.45 and absf(v.z) < 2.25 and v.y > 0.01 and v.y < 3.0):
					inside = false
					break
			if inside:
				cut_n += 1
				continue
			keep.append(idx[t]); keep.append(idx[t + 1]); keep.append(idx[t + 2])
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(src.surface_get_primitive_type(si), arr)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
	if cut_n > 0:
		mi.mesh = out

## Home's light: the moonlit room, warmer now the star is whole and blazing
func style_light() -> void:
	var env: Environment = arena.env
	env.ambient_light_color = Color(0.4, 0.38, 0.62)
	env.ambient_light_energy = 0.55
	env.adjustment_saturation = 1.12
	arena.sun.light_energy = 0.8
	box.star.base_energy = 3.6
	box.star.bright = 1.15

## Cinema subtitles; the Hunter is always the real one here (cine_player names him SHADOW
## HUNTER on the Hunter's own run, which the Finale's hero Hunter isn't)
func make_sub(_pl, root: Control, nm: String, text: String, who: String) -> void:
	if who == "hunter":
		nm = "THE HUNTER"
	LOOK.make_sub(root, nm, text, who)

# ------------------------------------------------------------------ stages and state

func sp(v: Vector3) -> Vector3:
	return SP + v

func gl(v: Vector3) -> Vector3:
	return gloom.to_global(v)

func fg(v: Vector3) -> Vector3:
	return gloom.to_global(Gloom.FORGE + Basis(Vector3.UP, -0.35) * v)

func cam(pos: Vector3, look: Vector3, fov: float) -> Dictionary:
	return {"pos": pos, "look": look, "fov": fov}

func mv(n: String) -> String:
	return "res://audio/moves/%s.mp3" % n

func E(sh: Dictionary, t: float, f: Callable, fx := false) -> void:
	if not sh.has("ev"):
		sh["ev"] = []
	sh.ev.append([t, f, "fx"] if fx else [t, f])

## one stage on, the rest off (their lights with them)
func go(where: String) -> void:
	Gloom.world_on(self, false)
	var home := where == "home"
	arena.visible = home
	for n in [box, dress_n]:
		n.visible = home
	summit_set.visible = where == "summit"
	summit_light.visible = where == "summit"
	for id in mont:
		mont[id].visible = id == where
	if where == "gloom":
		we.environment = arena.env
		Gloom.world_on(self, true)
	elif where == "summit":
		we.environment = summit_env
	elif mont.has(where):
		we.environment = mont_env[where]
	else:
		we.environment = arena.env
	stage = where

## every actor once (the hero may be one of the cast)
func everyone() -> Array:
	var out: Array = []
	for k in p.actors:
		var a = p.actors[k]
		if a != pip and not a in out:
			out.append(a)
	return out

## everything off stage, before a shot shows its own
func clear_all() -> void:
	kill_tweens()
	for a in everyone():
		a.visible = false
		for f in P_FIELDS:
			a.set(f, 0.0)
		a.shrink = 1.0
		a.walk_anim = not a.proc
	pip.visible = false
	pip.light.omni_range = 2.4
	engine.visible = false
	engine.trail.emitting = false
	jar.visible = false
	jar.scale = Vector3.ONE
	gz_root.visible = false
	ingot.visible = false
	if hammer:
		hammer.visible = false
	for r in riders:
		r.visible = false
	rb1.visible = false
	rb2.visible = false
	for wid in crit:
		for c in crit[wid]:
			c.visible = false
	summit.steam.emitting = false
	if tongue:
		tongue.get_parent().scale = Vector3.ONE * 0.001
	hunter_eyes(0.0, 1.0)

func door(v: float) -> void:
	box.door_open = v
	if box.pocket:
		box.pocket.open = v
		box.pocket.beam = 0.0
		box.pocket.ship = 0.75 * v

## Czernobog `tall` metres high, standing at `pos` (world), facing the pad
func giant_at(tall: float, pos: Vector3) -> void:
	gz_root.visible = true
	gz_root.global_position = pos
	gz_root.rotation = Vector3.ZERO
	gz_root.scale = Vector3.ONE * tall / Gloom.GIANT_H
	giant.eye = 1.0
	giant.arms = 0.0
	giant.look = 0.0
	giant.look_at_dir = Vector3(0, 0.15, 1).normalized()
	giant.breathe = 1.0
	# playing as Czernobog, this is the last giant SHADOW: a black shape with a rim
	giant.shade = 0.92 if hero == "nightwing" else 0.0
	giant.set_meta("starlit", 0.0)
	starlight(0.0)

## the Forge Star's light on Czernobog (0..1): his own shader's fake light, gold, from down the
## bridge in front of him, and a gold rim (the Gloom feeds these only while it shows)
func starlight(k: float) -> void:
	var tall := gz_root.scale.y * Gloom.GIANT_H
	var at := gz_root.global_position + Vector3(0, tall * 0.5, tall * 0.85)
	for m in [giant.mat, giant.bone_m, giant.wing_m]:
		if m == null:
			continue
		m.set_shader_parameter("glow_col", Color(1.0, 0.78, 0.4))
		m.set_shader_parameter("glow_pos", at)
		m.set_shader_parameter("glow_r", tall * 1.1)
		m.set_shader_parameter("glow_e", 3.4 * k)
		m.set_shader_parameter("glow2_e", 0.0)
		m.set_shader_parameter("rim_col", Color(0.5, 0.5, 0.56).lerp(Color(1.0, 0.8, 0.45), k))
		m.set_shader_parameter("rim_k", 0.7 + 0.7 * k)

func starlight_to(k: float, dur: float) -> void:
	var from := float(giant.get_meta("starlit", 0.0))
	giant.set_meta("starlit", k)
	tw(gz_root).tween_method(starlight, from, k, dur).set_trans(Tween.TRANS_SINE)

## the summit: `light` how much starlight pours in (0..1), `sky` the colour back (0..1)
func summit_state(light: float, sky: float) -> void:
	clear_all()
	go("summit")
	summit.sky = sky
	summit.light_k = light * (1.0 - sky)
	summit_light.light_energy = 0.3 + 2.1 * light
	summit_env.adjustment_saturation = lerpf(0.42, 1.12, sky)
	summit_env.ambient_light_energy = lerpf(0.36, 0.55, sky)
	rip.open = 1.0 if sky < 0.5 else 0.0
	rip.zip = 0.0
	var ship = summit_set.ship
	ship.position = SHIP_AT
	ship.basis = Basis.IDENTITY
	ship.gear = 0.0
	ship.thrust = 0.35
	ship.dark = 0.0
	if sky < 0.5:
		giant_at(GIANT_TALL, sp(GZ_AT))
		summit.aim_beam(sp(Vector3(0, -6.0, 38.0)), sp(GZ_AT + Vector3(0, 6.5, 0)))
	for i in team.size():
		put(team[i], sp(TEAM_AT[i]), sp(GZ_AT + Vector3(0, 0, 4.0)))
	pip_at(sp(TEAM_AT[0] + Vector3(0.5, 1.6, 0.05)), sp(GZ_AT + Vector3(0, 4.0, 0)), 1.0)

func home_state() -> void:
	clear_all()
	go("home")
	box.lid_open = 1.0
	box.star.bright = 1.15
	door(0.0)

## the toys in `list` at `spots` (as many as there are), facing `look`
func spread(list: Array, spots: Array, look: Vector3) -> void:
	for i in mini(list.size(), spots.size()):
		put(list[i], spots[i], look)

## a little puff of dust (Wanda's hat)
func puff(pos: Vector3, col := Color(0.8, 0.78, 0.86, 0.7)) -> void:
	var s := CPUParticles3D.new()
	s.one_shot = true
	s.explosiveness = 0.85
	s.amount = 16
	s.lifetime = 0.9
	s.local_coords = false
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	s.emission_sphere_radius = 0.12
	s.direction = Vector3.UP
	s.spread = 70.0
	s.initial_velocity_min = 0.3
	s.initial_velocity_max = 0.8
	s.gravity = Vector3(0, -0.4, 0)
	s.damping_min = 1.0
	s.damping_max = 2.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0.6)); c.add_point(Vector2(1, 1.6))
	s.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, col)
	g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	s.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Props.soft_dot()
	q.material = m
	s.mesh = q
	p.world.add_child(s)
	s.global_position = pos
	s.emitting = true
	var t := s.create_tween()
	t.tween_interval(1.6)
	t.tween_callback(s.queue_free)

# ------------------------------------------------------------------ the shots

func shots(_pl) -> Array:
	var S := []
	S.append(_s1())
	S.append(_s2())
	S.append(_s3())
	S.append(_s4())
	S.append(_s5())
	S.append(_s6())
	S.append(_s7())
	S.append(_s8())
	S.append(_s9())
	S.append(_s10())
	S.append(_s11())
	return S

# 1. (music only) The Star Bridge under the title: the Forge Star's light pours up it and
#    Czernobog staggers in it. LOW behind the toys: he reels, steaming, eyes flaring.
func _s1() -> Dictionary:
	var sh := {"n": 1, "in": {"kind": "dip", "dur": 0.4, "open": 1.6}, "line": false, "len": 6.9,
		"setup": func(): summit_state(0.0, 0.0),
		"music": {"track": GLOOM_MUSIC, "fade": 1.2, "vol": 0.5},
		"cam": {"from": cam(sp(Vector3(3.8, 1.4, 15.5)), sp(Vector3(0, 4.6, -8.0)), 46.0),
			"to": cam(sp(Vector3(2.8, 1.8, 11.5)), sp(Vector3(0, 5.0, -8.0)), 44.0), "move": 3.0, "ease": "inout"}}
	E(sh, 0.5, func():
		LOOK.chapter_title(p, "Finale", "Every Toy Is Home", 1.5)
		p.sfx_file(SPARKLE, 0.9, 0.4))
	E(sh, 0.7, func():
		# the light swells up the bridge
		tw(summit_light).tween_property(summit_light, "light_energy", 2.4, 3.6).set_trans(Tween.TRANS_SINE)
		tw(summit).tween_property(summit, "light_k", 1.0, 3.0).set_trans(Tween.TRANS_SINE)
		starlight_to(1.0, 2.2)
		tw(pip).tween_property(pip, "glow", 1.4, 2.0)
		p.sfx_file("charge", 0.7, 0.45))
	E(sh, 1.7, func():
		# it reaches him: eyes flare, he turns his face from it, arms up
		var t: Tween = tw(giant)
		t.tween_property(giant, "eye", 2.0, 0.25)
		giant.look_at_dir = Vector3(0.75, 0.45, 0.25).normalized()
		tw(giant).tween_property(giant, "look", 0.8, 0.5).set_trans(Tween.TRANS_SINE)
		tw(giant).tween_property(giant, "arms", 0.6, 0.5).set_trans(Tween.TRANS_BACK)
		summit.steam.emitting = true
		p.sfx_file(mv("czernobog-huff"), 0.8, 0.7))
	cut(sh, 2.7, {"from": cam(sp(Vector3(1.3, 0.75, 6.4)), sp(Vector3(0, 5.6, -8.5)), 48.0),
		"to": cam(sp(Vector3(1.1, 0.7, 5.8)), sp(Vector3(0, 6.0, -8.5)), 46.0), "move": 3.8, "ease": "inout"})
	E(sh, 2.9, func():
		# he staggers back a step, the ground shakes
		var t: Tween = tw(gz_root)
		t.tween_property(gz_root, "rotation:x", -0.14, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw(gz_root).tween_property(gz_root, "position:z", sp(GZ_AT).z - 0.9, 0.6).set_trans(Tween.TRANS_SINE)
		p.sfx_file(mv("czernobog-wings"), 0.75, 0.6)
		p.sfx_file(mv("stone-rumble"), 0.8, 0.5)
		p.shake(0.25))
	E(sh, 3.6, func(): p.music(MUSIC, 2.2, 0.6))
	E(sh, 4.0, func():
		# and reels again, wobbling, eyes guttering
		var t: Tween = tw(gz_root)
		t.tween_property(gz_root, "rotation:z", 0.07, 0.35).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(gz_root, "rotation:x", -0.2, 0.35)
		t.tween_property(gz_root, "rotation:z", -0.04, 0.5).set_trans(Tween.TRANS_SINE)
		tw(giant).tween_property(giant, "arms", 0.95, 0.3)
		var te: Tween = tw(giant)
		te.tween_property(giant, "eye", 0.7, 0.2)
		te.tween_property(giant, "eye", 1.6, 0.25)
		te.tween_property(giant, "eye", 1.0, 0.4)
		p.sfx_file(mv("czernobog-huff"), 0.68, 0.6))
	E(sh, 4.5, func():
		# the toys hold their ground in the glare
		hero_a.pose_to({"p_arm_f": 0.9, "p_lean": 0.18, "p_head": -0.1}, 0.3)
		for i in range(1, team.size()):
			team[i].pose_to({"p_lean": 0.22, "p_arm_out": 0.3}, 0.3)
		pip.hop(0.14, 0.3))
	return sh

# 2. Far off on Mount Gloom the starlight lands: the forge's seam climbs and it splits with a
#    boom. CLOSE on Wanda, chained by its anvil: the chains glow gold and snap.
func _s2() -> Dictionary:
	var fv: Dictionary = gloom.far_view()
	var push: Vector3 = fv.pos + (fv.look - fv.pos) * 0.12
	var sh := {"n": 2, "in": DIP5, "line": false, "len": 7.0,
		"setup": _s2_setup,
		"cam": {"from": fv, "to": {"pos": push, "look": fv.look, "fov": 36.0}, "move": 2.4, "ease": "inout"}}
	E(sh, 0.4, func():
		# the light from the bridge reaches the Gloom
		p.flash(0.22, 0.9, GOLD)
		var t: Tween = tw(gloom.key)
		t.tween_property(gloom.key, "light_color", Color(1.0, 0.86, 0.6), 0.4)
		t.parallel().tween_property(gloom.key, "light_energy", 1.5, 0.4)
		p.sfx_file(SPARKLE, 0.85, 0.5))
	E(sh, 1.1, func(): tw(fs).tween_property(fs, "crack", 0.35, 0.9).set_trans(Tween.TRANS_SINE))
	cut(sh, 2.0, {"from": cam(fg(Vector3(2.2, 3.2, 21.5)), fg(Vector3(0, 5.0, 3.0)), 42.0),
		"to": cam(fg(Vector3(1.8, 3.0, 19.5)), fg(Vector3(0, 5.2, 3.0)), 42.0), "move": 2.2, "ease": "inout"})
	E(sh, 2.15, func():
		var t: Tween = tw(fs)
		t.tween_property(fs, "crack", 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		p.sfx_file(mv("stone-rumble"), 1.0, 0.7)
		p.shake(0.15))
	E(sh, 3.15, func():
		# CRACK: the halves lean apart, starlight blazing between them
		tw(fs).tween_property(fs, "split", 1.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var t: Tween = tw(gloom)
		t.tween_property(gloom, "forge_glow", 2.2, 0.15)
		t.tween_property(gloom, "forge_glow", 1.3, 1.2)
		Props.sparks(p.world, fg(Vector3(0, 3.5, 5.2)), 110, Color(2.6, 1.9, 0.7), 6.0)
		p.sfx_file("boom", 0.85, 0.8)
		p.sfx_file("impact", 0.8, 0.5)
		p.shake(0.6)
		p.flash(0.4, 0.6, GOLD))
	cut(sh, 4.2, {"from": cam(fg(Vector3(-1.2, 1.0, 10.6)), fg(Vector3(0.85, 0.9, 7.25)), 32.0),
		"to": cam(fg(Vector3(-1.05, 0.98, 10.3)), fg(Vector3(0.82, 0.9, 7.2)), 31.0), "move": 2.8, "ease": "inout"})
	E(sh, 4.2, func(): _close_light())
	E(sh, 4.4, func():
		var w = cast.get("witch")
		tw(chains).tween_property(chains, "glow", 1.0, 1.0).set_trans(Tween.TRANS_SINE)
		if w:
			w.pose_to({"p_head": -0.35, "p_lean": 0.1, "p_tremble": 0.25}, 0.3)
		p.sfx_file("charge", 1.3, 0.5))
	E(sh, 5.5, func():
		# SNAP
		var w = cast.get("witch")
		chains.snap(gloom)
		Props.sparks(p.world, fg(WG) + Vector3(0, 0.75, 0), 60, Color(2.6, 1.9, 0.7), 3.0)
		p.sfx_file(mv("glass-pop"), 0.8, 0.8)
		p.sfx_file("impact", 1.4, 0.4)
		if w:
			w.hop(0.22, 0.32)
			w.pose_to({"p_arm_out": 0.95, "p_arm_f": 0.55, "p_head": 0.3, "p_jaw": 0.45, "p_tremble": 0.0, "p_lean": -0.12}, 0.18, 0.9, 0.5))
	return sh

func _s2_setup() -> void:
	clear_all()
	go("gloom")
	gloom.key.light_color = Color(0.74, 0.74, 0.78)
	gloom.key.light_energy = 1.0
	gloom.forge_glow = 1.0
	fs.reset()
	chains.reset()
	zoo.shut_all()
	_riders_home()
	var w = cast.get("witch")
	if w:
		put(w, fg(WG), fg(Vector3(-1.4, 0, 11.4)))
		w.pose_to({"p_head": -0.22, "p_lean": 0.06, "p_tremble": 0.1}, 0.01)

# 3. Wanda, free, dusts off her hat and grins. "Ha! Starlight never did like chains."
func _s3() -> Dictionary:
	var wp := fg(WG)
	var sh := {"n": 3, "in": CUT, "setup": _s3_setup,
		"cam": {"from": cam(fg(Vector3(-0.5, 1.05, 9.9)), wp + Vector3(0, 1.0, 0), 33.0),
			"to": cam(fg(Vector3(-0.38, 1.02, 9.55)), wp + Vector3(0, 1.02, 0), 32.0), "move": 2.0, "ease": "inout"},
		"line_at": 2.6, "hold": hold_for(3, 1.7)}
	for i in 3:
		E(sh, 0.35 + 0.42 * i, _pat.bind(i == 2))
	E(sh, 1.75, func():
		var w = cast.get("witch")
		if w:
			w.pose_to({"p_head": 0.16, "p_jaw": 0.25, "p_lean": -0.06, "p_excite": 0.4, "p_arm_f": 0.0, "p_arm_out": 0.1}, 0.3))
	after_line(sh, 0.1, func():
		var w = cast.get("witch")
		p.sfx_file(mv("wanda-cackle"), 1.0, 0.7)
		if w:
			w.laugh(1.3))
	return sh

func _s3_setup() -> void:
	clear_all()
	go("gloom")
	gloom.key.light_color = Color(0.92, 0.84, 0.7)
	gloom.key.light_energy = 1.3
	gloom.forge_glow = 1.3
	fs.reset()
	fs.crack = 1.0
	fs.split = 1.0
	_close_light()
	chains.visible = false
	zoo.shut_all()
	_riders_home()
	var w = cast.get("witch")
	if w:
		put(w, fg(WG), fg(Vector3(-0.5, 0, 9.9)))

## the split forge's light, toned for a close shot in front of it (the gold glare would wash the
## frame out from a few metres away)
func _close_light() -> void:
	(fs.halo.material_override as ShaderMaterial).set_shader_parameter("energy", 0.45)
	gloom.key.light_color = Color(0.95, 0.86, 0.72)
	gloom.key.light_energy = 1.0
	gloom.forge_glow = 1.1

## one pat on the hat brim, the last one with a puff of Gloom dust
func _pat(dust: bool) -> void:
	var w = cast.get("witch")
	if w == null:
		return
	w.pose_to({"p_arm_f": 1.25, "p_arm_out": 0.15, "p_head": -0.14}, 0.12, 0.06, 0.16)
	p.sfx_file("press", 1.6, 0.25)
	puff(w.at + Vector3(0, w.height() * 0.92, 0), Color(0.7, 0.7, 0.74, 0.55) if dust else Color(0.7, 0.7, 0.74, 0.3))

# 4. Five worlds, a quick cut each: the last Shadow Twins pop into gold sparkles.
const BEAT := 1.65
func _s4() -> Dictionary:
	var sh := {"n": 4, "in": DIP5, "line": false, "len": BEAT * 5.0 + 0.3,
		"setup": func():
			clear_all()
			_s4_world(0),
		"cam": _mcam(0)}
	for i in range(1, 5):
		cut(sh, BEAT * i, _mcam(i))
		E(sh, BEAT * i, _s4_world.bind(i))
	for i in 5:
		E(sh, BEAT * i + 0.12, _s4_giggle.bind(i), true)
		for j in 3:
			E(sh, BEAT * i + 0.7 + 0.24 * j, _s4_pop.bind(i, j), true)
	return sh

func _mcam(i: int) -> Dictionary:
	if i == 0:
		return {"from": cam(Vector3(-0.9, 1.0, 4.6), Vector3(-0.9, 0.45, 0.6), 40.0),
			"to": cam(Vector3(-0.9, 0.95, 4.2), Vector3(-0.9, 0.45, 0.6), 39.0), "move": BEAT}
	var b: Vector3 = MONT_AT[WORLDS[i]]
	return {"from": cam(b + Vector3(0.3, 1.3, 5.2), b + Vector3(0, 0.6, 0), 40.0),
		"to": cam(b + Vector3(0.25, 1.2, 4.7), b + Vector3(0, 0.6, 0), 39.0), "move": BEAT}

func _s4_marks(i: int) -> Array:
	if i == 0:
		return [Vector3(-2.05, 0, 0.75), Vector3(-0.9, 0, 1.3), Vector3(0.25, 0, 0.6)]
	var b: Vector3 = MONT_AT[WORLDS[i]]
	return [b + Vector3(-1.3, 0, 0.15), b + Vector3(0, 0, -0.35), b + Vector3(1.3, 0, 0.2)]

func _s4_world(i: int) -> void:
	go(WORLDS[i])
	for wid in crit:
		for c in crit[wid]:
			c.visible = false
	var marks := _s4_marks(i)
	var cams := _mcam(i)
	for j in 3:
		var c = crit[WORLDS[i]][j]
		c.place(marks[j])
		c.face(cams.from.pos)
		c.lit = 1.0
		c.eyes_on = 1.0 if WORLDS[i] == "home" else 0.0   # only the Rexlets' eyes are mapped
		c.visible = true
	p.flash(0.14, 0.35, GOLD)
	p.sfx_file(SPARKLE, 1.3 + 0.08 * i, 0.3)

func _s4_giggle(i: int) -> void:
	for c in crit[WORLDS[i]]:
		if c.visible:
			c.giggle(2)

func _s4_pop(i: int, j: int) -> void:
	var c = crit[WORLDS[i]][j]
	if not c.visible:
		return
	c.visible = false
	FX.pop_burst(p.world, c.global_position + Vector3(0, 0.45, 0), 0.9)
	p.sfx_file("pop", 1.0 + 0.12 * j + 0.05 * i, 0.6)
	p.sfx_file(mv("glass-pop"), 1.4 + 0.1 * j, 0.25)

# 5. The Gloom Zoo: Wanda zaps, every cage swings open, a rainbow streams up out of the Gloom
#    and the toys ride it home, Wanda at the front. The toy box: it pours into the TwinForge
#    and out they pop, Wanda first; a big cheer.
func _s5() -> Dictionary:
	var rides := hero != "witch" and cast.has("witch")
	var sh := {"n": 5, "in": DIP5, "line": false, "setup": _s5_setup,
		"cam": {"from": cam(gl(Vector3(1.0, 1.5, 19.5)), gl(Vector3(1.0, 2.7, 9.0)), 44.0),
			"to": cam(gl(Vector3(1.0, 1.45, 19.0)), gl(Vector3(1.0, 2.8, 9.0)), 44.0), "move": 2.4, "ease": "inout"}}
	if rides:
		E(sh, 0.35, func():
			var w = cast.witch
			w.pose_to({"p_arm_f": 1.2, "p_arm_out": 0.6, "p_lean": -0.1}, 0.2, 0.7, 0.4)
			Props.sparks(p.world, w.at + Vector3(0, 1.4, -0.2), 50, Color(2.6, 1.9, 0.7), 3.5)
			p.sfx_file(mv("wanda-zap"), 1.0, 0.7))
	E(sh, 0.7, _s5_open)
	E(sh, 1.6, func():
		rb1.visible = true
		tw(rb1).tween_property(rb1, "head", 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		p.sfx_file("whoosh-big", 1.2, 0.5)
		p.sfx_file(SPARKLE, 1.0, 0.6))
	if rides:
		E(sh, 1.8, _s5_wanda_ride)
	E(sh, 2.0, _s5_riders)
	E(sh, 2.6, func():
		p.recam({"to": cam(gl(Vector3(0.2, 1.2, 22.0)), gl(Vector3(3.2, 7.5, 11.5)), 50.0), "move": 2.3, "ease": "inout"}, "glide"))
	var t_home := 5.0
	cut(sh, t_home, {"from": cam(Vector3(2.3, 3.1, -1.3), Vector3(-1.4, 2.0, -6.5), 46.0),
		"to": cam(Vector3(2.1, 3.0, -1.6), Vector3(-1.5, 1.9, -6.5), 45.0), "move": 4.0, "ease": "inout"})
	E(sh, t_home, _s5_home)
	E(sh, t_home + 0.05, func():
		rb2.visible = true
		tw(rb2).tween_property(rb2, "head", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
		p.sfx_file("whoosh", 1.0, 0.5))
	var t := t_home + 0.55
	if rides:
		E(sh, t, _s5_wanda_lands)
		t += 0.35
	for i in landers.size():
		E(sh, t + 0.26 * i, _s5_land.bind(i))
	var t_cheer := t + 0.26 * landers.size() + 0.55
	E(sh, t_cheer, func():
		for a in landers + ([cast.witch] if rides else []):
			if a.visible:
				a.cheer(0.9)
		pip.hop(0.2, 0.35)
		p.sfx_file("cheer", 1.0, 0.8)
		p.sfx_file(mv("toy-trumpet"), 1.0, 0.5))
	E(sh, t_cheer + 0.4, func(): tw(rb2).tween_property(rb2, "tail", 1.0, 1.0).set_trans(Tween.TRANS_SINE), true)
	sh["len"] = maxf(t_cheer + 1.7, t_home + 3.0)
	return sh

func _s5_setup() -> void:
	clear_all()
	go("gloom")
	gloom.key.light_color = Color(0.92, 0.84, 0.7)
	gloom.key.light_energy = 1.3
	gloom.forge_glow = 1.3
	fs.reset()
	fs.crack = 1.0
	fs.split = 1.0
	_close_light()
	chains.visible = false
	zoo.shut_all()
	_riders_home()
	rb1.head = 0.0
	rb1.tail = 0.0
	rb2.head = 0.0
	rb2.tail = 0.0
	var w = cast.get("witch")
	if w and hero != "witch":
		put(w, gl(ZOO_FRONT), gl(ZOO_AT + Vector3(0, 0, 0.5)))

## every toy in its cage
func _riders_home() -> void:
	for i in riders.size():
		var r: Node3D = riders[i]
		r.position = ZOO_AT + zoo.spots[i]
		r.rotation = Vector3.ZERO
		r.visible = true

## the cage doors swing open from the middle out, the gloom glow behind them turning gold
func _s5_open() -> void:
	var mid := (FX.ZooWall.COLS - 1) * 0.5
	for i in zoo.open.size():
		var c: int = i % FX.ZooWall.COLS
		var r: int = i / FX.ZooWall.COLS
		var d := absf(float(c) - mid) * 0.09 + float(r) * 0.05
		var t: Tween = tw(zoo)
		t.tween_interval(d)
		t.tween_callback(zoo.swing.bind(i, 0.45))
	tw(zoo).tween_property(zoo, "freed", 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	p.sfx_file("block", 1.9, 0.35)
	var ts: Tween = tw(zoo)
	ts.tween_interval(0.25)
	ts.tween_callback(func(): p.sfx_file("block", 2.2, 0.3))
	ts.tween_interval(0.5)
	ts.tween_callback(func(): p.sfx_file("cheer", 1.15, 0.6))

func _s5_wanda_ride() -> void:
	var w = cast.witch
	w.no_steps()
	w.pose_to({"p_arm_out": 0.8, "p_arm_f": 0.4, "p_lean": 0.25, "p_head": 0.2, "p_excite": 0.6}, 0.25)
	p.sfx_file(mv("wanda-cackle"), 1.1, 0.6)
	var t: Tween = tw(w)
	t.tween_method(func(u: float):
		var a: Vector3 = rb1.point(u)
		w.at = a + Vector3(0, 0.08, 0)
		w.yaw = w.yaw_to(a, rb1.point(minf(1.0, u + 0.03))), 0.02, 1.0, 2.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): w.visible = false)

func _s5_riders() -> void:
	var mid := (FX.ZooWall.COLS - 1) * 0.5
	for i in riders.size():
		var c: int = i % FX.ZooWall.COLS
		var r: int = i / FX.ZooWall.COLS
		_ride_fig(riders[i], riders[i].global_position, absf(float(c) - mid) * 0.06 + float(r) * 0.12, 2.0)

func _ride_fig(r: Node3D, from: Vector3, delay: float, dur: float) -> void:
	var p0: Vector3 = rb1.point(0.0)
	var t: Tween = tw(r)
	t.tween_interval(delay)
	t.tween_method(func(k: float):
		var q := from.lerp(p0, k)
		q.y += sin(k * PI) * 1.1
		r.global_position = q, 0.0, 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_method(func(u: float): _place_rider(r, u), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): r.visible = false)

func _place_rider(r: Node3D, u: float) -> void:
	var a: Vector3 = rb1.point(u)
	var b: Vector3 = rb1.point(minf(1.0, u + 0.02))
	r.global_position = a + Vector3(0, 0.1, 0)
	var d := b - a
	d.y = 0.0
	if d.length() > 0.01:
		r.global_basis = Basis.looking_at(-d.normalized())

## cut to the toy box: the rainbow pours down into the TwinForge
func _s5_home() -> void:
	kill_tweens()
	for r in riders:
		r.visible = false
	rb1.visible = false
	for a in everyone():
		a.visible = false
	go("home")
	box.lid_open = 1.0
	box.star.bright = 1.3
	door(0.0)
	rb2.head = 0.0
	rb2.tail = 0.0
	pip_at(Vector3(0.3, 2.3, -5.6), FORGE_TOP + Vector3(0, 0.5, 0), 1.2)

## out of the TwinForge in a flash, onto the plinth
func _pop_out(a, to: Vector3, h: float) -> void:
	put(a, FORGE_TOP, to)
	a.no_steps()
	a.shrink = 0.01
	tw(a).tween_property(a, "shrink", 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	a.leap_to(to, h, 0.55, 0.0, func(): p.sfx_file("land", 1.3, 0.35))
	FX.pop_burst(p.world, FORGE_TOP + Vector3(0, 0.9, 0), 1.1)

func _s5_wanda_lands() -> void:
	var w = cast.witch
	_pop_out(w, WANDA_AT, 0.7)
	w.face(Vector3(1.5, 0.8, -3.0))
	p.sfx_file("pop", 0.9, 0.6)
	p.sfx_file(mv("wanda-cackle"), 1.05, 0.5)

func _s5_land(i: int) -> void:
	var a = landers[i]
	_pop_out(a, LAND_AT[i % LAND_AT.size()], 0.85)
	p.sfx_file("pop", 1.15 + 0.07 * i, 0.5)
	var t: Tween = tw(a)
	t.tween_interval(0.8)
	t.tween_callback(func(): a.turn_toward(Vector3(2.1, 0.0, -1.6), 0.3))

# 6. Czernobog shrinks, down, down, down. Pip: "Is he... shrinking?" Down to toy size.
func _s6() -> Dictionary:
	var pops := hero == "nightwing"
	var sh := {"n": 6, "in": DIP5, "setup": _s6_setup,
		"cam": {"from": cam(sp(Vector3(1.8, 0.75, 4.6)), sp(Vector3(0, 4.2, -7.5)), 46.0),
			"to": cam(sp(Vector3(1.6, 0.8, 4.2)), sp(Vector3(0, 3.6, -6.5)), 45.0), "move": 1.6, "ease": "inout"},
		"line_at": 2.7, "hold": hold_for(6, 5.0 if pops else 2.4)}
	E(sh, 0.35, _shrink.bind(7.0, -7.2, 0.8))
	E(sh, 1.25, _shrink.bind(4.2, -5.6, 1.0))
	E(sh, 1.45, func():
		for i in team.size():
			team[i].gasp(0.6)
		pip_flinch(sp(GZ_AT)))
	cut(sh, 1.95, {"from": cam(sp(Vector3(1.75, 1.45, -1.55)), sp(Vector3(0.45, 1.25, 0.7)), 38.0),
		"to": cam(sp(Vector3(1.72, 1.45, -1.5)), sp(Vector3(0.45, 1.25, 0.7)), 37.6), "move": 0.15, "ease": "inout"})
	E(sh, 2.1, func():
		tw(pip).tween_property(pip, "squint", 0.8, 0.3)
		pip.face(sp(Vector3(1.2, 1.4, -2.2))))
	cut_after_line(sh, 0.15, {"from": cam(sp(Vector3(2.4, 0.85, -0.5)), sp(Vector3(0, 1.0, -3.4)), 44.0),
		"to": cam(sp(Vector3(2.2, 0.7, -0.7)), sp(Vector3(0, 0.6, -2.4)), 42.0), "move": 2.0, "ease": "inout"})
	after_line(sh, 0.3, _shrink.bind(2.0, -3.6, 1.4))
	after_line(sh, 0.95, func():
		_shrink(TINY, TINY_AT.z, 2.0)
		p.sfx_file(mv("slide-whistle"), 0.9, 0.5)
		tw(pip).tween_property(pip, "squint", 0.0, 0.2))
	if pops:
		# playing as Czernobog: the last giant shadow pops, and the rip zips shut
		after_line(sh, 1.75, func():
			gz_root.visible = false
			FX.pop_burst(p.world, gz_root.global_position + Vector3(0, 0.45, 0), 2.2)
			p.sfx_file("pop", 0.8, 0.8)
			p.sfx_file(mv("glass-pop"), 0.9, 0.6)
			for a in team:
				a.cheer(0.8))
		cut_after_line(sh, 2.4, {"from": cam(sp(Vector3(1.4, 0.75, 4.6)), sp(Vector3(0, 5.2, -14.0)), 56.0),
			"to": cam(sp(Vector3(1.3, 0.7, 5.0)), sp(Vector3(0, 5.6, -14.0)), 56.0), "move": 3.0, "ease": "inout"})
		after_line(sh, 2.5, _close_rip)
	else:
		after_line(sh, 1.7, func():
			for a in team:
				a.pose_to({"p_lean": 0.25, "p_head": -0.25}, 0.3))
	return sh

func _s6_setup() -> void:
	summit_state(1.0, 0.0)
	summit.steam.emitting = true
	giant.set_meta("starlit", 1.0)
	starlight(1.0)
	giant.eye = 1.3
	gz_root.rotation = Vector3(-0.12, 0, 0.03)
	hero_a.pose_to({"p_lean": 0.15}, 0.01)

## one shrink: down to `tall` metres with a wobble, a stumble forward to z, a sound `pitch`
func _shrink(tall: float, z: float, pitch: float) -> void:
	var s := tall / Gloom.GIANT_H
	var t: Tween = tw(gz_root)
	t.tween_property(gz_root, "scale", Vector3.ONE * s, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw(gz_root).tween_property(gz_root, "position:z", sp(Vector3(0, 0, z)).z, 0.5).set_trans(Tween.TRANS_SINE)
	tw(gz_root).tween_property(gz_root, "rotation", Vector3(0.05, 0, -0.06 * pitch), 0.3).set_trans(Tween.TRANS_SINE)
	var ta: Tween = tw(giant)
	ta.tween_property(giant, "arms", 0.95, 0.15)
	ta.tween_property(giant, "arms", 0.25, 0.4)
	var te: Tween = tw(giant)
	te.tween_property(giant, "eye", 1.9, 0.1)
	te.tween_property(giant, "eye", 1.1, 0.4)
	giant.look = 0.0
	summit.steam.emitting = tall > 3.0
	var tl: Tween = tw(gz_root)
	tl.tween_interval(0.5)
	tl.tween_callback(func(): starlight(float(giant.get_meta("starlit", 1.0))))
	summit.aim_beam(sp(Vector3(0, -6.0, 38.0)), sp(Vector3(0, tall * 0.6, z)))
	tw(summit).tween_property(summit, "light_k", clampf(tall / GIANT_TALL, 0.25, 1.0), 0.5)
	p.sfx_file(mv("gravity-vwoom"), pitch, 0.6)
	p.sfx_file(mv("czernobog-huff"), 0.7 + 0.5 * pitch, 0.45)

## the last rip zips shut, and the colour floods back into the sky
func _close_rip() -> void:
	rip.flash_now()
	tw(rip).tween_property(rip, "zip", 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	p.sfx_file("whoosh-big", 0.8, 0.6)
	p.sfx_file(mv("slide-whistle"), 1.3, 0.4)
	var t: Tween = tw(summit)
	t.tween_interval(1.2)
	t.tween_callback(func():
		p.sfx_file(SPARKLE, 1.0, 0.8)
		p.sfx_file("level-up", 1.0, 0.5)
		p.music_level(0.95, 1.2)
		p.flash(0.25, 1.2, Color(1.0, 0.95, 0.85)))
	t.tween_property(summit, "sky", 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(summit, "light_k", 0.0, 1.6)
	t.parallel().tween_property(summit_env, "adjustment_saturation", 1.12, 2.0).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(summit_env, "ambient_light_energy", 0.55, 2.0)
	t.parallel().tween_property(summit_light, "light_energy", 1.4, 2.0)
	var tc: Tween = tw(pip)
	tc.tween_interval(1.6)
	tc.tween_callback(func():
		for i in team.size():
			var a = team[i]
			var tt: Tween = tw(a)
			tt.tween_interval(0.08 * i)
			tt.tween_callback(func(): a.cheer(0.9))
		pip.hop(0.2, 0.35))

# 7. Pip drops a jar over him; he taps the glass, grumpy. "Gotcha." The rip zips shut and the
#    colour floods back into the sky.
func _s7() -> Dictionary:
	var sh := {"n": 7, "in": CUT, "setup": _s7_setup,
		"cam": {"from": cam(sp(Vector3(0.75, 0.5, -0.35)), sp(Vector3(0, 0.75, -2.0)), 40.0),
			"to": cam(sp(Vector3(0.7, 0.52, -0.55)), sp(Vector3(0, 0.8, -2.0)), 38.0), "move": 2.0, "ease": "inout"},
		"line_at": 3.1, "hold": hold_for(7, 4.4)}
	E(sh, 0.4, func():
		# Pip brings the jar down over him
		var top := sp(TINY_AT + Vector3(0, 1.3, 0))
		tw(jar).tween_property(jar, "global_position", top, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw(pip).tween_property(pip, "at", top + Vector3(0, 1.3, 0), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		giant.look_at_dir = Vector3(0, 0.9, 0.3).normalized()
		tw(giant).tween_property(giant, "look", 0.8, 0.4)
		p.sfx_file(SPARKLE, 1.5, 0.3))
	E(sh, 1.15, func():
		# ...and drops it: THUNK
		var t: Tween = tw(jar)
		t.tween_property(jar, "global_position", sp(TINY_AT), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(func():
			jar.thunk()
			p.sfx_file("block", 0.85, 0.7)
			p.sfx_file("land", 1.0, 0.5)
			p.shake(0.15)
			giant.eye = 1.9
			tw(giant).tween_property(giant, "eye", 1.2, 0.4))
		pip.hop(0.18, 0.3))
	for i in 4:
		E(sh, 1.75 + 0.3 * i, _tap.bind(i))
	E(sh, 1.7, func():
		giant.look_at_dir = Vector3(0, 0.1, 1).normalized()
		p.sfx_file(mv("czernobog-huff"), 2.3, 0.3))
	cut(sh, 2.3, {"from": cam(sp(Vector3(1.05, 1.15, -0.45)), sp(Vector3(0.12, 1.05, -1.95)), 36.0),
		"to": cam(sp(Vector3(1.03, 1.15, -0.5)), sp(Vector3(0.12, 1.07, -1.95)), 35.6), "move": 0.2, "ease": "inout"})
	E(sh, 2.45, func():
		var to := sp(TINY_AT + Vector3(0.4, 1.55, 0.18))
		tw(pip).tween_property(pip, "at", to, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pip.face(sp(Vector3(1.05, 1.15, -0.45)))
		tw(pip).tween_property(pip, "squint", 0.5, 0.3))
	pip_bounce(2.8, sh.ev, 0.1)
	after_line(sh, 0.05, func(): tw(pip).tween_property(pip, "squint", 0.0, 0.2))
	cut_after_line(sh, 0.35, {"from": cam(sp(Vector3(1.4, 0.75, 4.6)), sp(Vector3(0, 5.2, -14.0)), 56.0),
		"to": cam(sp(Vector3(1.3, 0.7, 5.0)), sp(Vector3(0, 5.6, -14.0)), 56.0), "move": 3.6, "ease": "inout"})
	after_line(sh, 0.45, _close_rip)
	return sh

func _s7_setup() -> void:
	summit_state(0.5, 0.0)
	giant_at(TINY, sp(TINY_AT))
	gz_root.rotation = Vector3.ZERO
	giant.eye = 1.2
	summit.light_k = 0.3
	giant.set_meta("starlit", 0.6)
	starlight(0.6)
	jar.visible = true
	jar.scale = Vector3.ONE
	jar.global_position = sp(TINY_AT + Vector3(0, 2.7, 0))
	pip_at(sp(TINY_AT + Vector3(0, 4.0, 0)), sp(Vector3(0.75, 0.45, 0.1)), 1.1)
	for a in team:
		a.face(sp(TINY_AT))
		a.pose_to({"p_lean": 0.22, "p_head": -0.3}, 0.01)

## tiny Czernobog taps the glass, grumpy
func _tap(i: int) -> void:
	var t: Tween = tw(giant)
	t.tween_property(giant, "arms", 1.0, 0.1)
	t.tween_property(giant, "arms", 0.75, 0.15)
	p.sfx_file("select", 2.5 + 0.1 * (i % 2), 0.3)
	if i == 2:
		p.sfx_file(mv("czernobog-huff"), 2.6, 0.25)
		tw(giant).tween_property(giant, "eye", 1.6, 0.1)

# 8. Back at the TwinForge: Wanda hammers the anvils and forges a glowing star engine. "There.
#    A real way home. For real this time." It flies out of the Star Bridge door, up the bridge,
#    into the Hunter's ship; its engines flare gold.
func _s8() -> Dictionary:
	var sh := {"n": 8, "in": DIP5, "setup": _s8_setup,
		"cam": {"from": cam(Vector3(-3.4, 1.95, -4.55), Vector3(-0.85, 1.35, -6.8), 38.0),
			"to": cam(Vector3(-3.2, 1.9, -4.75), Vector3(-0.9, 1.45, -6.8), 36.0), "move": 3.0, "ease": "inout"},
		"line_at": 3.9, "hold": hold_for(8, 3.7)}
	_strike(sh, 0.35, false)
	_strike(sh, 1.2, false)
	_strike(sh, 2.05, true)
	E(sh, 2.75, func():
		# the glowing lump jumps up off the anvil as a star engine
		ingot.visible = false
		engine.visible = true
		engine.glow = 1.0
		engine.global_position = ANVIL_TOP + Vector3(0, 0.2, 0)
		engine.global_basis = Basis.looking_at(Vector3(1, 0, 0.4).normalized())
		engine.scale = Vector3.ONE * 0.01
		var t: Tween = tw(engine)
		t.tween_property(engine, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(engine, "global_position", ENGINE_HOVER, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		FX.pop_burst(p.world, ANVIL_TOP + Vector3(0, 0.3, 0), 1.0)
		p.flash(0.2, 0.4, GOLD)
		p.sfx_file(SPARKLE, 1.1, 0.7)
		p.sfx_file("reward", 1.0, 0.5)
		var w = cast.get("witch")
		if w:
			w.pose_to({"p_head": 0.25, "p_lean": -0.1, "p_arm_f": 0.0, "p_jaw": 0.3}, 0.3))
	E(sh, 3.2, func():
		for a in everyone():
			if a.visible and a != cast.get("witch"):
				a.pose_to({"p_head": 0.25, "p_excite": 0.5}, 0.3, 1.0, 0.5))
	cut_after_line(sh, 0.1, {"from": cam(Vector3(-3.0, 2.9, -3.4), Vector3(0.8, 1.4, -7.6), 44.0),
		"to": cam(Vector3(-2.9, 2.85, -3.5), Vector3(1.0, 1.45, -7.7), 44.0), "move": 1.2, "ease": "inout"})
	after_line(sh, 0.2, _s8_launch)
	cut_after_line(sh, 1.3, {"from": cam(sp(Vector3(0.2, 2.3, 10.5)), sp(Vector3(-5.2, 1.3, 3.2)), 42.0),
		"to": cam(sp(Vector3(0.0, 2.25, 10.0)), sp(Vector3(-5.4, 1.3, 3.0)), 41.0), "move": 2.4, "ease": "inout"})
	after_line(sh, 1.3, _s8_summit)
	return sh

func _s8_setup() -> void:
	home_state()
	door(1.0)
	var w = cast.get("witch")
	if w:
		put(w, WANDA_AT, ANVIL_TOP)
		hammer.visible = true
		hammer.rotation = Vector3(0, 0, -1.2)
	ingot.visible = true
	ingot.scale = Vector3.ONE
	var h = cast.get("payne")
	if h:
		put(h, DOOR_IN + Vector3(0, 0, 0.25), WANDA_AT)
	var rest: Array = []
	for a in everyone():
		if a != w and a != h:
			rest.append(a)
	spread(rest, BOX8, WANDA_AT)
	if hero == "witch":
		pip_at(ANVIL_TOP + Vector3(0.35, 0.8, 0.55), Vector3(-3.4, 1.9, -4.55), 1.0)
	else:
		pip_at(Vector3(0.2, 2.1, -5.5), ANVIL_TOP, 1.0)

## one hammer blow on the glowing lump (style_a's strike, on this film's ingot)
func _strike(sh: Dictionary, t0: float, last: bool) -> void:
	E(sh, t0, func():
		var w = cast.get("witch")
		if w and hammer:
			w.pose_to({"p_arm_f": 1.3, "p_lean": -0.12}, 0.32)
			tw(hammer).tween_property(hammer, "rotation:z", 1.45, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT))
	E(sh, t0 + 0.42, func():
		var w = cast.get("witch")
		if w and hammer:
			w.pose_to({"p_arm_f": -0.25, "p_lean": 0.18, "p_squash": 0.05}, 0.12, 0.18, 0.35)
			tw(hammer).tween_property(hammer, "rotation:z", -0.78, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN))
	E(sh, t0 + 0.55, func():
		Props.sparks(p.world, ANVIL_TOP + Vector3(0, 0.1, 0), 70 if last else 44)
		p.sfx_file("block", 1.35 if last else 1.7, 0.55)
		p.sfx_file("hit-1", 1.9, 0.25)
		ingot.scale = Vector3(1.25, 0.7, 1.25)
		(ingot.material_override as StandardMaterial3D).emission_energy_multiplier = 2.0 + (2.0 if last else 1.0)
		tw(ingot).tween_property(ingot, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if hammer:
			tw(hammer).tween_property(hammer, "rotation:z", -0.55, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))

## it zooms across the box and out of the Star Bridge door
func _s8_launch() -> void:
	var a: Vector3 = engine.global_position
	var c := Vector3(0.6, 2.2, -7.2)
	var b := Vector3(2.4, 1.65, -9.4)
	engine.trail.emitting = true
	var t: Tween = tw(engine)
	t.tween_method(func(k: float):
		var q := a.lerp(c, k).lerp(c.lerp(b, k), k)
		var nx := a.lerp(c, minf(1.0, k + 0.05)).lerp(c.lerp(b, minf(1.0, k + 0.05)), minf(1.0, k + 0.05))
		engine.global_position = q
		if nx.distance_to(q) > 0.001:
			engine.global_basis = Basis.looking_at((nx - q).normalized()), 0.0, 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	p.sfx_file("whoosh", 1.2, 0.6)
	p.sfx_file("charge", 1.5, 0.35)
	for x in everyone():
		if x.visible:
			x.turn_toward(DOOR_IN, 0.35)
	tw(pip).tween_property(pip, "at", pip.at + Vector3(0.8, 0.1, -0.8), 0.9).set_trans(Tween.TRANS_SINE)

## the cutaway: up the bridge and into the Hunter's ship
func _s8_summit() -> void:
	kill_tweens()
	summit_state(0.0, 1.0)
	for a in team:
		a.visible = false
	pip.visible = false
	summit_light.light_energy = 1.4
	var ship = summit_set.ship
	var a := sp(Vector3(1.5, -4.5, 26.0))
	var c := sp(Vector3(-1.0, 0.9, 14.0))
	var b: Vector3 = ship.global_position + Vector3(0, 0.05, 3.1)
	engine.visible = true
	engine.scale = Vector3.ONE * 1.4
	engine.global_position = a
	engine.trail.emitting = true
	var t: Tween = tw(engine)
	t.tween_method(func(k: float):
		var q := a.lerp(c, k).lerp(c.lerp(b, k), k)
		var k2 := minf(1.0, k + 0.04)
		var nx := a.lerp(c, k2).lerp(c.lerp(b, k2), k2)
		engine.global_position = q
		if nx.distance_to(q) > 0.001:
			engine.global_basis = Basis.looking_at((nx - q).normalized()).scaled(Vector3.ONE * 1.4), 0.0, 1.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		engine.visible = false
		engine.trail.emitting = false
		Props.sparks(p.world, b, 70, Color(2.6, 1.9, 0.7), 4.0)
		p.flash(0.18, 0.5, GOLD)
		p.sfx_file("success", 1.0, 0.6)
		p.sfx_file("charge", 1.1, 0.4)
		var ts: Tween = tw(ship)
		ts.tween_property(ship, "thrust", 2.5, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		ts.tween_property(ship, "thrust", 1.3, 1.2).set_trans(Tween.TRANS_SINE))
	p.sfx_file("whoosh-big", 1.3, 0.45)

# 9. The Hunter in the doorway looks up at the stars, then turns and looks down at the toys.
#    "Home can wait. Somebody has to guard this bridge."
func _s9() -> Dictionary:
	var sh := {"n": 9, "in": DIP5, "setup": _s9_setup,
		"cam": {"from": cam(Vector3(1.05, 0.95, -5.3), Vector3(2.55, 2.3, -9.6), 42.0),
			"to": cam(Vector3(1.15, 0.95, -5.6), Vector3(2.5, 2.4, -9.6), 41.0), "move": 2.0, "ease": "inout"},
		"line_at": 3.7, "hold": hold_for(9, 1.4)}
	E(sh, 0.2, func():
		var h = cast.get("payne")
		if h:
			h.pose_to({"p_head": 0.42, "p_lean": -0.08}, 0.6))
	E(sh, 1.2, func():
		var h = cast.get("payne")
		if h:
			h.turn_toward(Vector3(0.4, 0.24, -5.8), 0.7)
			h.pose_to({"p_head": -0.22, "p_lean": 0.05}, 0.5)
			p.sfx_file(mv("hunter-clank"), 0.9, 0.3))
	cut(sh, 2.0, {"from": cam(Vector3(3.25, 2.05, -7.55), Vector3(0.2, 0.8, -5.4), 44.0),
		"to": cam(Vector3(3.2, 2.0, -7.45), Vector3(0.2, 0.8, -5.4), 43.0), "move": 1.0, "ease": "inout"})
	E(sh, 2.1, func():
		for a in everyone():
			if a.visible and a != cast.get("payne"):
				a.pose_to({"p_head": 0.32}, 0.3)
		pip.face(DOOR_IN + Vector3(0, 1.5, 0)))
	cut(sh, 2.9, {"from": cam(Vector3(1.3, 0.75, -5.55), Vector3(2.4, 1.5, -7.95), 34.0),
		"to": cam(Vector3(1.33, 0.75, -5.62), Vector3(2.4, 1.51, -7.95), 33.6), "move": 0.2, "ease": "inout"})
	return sh

func _s9_setup() -> void:
	home_state()
	door(1.0)
	_hunter_bits()
	var h = cast.get("payne")
	if h:
		put(h, DOOR_IN, DOOR_IN + Vector3(0.1, 0, -3.0))
	var w = cast.get("witch")
	if w:
		put(w, WANDA_AT, DOOR_IN)
	var rest: Array = []
	for a in everyone():
		if a != w and a != h:
			rest.append(a)
	spread(rest, BOX9, DOOR_IN)
	pip_at(Vector3(-0.2, 1.9, -6.0), DOOR_IN + Vector3(0, 1.4, 0), 1.0)

# 10. Remy licks his hand; the Hunter almost smiles. "Fine. You can help."
func _s10() -> Dictionary:
	var sh := {"n": 10, "in": CUT, "setup": _s10_setup,
		"cam": {"from": cam(Vector3(0.35, 1.3, -5.45), Vector3(2.1, 1.0, -7.6), 34.0),
			"to": cam(Vector3(0.45, 1.28, -5.6), Vector3(2.1, 1.02, -7.6), 33.0), "move": 2.2, "ease": "inout"},
		"line_at": 2.9, "hold": hold_for(10, 1.7)}
	E(sh, 0.45, func():
		var r = cast.get("roo")
		if r:
			var hand := hunter_hand()
			var to: Vector3 = Vector3(hand.x, 0.24, hand.z) + (r.at - Vector3(hand.x, 0.24, hand.z)).normalized() * 0.42
			r.hop(0.2, 0.32, to)
			p.sfx_file(mv("paw-stamp"), 1.3, 0.3))
	E(sh, 1.05, _lick)
	E(sh, 1.3, func():
		var h = cast.get("payne")
		if h:
			h.pose_to({"p_lean": -0.08, "p_head": -0.3}, 0.25))
	E(sh, 2.05, func():
		# the almost-smile: his visor eyes narrow and warm, a little head tilt
		var h = cast.get("payne")
		if h:
			h.pose_to({"p_head": -0.14, "p_twist": 0.12}, 0.4)
		tw(pip).tween_method(func(k: float): hunter_eyes(k * 0.7, 1.0 + 0.6 * k), 0.0, 1.0, 0.4))
	after_line(sh, 0.2, func():
		var r = cast.get("roo")
		if r:
			r.hop(0.22, 0.3)
			var t: Tween = tw(r)
			for i in 3:
				t.tween_property(r, "p_tail", 0.8, 0.12)
				t.tween_property(r, "p_tail", -0.6, 0.12)
			t.tween_property(r, "p_tail", 0.0, 0.15)
		p.sfx_file(mv("remy-bark"), 1.1, 0.6))
	return sh

func _s10_setup() -> void:
	home_state()
	door(1.0)
	_hunter_bits()
	var h = cast.get("payne")
	var r = cast.get("roo")
	if h:
		put(h, DOOR_IN, Vector3(1.3, 0.24, -6.5))
	if r:
		put(r, Vector3(1.55, 0.24, -6.9), DOOR_IN)
	pip_at(Vector3(1.0, 1.7, -6.3), DOOR_IN + Vector3(0, 1.0, 0), 0.9)
	hunter_eyes(0.0, 1.0)

## Remy rears up and licks the Hunter's hand
func _lick() -> void:
	var r = cast.get("roo")
	if r == null:
		return
	r.face(hunter_hand())
	r.pose_to({"p_lean": 0.4, "p_head": 0.42, "p_excite": 0.6}, 0.2, 0.9, 0.4)
	p.sfx_file(mv("remy-happy"), 1.0, 0.7)
	if tongue:
		var hold: Node3D = tongue.get_parent()
		var t: Tween = tw(hold)
		for i in 3:
			t.tween_property(hold, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(hold, "scale", Vector3.ONE * 0.35, 0.12)
		t.tween_property(hold, "scale", Vector3.ONE * 0.001, 0.12)
	var tt: Tween = tw(r)
	for i in 4:
		tt.tween_property(r, "p_tail", 0.7, 0.1)
		tt.tween_property(r, "p_tail", -0.5, 0.1)
	tt.tween_property(r, "p_tail", 0.0, 0.15)

# 11. Everyone together in front of the toy box under the blazing Forge Star, Wanda too. "We
#     did it! Every toy is home!" A cheer; the music swells and the film fades.
func _s11() -> Dictionary:
	var sh := {"n": 11, "in": DIP5, "setup": _s11_setup,
		"cam": {"from": cam(Vector3(0, 2.05, 4.9), Vector3(0, 1.35, -3.0), 46.0),
			"to": cam(Vector3(0, 2.1, 5.2), Vector3(0, 1.4, -3.0), 46.0), "move": 1.0, "ease": "inout",
			"drift": Vector3(0.0, 0.015, -0.1)},
		"line_at": 1.7, "hold": hold_for(11, 3.6)}
	E(sh, 0.3, func(): _cheer_all(0.05))
	pip_bounce(1.2, sh.ev, 0.16)
	after_line(sh, 0.1, func():
		_cheer_all(0.04)
		p.sfx_file(mv("toy-trumpet"), 1.1, 0.5)
		p.music_level(1.0, 0.8)
		var t: Tween = tw(box)
		t.tween_property(box.star, "bright", 1.7, 0.4).set_trans(Tween.TRANS_SINE)
		t.tween_property(box.star, "bright", 1.3, 1.2))
	after_line(sh, 1.9, func():
		p.music_stop(1.8)
		p.fade_to(1.0, 1.5))
	return sh

func _s11_setup() -> void:
	home_state()
	box.star.bright = 1.35
	var w = cast.get("witch")
	var h = cast.get("payne")
	if w:
		put(w, Vector3(-1.05, RIM_Y, -4.12), Vector3(0, 1.0, 5.0))
	if h:
		put(h, Vector3(1.7, RIM_Y, -4.12), Vector3(0, 1.0, 5.0))
		_hunter_bits()
		hunter_eyes(0.5, 1.3)
	if hero != "nightwing":
		# the jar on the rim between them, tiny Czernobog inside it, still grumpy
		jar.visible = true
		jar.scale = Vector3.ONE * 0.62
		jar.global_position = Vector3(0.35, RIM_Y, -4.12)
		giant_at(TINY * 0.62, Vector3(0.35, RIM_Y + 0.01, -4.12))
		giant.arms = 0.7
	var rest: Array = []
	for a in everyone():
		if a != w and a != h and a != hero_a:
			rest.append(a)
	rest.sort_custom(func(x, y): return x.height() < y.height())
	var order: Array = []
	if hero_a != w and hero_a != h:
		order.append(hero_a)
	order.append_array(rest)
	# Remy goes beside the Hunter's spot (the back row's right end)
	var r = cast.get("roo")
	var spots := GROUP.duplicate()
	if r and r in order and spots.size() > 8:
		order.erase(r)
		put(r, spots[8], Vector3(0, 0.5, 5.0))
		spots.remove_at(8)
	spread(order, spots, Vector3(0, 0.5, 6.0))
	pip_at(Vector3(0.0, 2.75, -2.3), Vector3(0, 1.5, 5.0), 1.3)

## a wave of cheers along the group, with gold sparkles over them
func _cheer_all(gap: float) -> void:
	var i := 0
	for a in everyone():
		if not a.visible:
			continue
		var t: Tween = tw(a)
		t.tween_interval(gap * i)
		t.tween_callback(a.cheer.bind(0.9))
		i += 1
	for x in [-2.4, 0.0, 2.4]:
		Props.sparks(p.world, Vector3(x, 3.0, -2.6), 36, Color(2.6, 1.9, 0.7), 2.5)
	p.sfx_file("cheer", 1.0, 0.8)
	p.sfx_file("level-up", 1.15, 0.4)
	pip.hop(0.2, 0.35)

## previews that start mid-way (TF_CINE_FROM / ONLY): every shot sets itself up
func jump_state(_n: int) -> void:
	kill_tweens()
