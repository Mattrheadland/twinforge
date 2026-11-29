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

var fov_kick := 0.0  # quick push-in on big hits

# First load on the web does a fast, covered rehearsal of the whole fight so the
# browser compiles every shader and particle program before anyone watches;
# the fight then restarts in place and plays with no first-use hitches.
# This happens once per page load.
var _probe_us := 0
static var _probe_mem := 0.0
static var warmed := false
static var runs: Array = []   # fps summaries of finished loops, newest last
var warming := false
var cover: CanvasLayer
const WARM_SPEED := 5.0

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
	cam_attr.dof_blur_far_enabled = not is_web() and RenderingServer.get_current_rendering_method() != "gl_compatibility"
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
	if arena.tier != "forward_plus":
		rex.add_blob(1.1, arena.soft_dot(128))
		tree.add_blob(0.8, arena.soft_dot(128))
	_hud()
	_events()
	if is_web():
		cam_attr.dof_blur_far_enabled = false
		var q = JavaScriptBridge.eval("window.location.search", true) if OS.has_feature("web") else OS.get_environment("TF_WEB_TEST")
		show_fps = typeof(q) == TYPE_STRING and "fps" in q
	if show_fps:
		fps_label = Label.new()
		fps_label.add_theme_font_size_override("font_size", 28)
		fps_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
		fps_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		fps_label.add_theme_constant_override("outline_size", 9)
		fps_label.position = Vector2(30, 880)
		fps_label.size = Vector2(1100, 170)
		fps_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		hud.add_child(fps_label)
	if is_web():
		# render the 3D at no more than ~1800 px across. Phone screens are far
		# denser than that (an iPhone 16 Pro is 2556 px wide), and the extra
		# pixels cost frame rate without being visible at arm's length.
		_fit_3d_resolution()
		get_tree().root.size_changed.connect(_fit_3d_resolution)
	if is_web() and not warmed:
		_reserve_memory()
	_remember_scene()
	if is_web() and not warmed and OS.get_environment("TF_NOWARM") == "":
		_start_warm()
	ready_done = true
	print("TwinForge Godot sample: renderer=", RenderingServer.get_current_rendering_method(), " adapter=", RenderingServer.get_video_adapter_name())

# ---------- HUD ----------
func _hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	word_font = font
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
	at(3.0, func(): word("ROAR!", rex.global_position + Vector3(0.6, 2.0, 0), Color(1.0, 0.5, 0.2), 0.9))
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
			o.hide()
	)
	at(6.1, func():
		var g = gems[1]
		var tw := create_tween()
		tw.tween_property(g, "global_position", muzzle(), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(g, "scale", Vector3.ONE * 0.3, 0.45)
		tw.tween_callback(func():
			fx.stars(muzzle(), 20)
			rex.flash = 0.8
			g.hide())
	)
	at(6.7, func():
		orb_mi = fx.orb(muzzle(), Color(1.0, 0.5, 0.12), 0.05)
		orb_light = fx.light(muzzle(), Color(1.0, 0.55, 0.2), 0.0, 7.0, not arena.lite)
		var p := fx.burst(muzzle(), {"amount": 120, "life": 0.6, "explode": 0.0, "speed": 0.1, "shape_r": 1.4, "size": 0.8, "trail": true, "trail_life": 0.08, "energy": 5.0, "gravity": Vector3.ZERO,
			"cols": [Color(1, 0.6, 0.2, 0), Color(1, 0.7, 0.3, 1), Color(1, 1, 0.9, 1)], "offs": [0.0, 0.3, 1.0]})
		p.one_shot = false
		(p.process_material as ParticleProcessMaterial).radial_velocity_min = -3.5
		(p.process_material as ParticleProcessMaterial).radial_velocity_max = -2.5
		get_tree().create_timer(1.2).timeout.connect(func(): p.emitting = false)
		word("REX CANNON!", rex.global_position + Vector3(0.2, 1.95, 0), Color(1.0, 0.6, 0.15), 0.85, 1.2)
	)
	at(8.0, func():
		show_banner("", Color.WHITE, 0.0)
		banner.modulate.a = 0.0
		beam_mi = fx.beam(muzzle(), tree_mid(), Color(1.0, 0.5, 0.12), 0.2)
		orb_light.light_energy = 12.0
		fov_kick = -7.0
		shake = 0.6
		hitstop = 4
		var hit := tree_mid() + Vector3(-0.35, 0, 0.1)
		fx.sparks(hit, Color(1.0, 0.55, 0.15), 140)
		fx.smoke(hit, Color(0.3, 0.22, 0.28), 30, 2.4)
		fx.shockwave(hit, cam, 5.0, 0.6)
		fx.ground_ring(Vector3(TREE_X, 0, 0), Color(1.0, 0.5, 0.15), 5.0)
		fx.scorch(Vector3(TREE_X - 0.6, 0, 0), 2.6)
		fx.debris(Vector3(TREE_X - 0.4, 0.3, 0), 30)
		var fl := fx.light(hit, Color(1.0, 0.6, 0.25), 25.0, 10.0, not arena.lite)
		var ftw := create_tween()
		ftw.tween_property(fl, "light_energy", 0.0, 0.7)
		ftw.tween_callback(fl.hide)
		word("BOOM!", hit + Vector3(0, 1.1, 0.4), Color(1.0, 0.8, 0.15), 1.2)
		kick(tree, 1.0)
		damage("tree", 0.55)
	)
	at(8.7, func():
		var tw := create_tween().set_parallel(true)
		tw.tween_method(func(v): beam_mi.material_override.set_shader_parameter("alpha", v), 1.0, 0.0, 0.4)
		tw.tween_property(beam_mi, "scale", Vector3(0.1, 1, 0.1), 0.4)
		tw.tween_property(orb_mi, "scale", Vector3.ONE * 0.01, 0.4)
		tw.tween_property(orb_light, "light_energy", 0.0, 0.5)
		# faded-out flashes and beams are hidden, not left in the scene: a light
		# at zero brightness still costs a lighting pass over everything near it
		tw.chain().tween_callback(func():
			orb_light.hide()
			beam_mi.hide()
			orb_mi.hide())
	)
	at(10.2, func():
		word("HAUNTED FOREST!", tree.global_position + Vector3(-0.3, 2.2, 0), Color(0.8, 0.55, 1.0), 0.85, 1.3)
		fx.ghosts(Vector3(0, 0.4, 0), 4.0)
		var tw := create_tween().set_parallel(true)
		tw.tween_method(func(v): arena.sky_mat.set_shader_parameter("tint", v), 0.0, 1.0, 1.2)
		tw.tween_property(arena.env, "volumetric_fog_albedo", Color(0.75, 0.5, 1.0), 1.2)
		tw.tween_property(arena.env, "fog_light_color", Color(0.38, 0.18, 0.55), 1.2)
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
		word("BATTLE ARMOR!", rex.global_position + Vector3(0.3, 2.5, 0), Color(0.55, 0.85, 1.0), 0.85, 1.0)
		var sl := fx.light(rex.global_position + Vector3(0, 1.0, 0.8), Color(0.4, 0.75, 1.0), 4.0, 6.0)
		get_tree().create_timer(2.8).timeout.connect(func():
			var stw := create_tween()
			stw.tween_property(sl, "light_energy", 0.0, 0.4)
			stw.tween_callback(sl.hide))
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
		word("ROOT GRAB!", tree.global_position + Vector3(-0.5, 2.0, 0), Color(1.0, 0.55, 0.2), 0.8)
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
			tw.tween_callback(r.hide)
	)
	at(14.2, func():
		var stw := create_tween()
		stw.tween_method(func(v): shield_mi.material_override.set_shader_parameter("alpha", v), 0.6, 0.0, 0.4)
		stw.tween_callback(shield_mi.hide)
		var tw := create_tween().set_parallel(true)
		tw.tween_method(func(v): arena.sky_mat.set_shader_parameter("tint", v), 1.0, 0.0, 1.6)
		tw.tween_property(arena.env, "volumetric_fog_albedo", Color(0.55, 0.6, 0.9), 1.6)
		tw.tween_property(arena.env, "fog_light_color", Color(0.12, 0.16, 0.38) if arena.tier == "forward_plus" else Color(0.2, 0.24, 0.5), 1.6)
		tw.tween_property(arena.env, "volumetric_fog_emission", Color(0.015, 0.02, 0.06), 1.6)
		tw.tween_property(arena.moon, "light_color", Color(0.62, 0.72, 1.0), 1.6)
		tw.tween_method(func(v): tree.mat.set_shader_parameter("emit_energy", v), 9.0, 3.0, 1.0)
	)
	at(15.0, func(): word("TAIL WHIP!", rex.global_position + Vector3(0.3, 2.2, 0), Color(1.0, 0.45, 0.25), 0.8))
	at(15.75, func():
		var hit := tree_mid() + Vector3(-0.4, -0.2, 0.2)
		fx.sparks(hit, Color(1.0, 0.45, 0.2), 90)
		fx.leaves(tree.global_position + Vector3(0, 1.8, 0), 50)
		word("WHAP!", hit + Vector3(0, 1.0, 0.4), Color(1.0, 0.5, 0.2), 1.0)
		fx.shockwave(hit, cam, 3.0, 0.4)
		kick(tree, 0.8)
		shake = 0.35
		fov_kick = -6.0
		hitstop = 3
		damage("tree", 0.35)
	)
	at(17.6, func(): word("MEGA CHOMP!", rex.global_position + Vector3(0.6, 2.1, 0.3), Color(1.0, 0.8, 0.15), 0.8, 0.7))
	at(18.3, func():
		var hit := tree_mid() + Vector3(-0.35, 0.2, 0.15)
		fx.sparks(hit, Color(1.0, 0.85, 0.3), 80)
		fx.stars(hit, 40)
		fx.shockwave(hit, cam, 6.0, 0.7)
		word("CHOMP!", hit + Vector3(0.1, 0.9, 0.5), Color(1.0, 0.85, 0.15), 1.5, 1.3)
		var fl := fx.light(hit, Color(1.0, 0.85, 0.4), 20.0, 8.0, not arena.lite)
		var ftw := create_tween()
		ftw.tween_property(fl, "light_energy", 0.0, 0.6)
		ftw.tween_callback(fl.hide)
		kick(tree, 1.2)
		shake = 0.7
		fov_kick = -8.0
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
		word("ROAR!", rex.global_position + Vector3(0.9, 1.8, 0), Color(1.0, 0.5, 0.2), 1.0)
	)
	at(21.9, func():
		fx.confetti(Vector3(-5.0, 0.2, 1.5))
		fx.confetti(Vector3(0.5, 0.2, 1.5))
	)
	events.sort_custom(func(a, b): return a[0] < b[0])

# One attack swing: wind-up back to -wind, a fast strike that overshoots past 1,
# a short hold, then an eased recovery to 0. Gives anticipation, follow-through
# and recovery instead of a single snap pose.
func swing(t0: float, wind_t: float, strike_t: float, hold_t: float, rec_t: float, wind := 0.35) -> float:
	var t1 := t0 + wind_t
	var t2 := t1 + strike_t
	var t3 := t2 + hold_t
	var t4 := t3 + rec_t
	if t < t0 or t > t4:
		return 0.0
	if t < t1:
		return -wind * ease_io((t - t0) / wind_t)
	if t < t2:
		var u := (t - t1) / strike_t
		var back := 1.0 + 2.2 * pow(u - 1.0, 3) + 1.2 * pow(u - 1.0, 2)  # ease-out with overshoot
		return lerp(-wind, 1.0, back)
	if t < t3:
		return 1.0
	return 1.0 - ease_io((t - t3) / rec_t)

func _pose_fighters(dt: float) -> void:
	# ---- Rex ----
	var roar := swing(2.75, 0.25, 0.18, 0.5, 0.45, 0.4) + swing(20.9, 0.3, 0.2, 2.0, 0.8, 0.3)
	var charge := win(6.7, 7.9) * (1.0 - win(8.0, 8.15))
	var recoil := swing(7.95, 0.01, 0.1, 0.25, 0.9, 0.0)  # cannon kick-back
	var whip := swing(14.7, 0.3, 0.25, 0.35, 0.9, 0.55)    # crouch, dash and spin, recover
	var bite := swing(17.45, 0.35, 0.45, 0.25, 0.9, 0.5)    # rear back, lunge, bite, recover
	rex.jaw = 0.08 + max(roar, 0.0) * 0.6 + charge * 0.15 + recoil * 0.25
	rex.head = max(roar, 0.0) * 0.38 - charge * 0.12 - recoil * 0.2
	rex.squash = -charge * 0.08 + recoil * 0.06 + min(whip, 0.0) * 0.25 + min(bite, 0.0) * 0.2 + max(bite, 0.0) * 0.05
	rex.lean = -charge * 0.1 - recoil * 0.32 + whip * 0.18 + bite * 0.42 - roar * 0.12
	rex.arm_f = -0.2 + roar * 0.9 + pulse(11.4, 11.7, 14.2) * 0.6 + whip * 0.4 - bite * 0.3
	rex.arm_b = 0.25 + roar * 0.8 + pulse(11.4, 11.7, 14.2) * 0.5 + whip * 0.3 - bite * 0.25
	rex.tail = whip * -1.3 + charge * 0.3 + bite * 0.4
	# tail whip: dash in, spin, dash out
	var dash := win(15.0, 15.4) * (1.0 - win(16.2, 16.9))
	var chomp_in := win(17.75, 18.25) * (1.0 - win(18.9, 19.6))
	rex.offset = Vector3(dash * 1.7 + chomp_in * 1.9 - recoil * 0.3 - max(-bite, 0.0) * 0.25, pulse(15.25, 15.5, 15.85) * 0.35 + pulse(17.8, 18.05, 18.3) * 0.3, 0)
	var sp := win(15.35, 15.95)
	sp = 1.0 - pow(1.0 - sp, 2.2)  # fast start, slowing finish
	rex.rotation.y = 0.0
	rex.sway = 1.0 - (dash + chomp_in) * 0.7
	# chomp jaw: wide open on the wind-up, slam shut on the bite
	if t > 17.45 and t < 19.0:
		rex.jaw = 0.08 + win(17.45, 17.8) * 0.85 * (1.0 - win(18.22, 18.3)) + pulse(18.3, 18.4, 18.7) * 0.1
	rex.pose(dt)
	if sp > 0.0 and sp < 1.0:
		rex.rotate_y(sp * TAU)
	# ---- Tree ----
	var troar := swing(9.95, 0.3, 0.2, 0.6, 0.6, 0.3)
	var grab := swing(11.35, 0.35, 0.2, 1.6, 0.7, 0.6)  # arms up, slam down, hold, recover
	var ko := 0.0
	if t > 19.0:
		var k: float = clamp((t - 19.0) / 0.95, 0.0, 1.0)
		ko = k * k * 1.42
		if t > 19.95:
			ko = 1.42 + sin(clamp((t - 19.95) / 0.5, 0.0, 1.0) * PI) * -0.12 * (1.0 - clamp((t - 19.95) / 0.5, 0.0, 1.0))
	tree.tilt = ko
	tree.arm_f = 0.1 + troar * 1.1 - grab * 0.9 + max(-grab, 0.0) * 2.4 - (0.6 if t > 19.0 else 0.0) * win(19.0, 19.5)
	tree.arm_b = -0.1 + troar * 0.9 - grab * 0.8 + max(-grab, 0.0) * 2.0
	tree.lean = -troar * 0.1 + grab * 0.22 + pulse(3.3, 3.6, 4.3) * 0.08
	tree.squash = troar * 0.06 - max(grab, 0.0) * 0.06 + max(-grab, 0.0) * 0.08
	tree.sway = 1.0 - (1.0 if t > 19.0 else 0.0)
	tree.offset = Vector3(-max(grab, 0.0) * 0.2, 0, 0)
	tree.pose(dt)

# ---------- camera ----------
# Shots run back to back (a new shot is a cut). Inside a shot the camera moves:
# cranes, orbits around a fighter, over-the-shoulder views and tracking moves.
# Every shot lasts at least a second so the youngest players can follow it,
# and the question shot stays steady and wide so answering is never slowed.
func orbit(center: Vector3, r: float, h: float, a_deg: float) -> Vector3:
	var a := deg_to_rad(a_deg)
	return center + Vector3(sin(a) * r, h, cos(a) * r)

func shot() -> Array:  # [position, look-at, fov]
	var R := Vector3(REX_X, 0, 0)
	var T := Vector3(TREE_X, 0, 0)
	var rx: float = rex.global_position.x
	if t < 3.0:  # establishing crane down into the clearing
		var u := ease_io(t / 3.0)
		return [Vector3(0, 6.5, 16.0).lerp(Vector3(-1.2, 2.5, 9.6), u), Vector3(0, 1.5, -2.0).lerp(Vector3(-0.8, 1.3, 0), u), lerp(46.0, 40.0, u)]
	if t < 4.1:  # roar: low push toward Rex's face from the tree's side
		var u := ease_io((t - 3.0) / 1.1)
		return [orbit(R + Vector3(0, 1.2, 0), lerp(3.8, 3.2, u), 0.2, lerp(62.0, 40.0, u)), R + Vector3(0.6, 1.7, 0), 38.0]
	if t < 6.45:  # question: steady, wide and readable
		var u := ease_io((t - 4.1) / 2.35)
		return [Vector3(0, 1.9, 8.4).lerp(Vector3(0, 1.85, 8.0), u), Vector3(0, 1.25, 0), 40.0]
	if t < 7.95:  # charge: sweep around Rex from the front to behind his shoulder
		var u := ease_io((t - 6.45) / 1.5)
		return [orbit(R + Vector3(0, 1.3, 0), lerp(4.4, 3.4, u), lerp(0.4, 0.9, u), lerp(55.0, -62.0, u)), R + Vector3(0.6, 1.7, 0).lerp(T + Vector3(0, 1.3, 0), u * 0.5), lerp(38.0, 36.0, u)]
	if t < 8.7:  # fire: over the shoulder down the beam
		var u := ease_io((t - 7.95) / 0.75)
		return [(R + Vector3(-2.2, 2.3, 1.7)).lerp(R + Vector3(-1.7, 2.15, 1.45), u), T + Vector3(0, 1.3, 0), 36.0]
	if t < 10.1:  # reaction: side view trucking toward the tree
		var u := ease_io((t - 8.7) / 1.4)
		return [Vector3(1.6, 1.8, 7.0).lerp(Vector3(0.6, 1.8, 6.6), u), Vector3(0.9, 1.3, 0).lerp(Vector3(0.4, 1.3, 0), u), 42.0]
	if t < 11.4:  # haunted forest: from behind the tree's shoulder toward Rex
		var u := ease_io((t - 10.1) / 1.3)
		return [orbit(T + Vector3(0, 1.3, 0), 3.4, lerp(0.6, 1.0, u), lerp(62.0, 92.0, u)), R + Vector3(0, 1.1, 0), lerp(40.0, 38.0, u)]
	if t < 14.6:  # armor and roots: high three-quarter view, slow drift
		var u := ease_io((t - 11.4) / 3.2)
		return [Vector3(2.8, 3.4, 6.4).lerp(Vector3(1.6, 2.7, 6.7), u), Vector3(-1.8, 0.9, 0).lerp(Vector3(-1.6, 1.1, 0), u), 44.0]
	if t < 16.4:  # tail whip: track alongside Rex as he dashes in
		var u := ease_io((t - 14.6) / 1.8)
		return [Vector3(rx + lerp(-0.4, 1.4, u), 1.35, lerp(6.6, 5.6, u)), Vector3(rx + 1.3, 1.1, 0), 40.0]
	if t < 17.45:  # reset to the side
		var u := ease_io((t - 16.4) / 1.05)
		return [Vector3(0.6, 1.5, 7.6).lerp(Vector3(0.2, 1.45, 7.2), u), Vector3(0.3, 1.1, 0), 38.0]
	if t < 18.2:  # chomp wind-up: low and close on Rex
		var u := ease_io((t - 17.45) / 0.75)
		return [orbit(Vector3(rx, 1.2, 0), lerp(4.8, 4.1, u), 0.35, lerp(70.0, 54.0, u)), Vector3(rx + 1.1, 1.45, 0), 38.0]
	if t < 19.0:  # the bite: behind Rex's shoulder, swinging round in slow motion
		var u := ease_io((t - 18.2) / 0.8)
		return [orbit(Vector3(0.6, 1.2, 0), 3.4, 0.5, lerp(-78.0, -40.0, u)), T + Vector3(-0.5, 1.3, 0), 37.0]
	if t < 20.8:  # knockout: side view following the fall
		var u := ease_io((t - 19.0) / 1.8)
		return [Vector3(1.5, 1.5, 6.6).lerp(Vector3(2.0, 1.4, 6.1), u), Vector3(2.1, 0.85, 0).lerp(Vector3(2.5, 0.7, 0), u), 40.0]
	# victory: slow hero orbit around Rex
	var v := ease_io((t - 20.8) / (END_T - 20.8))
	return [orbit(R + Vector3(0, 1.0, 0), lerp(4.6, 3.8, v), 0.45, lerp(12.0, 68.0, v)), R + Vector3(0.3, 1.45, 0), lerp(38.0, 33.0, v)]

func _camera() -> void:
	var s := shot()
	var pos: Vector3 = s[0]
	var tgt: Vector3 = s[1]
	var f := float(frame)
	var sh := Vector3(sin(f * 1.7) + sin(f * 3.1) * 0.5, cos(f * 2.3) + sin(f * 4.7) * 0.4, 0) * shake * 0.08
	cam.position = pos + sh
	cam.look_at(tgt + sh * 0.5, Vector3.UP)
	cam.fov = float(s[2]) + fov_kick
	cam_attr.dof_blur_far_distance = pos.distance_to(tgt) + 5.0
	shake = move_toward(shake, 0.0, 0.025)
	fov_kick = move_toward(fov_kick, 0.0, 0.6)

var show_fps := false

func is_web() -> bool:
	# TF_WEB_TEST lets the web-only paths (loop, fps readout) run in a desktop test
	return OS.has_feature("web") or OS.get_environment("TF_WEB_TEST") != ""
var fps_label: Label
var _last_us := 0
var _worst_ms := 0.0
var _fps_timer := 0.0
var _ending := false

# ---------- fps readout (?fps) ----------
# Line 1: this second's fps and slowest frame. Line 2: the whole fight so far
# (average, lowest one-second fps, slowest frame and the moment it happened).
# Line 3: the last finished loop. Every frame over 40 ms is also printed to the
# browser console with the moment it happened in.
var _n_frames := 0
var _sum_ms := 0.0
var _sec_frames := 0
var _low_fps := 999.0
var _run_worst := 0.0
var _run_worst_at := ""
var _hitches: Array = []
var _dips := {}

func moment() -> String:
	var names := [[3.0, "intro"], [4.2, "roar"], [6.45, "question"], [8.0, "cannon charge"], [8.7, "cannon hit"],
		[10.2, "tree reacts"], [11.5, "haunted forest"], [11.9, "battle armor"], [14.6, "root grab"],
		[15.75, "tail whip"], [17.45, "whap hit"], [18.3, "mega chomp"], [19.95, "chomp hit"], [21.2, "knockout"]]
	for n in names:
		if t < n[0]:
			return n[1]
	return "win"

func _fps_tick() -> void:
	var now := Time.get_ticks_usec()
	if _last_us > 0 and not warming:
		var ms := (now - _last_us) / 1000.0
		_worst_ms = max(_worst_ms, ms)
		_fps_timer += ms / 1000.0
		_sec_frames += 1
		_n_frames += 1
		_sum_ms += ms
		if ms > _run_worst:
			_run_worst = ms
			_run_worst_at = "%s, %.1fs" % [moment(), t]
		if ms > 40.0:
			_hitches.append("%d ms at %s (%.1fs)" % [int(ms), moment(), t])
			_dips[moment()] = _dips.get(moment(), 0) + 1
			print("TwinForge hitch: %d ms at %s (t=%.1f)" % [int(ms), moment(), t])
	_last_us = now
	if _fps_timer >= 1.0:
		var sec_fps := _sec_frames / _fps_timer
		if t > 1.5:  # the first second includes the scene starting up
			_low_fps = min(_low_fps, sec_fps)
		var lines := ["%d fps  ·  slowest %d ms" % [roundi(sec_fps), int(_worst_ms)]]
		if _n_frames > 0:
			lines.append("fight: avg %d fps  ·  low %d  ·  slowest %d ms (%s)" % [roundi(1000.0 * _n_frames / max(_sum_ms, 1.0)), roundi(_low_fps if _low_fps < 999.0 else sec_fps), int(_run_worst), _run_worst_at])
		if runs.size() > 0:
			lines.append("last loop: " + str(runs[-1]))
		fps_label.text = "\n".join(lines)
		_fps_timer = 0.0
		_worst_ms = 0.0
		_sec_frames = 0

func _save_run() -> void:
	if _n_frames == 0:
		return
	var summary := "avg %d fps · low %d · slowest %d ms (%s) · %d frames over 40 ms" % [roundi(1000.0 * _n_frames / max(_sum_ms, 1.0)), roundi(_low_fps if _low_fps < 999.0 else 0.0), int(_run_worst), _run_worst_at, _hitches.size()]
	var keys := _dips.keys()
	keys.sort_custom(func(a, b): return _dips[a] > _dips[b])
	var parts := []
	for k in keys.slice(0, 4):
		parts.append("%s %d" % [k, _dips[k]])
	if parts.size() > 0:
		summary += "\nslow frames by moment: " + ", ".join(parts)
	runs.append(summary)
	print("TwinForge loop %d: %s" % [runs.size(), summary])
	for h in _hitches:
		print("  ", h)

func _fit_3d_resolution() -> void:
	var w := float(DisplayServer.window_get_size().x)
	get_viewport().scaling_3d_scale = clamp(1800.0 / max(w, 1.0), 0.5, 0.8)

# ---------- first-load rehearsal ----------
# Grow the page's memory once, behind the loading screen, then hand it back.
# A web page's memory only grows, never shrinks, so the space stays ready for
# later fights; growing it mid-fight instead can stall a phone for seconds.
static var _reserved := false
func _reserve_memory() -> void:
	if _reserved:
		return
	_reserved = true
	var block := PackedByteArray()
	block.resize(128 * 1048576)
	block.clear()

func _start_warm() -> void:
	warming = true
	cover = CanvasLayer.new()
	cover.layer = 100
	add_child(cover)
	var bg := ColorRect.new()
	bg.color = Color(0.078, 0.067, 0.102)
	bg.size = Vector2(1920, 1080)
	cover.add_child(bg)
	var l := Label.new()
	l.text = "Getting the battle ready..."
	l.add_theme_font_override("font", word_font)
	l.add_theme_font_size_override("font_size", 64)
	l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.31))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(1920, 1080)
	cover.add_child(l)
	print("TwinForge: rehearsing the fight once to compile shaders")

func _process(delta: float) -> void:
	if not ready_done:
		return
	if show_fps:
		_fps_tick()
	frame += 1
	var _pnow := Time.get_ticks_usec()
	var _pms := (_pnow - _probe_us) / 1000.0
	_probe_us = _pnow
	if OS.get_environment("TF_PROBE") != "":
		var mm: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		if mm - _probe_mem > 0.4:
			print("mem +%.1f MB -> %.1f at t=%.2f (%s) frame ms=%.0f" % [mm - _probe_mem, mm, t, moment(), _pms])
		_probe_mem = mm
	if OS.get_environment("TF_PROBE") != "" and ((t > 7.6 and t < 8.6) or (t > 15.5 and t < 16.3)):
		print("probe t=%.2f ms=%.0f draws=%d objs=%d prims=%d" % [t, _pms, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	if frame % 10 == 0 and OS.get_environment("TF_DEBUG") != "":
		print("dbg frame=", frame, " t=", t, " ts=", Engine.time_scale, " hitstop=", hitstop)
	if warming:
		hitstop = 0
		Engine.time_scale = WARM_SPEED
	elif hitstop > 0:
		hitstop -= 1
		Engine.time_scale = 0.04
	else:
		slowmo = 0.35 if (t > 18.22 and t < 18.75) else 1.0
		Engine.time_scale = slowmo
	t += delta
	while events.size() > 0 and t >= events[0][0]:
		var e = events.pop_front()
		var _e0 := Time.get_ticks_usec()
		e[1].call()
		if OS.get_environment("TF_PROBE") != "":
			print("event %.2f took %.1f ms%s" % [e[0], (Time.get_ticks_usec() - _e0) / 1000.0, " (rehearsal)" if warming else ""])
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
	_layout_words()
	if t >= END_T and not _ending:
		_ending = true
		Engine.time_scale = 1.0
		if warming:
			warmed = true
			print("TwinForge: rehearsal done in %.1f s" % (Time.get_ticks_msec() / 1000.0))
			_restart.call_deferred()
			return
		if show_fps:
			_save_run()
		if is_web():
			# the web preview loops: replay the fight after a short pause
			get_tree().create_timer(1.5, true, false, true).timeout.connect(_restart)
		else:
			get_tree().quit()

# ---------- replay in place ----------
# The web preview loops the fight. It used to reload the whole scene for each
# loop, which threw away and rebuilt the forest, both toys, their textures and
# every material, and on a phone that rebuild could stall a later loop for
# seconds. Now the scene is built once: at the end of a loop only the things
# the fight itself added are removed, and everything else is put back to how
# it started.
var _keep := {}
var _home := {}

func _remember_scene() -> void:
	_keep.clear()
	_mark(self)
	rex.remember()
	tree.remember()
	var tint = arena.sky_mat.get_shader_parameter("tint")
	_home = {"fog_albedo": arena.env.volumetric_fog_albedo, "fog_light": arena.env.fog_light_color,
		"fog_emit": arena.env.volumetric_fog_emission, "moon": arena.moon.light_color,
		"tint": tint if tint != null else 0.0}

func _mark(n: Node) -> void:
	_keep[n.get_instance_id()] = true
	for c in n.get_children():
		_mark(c)

func _sweep(n: Node) -> int:
	var gone := 0
	for c in n.get_children():
		if c.has_meta("pooled"):
			continue  # reused effect nodes stay for the next loop (fx.reset_slots hides them)
		if _keep.has(c.get_instance_id()):
			gone += _sweep(c)
		else:
			c.queue_free()
			gone += 1
	return gone

func _restart() -> void:
	for tw in get_tree().get_processed_tweens():
		tw.kill()
	var gone := _sweep(self)
	fx.reset_slots()
	cover = null
	t = 0.0
	frame = 0
	shake = 0.0
	hitstop = 0
	slowmo = 1.0
	spin = 0.0
	fov_kick = 0.0
	hp = {"rex": 1.0, "tree": 1.0}
	gems = []
	words = []
	for wl in _word_pool:
		_free_word(wl)
	root_meshes = []
	orb_mi = null
	orb_light = null
	beam_mi = null
	shield_mi = null
	rex.reset()
	tree.reset()
	arena.env.volumetric_fog_albedo = _home.fog_albedo
	arena.env.fog_light_color = _home.fog_light
	arena.env.volumetric_fog_emission = _home.fog_emit
	arena.moon.light_color = _home.moon
	arena.sky_mat.set_shader_parameter("tint", _home.tint)
	for side in bars:
		var b = bars[side]
		b.fill.size.x = 740.0
		b.fill.position.x = b.x
		b.style.bg_color = Color(1.0, 0.82, 0.15)
	banner.text = ""
	banner.modulate.a = 0.0
	banner.scale = Vector2.ONE
	_ending = false
	warming = false
	Engine.time_scale = 1.0
	_last_us = 0
	_worst_ms = 0.0
	_fps_timer = 0.0
	_n_frames = 0
	_sum_ms = 0.0
	_sec_frames = 0
	_low_fps = 999.0
	_run_worst = 0.0
	_run_worst_at = ""
	_hitches = []
	_dips = {}
	events = []
	_events()
	if OS.get_environment("TF_PROBE") != "":
		print("restart: removed %d nodes; objects=%d nodes=%d resources=%d static=%.1f MB video=%.1f MB tex=%.1f MB buf=%.1f MB" % [gone,
			Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])

# ---------- comic words ----------
# Move names and hit words live on the HUD, pinned to a point in the world but
# kept inside the screen and out of each other's way, so the moving camera
# never cuts them off or stacks them.
var words: Array = []
var word_font: FontVariation

var _word_pool: Array = []

# Word labels are reused from loop to loop, so a hit word never adds or frees a node.
func _take_word_label() -> Label:
	for l in _word_pool:
		if l.get_meta("free", false):
			l.set_meta("free", false)
			return l
	var n := Label.new()
	n.add_theme_font_override("font", word_font)
	n.add_theme_color_override("font_outline_color", Color(0.078, 0.067, 0.102))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.set_meta("pooled", true)
	n.set_meta("free", false)
	n.visible = false
	hud.add_child(n)
	_word_pool.append(n)
	return n

func _free_word(l: Label) -> void:
	l.visible = false
	l.set_meta("free", true)

func word(text: String, at: Vector3, col: Color, size := 1.0, life := 1.1) -> void:
	var l := _take_word_label()
	l.text = text
	var fs := int(clamp(95.0 * size, 64.0, 136.0))
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", int(fs * 0.3))
	l.modulate.a = 1.0
	l.size = Vector2.ZERO
	l.size = l.get_minimum_size()
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2.ONE * 0.1
	l.visible = false
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * 1.22, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.1)
	tw.tween_interval(max(0.0, life - 0.22))
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(_free_word.bind(l))
	words = words.filter(func(w): return w.l != l)
	words.append({"l": l, "at": at, "t0": t, "life": life, "placed": false})

func _layout_words() -> void:
	var vis := get_viewport().get_visible_rect()
	var area := Rect2(vis.position + Vector2(28, 160), vis.size - Vector2(56, 160 + 70))
	var taken: Array = []
	if banner.text != "" and banner.modulate.a > 0.05:
		var bw: float = banner.get_minimum_size().x
		taken.append(Rect2(960.0 - bw * 0.5 - 20.0, 175.0, bw + 40.0, 130.0))
	var keep: Array = []
	for w in words:
		if not is_instance_valid(w.l) or w.l.get_meta("free", false):
			continue
		var l: Label = w.l
		keep.append(w)
		var rise: float = clamp((t - w.t0) / max(0.1, w.life), 0.0, 1.0) * 0.5
		var anchor: Vector3 = w.at + Vector3(0, rise, 0)
		var sz: Vector2 = l.size
		var c: Vector2
		if cam.is_position_behind(anchor):
			c = l.position + sz * 0.5 if w.placed else area.get_center()
		else:
			c = cam.unproject_position(anchor)
		var r := Rect2(c - sz * 0.5, sz)
		r.position = r.position.clamp(area.position, area.end - sz)
		for k in 3:
			var moved := false
			for o in taken:
				if r.intersects(o):
					var below: float = o.end.y + 8.0
					if below + sz.y <= area.end.y:
						r.position.y = below
					else:
						r.position.y = o.position.y - sz.y - 8.0
					r.position = r.position.clamp(area.position, area.end - sz)
					moved = true
			if not moved:
				break
		taken.append(r)
		if w.placed:
			l.position = l.position.lerp(r.position, 0.4)
		else:
			l.position = r.position
			w.placed = true
			l.visible = true
	words = keep

