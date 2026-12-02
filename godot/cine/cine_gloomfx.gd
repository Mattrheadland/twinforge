## The Gloom breaking into the toy box (v5 shots 18-31): the rip like cracked glass with the
## colourless Gloom behind it and Czernobog's eyes, his giant shadow hand (glossy, steaming
## where the Forge Star's light touches it) and the shadow it throws, and the toys' shadows
## peeling off the felt like stickers. Own work: meshes and shaders built here, no assets.
## Colour rule (Matt, Dec 2): the rip and the storm are colourless; the only colour is the
## Gloom's far red forge glow and Czernobog's eyes.
extends RefCounted

const Props := preload("res://cine/cine_props.gd")
const RIP := preload("res://cine/shaders/gloom_rip.gdshader")
const HAND := preload("res://cine/shaders/gloom_hand.gdshader")
const HAND_SHADOW := preload("res://cine/shaders/hand_shadow.gdshader")
const STICKER := preload("res://cine/shaders/shadow_sticker.gdshader")

## grey a Props.Storm (its puffs, vortex, light and lightning) for the v5 storm
static func grey_storm(storm: Node3D) -> void:
	for m in storm.mats:
		var sm := m as ShaderMaterial
		sm.set_shader_parameter("deep", Color(0.035, 0.035, 0.045))
		sm.set_shader_parameter("mid", Color(0.2, 0.2, 0.23))
		sm.set_shader_parameter("edge", Color(0.62, 0.63, 0.68))
	if storm.light:
		storm.light.light_color = Color(0.85, 0.88, 0.95)

# =================================================================== the rip

class GloomRip extends Node3D:
	var quad: MeshInstance3D
	var mat: ShaderMaterial
	var light: OmniLight3D
	var eye_halos: Array = []
	var glass: CPUParticles3D
	var aspect := Vector2(1.0, 0.72)
	var margin := 1.6
	var open := 0.0:
		set(v):
			open = v
			_apply()
	var zip := 0.0:
		set(v):
			zip = v
			_apply()
	var scar := 0.0:
		set(v):
			scar = v
			_apply()
	var eyes_open := 0.0:
		set(v):
			eyes_open = v
			_apply()
	var eyes_look := Vector2.ZERO:
		set(v):
			eyes_look = v
			_apply()
	var eye_glow := 1.0:
		set(v):
			eye_glow = v
			_apply()
	var _flash := 0.0
	var _t := 0.0

	func build() -> void:
		quad = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2.0 * margin * aspect.x, 2.0 * margin * aspect.y)
		quad.mesh = q
		mat = ShaderMaterial.new()
		mat.shader = RIP
		mat.set_shader_parameter("noise", Props.noise())
		mat.set_shader_parameter("aspect", aspect)
		mat.set_shader_parameter("margin", margin)
		mat.render_priority = 3   # over the storm boiling out behind it
		quad.material_override = mat
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(quad)
		light = OmniLight3D.new()
		light.light_color = Color(0.82, 0.85, 0.92)
		light.omni_range = 9.0
		light.omni_attenuation = 1.2
		light.position = Vector3(0, -0.4, 0.8)
		add_child(light)
		for s: float in [-1.0, 1.0]:
			var hn := Props.halo(self, Vector3(s * 0.34 * aspect.x, 0.05 * aspect.y, 0.03), 0.55, Color(1.0, 0.35, 0.08), 0.0, 0.0)
			eye_halos.append(hn)
		# the glass that bursts off the tear as it opens
		glass = CPUParticles3D.new()
		glass.emitting = false
		glass.one_shot = true
		glass.explosiveness = 0.92
		glass.amount = 70
		glass.lifetime = 1.6
		glass.local_coords = false
		glass.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		glass.emission_box_extents = Vector3(0.9, 0.35, 0.05)
		glass.direction = Vector3(0, 0, 1)
		glass.spread = 70.0
		glass.initial_velocity_min = 2.0
		glass.initial_velocity_max = 5.0
		glass.gravity = Vector3(0, -6.0, 0)
		glass.angular_velocity_min = -400.0
		glass.angular_velocity_max = 400.0
		glass.scale_amount_min = 0.4
		glass.scale_amount_max = 1.2
		var gq := PrismMesh.new()
		gq.size = Vector3(0.08, 0.1, 0.01)
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(0.85, 0.88, 0.95)
		gm.emission_enabled = true
		gm.emission = Color(0.8, 0.83, 0.9)
		gm.emission_energy_multiplier = 1.2
		gm.roughness = 0.1
		gq.material = gm
		glass.mesh = gq
		add_child(glass)
		_apply()

	func _apply() -> void:
		if mat == null:
			return
		visible = open > 0.001 or scar > 0.001
		mat.set_shader_parameter("open", open)
		mat.set_shader_parameter("zip", zip)
		mat.set_shader_parameter("scar", scar)
		mat.set_shader_parameter("eyes_open", eyes_open)
		mat.set_shader_parameter("eyes_look", eyes_look)
		mat.set_shader_parameter("eye_glow", eye_glow)
		var k := open * (1.0 - zip)
		light.light_energy = 1.1 * k + _flash * 4.0
		for i in eye_halos.size():
			var hn: MeshInstance3D = eye_halos[i]
			var s := -1.0 if i == 0 else 1.0
			hn.position = Vector3((s * 0.33 + eyes_look.x) * aspect.x, (0.17 + eyes_look.y) * aspect.y, 0.03)
			(hn.material_override as ShaderMaterial).set_shader_parameter("energy", 0.9 * eyes_open * eye_glow * k)

	## the rip tears open: a hairline crack, then it bursts wide with flying glass
	func burst() -> void:
		glass.restart()
		glass.emitting = true

	## lightning inside the Gloom
	func flash_now() -> void:
		_flash = 1.0

	func _process(dt: float) -> void:
		_t += dt
		if _flash > 0.0:
			_flash = move_toward(_flash, 0.0, dt * 3.0)
			mat.set_shader_parameter("flash", _flash * (0.6 + 0.4 * sin(_t * 55.0)))
			light.light_energy = 1.1 * open * (1.0 - zip) + _flash * 4.0

	## where on the rip (rip units, the tear about -1..1) a point is, in world space
	func at(u: Vector2) -> Vector3:
		return global_transform * Vector3(u.x * aspect.x, u.y * aspect.y, 0.0)

# =================================================================== the hand

class ShadowHand extends Node3D:
	var mat: ShaderMaterial
	var fingers: Array = []       # each an Array of joint Node3Ds, root first
	var thumb: Array = []
	var tips: Array = []          # a Node3D at each fingertip (steam, the flick)
	var steam_fx: Array = []
	var curl := 0.15:
		set(v):
			curl = v
			_pose()
	var spread := 0.6:
		set(v):
			spread = v
			_pose()
	var flick_k := 0.0:           # 0 .. 1: the middle finger cocked back, < 0 snapped forward
		set(v):
			flick_k = v
			_pose()
	var steam := 0.0:
		set(v):
			steam = v
			for s in steam_fx:
				(s as CPUParticles3D).emitting = v > 0.05

	func build() -> void:
		mat = ShaderMaterial.new()
		mat.shader = HAND
		mat.set_shader_parameter("noise", Props.noise())
		# forearm, back into the rip
		var arm := MeshInstance3D.new()
		var am := CylinderMesh.new()
		am.top_radius = 0.26
		am.bottom_radius = 0.42
		am.height = 4.0
		am.radial_segments = 18
		arm.mesh = am
		arm.material_override = mat
		arm.rotation.x = PI * 0.5
		arm.position = Vector3(0, 0, -2.0)
		add_child(arm)
		# wrist and palm
		var palm := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.5
		pm.height = 1.0
		pm.radial_segments = 20
		pm.rings = 10
		palm.mesh = pm
		palm.material_override = mat
		palm.scale = Vector3(0.95, 0.32, 0.9)
		palm.position = Vector3(0, 0, 0.42)
		add_child(palm)
		var wrist := MeshInstance3D.new()
		var wm := SphereMesh.new()
		wm.radius = 0.3
		wm.height = 0.6
		wrist.mesh = wm
		wrist.material_override = mat
		wrist.scale = Vector3(1.0, 0.75, 1.1)
		wrist.position = Vector3(0, 0.02, 0.0)
		add_child(wrist)
		# four fingers of three joints and a thumb of two; long, thin, bony knuckles
		var roots := [Vector3(-0.33, 0.0, 0.78), Vector3(-0.11, 0.02, 0.86), Vector3(0.11, 0.02, 0.86), Vector3(0.33, 0.0, 0.8)]
		var lens := [[0.34, 0.28, 0.24], [0.42, 0.34, 0.28], [0.44, 0.35, 0.29], [0.38, 0.3, 0.25]]
		for i in 4:
			var chain: Array = []
			var parent: Node3D = self
			var pos: Vector3 = roots[i]
			for k in 3:
				var j := Node3D.new()
				j.position = pos
				parent.add_child(j)
				var L: float = lens[i][k]
				var r := 0.085 - 0.014 * k
				_bone(j, L, r, k == 2)
				chain.append(j)
				parent = j
				pos = Vector3(0, 0, L)
			var tip := Node3D.new()
			tip.position = Vector3(0, 0, lens[i][2])
			parent.add_child(tip)
			tips.append(tip)
			fingers.append(chain)
		var tparent: Node3D = self
		var tpos := Vector3(0.42, -0.02, 0.32)
		for k in 2:
			var j := Node3D.new()
			j.position = tpos
			tparent.add_child(j)
			_bone(j, 0.34 - 0.06 * k, 0.095 - 0.015 * k, k == 1)
			thumb.append(j)
			tparent = j
			tpos = Vector3(0, 0, 0.34 - 0.06 * k)
		var ttip := Node3D.new()
		ttip.position = Vector3(0, 0, 0.28)
		tparent.add_child(ttip)
		tips.append(ttip)
		for t in tips:
			steam_fx.append(_steam(t))
		_pose()

	func _bone(j: Node3D, L: float, r: float, last: bool) -> void:
		var mi := MeshInstance3D.new()
		if last:
			# a tapered tip (rounded, not a claw)
			var cm := CylinderMesh.new()
			cm.top_radius = r * 0.35
			cm.bottom_radius = r
			cm.height = L
			cm.radial_segments = 12
			mi.mesh = cm
			var cap := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = r * 0.36
			sm.height = r * 0.72
			cap.mesh = sm
			cap.material_override = mat
			cap.position = Vector3(0, 0, L)
			j.add_child(cap)
		else:
			var cm2 := CapsuleMesh.new()
			cm2.radius = r
			cm2.height = L + r * 2.0
			cm2.radial_segments = 12
			cm2.rings = 3
			mi.mesh = cm2
		mi.material_override = mat
		mi.rotation.x = PI * 0.5
		mi.position = Vector3(0, 0, L * 0.5)
		j.add_child(mi)
		# a knuckle
		var kn := MeshInstance3D.new()
		var km := SphereMesh.new()
		km.radius = r * 1.18
		km.height = r * 2.2
		km.radial_segments = 12
		km.rings = 6
		kn.mesh = km
		kn.material_override = mat
		j.add_child(kn)

	func _steam(t: Node3D) -> CPUParticles3D:
		var s := CPUParticles3D.new()
		s.emitting = false
		s.amount = 16
		s.lifetime = 1.4
		s.local_coords = false
		s.direction = Vector3(0, 1, 0)
		s.spread = 35.0
		s.initial_velocity_min = 0.25
		s.initial_velocity_max = 0.6
		s.gravity = Vector3(0, 0.5, 0)
		s.scale_amount_min = 0.6
		s.scale_amount_max = 1.4
		var c := Curve.new()
		c.add_point(Vector2(0, 0.3))
		c.add_point(Vector2(1, 1.6))
		s.scale_amount_curve = c
		var grad := Gradient.new()
		grad.set_color(0, Color(0.85, 0.86, 0.9, 0.0))
		grad.add_point(0.2, Color(0.8, 0.82, 0.86, 0.45))
		grad.set_color(grad.get_point_count() - 1, Color(0.6, 0.62, 0.66, 0.0))
		s.color_ramp = grad
		var q := QuadMesh.new()
		q.size = Vector2(0.35, 0.35)
		var qm := StandardMaterial3D.new()
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qm.vertex_color_use_as_albedo = true
		qm.albedo_texture = Props.soft_dot()
		q.material = qm
		s.mesh = q
		t.add_child(s)
		return s

	func _pose() -> void:
		for i in fingers.size():
			var chain: Array = fingers[i]
			var c := curl
			if i == 2:
				c = curl - 0.9 * flick_k
			(chain[0] as Node3D).rotation = Vector3(c * 0.55, (float(i) - 1.5) * 0.16 * spread, 0)
			(chain[1] as Node3D).rotation = Vector3(c * 0.75, 0, 0)
			(chain[2] as Node3D).rotation = Vector3(c * 0.65, 0, 0)
		if thumb.size() == 2:
			(thumb[0] as Node3D).rotation = Vector3(curl * 0.3, 0.75 + 0.35 * spread, 0)
			(thumb[1] as Node3D).rotation = Vector3(curl * 0.4, 0.2, 0)

	## set where the rip is (its plane hides everything of the hand behind it) and the star
	func set_rip(rip: Node3D, star_pos: Vector3) -> void:
		var n: Vector3 = rip.global_basis.z.normalized()
		mat.set_shader_parameter("clip_plane", Vector4(n.x, n.y, n.z, -n.dot(rip.global_position)))
		mat.set_shader_parameter("star_pos", star_pos)

	func set_star_k(k: float) -> void:
		mat.set_shader_parameter("star_k", k)

	func tip(i: int) -> Vector3:
		return (tips[i] as Node3D).global_position

# =================================================================== the hand's shadow

class HandShadow extends MeshInstance3D:
	var amount := 0.0:
		set(v):
			amount = v
			if material_override:
				(material_override as ShaderMaterial).set_shader_parameter("amount", v)
			visible = v > 0.005
	func build(w: float, l: float) -> void:
		var q := PlaneMesh.new()
		q.size = Vector2(w, l)
		mesh = q
		var m := ShaderMaterial.new()
		m.shader = HAND_SHADOW
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		amount = 0.0
	func spread_set(v: float) -> void:
		(material_override as ShaderMaterial).set_shader_parameter("spread", v)

# =================================================================== the shadow stickers

## A toy's shadow lying on the floor that peels off and flies up into the rip. Place it with
## lay(foot, dir): the foot under the toy, dir the way the shadow falls.
class ShadowSticker extends MeshInstance3D:
	var peel := 0.0:
		set(v):
			peel = v
			if material_override:
				(material_override as ShaderMaterial).set_shader_parameter("peel", v)
	var L := 1.0
	func build(length: float, width: float, shape: int) -> void:
		L = length
		var pm := PlaneMesh.new()
		pm.size = Vector2(width, length)
		pm.subdivide_depth = 28
		pm.subdivide_width = 2
		mesh = pm
		var m := ShaderMaterial.new()
		m.shader = STICKER
		m.set_shader_parameter("len_m", length)
		m.set_shader_parameter("roll", length * 0.16)
		m.set_shader_parameter("shape", float(shape))
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		peel = 0.0

	func lay(foot: Vector3, dir: Vector3) -> void:
		var d := Vector3(dir.x, 0, dir.z).normalized()
		if d == Vector3.ZERO:
			d = Vector3(0, 0, 1)
		var b := Basis(d.cross(Vector3.UP).normalized() * -1.0, Vector3.UP, d)
		global_transform = Transform3D(b, foot + d * L * 0.5 + Vector3(0, 0.012, 0))
		scale = Vector3.ONE
		rotation_degrees.z = 0.0
		visible = true
		peel = 0.0

	## off the floor and up into the rip: it lifts, stretches toward the rip, spins and shrinks
	func fly_to(to: Vector3, dur: float) -> Tween:
		var from := global_position
		var b0 := global_basis
		var t := create_tween()
		t.tween_method(func(k: float):
			var q := from.lerp(to, k * k)
			q.y += sin(k * PI) * 0.8
			var up := (to - from).normalized()
			var s := 1.0 - k * 0.85
			var stretch := 1.0 + sin(k * PI) * 1.6
			var bb := b0.slerp(Basis(Vector3.UP.cross(up).normalized() if absf(up.y) < 0.98 else Vector3.RIGHT, k * 9.0) * b0, k)
			global_transform = Transform3D(bb * Basis.from_scale(Vector3(s, s, s * stretch)), q), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_callback(hide)
		return t
