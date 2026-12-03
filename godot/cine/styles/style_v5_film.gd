## The opening film on the locked v5 script, the rest of it round the entrance (style_v5.gd,
## shots 10-16): the toy box world (4-9) and the Gloom breaking in, the Boom, the capture,
## the wake-up and the title (17-37). Shots 1-3 (the Gloom and Czernobog's throne) come from
## the Gloom world set (sets/gloom.gd, its own branch); shot 19 looks into that world through
## the rip via gloom_view() (see GLOOM_SET below), with a stand-in until the set is merged.
##
## Colour rule (Matt, Dec 2): the rip and the storm are colourless; the only colour in them is
## the Gloom's far red forge glow and Czernobog's eyes.
## Story logic the tester checks: his hand steams in the starlight (22); the toys' shadows peel
## off into the rip (24: where the Shadow Twins come from); the rip zips shut over the box (31)
## but one stays open at the far end of the Star Bridge (seen through the door before it
## slams; Forest 4, Mountaintop 4 and 14, sealed in Finale 7).
## The kid's face is never shown (the back of the head and hair on the pillow, a shoulder under the
## quilt, the pyjama arm and hand; second tester, Dec 2); the hero toy stays safe with the kid;
## the starters and the hero are never netted, tumbled or shadow-peeled.
## How they got to the kid (tester notes, Dec 2 15:55 UTC): in shot 27's third quick shot the
## blast flips Battle Rex, Ragin' Rockfish, Spooky Tree and your toy (if it's someone else) up
## over the toy box's rim, and they bounce onto the kid's pillow, bump-bump-bump. In 32 they
## lie where they landed until the kid, still asleep, rolls over and hugs them in tight. On a
## Wanda run she is "your toy": the blast flips her off the forge with them, so she is never
## left at the forge after the Boom (wanda_on_pillow). On a Remy run the Boom already bounced
## him out of the box in 26 (remy_on_pillow), so he isn't in the launch and lands first.
## Sizes: every toy keeps its roster size (ROSTER): in the box at the board-night scale, on the
## bed at BED_K of it (the toy box world is drawn bigger than the room), so the launch and the
## landing are two framings with a cut between, never a toy that shrinks on screen.
extends "res://cine/styles/style_v5.gd"

const TBDress := preload("res://cine/sets/toybox_dress.gd")
const GFX := preload("res://cine/cine_gloomfx.gd")
## The Gloom world set from cine-gloom-world. When it is merged, shot 19 calls its
## build_gloom_view(parent) (static or on an instance): it builds the Gloom under `parent`
## (whose origin is the viewpoint, looking down -Z) and may return {"cam": {...}} (a shot
## camera in parent space) for the push's last beat. Until then shot 19 stays on the rip's own
## view of the Gloom (the rip shader's layers).
const GLOOM_SET := "res://cine/sets/gloom.gd"

var dress                     # TBDress.ToyDress
var rip                       # GFX.GloomRip
var hand                      # GFX.ShadowHand
var hand_shadow               # GFX.HandShadow
var stickers: Array = []      # GFX.ShadowSticker, one per peeled toy
var peel_ids: Array = []      # the actor keys whose shadows peel off (never the hero or a starter)
var gloom_stage: Node3D       # where gloom_view() builds the Gloom set (far from the room)
var gloom_cam = null          # the set's own camera for shot 19, if it gave one
var arm_att: BoneAttachment3D # the rigged Hunter's front arm (the jar, the nets' ropes)
var _no_shadow: Array = []    # GeometryInstance3Ds whose shadow peeled off (restored on reset)
var peel_light: OmniLight3D   # a cool key on the felt for shot 24 only, so the black shadows read
var peel_order: Array = []    # shot 24: sticker indices, the one nearest the camera's first look first
var wanda_on_pillow := false  # a Wanda run: she is the toy the blast flips onto the pillow (27)
var kid_k := 1.0              # 0 asleep turned away, arm under the quilt; 1 rolled over, hugging
var hug_sq := 0.0             # 32: the squeeze at the end of the hug (the arm draws in a touch)
var _mound0 := Vector3.ZERO
# The sleeping kid, built here from simple shapes (the Sleeper's own quilt head and stiff sleeve
# are hidden): a head with hair on the pillow (the back of it to us: never the face), a shoulder
# under the quilt, and a pyjama arm in two parts (elbow) with a white cuff and a small hand.
var kid: Node3D
var kid_head: Node3D
var kid_shoulder: MeshInstance3D
var arm_up: MeshInstance3D    # upper sleeve (shoulder to elbow)
var arm_elbow: MeshInstance3D
var arm_fore: MeshInstance3D  # forearm sleeve (elbow to cuff)
var arm_cuff: MeshInstance3D
var kid_hand: Node3D          # at the wrist: X along the fingers, Y the back of the hand
var fingers: Array = []       # [knuckle pivot, middle pivot] per finger, then the thumb's

## Roster sizes (a factor of the toys' 1.9-tall models): the bedroom set's SIZES for the
## board-night five and the Hunter, the rest by the final lineup (Rex the tallest starter, then
## Spooky Tree and Rockfish; Arthur a small boy, Remy dog-size, Czernobog giant), the fight
## scale's gaps eased the same way. On the bed every toy is BED_K of its size in the box.
const ROSTER := {"rex": 0.9, "rockfish": 0.78, "tree": 0.8, "crookhook": 0.7, "roo": 0.55,
	"witch": 0.72, "payne": 0.92, "arthur": 0.6, "bass": 0.5, "jackknife": 0.7, "wolfgang": 0.74,
	"nightwing": 1.05}
const BED_K := 0.555          # Battle Rex about 0.95 tall on the pillow, as before
# The hug (32's end and 36/37's tucked pose), laid out in the frame of 32's last camera
# (HUG_CAM looking at HUG_LOOK): a spot is (right of centre, depth from the camera), so the
# hero takes the front, the starters a row behind it up on the pillow, nobody behind anybody,
# and the kid's arm comes round in front of them all.
const HUG_CAM := Vector3(-8.0, 2.36, -6.35)
const HUG_LOOK := Vector3(-8.62, 2.07, -8.95)
const HUG_FOV := 36.5
const HUG_HERO := Vector2(0.0, 2.3)                # the hero: front and centre, on the quilt
const HUG_BACK := [Vector2(-0.66, 3.08), Vector2(0.17, 3.3), Vector2(0.68, 3.08)]   # the row behind, on the pillow
const HUG_HERO4 := -0.1                            # a four-toy run: your toy a touch left, Rex a touch right (never stacked)
const HUG_BACK3 := 0.72                            # a three-toy run: the two behind sit wider (round a big hero)
const HUG_TILT := 0.32                             # leaning back, snug (the hero sits up a touch more)
const QUILT_Y := 1.49                              # where a toy's feet sit on the quilt / the pillow
const PILLOW_Y := 1.75
# the kid: head on the pillow's left end, the shoulder just below it, toward the feet
const KID_HEAD_AWAY := Vector3(-10.28, 2.07, -9.38)
const KID_HEAD_HUG := Vector3(-10.08, 2.1, -9.32)
const KID_SHOULDER_AWAY := Vector3(-10.02, 1.66, -8.78)
const KID_SHOULDER_HUG := Vector3(-9.82, 1.72, -8.76)
# the arm at the end of the hug, in the hug frame (right, depth) and height: the elbow in front
# of the hero on the left, the forearm across the front of them all, the hand round the right
const HUG_ELBOW := Vector3(-0.74, 2.0, 1.68)
const HUG_WRIST := Vector3(0.3, 2.05, 1.68)
const HUG_HAND := Vector3(0.6, 2.5, 1.86)          # where the fingers point (round the right-hand toy)
# 27, the launch (box scale): where each toy cowers on the box floor by the left wall
var FLIP_FROM := [Vector3(-2.55, 0.24, -4.9), Vector3(-3.1, 0.24, -5.6), Vector3(-2.7, 0.24, -6.35)]
# the hero's spot when the hero isn't a starter (four in the box): in front, between Rex and Rockfish
var FLIP_FRONT := Vector3(-2.0, 0.24, -5.45)
# 27, the landing and 32's start (bed scale): feet on the pillow (bed index order: the hero first)
# (the pillow is the bed's box at x -10.6..-8.0, z -9.95..-8.85, its top about 1.75; the kid's
# head lies on its left end, so the toys land on its right end and against its front)
# spread across the view of 27's landing camera so nobody hides behind anybody
var LAND := [Vector3(-8.8, 1.72, -8.7), Vector3(-8.4, 1.74, -9.0), Vector3(-8.02, 1.72, -9.3), Vector3(-9.2, 1.75, -8.42)]   # feet on top of the quilt fold, never inside it
var LAND_SPIN := [1.0, 1.3, 1.35, 1.05]          # lying back where they landed (spin_z): flat on the pillow, or propped against it
var LAND_LOOK_Z := 4.5                           # they face the foot of the bed (+Z), heads toward the headboard
var pillow_light: OmniLight3D                    # 27's landing only: a soft moon key over the pillow
var kid_light: OmniLight3D                       # 27's landing and 32: a soft cool light on the kid's head and arm

var RIP_AT := Vector3(0.3, 5.35, -6.55)
var RIP_SCALE := 2.25
var HAND_TO := Vector3(-1.25, 3.05, -5.25)     # where the fingertips reach in shot 22
var HAND_BACK := 4.6                           # how far back into the rip it starts
var GLOOM_AT := Vector3(0, -400, 900)          # the Gloom set's stage, far off the room
var PILE_SPOTS := [Vector3(-1.4, 0, -2.5), Vector3(1.3, 0, -2.6), Vector3(0.25, 0, 2.45)]
var MUSIC_AT := Vector3(3.75, 0.0, 2.1)        # the music box on the rug, front right of the board
# the three world doors stand on the floor (their centres 0.72 up), small doorways in frames
var D0 := Vector3(-3.7, 0.72, 0.3)
var D1 := Vector3(2.2, 0.72, 2.6)
var D2 := Vector3(4.4, 0.72, -0.9)
const DOOR_YAW := [0.5, 0.1, -0.35]

func build(player) -> void:
	await super(player)
	if not is_instance_valid(p):
		return
	dress = TBDress.ToyDress.new()
	p.world.add_child(dress)
	dress.build(box, game, p.world)
	dress.music_box.global_position = MUSIC_AT
	dress.music_box.rotation.y = 0.54
	_clear_box_floor()
	_doorways()
	peel_light = OmniLight3D.new()
	peel_light.light_color = Color(0.86, 0.9, 1.0)
	peel_light.light_energy = 1.7
	peel_light.omni_range = 4.6
	peel_light.omni_attenuation = 1.4
	peel_light.shadow_enabled = false
	peel_light.visible = false
	p.world.add_child(peel_light)
	peel_light.global_position = Vector3(0.8, 1.9, 1.9)
	GFX.grey_storm(storm)
	storm.position = RIP_AT + Vector3(0, 0.25, -1.3)
	rip = GFX.GloomRip.new()
	p.world.add_child(rip)
	rip.global_position = RIP_AT
	rip.scale = Vector3.ONE * RIP_SCALE
	rip.build()
	rip.open = 0.0
	hand = GFX.ShadowHand.new()
	p.world.add_child(hand)
	hand.build()
	hand.scale = Vector3.ONE * 2.2
	hand.set_rip(rip, box.star.global_position)
	hand.visible = false
	hand_shadow = GFX.HandShadow.new()
	p.world.add_child(hand_shadow)
	hand_shadow.build(5.0, 8.0)
	# the shadow stickers: the toys on the rug that aren't the hero or a starter
	var cands := ["crookhook", "roo"]
	for i in pile.size():
		cands.append("forged" if pile[i] == forged else "pile%d" % i)
	for k in cands:
		var a = p.actor(k)
		if a == null or k in SAFE or k == hero or (k != "forged" and not k.begins_with("pile") and str(k) == str(hero)):
			continue
		if k == "roo" and remy_on_pillow:
			continue
		var s = GFX.ShadowSticker.new()
		p.world.add_child(s)
		var H: float = a.height()
		s.build(H * 1.1, H * 0.75, 2 if k == "roo" else (1 if k == "crookhook" else 0))
		s.visible = false
		stickers.append(s)
		peel_ids.append(k)
	# the jar rides the rigged Hunter's front arm (his hand at the end of it)
	var h = p.actor("payne")
	for sk in h.find_children("*", "Skeleton3D", true, false):
		var bi: int = (sk as Skeleton3D).find_bone("arm_front")
		if bi >= 0:
			arm_att = BoneAttachment3D.new()
			arm_att.bone_name = "arm_front"
			sk.add_child(arm_att)
			break
	if arm_att:
		var k := 1.0 / maxf(0.00001, arm_att.global_basis.get_scale().x)
		jar.reparent(arm_att, false)
		jar.position = Vector3(0.1, -0.86, 0.02) * k
		jar.scale = Vector3.ONE * 0.38 * k
		jar.upright = true
		# a brighter purple swirl than the storm's, so the jar reads in the cold light
		var jm := jar.swirl.material_override as ShaderMaterial
		jm.set_shader_parameter("deep", Color(0.22, 0.06, 0.4))
		jm.set_shader_parameter("mid", Color(0.58, 0.22, 0.92))
		jm.set_shader_parameter("edge", Color(1.0, 0.62, 1.0))
		rope1.a = arm_att
		rope1.a_off = Vector3(0.05, -0.82, 0.0) * k
		rope2.a = arm_att
		rope2.a_off = Vector3(0.05, -0.82, 0.0) * k
	gloom_stage = Node3D.new()
	gloom_stage.name = "gloom_stage"
	p.world.add_child(gloom_stage)
	gloom_stage.global_position = GLOOM_AT
	gloom_stage.visible = false
	pillow_light = OmniLight3D.new()
	pillow_light.light_color = Color(0.72, 0.8, 1.0)
	pillow_light.light_energy = 1.1
	pillow_light.omni_range = 3.6
	pillow_light.omni_attenuation = 1.2
	pillow_light.shadow_enabled = false
	pillow_light.visible = false
	p.world.add_child(pillow_light)
	pillow_light.global_position = Vector3(-7.6, 3.1, -7.7)
	kid_light = OmniLight3D.new()
	kid_light.light_color = Color(0.78, 0.84, 1.0)
	kid_light.light_energy = 1.25
	kid_light.omni_range = 3.0
	kid_light.omni_attenuation = 1.4
	kid_light.shadow_enabled = false
	kid_light.visible = false
	p.world.add_child(kid_light)
	kid_light.global_position = Vector3(-9.3, 3.0, -8.2)
	wanda_on_pillow = hero == "witch"
	_bed_sizes()
	_flip_twins()
	_build_kid()
	_ground_toys()

## Every toy stands on what is really under it (owner, Dec 3: Remy "falls into the floor"): the
## board-night mat is 8 cm thick, so a toy whose mark is on the room floor inside the mat stood
## with its feet in it (Remy's small feet vanished), and a toy that tips over (Remy's flop in 9,
## Rockfish's in 8) swung round its feet through the floor. cine_actor's grounding lifts each toy
## just clear of the surface under it, all through the film.
var _marks: Array = []        # the board's raised space markers (world centres)
func _ground_toys() -> void:
	_marks.clear()
	for i in 14:
		var a := TAU * i / 14.0
		_marks.append(game.to_global(Vector3(cos(a) * 2.45, 0.0, sin(a) * 2.45)))
	var fn := Callable(self, "floor_at")
	for k in p.actors:
		var a = p.actors[k]
		# toys only (Pip's spark is an actor too, with no body to stand)
		if a.get_script() == preload("res://cine/cine_actor.gd") and a.f != null and not str(k).begins_with("sil"):
			a.set_ground(fn)

## The solid surface under a world point in the bedroom: the floor, and on the board-night mat
## its top (0.08), its gold rim, the gold star in the middle and the raised space markers (the
## board's own build, cine_props.gd BoardNight; the dress's rim, toybox_dress.gd _board), and the
## toy box's floor and the cap of its front wall. On the bed, on the other walls and off in the
## other worlds (deep space, the cockpit, the Gloom) it is -INF: those shots stand their toys by hand.
func floor_at(q: Vector3) -> float:
	if q.y < -1.5 or q.y > 5.0 or absf(q.x) > 16.0 or absf(q.z) > 16.0:
		return -INF
	if q.x > -4.9 and q.x < 4.9 and q.z > -9.2 and q.z < -3.6:
		# inside the toy box: its floor (0.24) is the lowest anything stands (the forge's plinth,
		# the hills and the rim stand higher, and those shots place their toys on them); its walls
		# and the bridge out of the door are left alone
		var bq: Vector3 = q - box.global_position
		# the front wall's gilt cap (FRONT_H 1.4 and its trim, top 1.51): 25 and 28 stand toys
		# up on it; only for a point up there, so a toy on the floor by the wall stays on the floor
		if q.y > 1.0 and absf(bq.x) < 4.5 and bq.z > 2.0 and bq.z < 2.36:
			return 1.51
		if absf(bq.x) < 4.26 and absf(bq.z) < 2.06:
			# the forge's round plinth (top 0.73, radius 1.3): Wanda's spot
			var fq: Vector3 = q - box.forge.global_position
			if Vector2(fq.x, fq.z).length() < 1.3:
				return 0.73
			return 0.24
		return -INF
	if q.x < -6.8 and q.z < -2.9:
		return -INF
	if game == null or not game.is_visible_in_tree():
		return 0.0
	var c: Vector3 = game.global_position
	var d := Vector2(q.x - c.x, q.z - c.z).length()
	if d > 3.07:
		return 0.0
	if d > 2.99:
		return 0.097
	if d < 0.36:
		return 0.13
	if d > 2.1 and d < 2.8:
		for m in _marks:
			if Vector2(q.x - m.x, q.z - m.z).length() < 0.33:
				return 0.125
	return 0.08

## The toys on the bed at their roster sizes (style_a sized them all alike, the hero a touch
## bigger; next to the box twins they launch from, that would read as a toy changing size).
func _bed_sizes() -> void:
	for i in bed_ids.size():
		_bed(i).size = float(ROSTER.get(bed_ids[i], 0.72)) * BED_K

## Box-scale twins of the toys on the bed ("flip0".. in bed order), for 27's launch: the same
## toys at the size they have in the box (the board-night scale). A Remy run's Remy has no
## launch (the Boom bounced him out in 26), and none of these ever wears the Shadow look.
func _flip_twins() -> void:
	var blob: Texture2D = arena.soft_dot(128)
	var rc: Color = arena.T.get("rim", Color(1.0, 0.86, 0.7))
	var rim_c := Color(rc.r, rc.g, rc.b, float(arena.T.get("rim_take", 0.0)))
	for i in bed_ids.size():
		var a = p.add_actor("flip%d" % i, bed_ids[i], float(ROSTER.get(bed_ids[i], 0.72)), blob)
		a.visible = false
		a.set_process(false)   # posed only while shot 27 shows them
		arena._rim_layer(a, rim_c)

## The sleeping kid (27's landing, 32, 36, 37), built from simple shapes under the Sleeper (so
## it shows and hides with it). The Sleeper's own quilt-lump head and stiff sleeve are hidden.
func _build_kid() -> void:
	var P = Props
	sleeper.head.visible = false
	sleeper.arm.visible = false
	_mound0 = sleeper.mound.position
	var quilt: Material = sleeper.mound.material_override
	kid = Node3D.new()
	kid.name = "kid"
	sleeper.add_child(kid)
	var skin = P.mat(Color("#E3AE8A"), Color("#F2C7A6"), 1.6, 2.5, 0.8)
	skin.set_shader_parameter("facet", 0.12)
	var pj = P.mat(Color("#5B7DD0"), Color("#8AA8EC"), 1.5, 2.4, 0.85)
	pj.set_shader_parameter("facet", 0.12)
	var cuff = P.mat(Color("#F1ECF8"), Color("#FFFFFF"), 1.5, 2.4, 0.85)
	cuff.set_shader_parameter("facet", 0.1)
	# the head on the pillow: the back of it and the hair toward us, the face to the far side
	kid_head = Node3D.new()
	kid_head.name = "kid_head"
	kid.add_child(kid_head)
	var skull = P.add_ball(kid_head, Vector3.ZERO, 0.38, skin, 24)
	skull.scale = Vector3(1.0, 1.04, 0.94)
	# the hair: one smooth sculpted cap (fuller at the crown and the back, soft clumps running
	# down from the crown, a nape hairline, tucked in over the face and under the ears) with a
	# soft hair shader (strand streaks, a moonlit sheen along the strands)
	var cap := MeshInstance3D.new()
	cap.name = "kid_hair"
	cap.mesh = _hair_mesh()
	cap.material_override = _hair_mat()
	kid_head.add_child(cap)
	for z in [-1.0, 1.0]:
		var ear = P.add_ball(kid_head, Vector3(0.02, -0.1, 0.372 * z), 0.072, skin, 16)
		ear.scale = Vector3(1.0, 1.25, 0.55)
	# the shoulder under the quilt, just below the head
	kid_shoulder = P.add_ball(kid, KID_SHOULDER_HUG, 1.0, quilt, 20)
	# the arm: upper sleeve, elbow, forearm sleeve, cuff (posed every frame by _arm_pose)
	arm_up = _limb_mesh(0.135, 0.125, pj)
	arm_elbow = P.add_ball(kid, Vector3.ZERO, 0.128, pj, 16)
	arm_fore = _limb_mesh(0.122, 0.108, pj)
	arm_cuff = _limb_mesh(0.118, 0.118, cuff)
	# the hand: a soft palm, four fingers in two parts each, and a thumb
	kid_hand = Node3D.new()
	kid_hand.name = "kid_hand"
	kid.add_child(kid_hand)
	var palm = P.add_ball(kid_hand, Vector3(0.085, 0.0, 0.0), 0.1, skin, 16)
	palm.scale = Vector3(1.05, 0.5, 0.88)
	var wrist = P.add_ball(kid_hand, Vector3(-0.01, 0.0, 0.0), 0.075, skin, 12)
	wrist.scale = Vector3(1.0, 0.8, 1.0)
	fingers.clear()
	var lens := [0.105, 0.12, 0.112, 0.09]
	for i in 4:
		var f0 := Node3D.new()
		kid_hand.add_child(f0)
		f0.position = Vector3(0.165, 0.005, -0.063 + i * 0.042)
		var L: float = lens[i]
		_finger_seg(f0, L * 0.55, 0.026, skin)
		var f1 := Node3D.new()
		f0.add_child(f1)
		f1.position = Vector3(L * 0.55, 0.0, 0.0)
		_finger_seg(f1, L * 0.48, 0.024, skin)
		fingers.append([f0, f1])
	var t0 := Node3D.new()
	kid_hand.add_child(t0)
	t0.position = Vector3(0.05, -0.01, -0.085)
	_finger_seg(t0, 0.075, 0.03, skin)
	var t1 := Node3D.new()
	t0.add_child(t1)
	t1.position = Vector3(0.075, 0.0, 0.0)
	_finger_seg(t1, 0.06, 0.027, skin)
	fingers.append([t0, t1])
	for n in kid.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kid_pose(1.0)

## The hair cap's radius along head-local direction d (Y the crown, X the face): fuller at the
## crown and the back, soft clumps down from the crown, a little notch at each ear, and tucked
## in under the skull over the face and below the nape (the skin and the quilt show there).
func _hair_r(d: Vector3) -> float:
	var r := 0.402 * (1.0 + 0.075 * maxf(0.0, -d.x) + 0.04 * maxf(0.0, d.y))
	var az := atan2(d.z, d.x)
	var side := 1.0 - absf(d.y)
	# soft clumps down from the crown, fuller toward the ends of the strands (the back, the nape)
	var low := smoothstep(0.6, -0.4, d.y)
	r += (0.006 + 0.012 * low) * sin(az * 11.0 + d.y * 2.5) * side
	r += 0.004 * sin(az * 23.0 - d.y * 4.0) * side
	# no hair over the face (it faces away from us) or under the jaw; a soft, uneven hairline
	# at the nape where the clumps end at different lengths
	var face := smoothstep(0.48, 0.74, d.x) * smoothstep(0.14, -0.12, d.y)
	var edge := -0.74 + 0.03 * sin(az * 5.0) + 0.015 * sin(az * 11.0 + 1.3)
	var under := smoothstep(edge + 0.07, edge - 0.12, d.y)
	var ear := smoothstep(0.3, 0.12, Vector2(d.x, d.y + 0.2).length()) * smoothstep(0.75, 0.95, absf(d.z))
	r = lerpf(r, 0.335, maxf(maxf(face, under), ear * 0.85))
	return r

## the hair cap: a fine sphere pushed out to _hair_r, with normals taken from that shape
func _hair_mesh() -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 96
	sm.rings = 48
	var arr: Array = sm.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns := PackedVector3Array()
	ns.resize(vs.size())
	var e := 0.01
	for i in vs.size():
		var d: Vector3 = vs[i].normalized()
		var t1 := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
		var t2 := d.cross(t1)
		var p0 := d * _hair_r(d)
		var d1 := (d + t1 * e).normalized()
		var d2 := (d + t2 * e).normalized()
		var n := (d1 * _hair_r(d1) - p0).cross(d2 * _hair_r(d2) - p0).normalized()
		if n.dot(d) < 0.0:
			n = -n
		vs[i] = p0 + Vector3(-0.05, 0.045, 0.0)
		ns[i] = n
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am

const HAIR_SHADER := """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.25, 0.15, 0.09);
uniform vec3 tip : source_color = vec3(0.43, 0.28, 0.17);
uniform vec3 sheen : source_color = vec3(0.95, 0.8, 0.62);
varying vec3 hp;    // head-local position (Y the crown)
varying vec3 flow;  // along the strands, down from the crown (view space)
void vertex() {
	hp = VERTEX - vec3(-0.05, 0.045, 0.0);
	vec3 d = normalize(hp);
	vec3 t = d * d.y - vec3(0.0, 1.0, 0.0);
	t = length(t) > 0.0001 ? normalize(t) : vec3(1.0, 0.0, 0.0);
	flow = normalize((MODELVIEW_MATRIX * vec4(t, 0.0)).xyz);
}
void fragment() {
	vec3 d = normalize(hp);
	float az = atan(d.z, d.x);
	float side = 1.0 - abs(d.y);
	// soft clumps and fine strands running down from the crown
	float clump = 0.5 + 0.5 * sin(az * 11.0 + d.y * 2.5);
	float fine = 0.5 + 0.5 * sin(az * 61.0 + sin(az * 9.0 + d.y * 6.0) * 1.6);
	float shade = mix(0.72, 1.0, smoothstep(0.05, 0.95, clump)) * mix(0.86, 1.06, fine * side);
	ALBEDO = mix(base, tip, smoothstep(-0.2, 0.9, d.y)) * shade;
	ROUGHNESS = 0.6;
	SPECULAR = 0.2;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.4) / 1.4, 0.0, 1.0);
	DIFFUSE_LIGHT += wrap * ATTENUATION * LIGHT_COLOR / PI;
	// a sheen along the strands (Kajiya-Kay), the band broken up a little by the clumps
	vec3 H = normalize(LIGHT + VIEW);
	float th = dot(normalize(flow), H);
	float band = 0.5 + 0.5 * sin(atan(hp.z, hp.x) * 11.0 + normalize(hp).y * 2.5);
	float k = sqrt(max(0.0, 1.0 - th * th));
	float spec = (pow(k, 36.0) * 0.12 + pow(k, 8.0) * 0.03) * (0.6 + 0.4 * band);
	SPECULAR_LIGHT += spec * smoothstep(-0.1, 0.35, ndl) * ATTENUATION * LIGHT_COLOR * sheen / PI;
	// a soft rim off the moon, so the shape reads against the dark
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	SPECULAR_LIGHT += rim * 0.05 * clamp(ndl + 0.5, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR * sheen / PI;
}
"""

func _hair_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = HAIR_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

## a unit-high cylinder along local Y, stretched between two points by _limb()
func _limb_mesh(r_top: float, r_bot: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = 1.0
	c.radial_segments = 16
	c.rings = 1
	mi.mesh = c
	mi.material_override = m
	kid.add_child(mi)
	return mi

## one finger bone: a capsule along the pivot's +X
func _finger_seg(pivot: Node3D, length: float, r: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = length + r * 2.0
	c.radial_segments = 10
	c.rings = 2
	mi.mesh = c
	mi.material_override = m
	mi.transform = Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(length * 0.5, 0, 0))
	pivot.add_child(mi)

## a limb from a (bottom) to b (top)
func _limb(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var L := maxf(0.001, d.length())
	var y := d / L
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	mi.global_transform = Transform3D(Basis(x, y * L, z), (a + b) * 0.5)

## a point in the hug frame (32's last camera): right of centre, depth from the camera, height
func _hug3(v: Vector3) -> Vector3:
	var f := HUG_LOOK - HUG_CAM
	f.y = 0.0
	f = f.normalized()
	var r := Vector3(-f.z, 0.0, f.x)
	var q := HUG_CAM + f * v.y + r * v.x
	return Vector3(q.x, v.z, q.z)

## A toy's middle held at c while it turns (its pivot is at its feet), so a spin reads as a
## flip round the toy's own middle rather than a swing round its feet.
func _centre_at(a, c: Vector3) -> void:
	var b := Basis.from_euler(Vector3(a.spin_x, a.yaw, a.spin_z))
	a.at = c - b * Vector3(0, a.height() * 0.5, 0)

## each toy's own little bump sound as it lands (soft: the kid is asleep)
const BUMP_SOUND := {"rex": "rex-grunt", "rockfish": "rockfish-blub", "tree": "tree-creak", "witch": "wanda-eek",
	"roo": "remy-yelp", "arthur": "arthur-oof", "crookhook": "crookhook-oof", "bass": "bass-squeak",
	"jackknife": "jackknife-bonk", "wolfgang": "wolf-yowl", "payne": "hunter-clank", "nightwing": "czernobog-huff"}

## Wanda's net in shot 30: the net's cords, finer and at 60% so her face shows through them
func _see_through_net() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = Props.NET_SHADER.replace("render_mode cull_disabled, unshaded, blend_mix, depth_draw_opaque;",
		"render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;").replace(
		"ALBEDO = cord.rgb * energy * shade;", "ALBEDO = cord.rgb * energy * shade;\n\tALPHA = 0.6;")
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("cells", Vector2(26.0, 9.0))
	m.set_shader_parameter("width", 0.06)
	return m

## 27, the launch: the blast flips a box twin from where it cowers up over the box's left rim
## in one slow cartwheel, and down out of sight behind the wall (toward the bed).
func flip_out(a, to: Vector3, dur: float) -> void:
	a.no_steps()
	a.p_tremble = 0.0
	a.pose_to({"p_arm_out": 1.0, "p_arm_f": 1.1, "p_arm_b": 1.1, "p_jaw": 0.7, "p_head": 0.35, "p_lean": -0.2}, 0.15)
	var H: float = a.height()
	var c0: Vector3 = a.at + Vector3(0, H * 0.5, 0)
	var c1 := to + Vector3(0, H * 0.5, 0)
	var t: Tween = tw(a)
	t.tween_method(func(k: float) -> void:
		a.spin_x = k * TAU
		var c := c0.lerp(c1, k)
		c.y = lerpf(c0.y, c1.y, k) + 1.75 * 4.0 * k * (1.0 - k)
		_centre_at(a, c), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		a.visible = false
		a.set_process(false))

## 27, the landing: bed toy i drops in from the box's side, turning over once more, and lands
## on its back where it will lie (LAND): bump, a little bounce, a softer one, still.
func drop_in(i: int, dur: float, pitch: float) -> void:
	var a = _bed(i)
	var feet: Vector3 = LAND[i % LAND.size()]
	var lie: float = LAND_SPIN[i % LAND_SPIN.size()]
	a.place(feet)
	a.no_steps()
	a.face(feet + Vector3(0, 0, LAND_LOOK_Z))
	a.p_tremble = 0.0
	a.pose_to({"p_arm_out": 1.0, "p_arm_f": 1.0, "p_arm_b": 1.0, "p_jaw": 0.6, "p_head": 0.3}, 0.1)
	var H: float = a.height()
	var c0: Vector3 = feet + Vector3(1.7, 2.9, 1.1) + Vector3(0, H * 0.5, 0)
	var c1: Vector3 = feet + Basis.from_euler(Vector3(0, a.yaw, lie)) * Vector3(0, H * 0.5, 0)
	a.spin_x = PI
	_centre_at(a, c0)
	a.visible = true
	var t: Tween = tw(a)
	t.tween_method(func(k: float) -> void:
		a.spin_x = (1.0 - k) * PI
		a.spin_z = lie * k
		var c := c0.lerp(c1, k)
		c.y += 0.35 * 4.0 * k * (1.0 - k)
		_centre_at(a, c), 0.0, 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		a.spin_x = 0.0
		p.sfx_file("land", pitch, 0.55)
		p.sfx("softHit")
		var snd := str(BUMP_SOUND.get(str(bed_ids[i]), ""))
		if snd != "":
			p.sfx_file("res://audio/moves/%s.mp3" % snd, 1.1, 0.28)
		a.pose_to({"p_squash": 0.22, "p_arm_out": 0.35, "p_arm_f": 0.2, "p_arm_b": 0.2, "p_jaw": 0.25, "p_head": 0.0}, 0.08))
	t.tween_method(func(k: float) -> void:
		var y := 0.17 * sin(k / 0.62 * PI) if k < 0.62 else 0.05 * sin((k - 0.62) / 0.38 * PI)
		a.at = feet + Vector3(0, y, 0)
		a.spin_z = lie + 0.2 * sin(k * TAU) * (1.0 - k), 0.0, 1.0, 0.65)
	t.tween_callback(func() -> void:
		a.at = feet
		a.spin_z = lie
		a.pose_to({"p_squash": 0.0}, 0.3))

## Where bed toy i cowers in the box before the blast (27). The starters always take the three
## spots by the left wall; a hero who isn't a starter stands in front of them (Wanda at her forge).
func _flip_from(i: int) -> Vector3:
	var four := bed_ids.size() > FLIP_FROM.size()
	if not four:
		return FLIP_FROM[i]
	if i == 0:
		return WANDA_AT if wanda_on_pillow else FLIP_FRONT
	return FLIP_FROM[i - 1]

## Where the toys lie on the pillow after the blast (end of 27, start of 32).
func land_state() -> void:
	for i in bed_ids.size():
		var a = _bed(i)
		put(a, LAND[i % LAND.size()], LAND[i % LAND.size()] + Vector3(0, 0, LAND_LOOK_Z))
		a.no_steps()
		a.spin_z = LAND_SPIN[i % LAND_SPIN.size()]
		a.p_head = 0.0
		a.p_arm_out = 0.35

## bed toy i's place in the hug (32's end, 36 and 37): the hero front and centre on the quilt,
## the starters in a row behind it, up on the pillow (on a three-toy run, either side of the
## middle), all facing the camera and leaning back, snug. Spooky Tree is never behind Rex.
func _tuck_spot(i: int) -> Dictionary:
	var hp: Vector2 = HUG_HERO
	if bed_ids.size() > 3:
		hp.x = HUG_HERO4
	var row := 0.0
	if i > 0:
		var id := str(bed_ids[i])
		if bed_ids.size() > 3:
			# Rockfish left, Rex in the middle (the tallest, over the hero's head), Tree right
			hp = HUG_BACK[{"rockfish": 0, "rex": 1, "tree": 2}.get(id, i - 1)]
		else:
			# a starter is the hero: the other two either side of the middle
			var others := []
			for s in SAFE:
				if s != str(bed_ids[0]):
					others.append(s)
			var j := others.find(id)
			hp = Vector2(-HUG_BACK3 if j <= 0 else HUG_BACK3, HUG_BACK[0].y)
		row = 1.0
	var w := _hug3(Vector3(hp.x, hp.y, 0.0))
	var at := Vector3(w.x, PILLOW_Y if row > 0.0 else QUILT_Y, w.z)
	var d := HUG_CAM - at
	return {"at": at, "yaw": atan2(-d.z, d.x), "spin": HUG_TILT * (0.8 if i == 0 else 1.0)}

## the hero and the starters tucked in, hugged: the kid in the hug (k 1), the quilt fold by the
## kid's shoulder, and the bed toys walking again (36 hops the hero up)
func tuck_all(with_hero := true) -> void:
	for i in bed_ids.size():
		var a = _bed(i)
		a.walk_anim = not a.proc
		if i == 0 and not with_hero:
			continue
		var to := _tuck_spot(i)
		put(a, to.at)
		a.yaw = float(to.yaw)
		a.spin_z = float(to.spin)
		a.p_head = -0.1
	hug_sq = 0.6
	if kid:
		kid_pose(1.0)
	_quilt_fold()

## the fold of quilt round the kid's shoulder, the arm coming out from under it
func _quilt_fold() -> void:
	hero_quilt.position = Vector3(-9.62, 1.56, -8.42)
	hero_quilt.scale = Vector3(0.62, 0.2, 0.62)

## The kid under the quilt: k 0 asleep turned away (rolled to the far side, the back of the head
## to us, the arm under the quilt), k 1 rolled over toward the toys, the arm round in front of
## them all (the hug). Between, the arm comes up out of the quilt and over them in a soft arc.
## The face is never shown: turned away, then tipped down into the pillow behind the toys.
func kid_pose(k: float) -> void:
	kid_k = k
	var away := 1.0 - k
	sleeper.mound.position = _mound0 + Vector3(-0.3 * away, 0.0, 0.0)
	sleeper.mound.rotation = Vector3(0, 0, 0.18 * away)
	kid_head.global_position = KID_HEAD_AWAY.lerp(KID_HEAD_HUG, k) + Vector3(0, 0.05 * sin(k * PI), 0)
	var face := Vector3(-0.78, -0.22, -0.6).lerp(Vector3(0.32, -0.72, -0.62), k).normalized()
	var crown := Vector3(0.5, 0.35, -0.8).lerp(Vector3(0.15, 0.55, -0.82), k)
	crown = (crown - face * crown.dot(face)).normalized()
	kid_head.global_basis = Basis(face, crown, face.cross(crown))
	kid_shoulder.global_position = KID_SHOULDER_AWAY.lerp(KID_SHOULDER_HUG, k)
	kid_shoulder.scale = Vector3(0.5, 0.28, 0.48).lerp(Vector3(0.52, 0.32, 0.5), k)
	_arm_pose(k)

## the arm for kid_pose: the wrist travels a soft arc (up out of the quilt, high over the toys,
## down round the front of them), the elbow follows with the arm's own lengths (two-bone reach,
## bending toward the camera's side), and the hand opens on the way up and curls round them
func _arm_pose(k: float) -> void:
	var show := k > 0.08
	for n in [arm_up, arm_elbow, arm_fore, arm_cuff, kid_hand]:
		n.visible = show
	var S: Vector3 = KID_SHOULDER_HUG.lerp(KID_SHOULDER_AWAY, 1.0 - k) + Vector3(0.12, 0.1, 0.05)
	var sq := Vector3(0.0, 0.05, 0.0) * hug_sq    # the squeeze draws the arm in, toward the toys
	var E1 := _hug3(HUG_ELBOW + sq)
	var W1 := _hug3(HUG_WRIST + sq)
	var H1 := _hug3(HUG_HAND + sq * 0.5)
	var LU := E1.distance_to(KID_SHOULDER_HUG + Vector3(0.12, 0.1, 0.05))
	var LF := W1.distance_to(E1)
	# the wrist: from by the shoulder (k 0.08, just out of the quilt) up over the toys (k 0.55)
	# and down to the front of them (k 1)
	var u := clampf((k - 0.08) / 0.92, 0.0, 1.0)
	var W0 := S + Vector3(0.35, 0.05, 0.2)
	var Wm := _hug3(Vector3(0.05, 2.5, 2.42))
	var Wc := Wm * 2.0 - (W0 + W1) * 0.5
	var W := W0 * (1.0 - u) * (1.0 - u) + Wc * 2.0 * u * (1.0 - u) + W1 * u * u
	# the elbow: two-bone reach from the shoulder, bending toward the pole (up and toward us
	# on the way over, then out to the front-left of the hero)
	var pole := _hug3(Vector3(-1.0, 1.9, 2.25)).lerp(E1, smoothstep(0.45, 1.0, u))
	var d := W - S
	var dl := d.length()
	if dl > LU + LF - 0.002:
		W = S + d / dl * (LU + LF - 0.002)
		d = W - S
		dl = d.length()
	var dir := d / maxf(0.001, dl)
	var x := (LU * LU - LF * LF + dl * dl) / (2.0 * dl)
	var h := sqrt(maxf(0.0, LU * LU - x * x))
	var pv := pole - S
	pv = (pv - dir * pv.dot(dir))
	pv = pv.normalized() if pv.length() > 0.001 else Vector3.UP
	var E := S + dir * x + pv * h
	_limb(arm_up, S, E)
	arm_elbow.global_position = E
	var fd := (W - E).normalized()
	_limb(arm_fore, E, W - fd * 0.06)
	_limb(arm_cuff, W - fd * 0.075, W + fd * 0.0)
	# the hand: along the forearm, palm down while it reaches over; at the end bent round the
	# right-hand toy, the back of the hand toward us, fingers curled round
	var wrap := smoothstep(0.55, 1.0, u)
	var fwd := fd.lerp((H1 - W1).normalized(), wrap).normalized()
	var cam := (HUG_CAM - W1)
	cam.y = 0.0
	var back := Vector3.UP.lerp((cam.normalized() + Vector3.UP * 0.6).normalized(), wrap)
	back = (back - fwd * back.dot(fwd)).normalized()
	kid_hand.global_transform = Transform3D(Basis(fwd, back, fwd.cross(back)).scaled_local(Vector3.ONE * 1.45), W + fd * 0.02)
	var curl := lerpf(0.15, 0.95, wrap) + 0.15 * hug_sq
	for i in fingers.size():
		var f: Array = fingers[i]
		var c := curl * (0.6 if i == 4 else 1.0)
		(f[0] as Node3D).basis = Basis(Vector3.BACK, -c * 0.75)
		(f[1] as Node3D).basis = Basis(Vector3.BACK, -c * 0.85)

## The world doors (shots 27, 35): small glowing doorways standing in painted door frames,
## not screen-filling swirls. Ring and swirl shrink into the frame, the glow drops so the bloom
## stays tight, and the big halo is all but gone.
func _doorways() -> void:
	for i in portals.size():
		var po = portals[i]
		var col: Color = po.col
		po.ring.scale = Vector3.ONE * 0.4
		po.ring_turn = 0.0
		po.ring.rotation.y = 0.0
		po.ring.material_override = Props.shiny(Color("#E8B040"), 0.8, 0.25, col, 0.22)
		po.disc.scale = Vector3.ONE * 0.4
		po.dm.set_shader_parameter("energy", 0.42)
		for c in po.get_children():
			if c != po.ring and c != po.disc and c is MeshInstance3D and (c as MeshInstance3D).material_override is ShaderMaterial:
				((c as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("energy", 0.16)
				((c as MeshInstance3D).mesh as QuadMesh).size = Vector2(1.5, 1.5)
		# the frame: two posts, a lintel with a gold keystone, a threshold
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var wood: Color = col.lerp(Color(0.95, 0.9, 0.8), 0.55)
		for sx: float in [-1.0, 1.0]:
			TBDress.cbox_into(st, Transform3D(Basis.IDENTITY, Vector3(sx * 0.56, 0.0, 0.0)), Vector3(0.12, 1.44, 0.16), 0.025, wood)
		TBDress.cbox_into(st, Transform3D(Basis.IDENTITY, Vector3(0, 0.78, 0)), Vector3(1.38, 0.15, 0.2), 0.03, wood)
		TBDress.cbox_into(st, Transform3D(Basis.IDENTITY, Vector3(0, -0.7, 0.02)), Vector3(1.3, 0.05, 0.24), 0.015, wood.darkened(0.2))
		var fr := MeshInstance3D.new()
		fr.mesh = st.commit()
		fr.material_override = TBDress.paint_mat(Color(1, 1, 1), Color(1.06, 1.06, 1.06), -0.8, 0.9, 0.5, 0.5)
		po.add_child(fr)
		var gs := SurfaceTool.new()
		gs.begin(Mesh.PRIMITIVE_TRIANGLES)
		TBDress.cbox_into(gs, Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(0, 0.78, 0.11)), Vector3(0.13, 0.13, 0.03), 0.01)
		for sx: float in [-1.0, 1.0]:
			TBDress.cbox_into(gs, Transform3D(Basis.IDENTITY, Vector3(sx * 0.56, 0.62, 0.085)), Vector3(0.14, 0.03, 0.02), 0.006)
		var gm := MeshInstance3D.new()
		gm.mesh = gs.commit()
		gm.material_override = TBDress.gilt_mat()
		po.add_child(gm)
		po.rotation.y = DOOR_YAW[i]

## The bedroom arena's own floor clutter (its toy blocks) pokes up through the toy box's floor
## where the box stands; hide any small prop that sits inside the box's walls.
func _clear_box_floor() -> void:
	var gb: Transform3D = box.global_transform
	var inv := gb.affine_inverse()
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
	# ...and some of it is merged into one big mesh: cut the triangles that sit inside the box
	for m in arena.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.visible and mi.mesh is ArrayMesh:
			_cut_inside_box(mi, inv)

func _cut_inside_box(mi: MeshInstance3D, inv: Transform3D) -> void:
	var src := mi.mesh as ArrayMesh
	var xf: Transform3D = inv * mi.global_transform
	var inside := func(v: Vector3) -> bool:
		var q: Vector3 = xf * v
		return absf(q.x) < 4.45 and absf(q.z) < 2.25 and q.y > 0.01 and q.y < 3.0
	var out := ArrayMesh.new()
	var cut := 0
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
			if inside.call(verts[idx[t]]) and inside.call(verts[idx[t + 1]]) and inside.call(verts[idx[t + 2]]):
				cut += 1
				continue
			keep.append(idx[t]); keep.append(idx[t + 1]); keep.append(idx[t + 2])
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(src.surface_get_primitive_type(si), arr)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
	if cut > 0:
		mi.mesh = out

## style_a's drag along two legs (through `via`), at one even pace along the whole path
func drag_via(net, toys: Array, via: Vector3, to: Vector3, dur: float, ease_kind := Tween.EASE_IN_OUT) -> void:
	var from: Vector3 = net.global_position
	var l1 := from.distance_to(via)
	var l2 := via.distance_to(to)
	var offs := []
	for a in toys:
		offs.append(a.at - from)
	var step := func(k: float) -> void:
		var d := k * (l1 + l2)
		var q := from.lerp(via, d / maxf(0.001, l1)) if d < l1 else via.lerp(to, (d - l1) / maxf(0.001, l2))
		net.global_position = q
		var thru := clampf((q.z + 8.35) / 0.9, 0.0, 1.0)   # 1 in the box .. 0 through the door
		net.scale = Vector3.ONE * maxf(0.001, thru)
		net.visible = thru > 0.02
		for i in toys.size():
			toys[i].at = q + offs[i]
			toys[i].shrink = maxf(0.001, thru)
			toys[i].visible = thru > 0.02
	tw(net).tween_method(step, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(ease_kind)

## The rigged Hunter has no hand node; the end of his front arm is the hand.
func _hand(h) -> Vector3:
	if arm_att and is_instance_valid(arm_att) and h == p.actor("payne"):
		return arm_att.global_transform * (Vector3(0.05, -0.82, 0.0) / maxf(0.00001, arm_att.global_basis.get_scale().x))
	return super(h)

## The rigged Hunter's arm bone swings the other way from the toy Fighters' (positive arm_f
## lifts his arm backwards), so his arm poses go through this.
func ha(v: float) -> float:
	return -v if arm_att else v

func hold_jar(on: bool) -> void:
	jar.visible = on
	# a whole jar again (a pop leaves the cork gone and the swirl squeezed away)
	jar.cork.visible = true
	jar.cork.position = Vector3(0, 0.72, 0)
	jar.cork.rotation = Vector3.ZERO
	jar.swirl.visible = true
	jar.swirl.scale = Vector3.ONE
	jar.light.light_energy = 0.7 if arm_att else 1.4   # close to his visor: a softer glow
	jar.light.omni_range = 1.8 if arm_att else 3.0
	jar.wobble = 0.0
	if arm_att:
		var k := 1.0 / maxf(0.00001, arm_att.global_basis.get_scale().x)
		jar.position = Vector3(0.1, -0.86, 0.02) * k
		jar.scale = Vector3.ONE * 0.38 * k
	else:
		super(on)

## Wanda's ladle, aimed: the handle runs from her shoulder toward target, raised by lift
## (radians, up over her shoulder); at lift 0 the bowl lands on target (the handle stretches a
## touch if she is short of it). With a finite hide_from (a camera spot), the pivot moves out to
## her shoulder on the side away from it, so the handle swings up beside her hat and behind it,
## not through it.
func ladle_aim(target: Vector3, lift: float, hide_from := Vector3.INF) -> void:
	var w = p.actor("witch")
	var sz := float(w.size)
	var piv: Vector3 = w.at + Vector3(0, 0.95 * sz + float(w.hop_y), 0)
	var x := (target - piv).normalized()
	var z := x.cross(Vector3.UP).normalized()
	if hide_from.is_finite():
		var side := -1.0 if z.dot(hide_from - piv) > 0.0 else 1.0
		var fwd := Vector3(x.x, 0, x.z).normalized()
		piv += z * side * 0.34 * sz + fwd * 0.1 * sz
		x = (target - piv).normalized()
		z = x.cross(Vector3.UP).normalized()
	var y := z.cross(x)
	var sc: Vector3 = w.global_basis.get_scale()
	var stretch := clampf(piv.distance_to(target) / (0.8 * sz), 1.0, 1.6)
	ladle.global_position = piv
	ladle.global_basis = (Basis(z, lift) * Basis(x, y, z)).scaled(sc) * Basis.from_scale(Vector3(stretch, 1, 1))

## POP. No cloud (the v5 script): the cork flies, the purple squeezes to one bright spark
## and is gone, and the air itself cracks (the rip does the rest).
func jar_pop() -> void:
	var c: Node3D = jar.cork
	var t: Tween = tw(c)
	t.tween_property(c, "position", c.position + Vector3(0.4, 1.6, 0.3), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(c, "rotation", Vector3(4.0, 0, 2.0), 0.5)
	t.tween_property(c, "position", c.position + Vector3(0.9, -2.5, 0.6), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(c.hide)
	var sw: Node3D = jar.swirl
	var ts: Tween = tw(sw)
	ts.tween_property(sw, "scale", Vector3.ONE * 1.5, 0.08)
	ts.tween_property(sw, "scale", Vector3.ONE * 0.02, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	ts.tween_callback(sw.hide)
	var lt: OmniLight3D = jar.light
	var tl: Tween = tw(lt)
	tl.tween_property(lt, "light_energy", 2.5, 0.08)
	tl.tween_property(lt, "light_energy", 0.0, 0.5)
	rip.flash_now()

## The Czernobog run: nobody names him (eyes and a voice only).
func make_sub(pl, root: Control, nm: String, text: String, who: String) -> void:
	if hero == "nightwing" and who == "nightwing":
		nm = ""
	super(pl, root, nm, text, who)

# ------------------------------------------------------------------ the Gloom hook

## Shot 19's view into the Gloom. Builds the Gloom world set under gloom_stage once, if
## sets/gloom.gd is there and has build_gloom_view(parent); returns true when it did.
func gloom_view() -> bool:
	if gloom_stage.get_child_count() > 0:
		return true
	if not ResourceLoader.exists(GLOOM_SET):
		return false
	var G = load(GLOOM_SET)
	if G == null:
		return false
	var out = null
	if G.has_method("build_gloom_view"):
		out = G.build_gloom_view(gloom_stage)
	else:
		var inst = G.new()
		if inst.has_method("build_gloom_view"):
			if inst is Node:
				gloom_stage.add_child(inst)
			out = inst.build_gloom_view(gloom_stage)
		else:
			return false
	if out is Dictionary and out.has("cam"):
		gloom_cam = out.cam
	return gloom_stage.get_child_count() > 0

## the Gloom's camera in world space (the set's own, or straight down its -Z)
func _gloom_cam() -> Dictionary:
	var c: Dictionary = {"pos": Vector3(0, 0.6, 6.0), "look": Vector3(0, 1.2, -10.0), "fov": 46.0}
	if gloom_cam is Dictionary:
		c = (gloom_cam as Dictionary).duplicate()
	var out := {}
	for key in c:
		out[key] = c[key] + GLOOM_AT if c[key] is Vector3 else c[key]
	return out

# ------------------------------------------------------------------ helpers

## the Gloom's state over the box: 0 none, 1 rip open, 2 storm too, 3 eyes open,
## 4 the hand reaching out, 5 after the Boom (hand still there, eyes on the star)
func gloom_state(stage: int) -> void:
	peel_light.visible = false
	rip.zip = 0.0
	rip.scar = 0.0
	rip.open = 1.0 if stage >= 1 else 0.0
	rip.eyes_open = 1.0 if stage >= 3 else 0.0
	rip.eyes_look = Vector2(-0.12, -0.08) if stage >= 4 else Vector2.ZERO
	storm.grow = 1.0 if stage >= 2 else 0.0
	dress.wind = 0.6 if stage >= 2 else 0.0
	hand.visible = stage >= 4
	hand.steam = 1.0 if stage >= 4 else 0.0
	hand_shadow.amount = 0.7 if stage >= 4 else 0.0
	if stage >= 4:
		hand_reach(1.0)
		hand.curl = 0.25
		hand.spread = 0.7
		hand.flick_k = 0.0
	if stage >= 2:
		arena.env.ambient_light_energy = LIGHT.amb * 0.5
		arena.sun.light_energy = LIGHT.sun * 0.45
	gloom_set_far_rip(1.0 if stage >= 1 else 0.0)

## the rip left at the far end of the Star Bridge (seen through the door and its window)
func gloom_set_far_rip(v: float) -> void:
	if box.pocket and box.pocket.mat:
		box.pocket.mat.set_shader_parameter("far_rip", v)
	if porthole_m:
		porthole_m.set_shader_parameter("far_rip", v)

## the hand along its reach: 0 back inside the rip .. 1 fingertips at HAND_TO
func hand_reach(k: float) -> void:
	# the arm comes out of the lower part of the tear, under the eyes, so it never hides them
	var dir := (HAND_TO - (RIP_AT + Vector3(0.1, -0.5, 0))).normalized()
	var L: float = 1.9 * hand.scale.x
	var wrist: Vector3 = HAND_TO - dir * L - dir * HAND_BACK * (1.0 - k)
	hand.global_transform = Transform3D(Basis.looking_at(-dir, Vector3(0, 1, 0.3).normalized()).scaled(hand.scale), wrist)
	# its shadow on the rug runs out toward the toys as it reaches
	var sk := clampf(k, 0.0, 1.0)
	hand_shadow.global_position = Vector3(-0.6, 0.135, lerpf(-4.8, -1.0, sk))
	hand_shadow.rotation = Vector3(0, PI, 0)   # fingers toward the toys (+Z), the arm back toward the box

## everything on the rug and in the box goes still and cold (after the Hunter's entrance)
func entrance_after() -> void:
	cool_state()
	space_door(1.0)
	frost_set(0.0)
	cape.visible = true
	cape.gust = 0.3
	var h = p.actor("payne")
	h.place(HUNTER_STOP)
	h.face(HUNTER_STOP + Vector3(0, 0, 2))
	h.visible = true
	h.p_arm_f = ha(0.2)
	hunter_look(0.25, 1.15)
	game.die.position = die_land
	game.die.rotation = Vector3(0, 0.6, 0)
	for id in SPOTS:
		if id != "witch":
			var a = p.actor(id)
			a.visible = true
			a.turn_toward(HUNTER_STOP, 0.01)
			a.p_tremble = 0.2
	p.actor("rockfish").place(DIE_HIDE)
	_pile_on_rug(true)

## the pile toys (the cast who get netted later) round the board, from board night on
func _pile_on_rug(on: bool) -> void:
	for i in pile.size():
		var a = _pile_actor(i)
		if a == null:
			continue
		if on:
			put(a, PILE_SPOTS[i % PILE_SPOTS.size()], MAT)
		else:
			a.visible = false

func _restore_shadows() -> void:
	for g in _no_shadow:
		if is_instance_valid(g[0]):
			(g[0] as GeometryInstance3D).cast_shadow = g[1]
	_no_shadow.clear()

func _drop_shadow(a) -> void:
	for g in a.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			_no_shadow.append([gi, gi.cast_shadow])
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## the way the room's moonlight throws shadows across the floor
func _shadow_dir() -> Vector3:
	var d: Vector3 = -arena.sun.global_basis.z
	d.y = 0.0
	if d.length() < 0.05:
		return Vector3(0.4, 0, 1).normalized()
	return d.normalized()

func reset_all() -> void:
	super()
	if rip == null:
		return
	rip.open = 0.0
	rip.zip = 0.0
	rip.scar = 0.0
	rip.eyes_open = 0.0
	storm.grow = 0.0
	hand.visible = false
	hand.steam = 0.0
	hand_shadow.amount = 0.0
	for s in stickers:
		s.visible = false
	_restore_shadows()
	dress.wind = 0.0
	dress.mb_play = 1.0
	gloom_stage.visible = false
	gloom_set_far_rip(0.0)
	pillow_light.visible = false
	kid_light.visible = false

func clear_stage() -> void:
	super()
	for s in stickers:
		s.visible = false
	if pillow_light:
		pillow_light.visible = false
		kid_light.visible = false
	for i in bed_ids.size():
		var f = p.actor("flip%d" % i)
		if f:
			f.set_process(false)
	if kid:
		hug_sq = 0.6
		kid_pose(1.0)

## Previews that start mid-way: put the story where v5 shot n expects it.
func jump_state(n: int) -> void:
	if n >= 10 and n <= 16:
		super(n)
		_pile_on_rug(true)
		return
	reset_all()
	space_on(false)
	frost_set(0.0)
	cape.visible = false
	if n >= 4 and n <= 9:
		p.music(MUSICBOX, 0.5, 0.9)
	if n >= 6:
		box.lid_open = 1.0
		box.crack.visible = false
		box.crack_light.visible = false
	if n >= 7:
		wanda_home()
	if n >= 8 and n <= 9:
		party_state()
		_pile_on_rug(true)
	if n >= 17 and n <= 26:
		party_state()
		entrance_after()
		gloom_state(0 if n <= 17 else (1 if n <= 19 else (2 if n <= 20 else (3 if n <= 21 else 4))))
	if n >= 27:
		after_boom()
		cool_state()
		if n <= 31:
			gloom_state(5)
			space_door(1.0)
		arena.env.ambient_light_energy = 0.22
		arena.sun.light_energy = 0.35
	if n >= 32:
		gloom_state(0)
		lamps.all_lit(false)
		space_door(0.0)

# ------------------------------------------------------------------ the shots

func shots(pl) -> Array:
	var S: Array = super(pl)
	var star_pos: Vector3 = box.star.global_position
	var w = p.actor("witch")
	var h = p.actor("payne")
	var roo = p.actor("roo")
	var ck = p.actor("crookhook")
	var hero_a = p.actor("hero")
	var nt = p.actor("forged")
	var door := DOOR_FLOOR + Vector3(0, 1.3, -0.3)

	# 4. Black. A soft music-box tune starts.
	#    NARRATOR: "When the lights go out, the toy box wakes up."
	S.append({"n": 4, "in": {"kind": "none"}, "setup": reset_all,
		"music": {"track": MUSICBOX, "fade": 2.5, "vol": 0.9},
		"cam": {"from": {"pos": MUSIC_AT + Vector3(0.5, 0.75, 1.6), "look": MUSIC_AT + Vector3(0, 0.45, 0), "fov": 34.0}},
		"line_at": 1.4, "hold": 2.5, "keep_black": true})   # floor 6.4 s (script writer, Dec 2)

	# 5. A slow drift through the moonlit bedroom, past the music box turning on the rug, to the
	#    toy box at the foot of the bed. Warm gold light leaks from under the lid. (Music only.)
	S.append({"n": 5, "in": {"kind": "dip", "dur": 0.2, "open": 2.0},
		"setup": func():
			reset_all()
			dress.mb_play = 1.0,
		"cam": {"from": {"pos": MUSIC_AT + Vector3(0.75, 0.7, 1.35), "look": MUSIC_AT + Vector3(-0.1, 0.42, 0), "fov": 34.0},
			"to": {"pos": Vector3(3.4, 3.1, 1.9), "look": Vector3(-0.2, 1.4, -6.0), "fov": 40.0},
			"move": 6.2, "ease": "inout"},
		"len": 6.4, "tap_after": 3.0})

	# 6. Push in under the lid as it creaks open, then rise up over it: the whole toy box world
	#    opens up. Felt hills, block towers, and in the middle the TwinForge under the glowing
	#    Forge Star. (Music swells.)
	S.append({"n": 6, "in": {"kind": "glide"},
		"setup": func():
			reset_all()
			wanda_home(),
		"cam": {"from": {"pos": Vector3(3.4, 3.1, 1.9), "look": Vector3(-0.2, 1.4, -6.0), "fov": 40.0},
			"to": {"pos": Vector3(0.9, 1.95, -3.0), "look": Vector3(-0.4, 1.55, -6.9), "fov": 42.0},
			"move": 2.8, "ease": "in"},
		"ev": [
			[0.15, func():
				p.sfx_file("res://cine/audio/creak.mp3", 1.0, 0.8)
				tw(box).tween_property(box, "lid_open", 1.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				box.star.bright = 0.4
				var tb: Tween = tw(box)
				tb.tween_property(box.star, "bright", 1.3, 2.2).set_delay(0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tb.tween_property(box.star, "bright", 1.0, 1.0)],
			[1.3, func():
				box.crack.visible = false
				box.crack_light.visible = false
				p.music_level(1.0, 2.0)
				p.sfx("star", 2.0)],
			[2.8, func():
				p.recam({"to": {"pos": Vector3(1.9, 4.7, -1.4), "look": Vector3(-0.3, 0.9, -6.6), "fov": 46.0},
					"move": 3.6, "ease": "out"}, "glide")
				p.sfx_file("res://cine/audio/sparkle.mp3", 0.9, 0.6), "fx"],
		], "len": 7.2, "tap_after": 3.0})

	# 7. Close on the anvils. Wanda hammers a shower of sparks into a brand new toy. It blinks
	#    awake and hops off; she pats its head. WANDA: "There you are, dearie."
	var ev7 := []
	ev7.append([0.2, func():
		ingot.visible = true
		ingot.scale = Vector3.ONE])
	strike(0.35, ev7)
	strike(1.25, ev7)
	strike(2.15, ev7, true)
	var nt_by := Vector3(-0.86, 0.73, -6.3)   # clear of the right anvil's front (its tail was in it)
	ev7.append([2.8, func():
		ingot.visible = false
		p.flash(0.25, 0.4, Color(1.0, 0.8, 0.5))
		p.sfx_file("res://cine/audio/sparkle.mp3", 1.1, 0.7)
		w.pose_to({"p_head": 0.2, "p_jaw": 0.4, "p_excite": 0.6}, 0.3, 1.2, 0.5)
		if nt:
			put(nt, ANVIL_TOP + Vector3(0, 0.02, 0), Vector3(0.1, 1.0, -4.7))
			nt.shrink = 0.01
			tw(nt).tween_property(nt, "shrink", 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)])
	ev7.append([3.35, func():
		if nt:
			# it blinks awake: a little shiver, head up, arms out
			nt.pose_to({"p_head": 0.35, "p_excite": 1.0, "p_arm_out": 0.5}, 0.2, 0.5, 0.3)
			nt.hop(0.12, 0.25)
			p.sfx_file("select", 1.7, 0.3)])
	ev7.append([3.95, func():
		if nt:
			nt.hop(0.3, 0.4, nt_by)
			p.sfx("jump")])
	ev7.append([4.45, func():
		if nt:
			nt.face(WANDA_AT)
		w.turn_toward(nt_by, 0.3)])
	ev7.append([4.85, func():
		w.pose_to({"p_arm_f": 0.85, "p_lean": 0.2, "p_head": -0.15}, 0.22, 0.9, 0.35)
		if nt:
			nt.pose_to({"p_squash": -0.12, "p_head": -0.2}, 0.1, 0.12, 0.15)
			p.sfx_file("res://audio/moves/squire-tap.mp3", 1.4, 0.35)])
	ev7.append([5.3, func():
		if nt:
			nt.pose_to({"p_squash": -0.12, "p_head": -0.2}, 0.1, 0.12, 0.15)
			p.sfx_file("res://audio/moves/squire-tap.mp3", 1.5, 0.3)])
	ev7.append([6.4, func():
		if nt:
			nt.pose_to({"p_excite": 1.0, "p_arm_out": 0.6}, 0.2, 0.4, 0.3)
			nt.hop(0.4, 0.45, Vector3(-0.6, 0.24, -5.4))
			p.sfx("jump")])
	S.append({"n": 7, "in": DIP,
		"setup": func():
			kill_tweens()
			wanda_home()
			box.lid_open = 1.0
			box.crack.visible = false
			box.crack_light.visible = false
			box.star.bright = 1.0,
		# framed up and back a touch so Wanda's face and hat stay in the picture all shot (it's her
		# first close shot, and she speaks in it), with the anvil and the new toy below her (tester, Dec 3)
		"cam": {"from": {"pos": Vector3(0.5, 1.95, -4.2), "look": Vector3(-0.95, 1.55, -6.8), "fov": 40.0},
			"to": {"pos": Vector3(0.2, 1.8, -4.35), "look": Vector3(-0.85, 1.6, -6.7), "fov": 38.0},
			"move": 2.4, "ease": "inout", "drift": Vector3(0.0, 0.0, 0.03)},
		"ev": ev7, "line_at": 4.6, "hold": 0.8, "min_len": 7.2})

	# 8. Wide, board night. Battle Rex rolls a giant die; it bonks Ragin' Rockfish, who flops
	#    over. Everyone laughs.
	var ev8 := []
	die_throw(0.4, ev8)
	ev8.append([1.75, func():
		var fish = p.actor("rockfish")
		fish.pose_to({"p_lean": -0.5, "p_squash": 0.1, "p_head": 0.4}, 0.25, 1.4, 0.5)
		fish.spin_z = 0.0
		tw(fish).tween_property(fish, "spin_z", 1.2, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		p.sfx_file("res://audio/moves/rockfish-blub.mp3", 1.1, 0.5)])
	ev8.append([3.4, func():
		var fish = p.actor("rockfish")
		tw(fish).tween_property(fish, "spin_z", 0.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)])
	all_laugh(2.3, ev8)
	ev8.append([2.4, func():
		for i in pile.size():
			var a = _pile_actor(i)
			if a:
				a.laugh(1.6)
		p.sfx_file("res://audio/moves/giggle.mp3", 1.0, 0.5)])
	S.append({"n": 8, "in": DIP,
		"setup": func():
			kill_tweens()
			party_state()
			_pile_on_rug(true)
			warm_state()
			if nt:
				nt.visible = false,
		"cam": {"from": {"pos": Vector3(-1.5, 6.6, 9.0), "look": MAT + Vector3(0, 0.4, -1.5), "fov": 40.0},
			"to": {"pos": Vector3(0.6, 3.3, 6.6), "look": MAT + Vector3(0, 0.9, -0.8), "fov": 38.0},
			"move": 3.0, "ease": "inout", "drift": Vector3(0.05, 0.0, 0.04)},
		"ev": ev8, "len": 5.4, "tap_after": 3.0})

	# 9. Two quick gags. a) Capt'n Crookhook sneaks a coin; without looking, Wanda's ladle taps
	#    his hat and he drops it. b) Remy Roo chases his own tail and falls over. (Giggles.)
	# Wanda stands with her back to the coins; the ladle swings back over her shoulder and the
	# bowl lands square on his hat (aimed, so it hits whatever size the toys are)
	var ck_end: Vector3 = game.position + coin_walk
	var hat := ck_end + Vector3(0, ck.height() * 0.9, 0)
	var reach := 0.8 * float(w.size)
	var sh_y := 0.95 * float(w.size)
	var away := Vector3(-0.75, 0, 0.66).normalized()
	var dh := maxf(0.95, sqrt(maxf(0.04, reach * reach - (sh_y - hat.y) * (sh_y - hat.y))))
	var wanda_rug := ck_end + away * dh
	var aim := func(lift: float) -> void: ladle_aim(hat, lift, Vector3(-0.2, 1.55, 3.6))
	var ev9 := []
	coin_sneak(0.15, ev9)
	ev9.append([1.75, func():
		w.pose_to({"p_arm_b": 1.25, "p_lean": -0.08}, 0.25)
		tw(ladle).tween_method(aim, -1.1, 1.2, 0.3).set_trans(Tween.TRANS_SINE)])
	ev9.append([2.25, func():
		var t: Tween = tw(ladle)
		t.tween_method(aim, 1.2, 0.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_method(aim, 0.0, 0.5, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_method(aim, 0.5, -1.1, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)])
	ev9.append([2.35, func():
		p.sfx_file("res://audio/moves/squire-tap.mp3", 1.0, 0.8)
		p.sfx_file("res://audio/moves/crookhook-oof.mp3", 1.1, 0.6)
		ck.bonk(0.5)
		var c: Node3D = game.coins[game.coins.size() - 1]
		c.scale = Vector3.ONE
		c.position = ck.at - game.position + Vector3(0.15, 0.8, 0.1)
		var t: Tween = tw(c)
		t.tween_property(c, "position", Vector3(-0.95, 0.12, 1.05), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		p.sfx("coin")])
	ev9.append([2.9, func():
		ck.pose_to({"p_head": -0.2, "p_jaw": 0.5, "p_arm_f": 0.0}, 0.2, 0.6, 0.4)
		w.pose_to({"p_jaw": 0.3, "p_head": 0.1}, 0.2, 0.6, 0.4)])
	# b) Remy
	ev9.append([3.5, func():
		# head-on to Remy; Wanda steps round to the coins' far side, out of his shot
		w.place(ck_end + Vector3(0.6, 0, 0.1))
		ladle.visible = false
		p.recam({"from": {"pos": SPOTS.roo + Vector3(0.3, 0.9, 2.2), "look": SPOTS.roo + Vector3(0, 0.32, 0), "fov": 36.0},
			"to": {"pos": SPOTS.roo + Vector3(0.25, 0.85, 2.0), "look": SPOTS.roo + Vector3(0, 0.28, 0), "fov": 34.0},
			"move": 2.6, "ease": "inout"}, "cut"), "fx"])
	tail_chase(3.6, 1.8, ev9)
	ev9.append([5.45, func():
		roo.bonk(0.7)
		roo.pose_to({"p_dizzy": 1.0, "p_lean": -0.4}, 0.15, 1.0, 0.4)
		# she flops over onto her side (a roll about her facing, spin_x; spin_z pitched her
		# onto her back, and her tail went down through the rug); the grounding keeps her
		# side on the rug
		roo.spin_z = 0.0
		roo.spin_x = 0.0
		tw(roo).tween_property(roo, "spin_x", 1.35, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		# lying down she reaches off to the right (her head): the close-up eases over and out a
		# touch so all of her stays in frame on a 16:9 screen too
		p.recam({"to": {"pos": SPOTS.roo + Vector3(0.55, 0.85, 2.1), "look": SPOTS.roo + Vector3(0.3, 0.26, 0), "fov": 37.0},
			"move": 0.7, "ease": "inout"}, "glide")
		p.sfx_file("res://audio/moves/dizzy.mp3", 1.0, 0.5)
		p.sfx_file("res://audio/moves/giggle.mp3", 1.1, 0.6)])
	S.append({"n": 9, "in": DIP,
		"setup": func():
			kill_tweens()
			party_state()
			_pile_on_rug(true)
			game.die.position = die_land
			game.die.rotation = Vector3(0, 0.6, 0)
			if nt:
				nt.visible = false
			put(w, wanda_rug, wanda_rug + away)
			hammer.visible = false
			ladle.visible = true
			aim.call(-1.1)
			roo.spin_z = 0.0
			roo.spin_x = 0.0
			for c in game.coins:
				c.scale = Vector3.ONE,
		"cam": {"from": {"pos": Vector3(-0.2, 1.55, 3.6), "look": Vector3(-1.0, 0.6, 1.2), "fov": 38.0},
			"to": {"pos": Vector3(-0.35, 1.45, 3.3), "look": Vector3(-1.0, 0.55, 1.25), "fov": 36.0},
			"move": 3.4, "ease": "inout"},
		"ev": ev9, "len": 6.9, "tap_after": 3.0})

	# ---------------------------------------------------------------- the Gloom breaks in

	# 17. Medium on the Hunter. He holds up the jar of swirling purple. The lid starts twisting
	#     by itself. (A low hum, rising.)
	S.append({"n": 17, "in": DIP,
		"setup": func():
			kill_tweens()
			party_state()
			entrance_after()
			gloom_state(0)
			hold_jar(false),
		# from his left: the jar, in his right hand, stands clear of his chest
		"cam": {"from": {"pos": HUNTER_STOP + Vector3(0.8, 0.95, 2.3), "look": func(): return head_pos() + Vector3(-0.15, -0.35, 0), "fov": 40.0},
			"to": {"pos": HUNTER_STOP + Vector3(0.7, 0.9, 1.9), "look": func(): return head_pos() + Vector3(-0.15, -0.22, 0), "fov": 36.0},
			"move": 4.0, "ease": "inout"},
		"ev": [
			[0.3, func():
				hold_jar(true)
				var s0: Vector3 = jar.scale
				jar.scale = s0 * 0.3
				tw(jar).tween_property(jar, "scale", s0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				h.pose_to({"p_arm_f": ha(0.95), "p_lean": -0.08, "p_head": 0.12}, 0.5)
				p.sfx("charge")],
			[1.4, func():
				p.sfx_file("res://audio/moves/potion-storm.mp3", 0.5, 0.45)
				var t: Tween = tw(jar.cork)
				t.tween_property(jar.cork, "rotation:y", TAU * 3.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw(jar.swirl).tween_property(jar.swirl, "scale", Vector3.ONE * 1.25, 2.4)],
			[2.2, func():
				var t: Tween = tw(jar)
				for i in 8:
					t.tween_property(jar, "wobble", 0.08 * (1.0 if i % 2 == 0 else -1.0), 0.08)
				t.tween_property(jar, "wobble", 0.0, 0.08)],
		], "len": 4.4, "tap_after": 3.0})

	# 18. Close on the jar. POP. The purple doesn't make a cloud: it tears the air open, a jagged
	#     rip like cracked glass hanging over the toy box. (Glass crack.)
	S.append({"n": 18, "in": {"kind": "cut"},
		"setup": func():
			kill_tweens()
			party_state()
			entrance_after()
			gloom_state(0)
			hold_jar(true)
			jar.swirl.scale = Vector3.ONE * 1.25
			h.p_arm_f = ha(0.95),
		"cam": {"from": {"pos": func(): return jar.global_position + Vector3(-0.3, 0.08, 0.95), "look": jar, "lift": Vector3(0, 0.1, 0), "fov": 32.0},
			"to": {"pos": Vector3(1.9, 1.6, -2.4), "look": RIP_AT + Vector3(0, -0.3, 0), "fov": 50.0},
			"move": 1.5, "delay": 0.75, "ease": "inout"},
		"ev": [
			[0.45, func():
				jar_pop()
				p.sfx("pop")
				p.sfx_file("res://audio/moves/glass-pop.mp3", 0.8, 0.9)],
			[0.75, func():
				rip.open = 0.04
				tw(rip).tween_property(rip, "open", 0.18, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				p.sfx_file("res://audio/moves/glass-pop.mp3", 0.55, 0.8)
				p.shake(0.2)],
			[1.55, func():
				var t: Tween = tw(rip)
				t.tween_property(rip, "open", 1.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				rip.burst()
				gloom_set_far_rip(1.0)
				p.sfx_file("res://audio/moves/glass-pop.mp3", 0.42, 1.0)
				p.sfx("whooshBig")
				p.shake(0.6)
				p.flash(0.25, 0.35, Color(0.85, 0.87, 0.92))
				for id in SPOTS:
					if id != "witch":
						p.actor(id).cower(1.6)
				for i in pile.size():
					var a = _pile_actor(i)
					if a:
						a.cower(1.6)],
			[1.7, func():
				var te: Tween = tw(arena)
				te.tween_property(arena.env, "ambient_light_color", Color(0.3, 0.3, 0.34), 1.2)
				te.parallel().tween_property(arena.sun, "light_energy", LIGHT.sun * 0.5, 1.2)],
		], "len": 4.2, "tap_after": 2.6})

	# 19. Push into the rip. All the music drops out. Inside is the Gloom: no colour, upside-down
	#     black mountains, dead grey stars, the far-off forge glowing red. (The music box, played
	#     backwards, very faint: a slowed music box stands in.)
	S.append({"n": 19, "in": {"kind": "cut"},
		"setup": func():
			kill_tweens()
			party_state()
			entrance_after()
			gloom_state(1)
			hold_jar(false)
			arena.env.ambient_light_color = Color(0.3, 0.3, 0.34)
			arena.sun.light_energy = LIGHT.sun * 0.5
			p.music_stop(0.1),
		"cam": {"from": {"pos": RIP_AT + Vector3(0.6, -1.6, 7.0), "look": RIP_AT + Vector3(0, -0.1, 0), "fov": 46.0},
			"to": {"pos": RIP_AT + Vector3(0.1, -0.15, 1.35), "look": RIP_AT + Vector3(-0.25, 0.05, -2.0), "fov": 40.0},
			"move": 4.6, "ease": "in"},
		"ev": [
			[0.2, func():
				p.music(MUSICBOX, 1.2, 0.16)
				p.music_warp(0.6, 0.55)],
			[2.2, func(): rip.flash_now(), "fx"],
			# the Gloom world set's own view, once it is merged (the hook): cut through the rip
			[3.9, func():
				if gloom_view():
					gloom_stage.visible = true
					var gc := _gloom_cam()
					p.recam({"from": gc, "to": gc, "move": 1.0}, "dip", 0.35), "fx"],
		], "len": 5.4, "tap_after": 3.0})

	# 20. Wide. A storm boils out of the rip. Lightning. Wind tears at the felt hills. Toys grab
	#     whatever they can. (Thunder, wind, a deep choir builds: the gloom theme stands in.)
	S.append({"n": 20, "in": {"kind": "cut"},
		"setup": func():
			kill_tweens()
			gloom_stage.visible = false
			party_state()
			entrance_after()
			gloom_state(1)
			storm.grow = 0.15
			p.music_stop(0.2),
		"cam": {"from": {"pos": Vector3(3.6, 3.0, 5.6), "look": Vector3(0.0, 2.6, -4.5), "fov": 50.0},
			"to": {"pos": Vector3(3.2, 2.7, 4.8), "look": Vector3(0.0, 2.8, -4.6), "fov": 50.0},
			"move": 5.5, "ease": "inout"},
		"ev": [
			[0.1, func():
				tw(storm).tween_property(storm, "grow", 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw(dress).tween_property(dress, "wind", 1.0, 1.5)
				p.sfx_file("res://audio/moves/midnight-storm.mp3", 0.8, 0.8)
				p.sfx("whooshBig")
				var te: Tween = tw(arena)
				te.tween_property(arena.env, "ambient_light_energy", LIGHT.amb * 0.5, 2.0)
				te.parallel().tween_property(arena.sun, "light_energy", LIGHT.sun * 0.42, 2.0)
				for id in ["rex", "rockfish", "crookhook", "roo"]:
					var a = p.actor(id)
					a.pose_to({"p_lean": -0.34, "p_squash": -0.08, "p_arm_f": 1.1, "p_arm_b": 0.9, "p_head": -0.2}, 0.4, 3.6, 0.8)
					a.p_tremble = 0.5
				for i in pile.size():
					var a = _pile_actor(i)
					if a:
						a.pose_to({"p_lean": -0.3, "p_arm_out": 1.0, "p_head": -0.2}, 0.4, 3.6, 0.8)
						a.p_tremble = 0.6],
			[0.6, func(): p.music("czernobog", 2.5, 0.85, 4.0)],
			[1.2, func():
				bolt(Vector3(-3.0, 1.4, -5.0), 1.0)
				rip.flash_now(), "fx"],
			[2.0, func():
				# toys grab whatever they can: Rex hugs the die, Crookhook the coin pile
				p.actor("rex").walk_to(SPOTS.rex + Vector3(0.55, 0, 0.35), 0.5)
				ck.walk_to(game.position + coin_walk + Vector3(-0.2, 0, -0.25), 0.5)],
			[2.6, func():
				p.actor("rex").pose_to({"p_arm_f": 1.4, "p_arm_b": 1.4, "p_lean": 0.25}, 0.2, 2.0, 0.5)
				ck.pose_to({"p_arm_f": 1.2, "p_lean": 0.3, "p_squash": -0.1}, 0.2, 2.0, 0.5)],
			[3.1, func():
				bolt(Vector3(3.2, 1.2, -5.4), 0.8)
				rip.flash_now(), "fx"],
		], "len": 5.6, "tap_after": 3.0})

	# 21. Hold on the rip. The choir cuts to silence. Czernobog's eyes open inside it. Held beat.
	S.append({"n": 21, "in": {"kind": "cut"},
		"setup": func():
			kill_tweens()
			party_state()
			entrance_after()
			gloom_state(2),
		"cam": {"from": {"pos": RIP_AT + Vector3(0.0, -1.4, 6.0), "look": RIP_AT + Vector3(0, -0.15, 0), "fov": 38.0},
			"to": {"pos": RIP_AT + Vector3(0.0, -1.2, 5.3), "look": RIP_AT + Vector3(0, -0.1, 0), "fov": 37.0},
			"move": 6.0, "ease": "inout"},
		"ev": [
			[0.0, func(): p.music_stop(0.05)],
			[1.4, func():
				var t: Tween = tw(rip)
				t.tween_property(rip, "eyes_open", 0.35, 0.5).set_trans(Tween.TRANS_SINE)
				t.tween_interval(0.25)
				t.tween_property(rip, "eyes_open", 0.1, 0.12)
				t.tween_property(rip, "eyes_open", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx_file("res://audio/moves/czernobog-huff.mp3", 0.6, 0.6)],
			[2.6, func(): p.sfx_file("res://audio/moves/stone-rumble.mp3", 0.4, 0.35)],
		], "len": 5.4, "tap_after": 3.5})

	# 22. Low angle from the toys. His giant shadow hand reaches through, fingers taller than the
	#     block towers, steaming where the starlight touches it. Its shadow falls over everyone.
	S.append({"n": 22, "in": {"kind": "cut"},
		"setup": func():
			kill_tweens()
			party_state()
			entrance_after()
			gloom_state(3)
			hand.visible = true
			hand.steam = 0.0
			hand.curl = 0.6
			hand.spread = 0.2
			hand_reach(0.0)
			hand_shadow.amount = 0.0,
		"cam": {"from": {"pos": Vector3(0.0, 0.38, 0.9), "look": Vector3(-0.5, 3.1, -5.6), "fov": 54.0},
			"to": {"pos": Vector3(0.05, 0.36, 1.2), "look": Vector3(-0.6, 3.0, -5.4), "fov": 54.0},
			"move": 4.5, "ease": "inout"},
		"ev": [
			[0.2, func():
				tw(hand).tween_method(hand_reach, 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw(hand).tween_property(hand, "curl", 0.25, 2.2).set_delay(0.4)
				tw(hand).tween_property(hand, "spread", 0.75, 2.2).set_delay(0.4)
				tw(hand_shadow).tween_property(hand_shadow, "amount", 0.7, 2.2).set_delay(0.3)
				p.sfx_file("res://audio/moves/stone-rumble.mp3", 0.42, 0.9)
				p.sfx_file("res://audio/moves/czernobog-wings.mp3", 0.5, 0.5)
				p.shake(0.35)],
			[1.4, func():
				hand.steam = 1.0
				p.sfx_file("res://audio/moves/huff-puff.mp3", 0.6, 0.35)
				var te: Tween = tw(arena)
				te.tween_property(arena.sun, "light_energy", LIGHT.sun * 0.3, 1.5)
				for id in ["rex", "rockfish", "crookhook", "roo"]:
					var a = p.actor(id)
					a.turn_toward(Vector3(-0.5, 3.0, -5.0), 0.4)
					a.cower(2.2)
				for i in pile.size():
					var a = _pile_actor(i)
					if a:
						a.cower(2.2)],
		], "len": 4.8, "tap_after": 3.0})

	# 23. The eyes turn to the Forge Star. CZERNOBOG: "Mine."
	S.append({"n": 23, "in": {"kind": "cut"},
		"setup": func():
			kill_tweens()
			party_state()
			entrance_after()
			gloom_state(4)
			rip.eyes_look = Vector2.ZERO,
		# from the left and low, so the arm (out of the tear's lower half, toward the star) falls
		# below the eyes
		"cam": {"from": {"pos": Vector3(-3.4, 1.9, 1.6), "look": RIP_AT.lerp(star_pos, 0.35) + Vector3(0, 0.3, 0), "fov": 52.0},
			"to": {"pos": Vector3(-3.2, 1.95, 1.2), "look": RIP_AT.lerp(star_pos, 0.38) + Vector3(0, 0.3, 0), "fov": 50.0},
			"move": 4.0, "ease": "inout"},
		"ev": [
			[0.5, func():
				tw(rip).tween_property(rip, "eyes_look", Vector2(-0.15, -0.02), 0.9).set_trans(Tween.TRANS_SINE)
				p.sfx_file("res://audio/moves/czernobog-huff.mp3", 0.5, 0.5)],
			[1.2, func():
				tw(box.star).tween_property(box.star, "bright", 0.75, 0.6)
				tw(hand).tween_property(hand, "curl", 0.45, 0.8)],
		], "line_at": 1.6, "hold": 1.4})

	# 24. Close on the floor. The toys' shadows peel off the felt like stickers and get sucked up
	#     into the rip (this is where the Shadow Twins come from). Not the hero's, not the
	#     starters': only the toys the story loses.
	var ev24 := []
	for i in stickers.size():
		var t0 := 0.5 + 0.45 * i
		ev24.append([t0, func():
			var k: int = peel_order[i] if i < peel_order.size() else i
			# the head end lifts and curls like a sticker's corner, flutters there a beat, then
			# the whole shadow tears off the felt
			var s = stickers[k]
			var t: Tween = tw(s)
			t.tween_property(s, "peel", 0.36, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t.tween_property(s, "peel", 0.29, 0.18).set_trans(Tween.TRANS_SINE)
			t.tween_property(s, "peel", 0.42, 0.2).set_trans(Tween.TRANS_SINE)
			t.tween_property(s, "peel", 0.34, 0.15).set_trans(Tween.TRANS_SINE)
			t.tween_property(s, "peel", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			p.sfx_file("res://audio/moves/leaf-swirl.mp3", 1.3 + 0.1 * i, 0.4)
			var a = p.actor(peel_ids[k])
			a.gasp(1.2)])
		ev24.append([t0 + 1.75, func():
			var k: int = peel_order[i] if i < peel_order.size() else i
			var s = stickers[k]
			_drop_shadow(p.actor(peel_ids[k]))
			s.fly_to(rip.at(Vector2(randf_range(-0.3, 0.3), randf_range(-0.2, 0.2))), 1.1)
			p.sfx("whoosh")])
	S.append({"n": 24, "in": {"kind": "cut"},
		"setup": func():
			kill_tweens()
			party_state()
			entrance_after()
			gloom_state(4)
			peel_light.visible = true
			_restore_shadows()
			var dir := _shadow_dir()
			for i in stickers.size():
				var a = p.actor(peel_ids[i])
				a.visible = true
				var f: Vector3 = a.at
				if Vector2(f.x - MAT.x, f.z - MAT.z).length() < 3.05:
					f.y = maxf(f.y, 0.118)   # on the board mat, not under it
				stickers[i].lay(f, dir)
				stickers[i].peel = 0.0
			# the shadow in the opening frame peels first (the camera holds on it)
			var look0 := Vector3(0.6, 0.15, 1.2)
			peel_order = range(stickers.size())
			peel_order.sort_custom(func(x, y): return (p.actor(peel_ids[x]).at as Vector3).distance_to(look0) < (p.actor(peel_ids[y]).at as Vector3).distance_to(look0)),
		"cam": {"from": {"pos": Vector3(1.9, 1.05, 3.9), "look": Vector3(0.6, 0.15, 1.2), "fov": 46.0},
			"to": {"pos": Vector3(1.6, 1.4, 3.6), "look": Vector3(0.3, 0.9, 0.2), "fov": 50.0},
			"move": 2.6, "delay": 2.1, "ease": "inout"},
		"ev": ev24, "len": maxf(5.2, 3.0 + 0.45 * stickers.size()), "tap_after": 3.0})

	# 25. Fast push on Remy: he leaps in front of the Forge Star, barking at the giant hand.
	S.append({"n": 25, "in": {"kind": "cut"},
		"setup": func():
			kill_tweens()
			party_state()
			entrance_after()
			gloom_state(4)
			box.star.bright = 0.85
			put(roo, Vector3(-1.4, 0, -2.3))
			roo.yaw = 0.4
			for id in SPOTS:
				if id != "roo" and id != "witch":
					p.actor(id).turn_toward(RIP_AT, 0.01)
					p.actor(id).p_tremble = 0.3,
		"cam": {"from": {"pos": Vector3(-0.6, 1.3, 2.0), "look": "roo", "look_h": 0.5, "fov": 40.0},
			"to": {"pos": Vector3(-0.9, 1.75, -1.2), "look": star_pos + Vector3(0.3, -0.5, 0), "fov": 44.0},
			"move": 1.3, "ease": "out"},
		"ev": [
			[0.12, func():
				roo.hop(1.7, 0.72, Vector3(-1.5, 1.47, -4.12))
				p.sfx("jump")],
			[0.88, func():
				roo.turn_toward(HAND_TO, 0.25)
				roo.pose_to({"p_arm_out": 1.0, "p_arm_f": 0.8, "p_arm_b": 0.8, "p_head": 0.45, "p_jaw": 0.5, "p_excite": 1.0}, 0.25)
				p.sfx("land")],
			[1.35, func():
				roo.pose_to({"p_jaw": 0.9, "p_head": 0.55, "p_lean": 0.2}, 0.08, 0.15, 0.15)
				roo.hop(0.12, 0.2)
				p.sfx_file("res://audio/moves/remy-bark.mp3", 1.0, 0.9)],
			[1.9, func():
				roo.pose_to({"p_jaw": 0.9, "p_head": 0.55, "p_lean": 0.2}, 0.08, 0.15, 0.15)
				roo.hop(0.12, 0.2)
				p.sfx_file("res://audio/moves/remy-bark.mp3", 1.05, 0.9)],
			[2.6, func():
				tw(hand).tween_property(hand, "curl", 0.55, 0.6)
				p.sfx_file("res://audio/moves/czernobog-huff.mp3", 0.55, 0.45)],
		], "len": 4.0, "tap_after": 2.5})

	# 26. The hand flicks. White flash, then a held beat of silence. BOOM: the Forge Star cracks;
	#     shards shoot out like fireworks through every door. (The one snap cut in the film.)
	var targets := [Vector3(-12, 6, -6), Vector3(-8, 9, 2), Vector3(-3, 10, 8), Vector3(4, 10, 8), Vector3(9, 9, 1), Vector3(13, 6, -5), Vector3(6, 11, -9), Vector3(-6, 11, -9)]
	S.append({"n": 26, "in": {"kind": "cut"},
		"setup": func():
			kill_tweens()
			party_state()
			entrance_after()
			gloom_state(4)
			hand.curl = 0.55
			put(roo, Vector3(-1.5, 1.47, -4.12))
			roo.turn_toward(HAND_TO, 0.01)
			roo.p_arm_out = 1.0,
		"cam": {"from": {"pos": star_pos + Vector3(2.3, 0.9, 4.2), "look": star_pos + Vector3(0.2, 0.55, 0.6), "fov": 44.0},
			"to": {"pos": star_pos + Vector3(2.0, 0.9, 10.5), "look": star_pos + Vector3(0, 1.4, 0), "fov": 50.0},
			"move": 2.0, "delay": 2.6, "ease": "out"},
		"ev": [
			[0.0, func(): box.star.spin = 3.0],
			[0.45, func():
				tw(hand).tween_property(hand, "flick_k", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
				p.sfx_file("res://audio/moves/czernobog-huff.mp3", 0.5, 0.5)],
			[0.85, func():
				var t: Tween = tw(hand)
				t.tween_property(hand, "flick_k", -0.6, 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
				t.tween_property(hand, "flick_k", 0.0, 0.5)],
			[0.92, func():
				# the white flash: bright, but not a full-white frame in a dark film on a phone
				p.flash(0.82, 1.5, Color(1.0, 0.97, 0.92))
				p.music_stop(0.02)
				p.sfx_file("res://audio/moves/minnow-flick.mp3", 0.5, 0.9)],
			[2.5, func():
				if not box.star.cracked:
					box.star.crack(p.world, targets, p.cam)
				p.sfx("boom")
				p.sfx_file("res://cine/audio/sparkle.mp3", 1.0, 0.9)
				p.shake(1.0)
				p.flash(0.6, 0.6, Color(1.0, 0.85, 0.5))
				roo.bonk(1.4)
				if remy_on_pillow:
					# the Boom bounces Remy clean out of the box, off toward the kid's bed
					roo.hop(2.6, 0.9, Vector3(-6.2, 1.2, -6.6))
					var tv: Tween = tw(roo)
					tv.tween_property(roo, "shrink", 0.001, 0.25).set_delay(0.65)
					tv.tween_callback(func(): roo.visible = false)
				else:
					roo.hop(0.8, 0.6, REMY_AT)
				tw(arena).tween_property(arena.env, "ambient_light_energy", 0.22, 1.0)],
			[3.1, func(): p.music("czernobog", 1.5, 0.8, 9.0)],
		], "len": 6.2, "tap_after": 4.0})

	# 27. Three quick shots. Toy silhouettes (no toy you could name, so nobody safe reads as
	#     caught) tumble through spinning doors, spinning and twirling (whooshes). In the third
	#     shot the blast flips Battle Rex, Ragin' Rockfish and Spooky Tree, and your toy if it's
	#     someone else, up over the rim of the toy box, and they bounce onto the kid's pillow
	#     (a soft bump-bump-bump). Two framings with a cut between: the launch in the box at the
	#     box's scale, the landing on the pillow at the bed's (sizes: see ROSTER).
	#     A Wanda run: she is flipped off the forge with them (never left trembling there).
	#     A Remy run: the Boom already bounced him out (26), so he only lands, first.
	var sil_at := [SPOTS.rex, SPOTS.crookhook, SPOTS.rockfish]
	var sil := []
	for i in sil_ids.size():
		sil.append(p.actor("sil%d" % i))
	var tumble_sil := func(i: int, dur: float) -> void:
		if i < sil.size():
			tumble("sil%d" % i, portals[i], dur, TUMBLE_KINDS[i])
	# who launches (box twins, bed order) and who lands, in landing order (the hero last, so
	# "one of them was you" lands with the last bump; a Remy run's Remy first, already flying)
	var launch := []
	for i in bed_ids.size():
		if not (i == 0 and remy_on_pillow and str(bed_ids[0]) == "roo"):
			launch.append(i)
	var lands := []
	if remy_on_pillow and str(bed_ids[0]) == "roo":
		lands.append(0)
	for i in range(1, bed_ids.size()):
		lands.append(i)
	if not 0 in lands:
		lands.append(0)
	var LAUNCH_AT := 5.0
	var LAUNCH_GAP := 0.24
	var FLY := 1.35
	var PILLOW_AT := LAUNCH_AT + LAUNCH_GAP * (launch.size() - 1) + FLY + 0.1
	var DROP := 0.62
	var BUMP_GAP := 0.6
	var last_bump: float = PILLOW_AT + 0.45 + DROP + BUMP_GAP * (lands.size() - 1)
	var ev27 := [
		[0.05, func():
			tw(portals[0]).tween_property(portals[0], "open", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			p.sfx("pop")],
		[0.25, func():
			tumble_sil.call(0, 1.5)
			p.sfx("whoosh")],
		[2.3, func():
			p.recam({"from": {"pos": Vector3(4.6, 1.5, 4.4), "look": SPOTS.crookhook + Vector3(0, 1.0, 0), "fov": 40.0},
				"to": {"pos": Vector3(2.7, 1.5, 5.6), "look": D1 + Vector3(0, 0.05, 0), "fov": 40.0},
				"move": 1.9, "ease": "inout"}, "cut"), "fx"],
		[2.4, func():
			tw(portals[1]).tween_property(portals[1], "open", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			p.sfx("pop")],
		[2.6, func():
			tumble_sil.call(1, 1.5)
			p.sfx("whoosh")],
		# the third shot, the launch: inside the box, looking at its left wall (the bed is past it)
		[4.6, func():
			p.recam({"from": {"pos": Vector3(1.25, 2.45, -4.45), "look": Vector3(-3.0, 1.4, -6.05), "fov": 50.0},
				"to": {"pos": Vector3(1.05, 2.6, -4.5), "look": Vector3(-3.4, 1.85, -6.2), "fov": 50.0},
				"move": 2.4, "ease": "inout"}, "cut"), "fx"],
		[4.6, func():
			for i in launch:
				var a = p.actor("flip%d" % i)
				a.set_process(true)
				var from: Vector3 = _flip_from(i)
				put(a, from, Vector3(-4.6, 0.3, -6.0))
				a.no_steps()
				a.turn_toward(Vector3(0.95, 0.3, -4.5), 0.01)
				a.p_tremble = 0.45
				a.pose_to({"p_arm_out": 0.7, "p_head": -0.2, "p_lean": -0.1}, 0.2)],
		[LAUNCH_AT - 0.15, func():
			# the blast wave rolls out from the cracked star
			p.flash(0.3, 0.45, Color(1.0, 0.85, 0.55))
			p.sfx("whooshBig")
			p.shake(0.3)
			var tg: Tween = tw(dress)
			tg.tween_property(dress, "wind", 1.0, 0.2)
			tg.tween_property(dress, "wind", 0.3, 1.2)],
	]
	for j in launch.size():
		var i: int = launch[j]
		ev27.append([LAUNCH_AT + LAUNCH_GAP * j, func():
			var a = p.actor("flip%d" % i)
			var from: Vector3 = a.at
			# out over the left wall and down behind it, toward the bed (Rockfish's arc aims further back,
			# so it clears the desk lamp's head showing above the wall)
			var back: float = 1.3 if str(bed_ids[i]) == "rockfish" else 0.5
			flip_out(a, Vector3(-5.75, 0.35, from.z - back), FLY)
			p.sfx_file("jump", 0.85 + 0.1 * j, 0.7)
			p.sfx_file("whoosh", 1.2 + 0.1 * j, 0.45)])
	# the landing: the pillow, the kid asleep turned away; they drop in, bump, bump, bump
	ev27.append([PILLOW_AT, func():
		p.recam({"from": {"pos": Vector3(-7.05, 2.7, -6.85), "look": Vector3(-8.65, 2.04, -8.9), "fov": 42.0},
			"to": {"pos": Vector3(-7.15, 2.6, -7.0), "look": Vector3(-8.65, 2.0, -8.9), "fov": 40.0},
			"move": 3.8, "ease": "inout"}, "cut"), "fx"])
	ev27.append([PILLOW_AT, func():
		for i in launch:
			p.actor("flip%d" % i).visible = false
		sleeper.visible = true
		hug_sq = 0.0
		kid_pose(0.0)
		hero_quilt.visible = true
		_quilt_fold()
		pillow_light.visible = true
		kid_light.visible = true
		for i in bed_ids.size():
			_bed(i).visible = false])
	for j in lands.size():
		var i: int = lands[j]
		ev27.append([PILLOW_AT + 0.45 + BUMP_GAP * j, func():
			drop_in(i, DROP, 0.8 + 0.12 * j)])
	S.append({"n": 27, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			gloom_state(5)
			arena.env.ambient_light_energy = 0.22
			if not remy_on_pillow:
				put(roo, REMY_AT)
				roo.yaw = 0.6
				roo.p_dizzy = 1.0
			if not wanda_on_pillow:
				put(w, WANDA_AT, Vector3(0.6, 1.0, -3.0))
				w.p_tremble = 0.4
			portals[0].position = D0
			portals[1].position = D1
			portals[2].position = D2
			for i in mini(2, sil.size()):
				put(sil[i], sil_at[i], RIP_AT)
				sil[i].p_tremble = 0.4,
		"cam": {"from": {"pos": Vector3(-1.4, 1.8, 6.0), "look": sil_at[0] + Vector3(-0.6, 1.4, 0.6), "fov": 42.0},
			"to": {"pos": Vector3(-1.3, 1.55, 4.4), "look": D0 + Vector3(0.35, 0.05, 0), "fov": 40.0},
			"move": 1.8, "ease": "inout"},
		"ev": ev27, "len": last_bump + 0.65 + 1.9, "tap_after": 4.0})

	# 28. Medium on the Hunter. His net swoops over Remy and a pile of toys. He snatches one
	#     big shard. HUNTER: "One shard for the Master. And a net full of toys."
	#     (The Remy run: the Boom bounced Remy onto the kid's pillow, so he isn't in the net.)
	var pile_spots := [Vector3(-2.95, 0, -1.95), Vector3(-1.6, 0, -2.95), Vector3(-2.85, 0, -3.0)]
	var shard_at := Vector3(-0.45, 0.32, -1.75)
	S.append({"n": 28, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			gloom_state(5)
			space_door(1.0)
			hunter_look(0.0, 0.8)
			cape.visible = true
			if not remy_on_pillow:
				put(roo, REMY_AT, Vector3(0.6, 0, -1.8))
				roo.p_dizzy = 0.8
				roo.p_tremble = 0.3
			for i in pile.size():
				var a = _pile_actor(i)
				put(a, pile_spots[i % pile_spots.size()], Vector3(0.6, 0, -1.8))
				a.p_dizzy = 0.6
				a.p_tremble = 0.3
			h.place(RIM, -PI * 0.5 + 0.6)
			h.visible = true
			h.p_arm_f = ha(0.0)
			big_shard.visible = true
			big_shard.global_position = shard_at
			big_shard.scale = Vector3.ONE * 1.5,
		"cam": {"from": {"pos": Vector3(2.6, 2.0, 1.9), "look": Vector3(0.3, 1.2, -3.2), "fov": 42.0},
			"to": {"pos": Vector3(1.7, 1.75, 1.0), "look": Vector3(-0.9, 1.0, -2.4), "fov": 40.0},
			"move": 3.6, "ease": "inout"},
		"ev": [
			[0.3, func():
				h.hop(0.55, 0.6, Vector3(0.35, 0, -2.85))
				p.sfx("jump")],
			[0.95, func():
				footfall(1.0)
				h.turn_toward(NET_AT, 0.35)],
			[1.4, func():
				h.pose_to({"p_arm_f": ha(-0.5), "p_lean": -0.2}, 0.25)
				p.sfx("whoosh")],
			[1.65, func():
				h.pose_to({"p_arm_f": ha(1.4), "p_lean": 0.2}, 0.15, 0.4, 0.4)
				net1.throw_to(_hand(h), NET_AT, 0.8, 1.8)
				p.sfx("whooshBig")],
			[2.45, func():
				p.sfx_file("land", 0.7, 0.8)
				p.sfx("softHit")
				rope1.visible = true
				for i in pile.size():
					_pile_actor(i).gasp(1.0)],
			[2.5, func():
				if not remy_on_pillow:
					roo.gasp(1.2)],
			[2.95, func(): h.walk_to(Vector3(0.1, 0, -2.15), 0.6)],
			[3.6, func():
				h.turn_toward(shard_at, 0.2)
				h.pose_to({"p_arm_f": ha(0.9), "p_lean": 0.25}, 0.2)
				var from: Vector3 = big_shard.global_position
				var lift := func(k: float) -> void:
					big_shard.global_position = from.lerp(_hand(h) + Vector3(0, 0.15 * k, 0), k)
				tw(big_shard).tween_method(lift, 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)
				p.sfx("coin")],
			[4.0, func():
				h.pose_to({"p_arm_f": ha(1.6), "p_lean": -0.1, "p_head": 0.2}, 0.35)
				var hold := func(_k: float) -> void:
					big_shard.global_position = _hand(h) + Vector3(0, 0.12, 0)
				tw(big_shard).tween_method(hold, 0.0, 1.0, 7.5)   # to the shot's end (the line ends at 9.3, the hold at 10.3)
				p.sfx("star", 1.0)],
		], "line_at": 4.9})

	# 29. The TwinForge. Wanda swings her ladle. WHUMP, right on his helmet, and he wobbles. A
	#     second net drops over her. HUNTER: "And the forge-keeper. The Master needs you."
	var w_net := Vector3(0.15, 0.24, -6.5)
	S.append({"n": 29, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			gloom_state(5)
			space_door(1.0)
			hunter_look(0.0, 0.8)
			cape.visible = true
			put(w, WANDA_AT)
			hammer.visible = false
			ladle.visible = true
			ladle.position = Vector3(0.12, 0.95, 0.16)
			ladle.rotation = Vector3(0, 0, 0.3)
			ladle.scale = Vector3.ONE
			h.place(Vector3(1.25, 0.24, -6.25))
			h.face(WANDA_AT)
			h.visible = true
			h.p_arm_f = ha(0.0)
			w.face(h.at),
		"cam": {"from": {"pos": Vector3(-0.95, 1.75, -3.7), "look": Vector3(0.55, 1.5, -6.5), "fov": 46.0},
			"to": {"pos": Vector3(-0.75, 1.7, -3.85), "look": Vector3(0.6, 1.45, -6.5), "fov": 44.0},
			"move": 2.8, "ease": "inout"},
		"ev": [
			[0.4, func():
				w.pose_to({"p_lean": 0.3, "p_head": -0.15, "p_jaw": 0.5}, 0.25)
				p.sfx_file("select", 0.7, 0.3)],
			[0.8, func():
				w.hop(0.35, 0.45, w_net)
				p.sfx("jump")],
			[1.3, func():
				# she leaps at him, ladle high, and brings it down on his helmet at the top
				w.pose_to({"p_arm_f": 1.4}, 0.2)
				w.hop(0.6, 0.62, Vector3(0.75, 0.24, -6.36))
				var helm := func(lift: float) -> void: ladle_aim(head_pos() + Vector3(0, 0.12, 0), lift, Vector3(-0.85, 1.72, -3.8))
				tw(ladle).tween_method(helm, 0.3, 1.6, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)],
			[1.7, func():
				w.pose_to({"p_arm_f": -0.2, "p_lean": 0.35}, 0.12, 0.3, 0.4)
				var helm := func(lift: float) -> void: ladle_aim(head_pos() + Vector3(0, 0.12, 0), lift, Vector3(-0.85, 1.72, -3.8))
				var t: Tween = tw(ladle)
				t.tween_method(helm, 1.6, 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_method(helm, 0.0, 0.7, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				t.tween_callback(func():
					ladle.position = Vector3(0.12, 0.95, 0.16)
					ladle.scale = Vector3.ONE
					ladle.rotation = Vector3(0, 0, 0.6)
					tw(ladle).tween_property(ladle, "rotation:z", -1.2, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))],
			[1.84, func():
				p.sfx_file("res://audio/moves/pumpkin-thonk.mp3", 0.8, 1.0)
				p.sfx_file("res://audio/moves/hunter-clank.mp3", 1.1, 0.7)
				p.sfx("softHit")
				Props.sparks(p.world, head_pos() + Vector3(0, 0.1, 0), 18, Color(1.6, 1.5, 1.2), 1.6)
				h.bonk(0.35)
				h.pose_to({"p_lean": -0.25, "p_head": 0.3}, 0.1, 0.5, 0.4)
				var t: Tween = tw(h)
				for i in 5:
					t.tween_property(h, "spin_z", 0.1 * (1.0 if i % 2 == 0 else -1.0) * (1.0 - i * 0.18), 0.12)
				t.tween_property(h, "spin_z", 0.0, 0.12)],
			[2.0, func():
				# she bounces back off him, onto the spot the net is coming down on
				w.hop(0.25, 0.4, w_net)],
			[2.6, func():
				h.pose_to({"p_arm_f": ha(1.5), "p_head": 0.15}, 0.3)
				p.sfx("whoosh")],
			[2.8, func(): net2.drop_on(w_net, 3.2, 0.45)],
			[3.25, func():
				p.sfx_file("land", 0.55, 1.0)
				p.sfx("bigHit")
				p.shake(0.3)
				rope2.visible = true
				ladle.visible = false   # knocked out of her hand under the net
				w.gasp(1.0)
				w.p_tremble = 0.5
				h.pose_to({"p_arm_f": ha(0.6)}, 0.4)],
		], "line_at": 4.2})

	# 30. Close on the net. Wanda kicks and wriggles as he drags both nets out through the
	#     little door. WANDA: "Let go of me, you big tin can!"
	var n1_at := Vector3(1.0, 0.24, -6.9)
	var ev30 := []
	wriggle(0.1, 6.6, ev30, 0.12)
	ev30.append([3.6, func():
		h.pose_to({"p_lean": -0.35, "p_arm_f": ha(0.9)}, 0.2, 0.25, 0.3)
		p.sfx_file("whoosh", 0.7, 0.4)
		drag(net2, [w], net2.global_position.lerp(DOOR_IN, 0.18), 0.45)])
	ev30.append([4.5, func():
		p.recam({"to": {"pos": Vector3(2.1, 1.6, -4.55), "look": door + Vector3(-0.4, -0.5, 0.5), "fov": 40.0},
			"move": 2.6, "ease": "inout"}, "glide"), "fx"])
	ev30.append([4.6, func():
		h.pose_to({"p_lean": -0.35, "p_arm_f": ha(0.9)}, 0.2)
		h.walk_to(DOOR_IN + Vector3(0, 0, -1.2), 1.6, false)
		var toys1 := []
		if not remy_on_pillow:
			toys1.append(roo)
		for i in pile.size():
			toys1.append(_pile_actor(i))
		# round the right of the felt hill by the door (box-local (0.55, -1.62)): straight to
		# the door, the toys and the net went through it
		drag_via(net1, toys1, n1_at + Vector3(0.75, 0, -0.4), DOOR_IN + Vector3(0, 0, -1.3), 2.4, Tween.EASE_IN)
		p.sfx_file("whoosh", 0.55, 0.5)])
	ev30.append([6.1, func():
		h.visible = false
		cape.visible = false
		drag(net2, [w], DOOR_IN + Vector3(0, 0, -1.2), 2.2, Tween.EASE_IN)])
	ev30.append([8.4, func():
		net2.wobble = 0.0
		w.p_tremble = 0.0
		w.visible = false
		net1.visible = false
		net2.visible = false
		rope1.visible = false
		rope2.visible = false])
	S.append({"n": 30, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			gloom_state(5)
			space_door(1.0)
			hunter_look(0.0, 0.8)
			cape.visible = true
			put(w, w_net, Vector3(-0.6, 0.24, -4.45))   # turned to us, so we see her face as she shouts
			ladle.visible = false   # lost under the net in 29
			net2.visible = true
			net2.global_position = w_net
			net2.scale = Vector3.ONE
			# her net is finer and a little see-through for this close shot, so her face reads through
			# the cords while she shouts (tester, Dec 3); the net goes out of the film after this shot
			net2.dome.material_override = _see_through_net()
			net1.visible = true
			net1.global_position = n1_at
			net1.scale = Vector3.ONE
			if not remy_on_pillow:
				put(roo, n1_at + Vector3(0.2, 0, 0.3), Vector3(0.6, 0.24, -4.6))
				roo.p_tremble = 0.5
			var offs := [Vector3(-0.45, 0, -0.2), Vector3(0.4, 0, -0.35), Vector3(-0.2, 0, 0.45)]
			for i in pile.size():
				var a = _pile_actor(i)
				put(a, n1_at + offs[i % 3], Vector3(0.6, 0.24, -4.6))
				a.p_tremble = 0.4
			h.place(DOOR_IN)
			h.face(w_net)
			h.visible = true
			h.p_arm_f = ha(0.9)
			rope1.visible = true
			rope2.visible = true,
		# aimed higher and a touch wider, so Wanda's face and hat sit inside the frame with room above
		# while she shouts, not jammed against the top edge (tester, Dec 3)
		"cam": {"from": {"pos": Vector3(-0.75, 1.88, -4.3), "look": w_net + Vector3(0.1, 1.2, 0), "fov": 46.0},
			"to": {"pos": Vector3(-0.6, 1.8, -4.45), "look": w_net + Vector3(0.08, 1.16, 0), "fov": 44.0},
			"move": 0.6, "ease": "inout"},
		"ev": ev30, "line_at": 1.2, "hold": 1.8, "min_len": 8.8})

	# 31. Wide. The hand pulls back. The rip zips shut into a scar, then it's gone. Through the
	#     open door, far down the Star Bridge, a crack of the Gloom stays open (where he went).
	#     The door slams. The bridge's lights go out one by one. (Distant thunder, then quiet.)
	var ev31 := []
	ev31.append([0.3, func():
		tw(hand).tween_method(hand_reach, 1.0, 0.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw(hand_shadow).tween_property(hand_shadow, "amount", 0.0, 1.0)
		p.sfx_file("res://audio/moves/czernobog-swoop.mp3", 0.6, 0.6)])
	ev31.append([1.7, func():
		hand.visible = false
		hand.steam = 0.0
		var t: Tween = tw(rip)
		t.tween_property(rip, "eyes_open", 0.0, 0.3)
		t.tween_property(rip, "zip", 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(rip, "scar", 1.0, 0.6)
		t.tween_property(rip, "scar", 0.0, 1.2).set_delay(0.3)
		t.tween_callback(func(): rip.open = 0.0)
		p.sfx_file("res://audio/moves/sword-draw.mp3", 0.6, 0.6)
		p.sfx_file("res://audio/moves/glass-pop.mp3", 0.5, 0.5)])
	ev31.append([2.2, func():
		var t: Tween = tw(storm)
		t.tween_property(storm, "grow", 0.0, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw(dress).tween_property(dress, "wind", 0.0, 2.0)])
	ev31.append([4.05, func():
		tw(box).tween_property(box, "door_open", 0.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw(box.pocket).tween_property(box.pocket, "open", 0.0, 0.2).set_delay(0.18)
		tw(door_fx).tween_property(door_fx, "amount", 0.0, 0.2).set_delay(0.12)
		tw(back_glow).tween_callback(func(): back_glow.visible = false).set_delay(0.25)
		p.music_stop(0.9)])
	ev31.append([4.3, func():
		p.sfx("bigHit")
		p.sfx_file("block", 0.55, 0.9)
		p.shake(0.4)])
	for i in 9:
		ev31.append([4.9 + i * 0.3, func():
			lamps.set_lit(i, false)
			p.sfx_file("select", 0.62 - i * 0.015, 0.14)])
	ev31.append([5.5, func(): p.sfx_file("thunder", 0.5, 0.22), "fx"])
	S.append({"n": 31, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			gloom_state(5)
			space_door(1.0)
			gloom_set_far_rip(1.0)
			lamps.all_lit(true),
		"cam": {"from": {"pos": Vector3(3.5, 3.4, 3.4), "look": Vector3(0.8, 3.15, -7.2), "fov": 52.0},
			"to": {"pos": Vector3(3.2, 3.3, 2.6), "look": Vector3(1.4, 2.1, -7.6), "fov": 44.0},
			"move": 7.6, "ease": "inout"},
		"len": 8.4, "tap_after": 5.0, "ev": ev31})

	# 32. Quiet. A slow pan across the dark room to the kid's pillow: Battle Rex, Ragin' Rockfish
	#     and Spooky Tree (and your toy, if it's someone else) lie where they landed in 27. The
	#     kid, still asleep, rolls over and hugs them in tight: the arm comes up out of the quilt,
	#     over them, and round in front of them all, the hand curled round (never the face; the
	#     camera pushes in for the hug, and your toy sits front and centre). The music box comes back. Then, with the camera settled:
	#     NARRATOR: "A few toys stayed safe, tucked in tight with the kid. One of them was you."
	var HUG_AT := 3.1
	S.append({"n": 32, "in": {"kind": "dip", "dur": 1.4, "open": 1.6},
		"setup": func():
			clear_stage()
			after_boom()
			gloom_state(0)
			space_door(0.0)
			lamps.all_lit(false)
			arena.env.ambient_light_energy = 0.32
			arena.sun.light_energy = 0.55
			sleeper.visible = true
			hug_sq = 0.0
			kid_pose(0.0)
			hero_quilt.visible = true   # the fold of quilt round the kid's shoulder
			_quilt_fold()
			kid_light.visible = true
			dress.mb_play = 0.0
			land_state(),
		"music": {"track": MUSICBOX, "fade": 3.5, "vol": 0.5},
		# (from high over the foot of the bed, down the quilt to the pillow: the desk lamp on the
		# nightstand stays out of frame the whole shot; pillow_probe checks every frame)
		"cam": {"from": {"pos": Vector3(-9.6, 4.1, -2.0), "look": Vector3(-10.2, 1.9, -8.4), "fov": 44.0},
			"to": {"pos": HUG_CAM, "look": HUG_LOOK, "fov": HUG_FOV},
			"move": 5.6, "ease": "inout", "drift": Vector3(0.0, 0.0, 0.02)},
		"ev": [
			[HUG_AT, func():
				# the kid stirs and rolls over toward the toys, the arm coming up out of the quilt
				# and over them in a slow arc
				tw(sleeper).tween_method(kid_pose, kid_k, 1.0, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				p.sfx_file("whoosh", 0.45, 0.22)],
			[HUG_AT + 1.15, func():
				# ...and gathers them in tight: they slide in under the arm and sit up, snug
				for i in bed_ids.size():
					var a = _bed(i)
					var to := _tuck_spot(i)
					var y0: float = a.yaw
					var y1: float = y0 + wrapf(float(to.yaw) - y0, -PI, PI)
					var t: Tween = tw(a)
					t.set_parallel(true)
					t.tween_property(a, "at", to.at, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					t.tween_property(a, "yaw", y1, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					t.tween_property(a, "spin_z", to.spin, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					t.tween_property(a, "p_head", -0.1, 1.1)
					t.tween_property(a, "p_arm_out", 0.0, 1.1)
				p.sfx_file("whoosh", 0.6, 0.16)],
			[HUG_AT + 2.2, func():
				# a squeeze: the hug lands (the arm draws in, the toys squish)
				var sq: Tween = tw(kid)
				sq.tween_method(func(v: float) -> void:
					hug_sq = v
					kid_pose(kid_k), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)
				sq.tween_method(func(v: float) -> void:
					hug_sq = v
					kid_pose(kid_k), 1.0, 0.6, 0.6).set_trans(Tween.TRANS_SINE)
				for i in bed_ids.size():
					_bed(i).pose_to({"p_squash": 0.12}, 0.18, 0.25, 0.45)
				p.sfx_file("res://cine/audio/sparkle.mp3", 1.7, 0.14)],
		],
		"line_at": 5.9, "hold": 1.8})

	# 33. Low on the floor by the empty anvils. A tiny glow flickers awake. It's Pip.
	#     PIP: "Ow. Hi! I'm Pip. The last spark off Wanda's anvil."
	var pip_at := Vector3(-1.7, 0.84, -6.05)
	S.append({"n": 33, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			gloom_state(0)
			lamps.all_lit(false)
			pip.place(pip_at)
			pip.glow = 0.0
			pip.awake = false
			pip.worry = 0.0
			pip.float_amt = 0.0
			pip.spin = 0.0
			pip.face(Vector3(-1.1, 0.8, -4.7)),
		"cam": {"from": {"pos": Vector3(-1.0, 0.82, -4.65), "look": pip_at + Vector3(0, 0.3, -0.3), "fov": 40.0},
			"to": {"pos": Vector3(-1.15, 0.78, -4.85), "look": pip_at + Vector3(0, 0.22, -0.2), "fov": 37.0},
			"move": 2.2, "ease": "inout"},
		"ev": [
			[0.9, func():
				var t: Tween = tw(pip)
				for g in [0.45, 0.05, 0.7, 0.15, 1.0]:
					t.tween_property(pip, "glow", g, 0.16)
				p.sfx_file("res://cine/audio/sparkle.mp3", 1.5, 0.35)],
			[1.9, func():
				pip.awake = true
				pip.hop(0.22, 0.45, pip_at + Vector3(0, 0.16, 0))
				tw(pip).tween_property(pip, "float_amt", 1.0, 0.6)
				p.sfx_file("jump", 1.9, 0.3)],
		],
		"ev_line": [[0.75, func(): pip.hop(0.12, 0.3)]],
		"line_at": 3.0})

	# 34. Pip's view of the cracked star, the empty box and the empty TwinForge. Pip spins
	#     around, worried. PIP: "Everyone's gone. Even Wanda! That hunter took her to his Master."
	var pip18 := Vector3(-1.42, 1.0, -5.92)
	var pip18_end := Vector3(-0.85, 1.05, -5.55)
	S.append({"n": 34, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			gloom_state(0)
			lamps.all_lit(false)
			pip.place(pip18)
			pip.glow = 1.0
			pip.awake = true
			pip.float_amt = 1.0
			pip.worry = 0.0
			pip.spin = 0.0
			pip.face(star_pos),
		"cam": {"from": {"pos": Vector3(-1.05, 1.0, -5.0), "look": star_pos + Vector3(0, -0.1, 0), "fov": 48.0},
			"to": {"pos": Vector3(-1.6, 1.25, -4.75), "look": Vector3(0.9, 0.85, -7.3), "fov": 44.0},
			"move": 3.4, "delay": 0.9, "ease": "inout"},
		"ev": [
			[0.3, func():
				tw(pip).tween_property(pip, "worry", 1.0, 0.4)
				tw(pip).tween_property(pip, "spin", TAU * 2.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				p.sfx_file("whoosh", 1.6, 0.25)],
			[1.4, func():
				tw(pip).tween_property(pip, "at", pip18_end, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)],
			[3.6, func():
				pip.spin = 0.0
				pip.face(Vector3(-1.6, 1.25, -4.75))],
		],
		"line_at": 3.6})

	# 35. Pip points up at the cracked Forge Star, then at the spinning doors.
	#     PIP: "And the Forge Star's broken. Its Star Shards flew into every world in the toy
	#     box. Find the Star Shards, fix the Forge Star, and everyone comes home. Before the kid
	#     wakes up!"  (Pip has no arms: Pip points by darting, a little trail behind.)
	var pip35 := Vector3(-0.9, 1.2, -5.3)
	S.append({"n": 35, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			gloom_state(0)
			lamps.all_lit(false)
			pip.place(pip35)
			pip.glow = 0.15   # the bloom ramps in (shot 35's first frame must read)
			pip.awake = true
			pip.float_amt = 1.0
			pip.worry = 0.6
			pip.spin = 0.0
			pip.face(star_pos)
			portals[0].position = D0
			portals[1].position = D1
			portals[2].position = D2,
		# inside the box, just behind its front wall (the dressed wall's rope would fill the frame)
		"cam": {"from": {"pos": Vector3(0.35, 1.35, -4.45), "look": pip35.lerp(star_pos, 0.5), "fov": 50.0},
			"to": {"pos": Vector3(0.45, 1.3, -4.4), "look": pip35.lerp(star_pos, 0.55), "fov": 48.0},
			"move": 3.0, "ease": "inout"},
		"ev": [
			[0.0, func(): tw(pip).tween_property(pip, "glow", 0.85, 0.6).set_trans(Tween.TRANS_SINE)],
			[0.6, func():
				# up at the cracked star
				var t: Tween = tw(pip)
				t.tween_property(pip, "at", star_pos + Vector3(0.6, -0.35, 0.5), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				t.tween_interval(0.5)
				t.tween_property(pip, "at", pip35 + Vector3(0, 0.2, 0), 0.6).set_trans(Tween.TRANS_SINE)
				p.sfx_file("res://cine/audio/sparkle.mp3", 1.3, 0.3)],
		],
		"ev_line": [
			# "...flew into every world in the toy box": the doors, spinning
			[3.6, func():
				p.recam({"from": {"pos": Vector3(0.5, 2.5, 8.2), "look": Vector3(0.4, 0.9, 0.8), "fov": 54.0},
					"to": {"pos": Vector3(0.4, 2.3, 7.6), "look": Vector3(0.4, 0.95, 0.8), "fov": 52.0},
					"move": 5.0, "ease": "inout"}, "dip", 0.35)
				pip.place(Vector3(0.3, 1.7, 5.4))
				pip.face(D1)
				for i in 3:
					portals[i].open = 0.0
					tw(portals[i]).tween_property(portals[i], "open", 1.0, 0.5).set_delay(0.3 + 0.35 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx("pop"), "fx"],
			[4.4, func():
				var t: Tween = tw(pip)
				for d in [D0, D1, D2]:
					t.tween_property(pip, "at", (d as Vector3).lerp(Vector3(0.3, 1.7, 5.4), 0.55), 0.55).set_trans(Tween.TRANS_SINE)
					t.tween_interval(0.35)
				p.sfx_file("whoosh", 1.7, 0.2)],
			# "...and everyone comes home. Before the kid wakes up!": back on Pip, by the anvils
			[9.4, func():
				for i in 3:
					tw(portals[i]).tween_property(portals[i], "open", 0.0, 0.4)
				p.recam({"from": {"pos": Vector3(-0.3, 1.3, -4.4), "look": pip35, "fov": 40.0},
					"to": {"pos": Vector3(-0.4, 1.25, -4.5), "look": pip35, "fov": 38.0},
					"move": 4.0, "ease": "inout"}, "dip", 0.35)
				pip.place(pip35)
				pip.face(Vector3(-0.3, 1.3, -4.4))
				pip.worry = 0.2, "fx"],
			[10.5, func(): pip.hop(0.15, 0.3)],
		],
		"line_at": 1.9, "hold": 1.8})   # floor 15.1 s (script writer, Dec 2)

	# 36. Two-shot. Pip hops onto your toy's shoulder.
	#     PIP: "I'll ask the questions. You do the bopping. Deal?"
	S.append({"n": 36, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			gloom_state(0)
			lamps.all_lit(false)
			sleeper.visible = true
			hero_quilt.visible = true
			tuck_all()
			hero_a.face(Vector3(-6.7, 1.6, -6.9))
			hero_a.spin_z = 0.3
			pip.place(Vector3(-7.2, 3.1, -6.6))
			pip.glow = 1.0
			pip.awake = true
			pip.worry = 0.0
			pip.spin = 0.0
			pip.float_amt = 1.0
			pip.visible = false,
		"cam": {"from": {"pos": Vector3(-6.55, 2.5, -6.55), "look": Vector3(-8.45, 2.0, -7.95), "fov": 35.0},
			"to": {"pos": Vector3(-6.75, 2.4, -6.75), "look": HERO_STAND + Vector3(0, 0.55, 0), "fov": 33.0},
			"move": 2.0, "ease": "inout"},
		"ev": [
			[0.3, func():
				tw(hero_a).tween_property(hero_a, "spin_z", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
				hero_a.hop(0.45, 0.5, HERO_STAND)   # up over the kid's arm (the hug, 32) and out in front
				p.sfx_file("jump", 1.3, 0.3)],
			[0.9, func():
				hero_a.face(Vector3(-6.75, 1.6, -6.75))
				hero_a.pose_to({"p_arm_out": 0.3}, 0.3)],
			[1.1, func():
				pip.visible = true
				pip.face(Vector3(-6.75, 2.4, -6.75))
				var from: Vector3 = pip.at
				var sh: Vector3 = HERO_STAND + Vector3(0, hero_a.height() * 0.9, 0) + hero_a.global_basis * Vector3(0, 0, 0.22)
				var arc := func(k: float) -> void:
					var q := from.lerp(sh, k)
					q.y += 0.6 * sin(k * PI)
					pip.at = q
				tw(pip).tween_method(arc, 0.0, 1.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				p.sfx_file("res://cine/audio/sparkle.mp3", 1.6, 0.3)],
			[1.95, func():
				pip.hop(0.1, 0.22)
				pip.float_amt = 0.25
				p.sfx_file("jump", 2.0, 0.25)
				hero_a.pose_to({"p_look": 0.5, "p_head": 0.15, "p_excite": 0.6}, 0.3, 1.2, 0.5)],
		],
		"line_at": 2.7, "hold": 1.3})

	# 37. Title: "TWINFORGE: The Great Toy Box Mix-Up", over the sleeping room, the music box
	#     swelling. A slow crane up, then a gentle fade.
	S.append({"n": 37, "in": DIP,
		"setup": func():
			clear_stage()
			after_boom()
			gloom_state(0)
			lamps.all_lit(false)
			sleeper.visible = true
			hero_quilt.visible = true
			tuck_all(false)
			put(hero_a, HERO_STAND, Vector3(-6.75, 1.6, -6.75)),
		"cam": {"from": {"pos": Vector3(3.0, 5.2, 8.6), "look": Vector3(-2.6, 1.6, -6.6), "fov": 44.0},
			"to": {"pos": Vector3(2.4, 6.6, 9.8), "look": Vector3(-2.6, 2.4, -6.6), "fov": 44.0},
			"move": 7.6, "ease": "inout"},
		"ev": [
			[0.6, func():
				p.music_level(0.85, 2.0)
				title_card()
				p.sfx("star", 1.0)
				p.sfx_file("res://cine/audio/sparkle.mp3", 0.9, 0.6)],
			[6.0, func():
				p.music_stop(1.8)
				p.fade_to(1.0, 1.5)],
		], "len": 7.6, "tap_after": 2.5})

	S.sort_custom(func(a, b): return int(a.n) < int(b.n))
	return S
