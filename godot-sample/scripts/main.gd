# Director for the TwinForge Godot sample fight: Battle Rex vs Spooky Tree in
# the Haunted Forest. Runs one fixed, choreographed fight (~26 s) so the same
# moments can be filmed frame-for-frame in every Godot renderer tier.
extends Node3D

const REX_X := -2.4
const TREE_X := 2.4
const END_T := 26.5

var arena: Arena
var fx: Fx
var rex: Fighter
var tree: Fighter
var cam: Camera3D
var cam_attr: CameraAttributesPractical
var t := 0.0
var frame := 0
var shake := 0.0
var hitstop := 0
var slowmo := 1.0
var events := []
var hud: CanvasLayer
var banner: Label
var sub: Label
var bars := {}
var hp := {"rex": 1.0, "tree": 1.0}
var gems := []
var orb_mi: MeshInstance3D
var orb_light: OmniLight3D
var beam_mi: MeshInstance3D
var shield_mi: MeshInstance3D
var root_meshes := []
var spin := 0.0
var ready_done := false

# camera keys: [time, position, look-at, fov]; two keys < 0.05 s apart make a cut
var keys := [
	[0.0, Vector3(0, 6.5, 16.0), Vector3(0, 1.5, -2.0), 46.0],
	[3.6, Vector3(0, 1.9, 8.6), Vector3(0, 1.1, 0), 40.0],
	[4.3, Vector3(0, 1.9, 8.4), Vector3(0, 1.1, 0), 40.0],
	[5.1, Vector3(-4.8, 2.3, 3.6), Vector3(0.4, 1.5, 0.3), 40.0],
	[6.5, Vector3(-4.3, 2.4, 3.1), Vector3(0.0, 1.6, 0.2), 40.0],
	[6.52, Vector3(-0.7, 2.0, 4.3), Vector3(-2.0, 1.7, 0), 34.0],
	[8.0, Vector3(-0.5, 2.1, 3.9), Vector3(-1.8, 1.8, 0), 33.0],
	[8.02, Vector3(0.6, 1.7, 6.8), Vector3(0.6, 1.3, 0), 42.0],
	[10.0, Vector3(1.0, 1.8, 6.4), Vector3(1.0, 1.3, 0), 42.0],
	[10.02, Vector3(5.2, 1.6, 4.4), Vector3(1.2, 1.5, 0), 38.0],
	[11.4, Vector3(5.6, 1.9, 4.8), Vector3(1.0, 1.4, 0), 40.0],
	[11.42, Vector3(2.8, 3.4, 6.4), Vector3(-1.8, 0.9, 0), 44.0],
	[14.6, Vector3(1.8, 2.7, 6.6), Vector3(-1.7, 1.1, 0), 44.0],
	[14.62, Vector3(0, 1.45, 7.8), Vector3(0, 1.1, 0), 38.0],
	[17.4, Vector3(0.3, 1.45, 7.2), Vector3(0.3, 1.1, 0), 38.0],
	[17.42, Vector3(1.4, 1.35, 3.8), Vector3(1.3, 1.45, 0), 34.0],
	[19.0, Vector3(1.8, 1.3, 3.9), Vector3(1.8, 1.2, 0), 36.0],
	[19.02, Vector3(2.6, 1.1, 5.0), Vector3(3.0, 0.8, 0), 40.0],
	[20.8, Vector3(2.9, 1.3, 5.4), Vector3(3.2, 0.7, 0), 40.0],
	[20.82, Vector3(-5.4, 1.0, 4.2), Vector3(-2.3, 1.25, 0), 38.0],
	[25.5, Vector3(-0.4, 1.5, 4.5), Vector3(-2.3, 1.45, 0), 33.0],
	[END_T, Vector3(-0.2, 1.5, 4.4), Vector3(-2.3, 1.45, 0), 33.0],
]

func _ready() -> void:
	var we := WorldEnvironment.new()
	add_child(we)
	arena = Arena.new()
	add_child(arena)
	arena.build(we)
	fx = Fx.new()
	add_child(fx)
	fx.setup(arena)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 200.0
	cam_attr = CameraAttributesPractical.new()
	cam_attr.dof_blur_far_enabled = true
	cam_attr.dof_blur_far_distance = 12.0
	cam_attr.dof_blur_far_transition = 8.0
	cam_attr.dof_blur_amount = 0.06
	cam.attributes = cam_attr
	add_child(cam)
	cam.make_current()
	rex = Fighter.new()
	add_child(rex)
	rex.setup("res://models/battle-rex.rigged.glb", load("res://tex/battle-rex_albedo.png"), load("res://tex/battle-rex_normal.png"), load("res://tex/battle-rex_emit.png"),
		{"metal_k": 1.0, "rim_k": 0.5, "sat": 1.22})
	rex.base_x = REX_X
	rex.facing = 1.0
	tree = Fighter.new()
	add_child(tree)
	tree.setup("res://models/spooky-tree.rigged.glb", load("res://tex/spooky-tree_albedo.png"), load("res://tex/spooky-tree_normal.png"), load("res://tex/spooky-tree_emit.png"),
		{"emit_energy": 3.0, "rim_k": 0.55, "sat": 1.15, "rim_color": Color(0.75, 0.55, 1.0)})
	tree.base_x = TREE_X
	tree.facing = -1.0
	_hud()
	_events()
	ready_done = true
	print("TwinForge Godot sample: renderer=", RenderingServer.get_current_rendering_method(), " adapter=", RenderingServer.get_video_adapter_name())

# ---------- HUD ----------
func _hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	for side in ["rex", "tree"]:
		var x := 40.0 if side == "rex" else 1920.0 - 40.0 - 760.0
		var frame_box := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.06, 0.12, 0.85)
		sb.border_color = Color(1.0, 0.79, 0.08)
		sb.set_border_width_all(5)
		sb.set_corner_radius_all(14)
		sb.shadow_color = Color(0, 0, 0, 0.5)
		sb.shadow_size = 8
		frame_box.add_theme_stylebox_override("panel", sb)
		frame_box.position = Vector2(x, 36)
		frame_box.size = Vector2(760, 54)
		hud.add_child(frame_box)
		var fill := Panel.new()
		var fs := StyleBoxFlat.new()
		fs.bg_color = Color(1.0, 0.82, 0.15)
		fs.set_corner_radius_all(9)
		fs.border_color = Color(1.0, 0.95, 0.6)
		fs.border_width_top = 6
		fill.add_theme_stylebox_override("panel", fs)
		fill.position = Vector2(x + 10, 46)
		fill.size = Vector2(740, 34)
		hud.add_child(fill)
		var name := Label.new()
		name.text = "BATTLE REX" if side == "rex" else "SPOOKY TREE"
		name.add_theme_font_override("font", font)
		name.add_theme_font_size_override("font_size", 46)
		name.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		name.add_theme_color_override("font_outline_color", Color(0.078, 0.067, 0.102))
		name.add_theme_constant_override("outline_size", 16)
		name.position = Vector2(x + (0 if side == "rex" else 760 - 400), 96)
		name.size = Vector2(400, 60)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side == "rex" else HORIZONTAL_ALIGNMENT_RIGHT
		hud.add_child(name)
		bars[side] = {"fill": fill, "x": x + 10, "style": fs}
	banner = Label.new()
	banner.add_theme_font_override("font", font)
	banner.add_theme_font_size_override("font_size", 110)
	banner.add_theme_color_override("font_color", Color(1, 1, 1))
	banner.add_theme_color_override("font_outline_color", Color(0.078, 0.067, 0.102))
	banner.add_theme_constant_override("outline_size", 30)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.position = Vector2(0, 170)
	banner.size = Vector2(1920, 140)
	banner.pivot_offset = Vector2(960, 70)
	banner.modulate.a = 0.0
	hud.add_child(banner)
	sub = Label.new()
	sub.add_theme_font_override("font", font)
	sub.add_theme_font_size_override("font_size", 34)
	sub.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	sub.add_theme_color_override("font_outline_color", Color(0.078, 0.067, 0.102))
	sub.add_theme_constant_override("outline_size", 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub.position = Vector2(1920 - 900 - 30, 1080 - 70)
	sub.size = Vector2(900, 50)
	sub.text = "Godot 4.7  |  " + {"forward_plus": "Forward+ (PC look)", "mobile": "Mobile (iPhone app look)", "gl_compatibility": "Compatibility (web build look)"}.get(RenderingServer.get_current_rendering_method(), "")
	hud.add_child(sub)

func show_banner(text: String, col := Color.WHITE, hold := 1.4) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", col)
	banner.scale = Vector2(0.3, 0.3)
	banner.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(banner, "scale", Vector2(1.12, 1.12), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.1)
	if hold > 0:
		tw.tween_interval(hold)
		tw.tween_property(banner, "modulate:a", 0.0, 0.3)

func damage(side: String, to: float) -> void:
	hp[side] = to
	var b = bars[side]
	var w := 740.0 * to
	var tw := create_tween()
	tw.tween_property(b.fill, "size:x", max(w, 0.0), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if side == "tree":
		tw.parallel().tween_property(b.fill, "position:x", b.x + 740.0 - max(w, 0.0), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	b.style.bg_color = Color(1, 1, 1)
	create_tween().tween_property(b.style, "bg_color", Color(1.0, 0.82, 0.15) if to > 0.3 else Color(0.95, 0.25, 0.2), 0.3)

# ---------- helpers ----------
func ease_io(x: float) -> float:
	x = clamp(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

func win(a: float, b: float) -> float:  # 0 before a, ramps to 1 at b
	return ease_io((t - a) / max(0.001, b - a))

func pulse(a: float, peak: float, b: float) -> float:  # 0 -> 1 -> 0
	if t < a or t > b:
		return 0.0
	return win(a, peak) if t < peak else 1.0 - win(peak, b)

func muzzle() -> Vector3:
	return rex.world_point(Vector3(0.72, 1.86, 0.0))

func tree_mid() -> Vector3:
	return tree.global_position + Vector3(0, 1.1, 0)

func kick(f: Fighter, amt := 1.0) -> void:
	f.flash = 1.0
	f.hit_kick = amt

func at(time: float, fn: Callable) -> void:
	events.append([time, fn])

# ---------- the fight ----------
func _events() -> void:
	at(3.0, func(): fx.word("ROAR!", rex.global_position + Vector3(0.6, 2.0, 0), Color(1.0, 0.5, 0.2), 0.9))
	at(4.2, func():
		show_banner("1 + 2 = ?", Color(1, 1, 1), 0.0)
		var cols := [Color(0.3, 0.7, 1.0), Color(0.55, 1.0, 0.6), Color(1.0, 0.45, 0.85)]
		var labels := ["2", "3", "4"]
		for i in 3:
			var g := fx.gem(Vector3(-0.55 + i * 0.95, 0.2, 0.9), labels[i], cols[i])
			g.scale = Vector3.ONE * 0.01
			gems.append(g)
			var tw := create_tween().set_parallel(true)
			tw.tween_property(g, "position:y", 1.75 + (0.12 if i == 1 else 0.0), 0.7).set_delay(i * 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(g, "scale", Vector3.ONE, 0.5).set_delay(i * 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	at(5.6, func():
		show_banner("3!  YES!", Color(0.5, 1.0, 0.55), 0.55)
		var g = gems[1]
		var m: StandardMaterial3D = g.get_meta("mat")
		m.emission = Color(1.0, 0.8, 0.2)
		m.emission_energy_multiplier = 6.0
		g.get_meta("light").light_energy = 4.0
		g.get_meta("light").light_color = Color(1.0, 0.8, 0.3)
		fx.stars(g.global_position, 30)
		for i in [0, 2]:
			var o = gems[i]
			fx.burst(o.global_position, {"amount": 40, "life": 1.0, "speed": 4.0, "size": 1.0, "trail": true, "bounce": true, "energy": 4.0,
				"cols": [Color(0.8, 0.95, 1, 1), Color(0.4, 0.7, 1.0, 1), Color(0.2, 0.3, 0.8, 0)]})
			o.queue_free()
	)
	at(6.1, func():
		var g = gems[1]
		var tw := create_tween()
		tw.tween_property(g, "global_position", muzzle(), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(g, "scale", Vector3.ONE * 0.3, 0.45)
		tw.tween_callback(func():
			fx.stars(muzzle(), 20)
			rex.flash = 0.8
			g.queue_free())
	)
	at(6.7, func():
		orb_mi = fx.orb(muzzle(), Color(1.0, 0.5, 0.12), 0.05)
		orb_light = fx.light(muzzle(), Color(1.0, 0.55, 0.2), 0.0, 7.0, true)
		var p := fx.burst(muzzle(), {"amount": 120, "life": 0.6, "explode": 0.0, "speed": 0.1, "shape_r": 1.4, "size": 0.8, "trail": true, "trail_life": 0.08, "energy": 5.0, "gravity": Vector3.ZERO,
			"cols": [Color(1, 0.6, 0.2, 0), Color(1, 0.7, 0.3, 1), Color(1, 1, 0.9, 1)], "offs": [0.0, 0.3, 1.0]})
		p.one_shot = false
		(p.process_material as ParticleProcessMaterial).radial_velocity_min = -3.5
		(p.process_material as ParticleProcessMaterial).radial_velocity_max = -2.5
		get_tree().create_timer(1.2).timeout.connect(func(): p.emitting = false)
		fx.word("REX CANNON!", rex.global_position + Vector3(0.2, 2.3, 0), Color(1.0, 0.6, 0.15), 0.85, 1.2)
	)
	at(8.0, func():
		show_banner("", Color.WHITE, 0.0)
		banner.modulate.a = 0.0
		beam_mi = fx.beam(muzzle(), tree_mid(), Color(1.0, 0.5, 0.12), 0.2)
		orb_light.light_energy = 12.0
		shake = 0.6
		hitstop = 4
		var hit := tree_mid() + Vector3(-0.35, 0, 0.1)
		fx.sparks(hit, Color(1.0, 0.55, 0.15), 140)
		fx.smoke(hit, Color(0.3, 0.22, 0.28), 30, 2.4)
		fx.shockwave(hit, cam, 5.0, 0.6)
		fx.ground_ring(Vector3(TREE_X, 0, 0), Color(1.0, 0.5, 0.15), 5.0)
		fx.scorch(Vector3(TREE_X - 0.6, 0, 0), 2.6)
		fx.debris(Vector3(TREE_X - 0.4, 0.3, 0), 30)
		var fl := fx.light(hit, Color(1.0, 0.6, 0.25), 25.0, 10.0, true)
		create_tween().tween_property(fl, "light_energy", 0.0, 0.7)
		fx.word("BOOM!", hit + Vector3(0, 1.1, 0.4), Color(1.0, 0.8, 0.15), 1.2)
		kick(tree, 1.0)
		damage("tree", 0.55)
	)
	at(8.7, func():
		var tw := create_tween().set_parallel(true)
		tw.tween_method(func(v): beam_mi.material_override.set_shader_parameter("alpha", v), 1.0, 0.0, 0.4)
		tw.tween_property(beam_mi, "scale", Vector3(0.1, 1, 0.1), 0.4)
		tw.tween_property(orb_mi, "scale", Vector3.ONE * 0.01, 0.4)
		tw.tween_property(orb_light, "light_energy", 0.0, 0.5)
	)
	at(10.2, func():
		fx.word("HAUNTED FOREST!", tree.global_position + Vector3(-0.3, 2.2, 0), Color(0.8, 0.55, 1.0), 0.85, 1.3)
		fx.ghosts(Vector3(0, 0.4, 0), 4.0)
		var tw := create_tween().set_parallel(true)
		tw.tween_method(func(v): arena.sky_mat.set_shader_parameter("tint", v), 0.0, 1.0, 1.2)
		tw.tween_property(arena.env, "volumetric_fog_albedo", Color(0.75, 0.5, 1.0), 1.2)
		tw.tween_property(arena.env, "volumetric_fog_emission", Color(0.07, 0.02, 0.12), 1.2)
		tw.tween_property(arena.moon, "light_color", Color(0.75, 0.55, 1.0), 1.2)
		tw.tween_method(func(v): tree.mat.set_shader_parameter("emit_energy", v), 3.0, 9.0, 0.8)
	)
	at(11.5, func():
		shield_mi = fx.shield(rex.global_position + Vector3(0, 1.0, 0), 1.75)
		var tw := create_tween()
		tw.tween_method(func(v): shield_mi.material_override.set_shader_parameter("alpha", v), 0.0, 0.6, 0.3)
		shield_mi.scale = Vector3.ONE * 0.6
		create_tween().tween_property(shield_mi, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		fx.word("BATTLE ARMOR!", rex.global_position + Vector3(0.3, 2.5, 0), Color(0.55, 0.85, 1.0), 0.85, 1.0)
		var sl := fx.light(rex.global_position + Vector3(0, 1.0, 0.8), Color(0.4, 0.75, 1.0), 4.0, 6.0)
		get_tree().create_timer(2.8).timeout.connect(func(): create_tween().tween_property(sl, "light_energy", 0.0, 0.4))
	)
	at(11.9, func():
		root_meshes = fx.roots(Vector3(REX_X, 0, 0), 8)
		for r in root_meshes:
			var tw := create_tween()
			tw.tween_method(func(v): r.material_override.set_shader_parameter("grow", v), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		shake = 0.45
		fx.dust(Vector3(REX_X, 0.1, 0), 40)
		fx.debris(Vector3(REX_X, 0.1, 0), 30)
		fx.ground_ring(Vector3(REX_X, 0, 0), Color(0.7, 0.4, 1.0), 4.0)
		fx.word("ROOT GRAB!", tree.global_position + Vector3(-0.5, 2.0, 0), Color(1.0, 0.55, 0.2), 0.8)
	)
	at(12.45, func():
		create_tween().tween_method(func(v): shield_mi.material_override.set_shader_parameter("ripple", v), 0.0, 1.0, 0.7)
		shield_mi.material_override.set_shader_parameter("hit_dir", Vector3(0, -0.3, 1))
		for k in 4:
			var a := TAU * k / 4.0 + 0.4
			fx.sparks(rex.global_position + Vector3(cos(a) * 1.5, 0.9, sin(a) * 1.2), Color(0.5, 0.8, 1.0), 40)
		hitstop = 3
		shake = 0.35
		show_banner("PERFECT!", Color(0.45, 0.85, 1.0), 1.0)
	)
	at(13.6, func():
		for r in root_meshes:
			var tw := create_tween()
			tw.tween_method(func(v): r.material_override.set_shader_parameter("grow", v), 1.0, 0.0, 0.5)
			tw.tween_callback(r.queue_free)
	)
	at(14.2, func():
		create_tween().tween_method(func(v): shield_mi.material_override.set_shader_parameter("alpha", v), 0.6, 0.0, 0.4)
		var tw := create_tween().set_parallel(true)
		tw.tween_method(func(v): arena.sky_mat.set_shader_parameter("tint", v), 1.0, 0.0, 1.6)
		tw.tween_property(arena.env, "volumetric_fog_albedo", Color(0.55, 0.6, 0.9), 1.6)
		tw.tween_property(arena.env, "volumetric_fog_emission", Color(0.015, 0.02, 0.06), 1.6)
		tw.tween_property(arena.moon, "light_color", Color(0.62, 0.72, 1.0), 1.6)
		tw.tween_method(func(v): tree.mat.set_shader_parameter("emit_energy", v), 9.0, 3.0, 1.0)
	)
	at(15.0, func(): fx.word("TAIL WHIP!", rex.global_position + Vector3(0.3, 2.2, 0), Color(1.0, 0.45, 0.25), 0.8))
	at(15.75, func():
		var hit := tree_mid() + Vector3(-0.4, -0.2, 0.2)
		fx.sparks(hit, Color(1.0, 0.45, 0.2), 90)
		fx.leaves(tree.global_position + Vector3(0, 1.8, 0), 50)
		fx.word("WHAP!", hit + Vector3(0, 1.0, 0.4), Color(1.0, 0.5, 0.2), 1.0)
		fx.shockwave(hit, cam, 3.0, 0.4)
		kick(tree, 0.8)
		shake = 0.35
		hitstop = 3
		damage("tree", 0.35)
	)
	at(17.6, func(): fx.word("CHOMP!", rex.global_position + Vector3(0.8, 1.75, 0), Color(1.0, 0.8, 0.15), 0.8, 0.6))
	at(18.3, func():
		var hit := tree_mid() + Vector3(-0.35, 0.2, 0.15)
		fx.sparks(hit, Color(1.0, 0.85, 0.3), 80)
		fx.stars(hit, 40)
		fx.shockwave(hit, cam, 6.0, 0.7)
		fx.word("CHOMP!", hit + Vector3(0.1, 0.9, 0.5), Color(1.0, 0.85, 0.15), 1.5, 1.3)
		var fl := fx.light(hit, Color(1.0, 0.85, 0.4), 20.0, 8.0, true)
		create_tween().tween_property(fl, "light_energy", 0.0, 0.6)
		kick(tree, 1.2)
		shake = 0.7
		hitstop = 5
		damage("tree", 0.0)
	)
	at(19.95, func():
		fx.dust(Vector3(TREE_X + 1.2, 0.1, 0), 50)
		fx.debris(Vector3(TREE_X + 1.2, 0.1, 0), 26)
		fx.leaves(Vector3(TREE_X + 1.4, 0.6, 0), 30)
		shake = 0.5
		show_banner("K.O.!", Color(1.0, 0.3, 0.25), 1.2)
	)
	at(21.2, func():
		fx.confetti(rex.global_position + Vector3(0.5, 0.5, 0.8))
		fx.stars(rex.global_position + Vector3(0.4, 2.4, 0), 50)
		show_banner("YOU WIN!", Color(1.0, 0.82, 0.15), 0.0)
		fx.word("ROAR!", rex.global_position + Vector3(0.9, 1.8, 0), Color(1.0, 0.5, 0.2), 1.0)
	)
	at(21.9, func():
		fx.confetti(Vector3(-5.0, 0.2, 1.5))
		fx.confetti(Vector3(0.5, 0.2, 1.5))
	)
	events.sort_custom(func(a, b): return a[0] < b[0])

func _pose_fighters(dt: float) -> void:
	# ---- Rex ----
	var roar := pulse(2.8, 3.1, 3.9) + pulse(21.0, 21.3, 23.5) * 1.0
	var charge := win(6.7, 7.9) * (1.0 - win(8.4, 9.2))
	var fire := pulse(7.95, 8.05, 8.8)
	rex.jaw = 0.08 + roar * 0.55 + charge * 0.12 + fire * 0.2
	rex.head = roar * 0.35 - charge * 0.1
	rex.squash = -charge * 0.08 + fire * 0.06 - pulse(15.0, 15.15, 15.35) * 0.1 - pulse(17.6, 17.8, 18.0) * 0.12 + pulse(18.0, 18.2, 18.5) * 0.08
	rex.lean = -charge * 0.08 - fire * 0.25 + pulse(17.7, 18.25, 18.9) * 0.35 + pulse(14.9, 15.3, 16.0) * 0.15 - roar * 0.1
	rex.arm_f = -0.2 + roar * 0.9 + pulse(11.4, 11.7, 14.2) * 0.6 + pulse(21.0, 21.4, 24.5) * 0.3
	rex.arm_b = 0.25 + roar * 0.8 + pulse(11.4, 11.7, 14.2) * 0.5
	rex.tail = pulse(15.3, 15.65, 16.2) * -1.0
	# tail whip: dash in, spin, dash out
	var dash := win(15.0, 15.4) * (1.0 - win(16.2, 16.9))
	var chomp_in := win(17.75, 18.25) * (1.0 - win(18.9, 19.6))
	rex.offset = Vector3(dash * 1.7 + chomp_in * 1.9, pulse(15.25, 15.5, 15.85) * 0.35 + pulse(17.8, 18.05, 18.3) * 0.3, 0)
	var sp := win(15.35, 15.95)
	rex.rotation.y = 0.0
	rex.sway = 1.0 - (dash + chomp_in) * 0.7
	# chomp jaw
	if t > 17.75 and t < 18.6:
		rex.jaw = 0.08 + pulse(17.75, 18.18, 18.32) * 0.75
	rex.pose(dt)
	if sp > 0.0 and sp < 1.0:
		rex.rotate_y(sp * TAU)
	# ---- Tree ----
	var troar := pulse(10.0, 10.4, 11.6)
	var grab := pulse(11.7, 12.0, 13.8)
	var ko := 0.0
	if t > 19.0:
		var k: float = clamp((t - 19.0) / 0.95, 0.0, 1.0)
		ko = k * k * 1.42
		if t > 19.95:
			ko = 1.42 + sin(clamp((t - 19.95) / 0.5, 0.0, 1.0) * PI) * -0.12 * (1.0 - clamp((t - 19.95) / 0.5, 0.0, 1.0))
	tree.tilt = ko
	tree.arm_f = 0.1 + troar * 1.1 + grab * 0.8 - (0.6 if t > 19.0 else 0.0) * win(19.0, 19.5)
	tree.arm_b = -0.1 + troar * 0.9 + grab * 0.7
	tree.lean = -troar * 0.08 + grab * 0.18 + pulse(3.3, 3.6, 4.3) * 0.08
	tree.squash = troar * 0.06 - grab * 0.04
	tree.sway = 1.0 - (1.0 if t > 19.0 else 0.0)
	tree.offset = Vector3(-grab * 0.2, 0, 0)
	tree.pose(dt)

func _camera() -> void:
	var i := 0
	while i < keys.size() - 2 and t >= keys[i + 1][0]:
		i += 1
	var a = keys[i]
	var b = keys[i + 1]
	var u := ease_io((t - a[0]) / max(0.001, b[0] - a[0]))
	var pos: Vector3 = a[1].lerp(b[1], u)
	var tgt: Vector3 = a[2].lerp(b[2], u)
	var fov: float = lerp(float(a[3]), float(b[3]), u)
	var f := float(frame)
	var sh := Vector3(sin(f * 1.7) + sin(f * 3.1) * 0.5, cos(f * 2.3) + sin(f * 4.7) * 0.4, 0) * shake * 0.08
	cam.position = pos + sh
	cam.look_at(tgt + sh * 0.5, Vector3.UP)
	cam.fov = fov
	cam_attr.dof_blur_far_distance = pos.distance_to(tgt) + 5.0
	shake = move_toward(shake, 0.0, 0.025)

func _process(delta: float) -> void:
	if not ready_done:
		return
	frame += 1
	if frame % 10 == 0 and OS.get_environment("TF_DEBUG") != "":
		print("dbg frame=", frame, " t=", t, " ts=", Engine.time_scale, " hitstop=", hitstop)
	if hitstop > 0:
		hitstop -= 1
		Engine.time_scale = 0.04
	else:
		slowmo = 0.35 if (t > 18.22 and t < 18.75) else 1.0
		Engine.time_scale = slowmo
	t += delta
	while events.size() > 0 and t >= events[0][0]:
		var e = events.pop_front()
		e[1].call()
	for g in gems:
		if is_instance_valid(g):
			g.rotate_y(delta * 1.4)
			if g.get_meta("mesh"):
				g.get_meta("mesh").position.y = sin(t * 2.5 + g.position.x) * 0.05
	if orb_mi and is_instance_valid(orb_mi) and t < 8.6:
		var s := 0.05 + win(6.7, 7.95) * 0.32 + sin(t * 30.0) * 0.015
		orb_mi.scale = Vector3.ONE * (s / 0.05)
		orb_mi.global_position = muzzle()
		orb_light.global_position = muzzle()
		orb_light.light_energy = max(orb_light.light_energy, win(6.7, 7.95) * 8.0) if t < 8.0 else orb_light.light_energy
	if beam_mi and is_instance_valid(beam_mi) and t < 8.7:
		var w := 1.0 + sin(t * 60.0) * 0.12
		beam_mi.scale = Vector3(w, 1, w)
	arena.flicker(t * (3.0 if (t > 10.2 and t < 14.5) else 1.0))
	_pose_fighters(delta)
	_camera()
	if t >= END_T:
		Engine.time_scale = 1.0
		get_tree().quit()
