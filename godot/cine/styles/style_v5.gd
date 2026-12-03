## Style A for the locked v5 Prologue (Dec 2 2026, cine/data/prologue_v5.json): 37 shots,
## Czernobog shown in the opener, his world is "the Gloom". The same storybook film look as
## style_a.gd (letterbox, moonlight, slow camera, real silence for the villains), which it builds
## on: the bedroom set, the cast, the props and the helpers all come from there.
##
## Built so far: Act 0 in the Gloom, shots 1 to 3 (cine/sets/gloom.gd builds the world and holds
## those shots), and the Hunter from deep space, shots 10 to 16.
##   10  tilt up past the toys to the little door; its round window shows the Star Bridge's
##       lamps climbing into the stars
##   11  HARD CUT to deep space (the script's own cut); the music box stops mid-note; his battered
##       steel ship drifts out of the dark, one light blinking
##   12  in his cockpit, backlit, visor glowing; the radio's purple light flickers: "Bring me...
##       the star." (Czernobog, filtered like a radio)
##   13  close on his visor, the toy box's tiny gold glow reflected in it: "And then I get my
##       ride home."
##   14  outside: the ship tips forward and dives at the gold glow, then lands with a clank on
##       the pad at the far end of the Star Bridge; the bridge lamps flicker
##   15  back in the toy box over the toys' shoulders: every toy freezes, the lights stutter and
##       go cold, frost creeps over the door from its handles, a creak
##   16  low angle: the door bursts open on a gust of cold starry air, the Hunter steps through,
##       cape snapping, boots clanking; the toys scatter: "Sorry, little toys. Orders are orders."
## Grown-up runs: as the Hunter (payne) 11 to 14 are skipped and the door frosts purple for the
## glossy-dark Shadow Hunter; as Czernobog the opener 1 to 3 is skipped (prologue_v5.json skips).
extends "res://cine/styles/style_a.gd"

const Space := preload("res://cine/cine_space.gd")
const Gloom := preload("res://cine/sets/gloom.gd")   # the Gloom, Czernobog's world (shots 1-3, 19)
const V5_VOICE := "res://cine/voice/v5/p%02d.mp3"
const V5_SPOKEN := [2, 3, 4, 7, 12, 13, 16, 23, 28, 29, 30, 32, 33, 34, 35, 36]
const MUSICBOX := "res://cine/audio/musicbox.mp3"

var SPACE := Vector3(0, 0, 600)              # the deep-space stage (the landing pad), far off the room
var CK := Vector3(-120, 40, 540)             # the cockpit set, inside the same sky
var gloom        # Gloom.GloomSet (shots 1 to 3, and the view through the rip)
var space        # Space.SpaceSet
var cockpit      # Space.Cockpit
var cape         # Space.Cape
var frost: Array = []                        # Space.DoorFrost on each door leaf
var head_att: BoneAttachment3D               # the rigged Hunter's head bone (cape, eyes, camera)
var porthole_m: ShaderMaterial               # the door's round window onto deep space
var glint: Node3D                            # the gold glow reflected in his visor (shot 13)
var gust: CPUParticles3D                     # cold starry air blowing in through the door
var _fog := false
var HUNTER_IN := Vector3(2.4, 0.24, -8.8)    # behind the shut door, out on the bridge
var HUNTER_STOP := Vector3(2.4, 0.24, -7.15) # where he stops inside the box
var SHIP_A := Vector3(-9.0, 10.0, -52.0)     # shot 11: the ship drifts in from here (space-local)
var SHIP_B := Vector3(-2.5, 6.5, -27.0)      # ... to here
var PAD_SIT := Vector3(0, 1.37, 0)           # the ship on its legs on the pad

# ------------------------------------------------------------------ build

func build(player) -> void:
	eye_col = Color(1.0, 0.3, 0.22) if hero != "payne" else Color(0.8, 0.45, 1.0)   # his red visor; purple for the Shadow Hunter
	await super(player)
	if not is_instance_valid(p):
		return
	_fog = arena.env.fog_enabled
	space = Space.SpaceSet.new()
	p.world.add_child(space)
	space.global_position = SPACE
	space.build()
	space.visible = false
	cockpit = Space.Cockpit.new()
	p.world.add_child(cockpit)
	cockpit.global_position = CK
	cockpit.build()
	cockpit.visible = false
	gloom = Gloom.make(p.world)
	var h = p.actor("payne")
	var H: float = h.height()
	cockpit.scale = Vector3.ONE * (0.6 * H / 1.32)
	cape = Space.Cape.new()
	p.world.add_child(cape)
	cape.build(0.62, 0.95, Color(0.12, 0.17, 0.38) if hero != "payne" else Color(0.06, 0.04, 0.1))
	if h.f != null and "P" in h.f and h.f.P.has("head"):
		cape.follow(h.f.P.head, H)
	else:
		# the rigged Galactic Hunter: hang the cape and his eye glow on the rig's head bone, so
		# they ride the walk (the rig's travel moves the model, not the actor node)
		head_att = _head_bone(h)
		if head_att:
			cape.follow(head_att, H)
			cape.fwd_from = h
			cape.drop = 0.06
			cape.back_off = 0.24
			if eyes == null:
				eyes = _bone_eyes(head_att, H)
	cape.visible = false
	_door_bits()
	# his visor's reflection of the toy box's gold glow, beside the eyes
	if eyes:
		var k := float(eyes.get_meta("k", 1.0))
		# sit the eye glows just proud of the visor glass, so the helmet never hides them
		if head_att == null:
			for g in eyes.get_children():
				(g as Node3D).position.x += 0.06 * k
		var gx := 0.1 if head_att == null else 0.015
		var gy := 0.035 if head_att == null else 0.0   # on the lens itself
		glint = Node3D.new()
		eyes.get_parent().add_child(glint)
		glint.position = eyes.position
		Props.halo(glint, Vector3(gx, gy, 0.055) * k, (0.07 if head_att == null else 0.042) * k, Color(1.0, 0.8, 0.4), 1.2 if head_att == null else 0.95, 1.0)
		Props.halo(glint, Vector3(gx, gy, 0.055) * k, 0.016 * k, Color(1.0, 0.95, 0.8), 2.4, 0.0)
		glint.visible = false
	if hero == "payne":
		space.ship.dark = 1.0

## the round window on the door, the frost on its leaves, the gust that blows in
func _door_bits() -> void:
	var dw := 1.5
	var wy := 2.02
	var wr := 0.33
	porthole_m = Worlds.world_mat(0)
	porthole_m.set_shader_parameter("bridge", 0.0)
	porthole_m.set_shader_parameter("arc", 1.0)
	porthole_m.set_shader_parameter("arc_from", Vector2(0.1, -0.09))
	porthole_m.set_shader_parameter("arc_size", Vector2(0.1, 0.1))
	var gold := Props.shiny(Color("#E0A848"), 0.85, 0.28)
	var fcol := Color(0.6, 0.85, 1.0) if hero != "payne" else Color(0.75, 0.4, 1.0)
	for sx in [-1.0, 1.0]:
		var leaf: Node3D = box.door_l if sx < 0.0 else box.door_r
		var seam := Vector3(-sx * dw * 0.5, wy, 0.046)
		# a half disc of glass onto deep space, and its gold rim
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 16
		for i in n:
			var a0 := -PI * 0.5 + PI * float(i) / n
			var a1 := -PI * 0.5 + PI * float(i + 1) / n
			var v0 := Vector3(sx * cos(a0) * wr, sin(a0) * wr, 0)
			var v1 := Vector3(sx * cos(a1) * wr, sin(a1) * wr, 0)
			for v in ([Vector3.ZERO, v1, v0] if sx > 0.0 else [Vector3.ZERO, v0, v1]):
				st.set_uv(Vector2(v.x, v.y))
				st.add_vertex(seam + v)
		st.generate_normals()
		var win := MeshInstance3D.new()
		win.mesh = st.commit()
		win.material_override = porthole_m
		win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leaf.add_child(win)
		var rim_pts: Array = []
		for i in n + 1:
			var a := -PI * 0.5 + PI * float(i) / n
			rim_pts.append(seam + Vector3(sx * cos(a) * (wr + 0.025), sin(a) * (wr + 0.025), 0.01))
		var rim := MeshInstance3D.new()
		rim.mesh = Space.tube(rim_pts, 0.035, 8)
		rim.material_override = gold
		leaf.add_child(rim)
		# carpentry on the leaf: a raised, bevelled panel under the window and a small one above
		# it, gold hinge straps on the outer edge, a gold astragal down the seam
		var panel_m := Props.shiny(Color("#463A66"), 0.15, 0.55)
		var cx: float = -sx * dw * 0.25
		for pr in [[0.3, 1.55], [2.46, 2.66]]:
			var y0: float = pr[0]
			var y1: float = pr[1]
			var hw: float = dw * 0.25 - 0.1
			var poly := PackedVector2Array([Vector2(-hw, -(y1 - y0) * 0.5), Vector2(hw, -(y1 - y0) * 0.5), Vector2(hw, (y1 - y0) * 0.5), Vector2(-hw, (y1 - y0) * 0.5)])
			var pm := MeshInstance3D.new()
			pm.mesh = Space.slab(poly, 0.035, 0.03)
			pm.material_override = panel_m
			pm.rotation.x = PI * 0.5
			pm.position = Vector3(cx, (y0 + y1) * 0.5, 0.05)
			leaf.add_child(pm)
		for hy in [0.45, 1.4, 2.35]:
			var strap := PackedVector2Array([Vector2(0.0, -0.045), Vector2(0.26, -0.03), Vector2(0.3, 0.0), Vector2(0.26, 0.03), Vector2(0.0, 0.045)])
			if sx > 0.0:
				var f := PackedVector2Array()
				for v in strap:
					f.append(Vector2(-v.x, v.y))
				strap = f
			var hm := MeshInstance3D.new()
			hm.mesh = Space.slab(strap, 0.02, 0.008)
			hm.material_override = gold
			hm.rotation = Vector3(PI * 0.5, 0, 0)
			hm.position = Vector3(0.02 * -sx, hy, 0.052)
			leaf.add_child(hm)
		var seam_pts := [Vector3(-sx * dw * 0.5 + sx * 0.012, 0.04, 0.05), Vector3(-sx * dw * 0.5 + sx * 0.012, 2.71, 0.05)]
		var astr := MeshInstance3D.new()
		astr.mesh = Space.tube(seam_pts, 0.014, 6)
		astr.material_override = gold
		leaf.add_child(astr)
		# frost growing out from this leaf's handle
		var fr = Space.DoorFrost.new()
		leaf.add_child(fr)
		fr.position = Vector3(-sx * dw * 0.25, 2.75 * 0.5, 0.095)   # in front of the raised panels
		var hx: float = -sx * (dw * 0.5 - 0.15) - (-sx * dw * 0.25)
		fr.build(dw * 0.5 - 0.02, 2.71, Vector2(0.5 + hx / (dw * 0.5 - 0.02), 0.55), fcol)
		frost.append(fr)
	gust = Worlds.motes(p.world, 90, Vector3(0.6, 1.1, 0.1), Vector3(0, 0.15, 3.2), Color(0.75, 0.9, 1.0, 0.9), 0.05, 1.6)
	gust.global_position = DOOR_FLOOR + Vector3(0, 1.3, -0.2)
	gust.emitting = false
	gust.visible = false

func style_light() -> void:
	super()
	var vf := {}
	for n in V5_SPOKEN:
		vf[n] = V5_VOICE % n
	p.voice_files = vf

# ------------------------------------------------------------------ v5 helpers

## the Hunter's backlit look also darkens his cape
func hunter_look(dark: float, glow: float) -> void:
	super(dark, glow)
	if cape and cape.mat:
		cape.mat.set_shader_parameter("shade", dark)

## deep space on (the bedroom's lights off, its fog off) or back to the room
func space_on(on: bool) -> void:
	space.visible = on
	arena.sun.visible = not on
	if arena.fill:
		arena.fill.visible = not on
	arena.env.fog_enabled = _fog and not on
	if on:
		arena.env.ambient_light_color = Color(0.22, 0.28, 0.5)
		arena.env.ambient_light_energy = 0.32
		arena.env.tonemap_exposure = 1.0
	if not on:
		cockpit.visible = false

func frost_set(v: float) -> void:
	for fr in frost:
		fr.amount = v

func sp(v: Vector3) -> Vector3:
	return SPACE + v

## the ship's nose (its -Z) pointed along `dir`, banked by `roll`, pitched down by `pitch`
func ship_aim(dir: Vector3, roll := 0.0, pitch := 0.0) -> void:
	var b := Basis.looking_at(dir.normalized(), Vector3.UP)
	b = b * Basis(Vector3(1, 0, 0), -pitch) * Basis(Vector3(0, 0, 1), roll)
	space.ship.global_basis = b

func head_pos() -> Vector3:
	var h = p.actor("payne")
	if h.f != null and "P" in h.f and h.f.P.has("head"):
		return h.f.P.head.global_position
	if head_att and is_instance_valid(head_att):
		return head_att.global_position + Vector3(0, h.height() * 0.08, 0)   # mid-helmet, above the neck bone
	return h.global_position + Vector3(0, h.height() * 0.85, 0)

## a BoneAttachment3D on a rigged toy's "head" bone (null if it has none)
func _head_bone(a) -> BoneAttachment3D:
	for s in a.find_children("*", "Skeleton3D", true, false):
		var sk := s as Skeleton3D
		var bi := sk.find_bone("head")
		if bi >= 0:
			var att := BoneAttachment3D.new()
			att.bone_name = "head"
			sk.add_child(att)
			return att
	return null

## eye glows just proud of the Hunter's visor on the rig's head bone, in the same form as
## Worlds.eye_glow (so eye_glow_set and _hunter_look_tween drive them)
func _bone_eyes(att: BoneAttachment3D, toy_h: float) -> Node3D:
	var holder := Node3D.new()
	holder.name = "EyeGlow"
	att.add_child(holder)
	var k := 1.0 / maxf(0.00001, att.global_basis.get_scale().x)
	holder.position = Vector3(0.11, 0.09, 0.0) * toy_h * k
	holder.set_meta("k", k)
	var sizes := [0.07, 0.07, 0.2]
	var offs := [Vector3(0, 0, 0.045), Vector3(0, 0, -0.045), Vector3.ZERO]
	for i in 3:
		var g = Props.halo(holder, offs[i] * k, sizes[i] * k, eye_col, 0.0, 1.0 if i == 2 else 0.0)
		g.set_meta("e", 2.6 if i < 2 else 0.9)
	Worlds.eye_glow_set(holder, 0.0)
	return holder

## the toys on the rug: still giggling over board night
func giggle_state() -> void:
	party_state()
	game.die.position = die_land   # Rex has thrown it (shot 8)
	game.die.rotation = Vector3(0, 0.6, 0)
	p.actor("rockfish").p_dizzy = 0.0
	var nt = p.actor("forged")
	if nt:
		nt.visible = false
	for id in ["rex", "rockfish", "crookhook", "roo"]:
		var a = p.actor(id)
		a.face(MAT + Vector3(0, 0, 0.6))

## Previews that start mid-way: put the story where v5 shot n expects it.
func jump_state(n: int) -> void:
	reset_all()
	space_on(false)
	frost_set(0.0)
	cape.visible = false
	if n >= 7:
		wanda_home()
	if n >= 8:
		giggle_state()
	if n >= 5 and n <= 10:
		p.music(MUSICBOX, 0.5, 0.9)
	if n >= 15:
		for id in SPOTS:
			if id != "witch":
				p.actor(id).turn_toward(DOOR_FLOOR, 0.01)

func reset_all() -> void:
	super()
	Gloom.world_on(self, false)
	if space:
		space_on(false)
		frost_set(0.0)
		cape.visible = false
		if glint:
			glint.visible = false
		gust.emitting = false
		gust.visible = false
		porthole_m.set_shader_parameter("arc_lit", 1.0)

# ------------------------------------------------------------------ the shots

func shots(_pl) -> Array:
	var S := Gloom.shots(self)   # 1-3: Act 0 in the Gloom
	var h = p.actor("payne")
	var ship = space.ship
	var home: Vector3 = space.home_point()
	var H: float = h.height()
	var door_win := DOOR_FLOOR + Vector3(0, 2.0, -0.25)

	# 10. Tilt up past the toys to the little door at the back of the box. Through its round
	#     window, the Star Bridge's lights arc up into a sky full of stars. (Music settles.)
	S.append({"n": 10, "in": DIP,
		"setup": func():
			kill_tweens()
			giggle_state()
			warm_state()
			space_on(false)
			space_door(0.0)
			frost_set(0.0)
			hunter_look(0.0, 0.0)
			h.visible = false
			cape.visible = false
			# Remy back on her feet: no tilt or dizzy lean carried over from her flop in 9
			var roo = p.actor("roo")
			for k in ["spin_x", "spin_z", "p_lean", "p_dizzy"]:
				roo.set(k, 0.0)
			roo.rotation = Vector3(0.0, roo.yaw, 0.0)
			p.actor("rex").laugh(2.4)
			p.actor("crookhook").laugh(1.8),
		"cam": {"from": {"pos": Vector3(-1.2, 0.62, 2.6), "look": Vector3(-0.4, 0.75, -1.2), "fov": 44.0},
			"to": {"pos": Vector3(0.9, 2.35, 0.2), "look": door_win, "fov": 22.0},
			"move": 5.2, "delay": 0.5, "ease": "inout"},
		"ev": [
			[1.2, func(): p.actor("roo").hop(0.25, 0.35)],
			[3.2, func(): p.music_level(0.7, 2.0)],
		], "len": 8.2, "tap_after": 3.2})

	# 11. HARD CUT to deep space. The music box stops mid-note. Cold blue-black, a nebula; a
	#     battered steel ship drifts out of the dark, one light blinking. (Engine hum, radio
	#     crackle.)
	S.append({"n": 11, "in": {"kind": "cut"},
		"setup": func():
			kill_tweens()
			p.music_stop(0.03)
			space_on(true)
			cockpit.visible = false
			ship.visible = true
			ship.thrust = 0.55
			ship.gear = 0.0
			ship.global_position = sp(SHIP_A)
			ship_aim(home - sp(SHIP_A), 0.18, 0.0)
			space.key.light_energy = 0.15
			space.rim.light_energy = 0.9
			var t: Tween = tw(ship)
			t.tween_property(ship, "global_position", sp(SHIP_B), 8.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t.parallel().tween_method(func(r: float): ship_aim(home - ship.global_position, r, 0.0), 0.18, -0.06, 8.0).set_trans(Tween.TRANS_SINE)
			# out of the dark: the starlight finds the hull as it comes round
			tw(space.key).tween_property(space.key, "light_energy", 1.25, 4.5).set_delay(0.8).set_trans(Tween.TRANS_SINE),
		"cam": {"from": {"pos": sp(Vector3(7.5, 8.2, -24.0)), "look": func(): return ship.global_position, "fov": 34.0},
			"to": {"pos": sp(Vector3(6.6, 7.6, -21.5)), "look": func(): return ship.global_position + Vector3(0.8, 0, 0), "fov": 30.0},
			"move": 7.5, "ease": "inout"},
		"ev": [
			[0.15, func():
				p.sfx_file("res://audio/moves/stone-rumble.mp3", 0.32, 0.55)
				p.sfx_file("charge", 0.3, 0.45)],
			[2.4, func(): p.sfx_file("res://audio/moves/shield-zap.mp3", 1.7, 0.18), "fx"],
			[3.6, func(): p.sfx_file("charge", 0.28, 0.4), "fx"],
			[5.1, func(): p.sfx_file("res://audio/moves/shield-zap.mp3", 1.9, 0.14), "fx"],
		], "len": 8.0, "tap_after": 3.6})

	# 12. Inside the cockpit: the Hunter in silhouette, visor glowing. The radio's purple light
	#     flickers. CZERNOBOG (filtered): "Bring me... the star."
	S.append({"n": 12, "in": {"kind": "dip", "dur": 0.6},
		"setup": func():
			kill_tweens()
			space_on(true)
			ship.visible = false
			cockpit.visible = true
			cockpit.radio = 0.0
			cockpit.flicker = false
			h.place(CK + Vector3(0, 0, 0.02), 0.0)
			h.face(CK + Vector3(0, 0, -6))
			h.visible = true
			cape.visible = false
			h.p_arm_f = 0.15
			hunter_look(0.62, 1.15)
			space.key.light_energy = 1.0,
		"cam": {"from": {"pos": func(): return CK + Vector3(0.3, 1.52, -1.6) * (H / 2.0), "look": func(): return head_pos() + Vector3(0, -0.24, 0), "fov": 44.0},
			"to": {"pos": func(): return CK + Vector3(0.24, 1.55, -1.42) * (H / 2.0), "look": func(): return head_pos() + Vector3(0, -0.2, 0), "fov": 40.0},
			"move": 6.0, "ease": "inout"},
		"ev": [
			[0.7, func():
				cockpit.flicker = true
				p.sfx_file("res://audio/moves/shield-zap.mp3", 1.5, 0.3)],
			[1.0, func(): h.pose_to({"p_look": 0.35, "p_head": 0.08}, 0.5)],
		],
		"ev_line": [
			[0.0, func(): Worlds.eye_glow_set(eyes, 1.35)],
		], "line_at": 2.1, "hold": 1.8})

	# 13. Close on his visor, the tiny gold glow of the toy box reflected in it.
	#     HUNTER: "And then I get my ride home."
	S.append({"n": 13, "in": {"kind": "dip", "dur": 0.45},
		"setup": func():
			kill_tweens()
			space_on(true)
			ship.visible = false
			cockpit.visible = true
			cockpit.flicker = false
			cockpit.radio = 0.25
			h.place(CK + Vector3(0, 0, 0.02), 0.0)
			h.face(CK + Vector3(0, 0, -6))
			h.visible = true
			h.p_look = 0.0
			hunter_look(0.5, 0.55)
			if glint:
				glint.visible = true,
		"cam": {"from": {"pos": func(): return head_pos() + Vector3(0.16, 0.02, -0.62) * (H / 2.0), "look": func(): return head_pos() + Vector3(0, 0.0, -0.05), "fov": 30.0},
			"to": {"pos": func(): return head_pos() + Vector3(0.12, 0.01, -0.5) * (H / 2.0), "look": func(): return head_pos() + Vector3(0, 0.0, -0.05), "fov": 26.0},
			"move": 4.5, "ease": "inout"},
		"ev_line": [
			[0.9, func(): _hunter_look_tween(0.5, 0.85, 0.5)],
		], "line_at": 1.6, "hold": 1.2})

	# 14. Outside the ship: it tips forward and dives at the tiny gold glow, then lands with a
	#     clank at the far end of the Star Bridge. The bridge lights flicker.
	var dive := [sp(SHIP_B), sp(Vector3(-2.0, 4.5, -18.0)), sp(Vector3(-0.8, 3.5, -10.0))]
	S.append({"n": 14, "in": DIP,
		"setup": func():
			kill_tweens()
			space_on(true)
			cockpit.visible = false
			h.visible = false
			if glint:
				glint.visible = false
			ship.visible = true
			ship.thrust = 0.9
			ship.gear = 0.0
			ship.global_position = sp(SHIP_B)
			ship_aim(home - sp(SHIP_B), -0.06, 0.0)
			space.key.light_energy = 1.25,
		"cam": {"from": {"pos": sp(SHIP_B + Vector3(-1.8, 2.2, -7.0)), "look": func(): return ship.global_position + Vector3(0, 0.3, 0), "fov": 40.0},
			"to": {"pos": sp(SHIP_B + Vector3(-1.6, 2.6, -6.2)), "look": func(): return ship.global_position, "fov": 44.0},
			"move": 3.4, "ease": "inout"},
		"ev": [
			# a) it tips forward ...
			[0.5, func():
				tw(ship).tween_method(func(k: float): ship_aim(home - ship.global_position, -0.06, 0.42 * k), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx_file("res://audio/moves/servo-step.mp3", 0.6, 0.6)],
			# ... and dives, full burn
			[1.15, func():
				tw(ship).tween_property(ship, "thrust", 2.6, 0.3)
				p.sfx_file("res://audio/moves/gravity-vwoom.mp3", 0.7, 0.9)
				p.sfx("whooshBig")
				var fly := func(k: float):
					var a: Vector3 = dive[0].lerp(dive[1], k)
					var b: Vector3 = dive[1].lerp(dive[2], k)
					ship.global_position = a.lerp(b, k)
					ship_aim(home - ship.global_position, -0.06 - 0.25 * k, 0.42)
				tw(ship).tween_method(fly, 0.0, 1.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				p.shake(0.25)],
			# b) on the pad at the far end of the bridge: it comes down out of the stars ...
			[3.7, func():
				# the camera's eye follows the ship partway down, so it stays in frame as it drops in
				var pad_look := func(y: float) -> Vector3: return sp(Vector3(0, y, 0)).lerp(ship.global_position, 0.4)
				p.recam({"from": {"pos": sp(Vector3(5.4, 1.45, 7.2)), "look": pad_look.bind(1.3), "fov": 44.0},
					"to": {"pos": sp(Vector3(4.8, 1.25, 6.3)), "look": pad_look.bind(0.6), "fov": 40.0},
					"move": 5.0, "ease": "inout"}, "dip", 0.3), "fx"],
			[4.0, func():
				ship.global_position = sp(Vector3(-1.6, 8.0, -9.0))
				ship_aim(Vector3(0.1, -0.5, 1.0), 0.2, 0.0)
				ship.thrust = 1.8
				var t: Tween = tw(ship)
				t.tween_property(ship, "global_position", sp(PAD_SIT + Vector3(0, 1.3, 0)), 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				t.parallel().tween_method(func(k: float): ship_aim(Vector3(0.1 * (1.0 - k), -0.5 * (1.0 - k), 1.0), 0.2 * (1.0 - k), 0.0), 0.0, 1.0, 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				p.sfx_file("res://audio/moves/plasma-sweep.mp3", 0.55, 0.7)],
			# ... flares, legs down ...
			[5.3, func():
				tw(ship).tween_property(ship, "gear", 1.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				p.sfx_file("res://audio/moves/servo-step.mp3", 0.8, 0.7)],
			[6.0, func():
				var t: Tween = tw(ship)
				t.tween_property(ship, "global_position", sp(PAD_SIT), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)],
			# ... CLANK. The bridge lamps stutter.
			[6.45, func():
				p.sfx_file("res://audio/moves/hunter-clank.mp3", 0.7, 1.0)
				p.sfx_file("land", 0.55, 0.9)
				p.shake(0.45)
				Props.sparks(p.world, sp(Vector3(0, 0.1, 0)), 36, Color(0.6, 0.85, 1.3), 2.0)
				tw(ship).tween_property(ship, "thrust", 0.0, 0.8)
				space.flicker(2.2)],
		], "len": 9.4, "tap_after": 6.6})

	# 15. Back in the toy box, over the toys' shoulders to the little door. Every toy freezes.
	#     The door's handle frosts over with cold blue light. (Silence, then a creak.)
	S.append({"n": 15, "in": DIP,
		"setup": func():
			kill_tweens()
			space_on(false)
			giggle_state()
			warm_state()
			space_door(0.0)
			frost_set(0.0)
			hunter_look(0.0, 0.0)
			h.visible = false
			cape.visible = false
			porthole_m.set_shader_parameter("arc_lit", 1.0)
			# over the toys' shoulders: Rex and Remy at the foot of the box in the bottom corners,
			# heads and shoulders only, the door clear between them over the front wall
			p.actor("rex").place(Vector3(1.0, 0, -3.3))
			# 0.25 m left of the bedroom's litter sock at (3.67, -3.32): at 3.55 her idle pose dipped
			# 7 cm into its toe (off frame, but remy_ground_probe catches it)
			p.actor("roo").place(Vector3(3.3, 0, -3.25))
			p.actor("crookhook").place(Vector3(0.2, 0, -3.0))
			p.actor("rockfish").place(Vector3(4.4, 0, -2.9))
			for id in ["rex", "roo", "crookhook", "rockfish"]:
				p.actor(id).face(DOOR_FLOOR)
				# face() only sets yaw; place again so the cut's first frame draws (and grounds) the
				# new turn, not the last shot's (that carried-over turn sank Remy at t 0 in remy_ground_probe)
				p.actor(id).place(p.actor(id).at),
		"cam": {"from": {"pos": Vector3(1.85, 2.45, 2.6), "look": DOOR_FLOOR + Vector3(0, 1.1, 0), "fov": 30.0},
			"to": {"pos": Vector3(2.15, 1.8, 0.6), "look": DOOR_FLOOR + Vector3(0, 1.25, 0), "fov": 23.0},
			"move": 6.4, "ease": "inout"},
		"ev": [
			[0.9, func():
				freeze_turn(["crookhook", "rockfish", "rex", "roo"], 0.3)
				for id in ["rex", "rockfish", "crookhook", "roo"]:
					p.actor(id).laughing = 0.0],
			[2.3, func():
				flicker(1.6, 0.55)
				p.sfx_file("res://audio/moves/shield-zap.mp3", 0.5, 0.35)],
			[3.0, func():
				cool_down(2.6)
				tw(box).tween_method(func(v: float): porthole_m.set_shader_parameter("arc_lit", v), 1.0, 0.25, 2.0)
				tw(p).tween_method(frost_set, 0.0, 1.0, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				p.sfx_file("res://audio/moves/plasma-sweep.mp3", 0.4, 0.35)],
			[3.5, func():
				for id in ["rex", "rockfish", "crookhook", "roo"]:
					p.actor(id).p_tremble = 0.18],
			[6.3, func(): p.sfx_file("res://audio/moves/tree-creak.mp3", 0.75, 0.9)],
		], "len": 8.4, "tap_after": 6.4})

	# 16. Low angle, slow tilt up. The door bursts open on a gust of cold, starry air. The
	#     Galactic Hunter steps through, cape snapping, boots clanking. Toys scatter.
	#     HUNTER: "Sorry, little toys. Orders are orders."
	S.append({"n": 16, "in": DIP,
		"setup": func():
			kill_tweens()
			space_on(false)
			cool_state()
			space_door(0.0)
			frost_set(1.0)
			h.place(HUNTER_IN, 0.0)
			h.face(HUNTER_STOP + Vector3(0, 0, 2))
			h.visible = true
			h.p_look = 0.0
			h.p_arm_f = 0.2
			cape.visible = true
			cape.gust = 0.3
			hunter_look(0.95, 1.3)
			for id in SPOTS:
				if id != "witch":
					p.actor(id).turn_toward(DOOR_FLOOR, 0.01)
					p.actor(id).p_tremble = 0.15,
		"cam": {"from": {"pos": Vector3(1.85, 0.42, -5.3), "look": DOOR_FLOOR + Vector3(0, 0.9, -0.3), "fov": 46.0},
			"to": {"pos": Vector3(1.8, 0.4, -5.5), "look": DOOR_FLOOR + Vector3(0, 1.95, 0.5), "fov": 42.0},
			"move": 3.6, "delay": 0.8, "ease": "inout"},
		"ev": [
			# the door bursts open
			[0.55, func():
				var t: Tween = tw(box)
				t.tween_method(space_door, 0.0, 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw(p).tween_method(frost_set, 1.0, 0.0, 0.5)
				gust.visible = true
				gust.emitting = true
				cape.gust = 1.0
				tw(cape).tween_property(cape, "gust", 0.45, 2.6).set_delay(0.4)
				p.sfx("whooshBig")
				p.sfx_file("thunder", 0.7, 0.55)
				p.sfx_file("boom", 0.6, 0.5)
				p.shake(0.55)
				p.flash(0.18, 0.4, Color(0.65, 0.88, 1.0))],
			[1.3, func():
				var stepper := func(i: int):
					footfall(0.8 + 0.1 * i)
					p.sfx_file("res://audio/moves/hunter-clank.mp3", 0.85, 0.5)
				h.stride(HUNTER_STOP, 3, 0.62, stepper)
				_hunter_look_tween(0.3, 1.25, 2.0)],
			[3.0, func(): gust.emitting = false, "fx"],
			# the toys scatter: over his shoulder, down on them
			[3.4, func():
				p.recam({"from": {"pos": HUNTER_STOP + Vector3(0.45, 2.75, 0.55), "look": Vector3(-0.2, 0.42, -0.9), "fov": 40.0},
					"to": {"pos": HUNTER_STOP + Vector3(0.4, 2.7, 0.75), "look": Vector3(-0.15, 0.4, -0.8), "fov": 37.0},
					"move": 1.8, "ease": "inout"}, "dip", 0.25), "fx"],
			[3.5, func():
				# the toys scatter, each its own way: Rockfish dives behind the die, Rex bolts
				# for the board's far side, Crookhook scrambles behind the coin pile, the pile
				# toys run for the rug's edge. Remy alone stands his ground.
				var fish = p.actor("rockfish")
				fish.hop(0.35, 0.42, DIE_HIDE + Vector3(0.35, 0, -0.7))
				p.sfx_file("res://audio/moves/rockfish-gulp.mp3", 1.0, 0.7)
				var rx = p.actor("rex")
				rx.turn_toward(SPOTS.rex + Vector3(-1.4, 0, 1.6), 0.15)
				rx.walk_to(SPOTS.rex + Vector3(-1.2, 0, 1.5), 0.75, false)
				rx.pose_to({"p_lean": 0.35, "p_arm_f": 1.1, "p_arm_b": 1.1, "p_jaw": 0.6}, 0.15, 0.7, 0.3)
				var ckk = p.actor("crookhook")
				# round the coin pile's right side, then in behind it (straight there, he ran
				# through the coins)
				var ck_wp: Vector3 = game.position + Vector3(-0.3, 0, 1.7)
				var ck_to: Vector3 = game.position + Vector3(-1.05, 0, 1.85)
				ckk.turn_toward(ck_wp, 0.15)
				var tc: Tween = tw(ckk)
				tc.tween_property(ckk, "at", ck_wp, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				tc.tween_callback(func(): ckk.turn_toward(ck_to, 0.12))
				tc.tween_property(ckk, "at", ck_to, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				ckk.pose_to({"p_lean": 0.4, "p_arm_out": 1.0, "p_jaw": 0.6}, 0.15, 0.8, 0.3)
				p.sfx_file("res://audio/moves/crookhook-oof.mp3", 1.3, 0.4)
				for i in pile.size():
					var a = _pile_actor(i)
					if a and a.visible:
						var away: Vector3 = a.at + (a.at - HUNTER_STOP).normalized() * 1.1
						away.y = 0.0
						a.turn_toward(away, 0.12)
						a.walk_to(away, 0.7, false)
						a.pose_to({"p_lean": 0.35, "p_arm_out": 1.0, "p_jaw": 0.7}, 0.15, 0.7, 0.3)
				p.sfx("ooh")],
			[4.0, func():
				var fish = p.actor("rockfish")
				fish.hop(0.25, 0.36, DIE_HIDE)
				fish.face(HUNTER_STOP)
				fish.pose_to({"p_squash": -0.14, "p_lean": -0.2, "p_head": -0.25}, 0.2)
				fish.p_tremble = 0.5
				p.actor("rex").turn_toward(HUNTER_STOP, 0.3)
				p.actor("rex").cower(1.6)
				p.actor("crookhook").turn_toward(HUNTER_STOP, 0.3)
				p.actor("crookhook").cower(1.6)
				var r = p.actor("roo")
				r.turn_toward(HUNTER_STOP, 0.3)
				r.pose_to({"p_lean": 0.28, "p_squash": -0.08, "p_arm_f": 0.9, "p_arm_b": 0.9, "p_jaw": 0.45, "p_head": -0.1}, 0.25, 1.6, 0.5)
				p.sfx_file("res://audio/moves/remy-growl.mp3", 1.0, 0.7)],
			# back on him, low, for the line
			[5.4, func():
				p.recam({"from": {"pos": HUNTER_STOP + Vector3(-0.55, 0.55, 1.75), "look": func(): return head_pos() + Vector3(0, -0.15, 0), "fov": 38.0},
					"to": {"pos": HUNTER_STOP + Vector3(-0.5, 0.6, 1.6), "look": func(): return head_pos() + Vector3(0, -0.1, 0), "fov": 34.0},
					"move": 1.2, "ease": "out"}, "dip", 0.25)
				hunter_look(0.25, 1.15), "fx"],
		],
		"ev_line": [
			[0.2, func(): h.pose_to({"p_head": 0.12, "p_arm_f": 0.35}, 0.4)],
		], "line_at": 7.3, "hold": 1.2})
	# the Gloom is its own world: every shot after it starts with it put away again
	for i in S.size():
		if int(S[i].get("n", 0)) > 3 and S[i].has("setup"):
			S[i]["setup"] = _out_of_gloom.bind(S[i].setup)
	return S

func _out_of_gloom(setup: Callable) -> void:
	Gloom.world_on(self, false)
	setup.call()
