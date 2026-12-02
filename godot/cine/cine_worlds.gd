## Other worlds for the cutscenes, built in code (own work, no art files): the deep space that
## shows through the Star Bridge door, the shadow dimension's rift, and the effects that sell a
## villain's entrance (the ship's beam, the cold light spilling through the door, stardust,
## glowing eyes, a backlit silhouette).
##
## Both worlds are one shader (cine/shaders/world_window.gdshader) that looks out along the
## camera's ray, so they read infinitely far away with true parallax:
##   WorldPocket  an inward-facing box behind a real hole in a wall. Seen from outside, only its
##                far inside faces draw, and only through the hole (the wall hides the rest), so
##                someone standing in it really stands in that other world.
##   ShadowRift   a ragged glowing tear hanging in the air (the same shader on a quad, mode 1),
##                with glossy ink tendrils reaching out, shadow blobs bubbling and dark mist.
##
## Rough cost (iPhone 16 Pro, Compatibility): the pocket is 1 draw plus the beam (1) and the
## stardust (1); the door light 3 draws (shaft, floor pool, dust). All additive or unshaded, no
## shadows. The rift is about 14 draws (tear, 8 tendrils, 4 blobs, mist) and only exists in
## the shots that use it.
extends RefCounted

const WORLD := preload("res://cine/shaders/world_window.gdshader")
const BEAM := preload("res://cine/shaders/beam.gdshader")
const SHAFT := preload("res://cine/shaders/shaft.gdshader")
const GLOSS := preload("res://cine/shaders/gloss_shadow.gdshader")
const SIL := preload("res://cine/shaders/silhouette.gdshader")
const RIM := preload("res://cine/shaders/rim_add.gdshader")
const Props := preload("res://cine/cine_props.gd")

static func world_mat(mode: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WORLD
	m.set_shader_parameter("noise", Props.noise())
	m.set_shader_parameter("mode", mode)
	return m

## Small glowing motes drifting one way (stardust out of a door, gloom mist out of a rift).
static func motes(parent: Node3D, n: int, box: Vector3, vel: Vector3, col: Color, sz := 0.05, life := 3.0) -> CPUParticles3D:
	var s := CPUParticles3D.new()
	s.amount = n
	s.lifetime = life
	s.preprocess = life
	s.local_coords = false
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	s.emission_box_extents = box
	s.direction = vel.normalized() if vel.length() > 0.0 else Vector3.UP
	s.spread = 25.0
	s.initial_velocity_min = vel.length() * 0.6
	s.initial_velocity_max = vel.length() * 1.3
	s.gravity = Vector3.ZERO
	s.damping_min = 0.0
	s.damping_max = 0.2
	s.scale_amount_min = 0.5
	s.scale_amount_max = 1.4
	var g := Gradient.new()
	g.set_color(0, Color(col.r, col.g, col.b, 0.0))
	g.add_point(0.2, col)
	g.add_point(0.75, Color(col.r, col.g, col.b, col.a * 0.7))
	g.set_color(g.get_point_count() - 1, Color(col.r, col.g, col.b, 0.0))
	s.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(sz, sz)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Props.soft_dot()
	q.material = m
	s.mesh = q
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(s)
	return s

# =================================================================== deep space behind a door

## Another world seen through a hole: an inward-facing box (`size`, its front face on the hole's
## plane, the box running back along -Z). `open` 0 .. 1 fades it up out of black.
class WorldPocket extends Node3D:
	var box: MeshInstance3D
	var mat: ShaderMaterial
	var beam_mi: MeshInstance3D
	var beam_mat: ShaderMaterial
	var dust: CPUParticles3D
	var sparkle: CPUParticles3D
	var size := Vector3(2.0, 3.0, 1.6)
	var open := 0.0:
		set(v):
			open = v
			visible = v > 0.002
			if mat:
				mat.set_shader_parameter("open", v)
	var ship := 0.0:              # the ship's light (0 none .. 1 bright)
		set(v):
			ship = v
			if mat:
				mat.set_shader_parameter("ship", v)
	var ship_at := Vector2(0.3, 0.55):
		set(v):
			ship_at = v
			if mat:
				mat.set_shader_parameter("ship_at", v)
	var beam := 0.0:              # the ship's beam down onto the bridge
		set(v):
			beam = v
			if beam_mi:
				beam_mi.visible = v > 0.002
				beam_mat.set_shader_parameter("amount", v * 2.2)
				beam_mi.scale = Vector3(0.4 + 0.6 * minf(1.0, v * 1.5), 1.0, 0.4 + 0.6 * minf(1.0, v * 1.5))

	## `floor_at`: world point where the bridge meets the hole (its floor centre)
	func build(sz: Vector3, mode: int, floor_at: Vector3, bridge_w := 0.6) -> void:
		var W = load("res://cine/cine_worlds.gd")
		size = sz
		box = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		bm.flip_faces = true
		box.mesh = bm
		box.position = Vector3(0, sz.y * 0.5, -sz.z * 0.5)
		mat = W.world_mat(mode)
		mat.set_shader_parameter("bridge_at", floor_at)
		mat.set_shader_parameter("bridge_w", bridge_w)
		mat.set_shader_parameter("bridge", 1.0 if mode == 0 else 0.0)
		box.material_override = mat
		box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(box)
		# the beam: an open column of light from above the door down onto the bridge
		beam_mi = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.42
		cm.bottom_radius = 0.55
		cm.height = sz.y
		cm.cap_top = false
		cm.cap_bottom = false
		cm.radial_segments = 20
		cm.rings = 1
		beam_mi.mesh = cm
		beam_mat = ShaderMaterial.new()
		beam_mat.shader = W.BEAM
		beam_mat.set_shader_parameter("noise", Props.noise())
		beam_mi.material_override = beam_mat
		beam_mi.position = Vector3(0, sz.y * 0.5, -sz.z * 0.6)
		beam_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam_mi)
		beam = 0.0
		# stardust drifting toward the door (real particles: they give the pocket real depth)
		dust = W.motes(self, 36, Vector3(sz.x * 0.45, sz.y * 0.4, sz.z * 0.4), Vector3(0, 0.02, 0.18), Color(0.7, 0.9, 1.0, 0.8), 0.035, 5.0)
		dust.position = Vector3(0, sz.y * 0.5, -sz.z * 0.5)
		open = 0.0

	## sparkles rising in the beam as someone materializes (frees itself)
	func beam_sparkle() -> void:
		var W = load("res://cine/cine_worlds.gd")
		var s: CPUParticles3D = W.motes(self, 60, Vector3(0.35, 0.9, 0.35), Vector3(0, 1.2, 0), Color(0.75, 0.95, 1.0, 1.0), 0.06, 1.2)
		s.position = beam_mi.position + Vector3(0, -size.y * 0.2, 0)
		s.preprocess = 0.0
		s.one_shot = true
		s.explosiveness = 0.3
		s.emitting = true
		var t: Tween = s.create_tween()
		t.tween_interval(2.0)
		t.tween_callback(s.queue_free)

# =================================================================== light through a door

## Cold light pouring through a door into the room: a shaft (three faces, fading edge-on and
## along its length), the pool it makes on the floor, and stardust blowing out. `amount` 0..1.
class DoorLight extends Node3D:
	var shaft: MeshInstance3D
	var pool_mi: MeshInstance3D
	var mats: Array = []
	var dust: CPUParticles3D
	var amount := 0.0:
		set(v):
			amount = v
			visible = v > 0.002
			for m in mats:
				(m as ShaderMaterial).set_shader_parameter("amount", v)
			if dust:
				dust.emitting = v > 0.05

	## the door's opening (width, height) with its floor centre at this node; the light comes
	## from high behind it and lands `reach` metres out on the floor
	func build(w: float, h: float, reach: float, col := Color(0.55, 0.82, 1.0)) -> void:
		var W = load("res://cine/cine_worlds.gd")
		for i in 2:
			var m := ShaderMaterial.new()
			m.shader = W.SHAFT
			m.set_shader_parameter("noise", Props.noise())
			m.set_shader_parameter("color", col)
			m.set_shader_parameter("pool", float(i))
			mats.append(m)
		var hw := w * 0.5
		var fw := hw * 1.35
		var tl := Vector3(-hw, h, 0); var tr := Vector3(hw, h, 0)
		var bl := Vector3(-hw, 0.01, 0); var br := Vector3(hw, 0.01, 0)
		var fl := Vector3(-fw, 0.01, reach); var fr := Vector3(fw, 0.01, reach)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2):
			for pair in [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [d, ud]]:
				st.set_uv(pair[1])
				st.add_vertex(pair[0])
		# top face (door top edge to the far floor edge), and the two sides
		quad.call(tl, tr, fr, fl, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
		quad.call(tl, fl, fl, bl, Vector2(0, 0), Vector2(1, 1), Vector2(1, 1), Vector2(0, 0.3))
		quad.call(tr, br, fr, fr, Vector2(0, 0), Vector2(0, 0.3), Vector2(1, 1), Vector2(1, 1))
		st.generate_normals()
		shaft = MeshInstance3D.new()
		shaft.mesh = st.commit()
		shaft.material_override = mats[0]
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shaft)
		var sp := SurfaceTool.new()
		sp.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := Vector3(-hw * 1.1, 0.02, 0); var b := Vector3(hw * 1.1, 0.02, 0)
		var c := Vector3(fw * 1.2, 0.02, reach * 1.25); var d := Vector3(-fw * 1.2, 0.02, reach * 1.25)
		for pair in [[a, Vector2(0, 0)], [b, Vector2(1, 0)], [c, Vector2(1, 1)], [a, Vector2(0, 0)], [c, Vector2(1, 1)], [d, Vector2(0, 1)]]:
			sp.set_uv(pair[1])
			sp.add_vertex(pair[0])
		pool_mi = MeshInstance3D.new()
		pool_mi.mesh = sp.commit()
		pool_mi.material_override = mats[1]
		pool_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool_mi)
		dust = W.motes(self, 40, Vector3(hw * 0.8, h * 0.4, 0.3), Vector3(0, -0.05, 0.5), Color(0.75, 0.92, 1.0, 0.9), 0.04, 4.0)
		dust.position = Vector3(0, h * 0.5, 0.4)
		amount = 0.0

# =================================================================== the shadow dimension

## A rift into the shadow dimension, hanging in the air: a ragged violet-rimmed tear onto the
## purple-black void, glossy ink tendrils curling out of its edge, shadow blobs bubbling at its
## mouth and dark mist. Faces +Z. `open` 0 .. 1 tears it open (everything grows with it).
class ShadowRift extends Node3D:
	var tear: MeshInstance3D
	var mat: ShaderMaterial
	var gloss: ShaderMaterial
	var tendrils: Array = []
	var blobs: Array = []
	var mist: CPUParticles3D
	var light: OmniLight3D
	var radius := 1.2
	var _t := 0.0
	var open := 0.0:
		set(v):
			open = v
			visible = v > 0.002
			if mat:
				mat.set_shader_parameter("rift_open", v)
				gloss.set_shader_parameter("reach", clampf(v * 1.2 - 0.2, 0.0, 1.0))
				light.light_energy = v * 2.4
				mist.emitting = v > 0.1

	func build(r := 1.2) -> void:
		var W = load("res://cine/cine_worlds.gd")
		radius = r
		tear = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(r * 2.0, r * 2.0)
		tear.mesh = q
		mat = W.world_mat(1)
		mat.set_shader_parameter("rift", 1.0)
		mat.set_shader_parameter("bridge", 0.0)
		tear.material_override = mat
		tear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tear)
		gloss = ShaderMaterial.new()
		gloss.shader = W.GLOSS
		gloss.set_shader_parameter("tendril", true)
		gloss.set_shader_parameter("length_m", r * 1.3)
		gloss.set_shader_parameter("radius_m", r * 0.085)
		var tube := _tube(8, 18)
		for i in 8:
			var mi := MeshInstance3D.new()
			mi.mesh = tube
			mi.material_override = gloss
			var a := TAU * (i + 0.3 * sin(i * 2.3)) / 8.0
			mi.position = Vector3(cos(a), sin(a) * 0.8, 0.02) * r * 0.62
			# out from the edge, leaning toward the viewer
			mi.basis = Basis(Vector3(0, 0, 1), a - PI * 0.5) * Basis(Vector3(1, 0, 0), 0.55)
			mi.set_instance_shader_parameter("phase", fmod(i * 0.37, 1.0))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = r * 2.0
			add_child(mi)
			tendrils.append(mi)
		var bm := ShaderMaterial.new()
		bm.shader = W.GLOSS
		for i in 4:
			var b := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = r * (0.13 + 0.05 * (i % 2))
			s.height = s.radius * 2.0
			s.radial_segments = 16
			s.rings = 8
			b.mesh = s
			b.material_override = bm
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(b)
			blobs.append(b)
		mist = W.motes(self, 40, Vector3(r * 0.5, r * 0.4, 0.1), Vector3(0, -0.05, 0.35), Color(0.35, 0.12, 0.6, 0.55), r * 0.35, 3.0)
		mist.position = Vector3(0, 0, 0.15)
		light = OmniLight3D.new()
		light.light_color = Color(0.6, 0.25, 1.0)
		light.omni_range = r * 4.0
		light.position = Vector3(0, 0, 0.8)
		add_child(light)
		open = 0.0

	## a unit tube along +Y (0 .. 1), `sides` round, `segs` long; the shader bends it
	static func _tube(sides: int, segs: int) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in segs:
			var k0 := float(j) / segs
			var k1 := float(j + 1) / segs
			for i in sides:
				var a0 := TAU * i / sides
				var a1 := TAU * (i + 1) / sides
				var p := [Vector3(cos(a0), k0, sin(a0)), Vector3(cos(a1), k0, sin(a1)), Vector3(cos(a1), k1, sin(a1)), Vector3(cos(a0), k1, sin(a0))]
				for idx in [0, 2, 1, 0, 3, 2]:
					var v: Vector3 = p[idx]
					st.set_normal(Vector3(v.x, 0, v.z))
					st.add_vertex(v)
		return st.commit()

	func _process(dt: float) -> void:
		_t += dt
		for i in blobs.size():
			var b: MeshInstance3D = blobs[i]
			var ph := i * 1.7
			var cyc := fmod(_t * 0.35 + i * 0.25, 1.0)   # each bubbles out, drifts and sinks back
			var out := sin(cyc * PI)
			b.position = Vector3(sin(ph + _t * 0.6) * radius * 0.45, cos(ph * 1.3 + _t * 0.5) * radius * 0.3, out * radius * 0.5)
			var s := out * open
			b.scale = Vector3(1.0 + sin(_t * 3.0 + ph) * 0.1, 1.0 - sin(_t * 3.0 + ph) * 0.1, 1.0) * maxf(0.001, s)

# =================================================================== a villain's look

## Glowing eyes on the Galactic Hunter: two hot points and a soft glow, fixed to his helmet over
## the face's own red eyes. Returns the holder; set its "glow" meta via eye_glow_set.
static func eye_glow(actor: Node3D, col := Color(1.0, 0.25, 0.3)) -> Node3D:
	var f = actor.f
	if f == null or not ("P" in f) or not f.P.has("head"):
		return null
	var head: Node3D = f.P.head
	var holder := Node3D.new()
	holder.name = "EyeGlow"
	head.add_child(holder)
	# the face plate sits at head-local x ~25 (model units), eyes either side of z 0, a little up
	holder.position = Vector3(26.5, 6.0, 0.0)
	# head-local units per fighter-local metre (the fighter's own scale, which carries the toy's
	# size and pose squash, applies on top, so the glow grows and shrinks with the toy)
	var rel := ((f as Node3D).global_basis.inverse() * head.global_basis).get_scale().x
	var k := 1.0 / maxf(0.00001, rel)
	holder.set_meta("k", k)
	var sizes := [0.16, 0.16, 0.7]
	var offs := [Vector3(0, 0, 0.07), Vector3(0, 0, -0.07), Vector3.ZERO]
	for i in 3:
		var h = Props.halo(holder, offs[i] * k * 1.0, sizes[i] * k, col, 0.0, 1.0 if i == 2 else 0.0)
		h.set_meta("e", 2.6 if i < 2 else 0.9)
	return holder

static func eye_glow_set(holder: Node3D, v: float) -> void:
	if holder == null:
		return
	holder.visible = v > 0.002
	for h in holder.get_children():
		(h.material_override as ShaderMaterial).set_shader_parameter("energy", v * float(h.get_meta("e", 1.0)))

## A backlit silhouette on a toy (dark body, cold rim) at `amount`; 0 takes it off and puts back
## whatever overlay the toy had (the Shadow Hunter's look on a grown-up Hunter run).
class Silhouette extends RefCounted:
	var meshes: Array = []
	var before: Array = []
	var mat: ShaderMaterial
	var rim: ShaderMaterial
	var amount := 0.0

	func attach(actor: Node3D) -> void:
		var W = load("res://cine/cine_worlds.gd")
		mat = ShaderMaterial.new()
		mat.shader = W.SIL
		rim = ShaderMaterial.new()
		rim.shader = W.RIM
		mat.next_pass = rim
		for mi in actor.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if not m.visible or m.mesh is QuadMesh or m.mesh is PlaneMesh:
				continue
			if m.material_override is ShaderMaterial and str((m.material_override as ShaderMaterial).shader.resource_path).ends_with("ink.gdshader"):
				continue
			if m.name == "box" or m.get_parent().name == "EyeGlow":
				continue
			meshes.append(m)
			before.append(m.material_overlay)

	func set_amount(v: float) -> void:
		amount = v
		mat.set_shader_parameter("amount", v)
		rim.set_shader_parameter("amount", v)
		for i in meshes.size():
			var m: MeshInstance3D = meshes[i]
			if is_instance_valid(m):
				m.material_overlay = mat if v > 0.002 else before[i]
