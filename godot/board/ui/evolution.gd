## The full-screen Forge-Up moment (one track for every mode, board_core/progress.gd):
## the screen goes dark, the toy spins up on a beam of light, a flash, and it lands in
## its new form with the new gear on.
## Rendered in its own little world so the board keeps its state underneath.
## The little world is built once (prepare(), from the board's warm-up) and reused: each
## evolution only shows it, swaps in the toy and resets the animation.
class_name Evolution
extends RefCounted

const NAMES := ["", "Spark", "Gold", "Crown"]
const COLS := [Color.WHITE, Color("#7FE8FF"), Color("#FFD23A"), Color("#FFE27A")]

## The reusable scene: layer, root, bg, svc, vp, world, rim, beam, beam_mesh, parts,
## part_mesh, flash, title, ok, ok_flag, figs (hero id -> Node3D), host.
static var _rig := {}

static func _web() -> bool:
	return OS.has_feature("web")

## Build the evolution scene once, hidden, under `game`. Safe to call again.
static func prepare(game: Node) -> Dictionary:
	if not _rig.is_empty() and is_instance_valid(_rig.get("layer")) and _rig.get("host") == game:
		return _rig
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.visible = false
	game.add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.08, 0.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(bg)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	svc.modulate.a = 0.0
	root.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	# MSAA and glow cost a phone a lot on a full-screen viewport; the web build goes without
	vp.msaa_3d = Viewport.MSAA_DISABLED if _web() else Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	svc.add_child(vp)
	var w := Node3D.new()
	vp.add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#B8C4F0")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = not _web()
	env.glow_intensity = 1.0
	env.glow_bloom = 0.2
	env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, -35, 0)
	key.light_energy = 1.3
	w.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(0, 2.2, -2.2)
	rim.light_energy = 3.0
	rim.omni_range = 6.0
	w.add_child(rim)
	# pedestal and a beam of light
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Art.add_prism(st, Vector3(0, -0.22, 0), 1.0, 0.9, 0.22, 32, Color("#2A3266"), Color("#3A4588"))
	Art.mesh_instance(st.commit(), Art.vmat(0.4, 0.3), w)
	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.1
	bm.bottom_radius = 0.7
	bm.height = 8.0
	bm.cap_top = false
	bm.cap_bottom = false
	beam.mesh = bm
	beam.position.y = 4.0
	beam.scale = Vector3(0.01, 1, 0.01)
	w.add_child(beam)
	var parts := CPUParticles3D.new()
	parts.amount = 90
	parts.lifetime = 1.4
	parts.emitting = false
	parts.one_shot = true
	parts.explosiveness = 0.9
	var pm := SphereMesh.new()
	pm.radius = 0.06
	pm.height = 0.12
	pm.radial_segments = 6
	pm.rings = 3
	parts.mesh = pm
	parts.direction = Vector3.UP
	parts.spread = 180
	parts.initial_velocity_min = 2.5
	parts.initial_velocity_max = 5.0
	parts.gravity = Vector3(0, -3, 0)
	parts.position.y = 0.9
	w.add_child(parts)
	var cam := Camera3D.new()
	cam.fov = 38
	w.add_child(cam)
	cam.position = Vector3(0, 1.9, 6.4)
	cam.look_at(Vector3(0, 0.55, 0), Vector3.UP)
	cam.current = true
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)
	var title := UIStyle.label("", 96, COLS[1], 16)
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 40
	title.offset_bottom = 170
	root.add_child(title)
	var ok := UIStyle.button("Wow!", UIStyle.GOLD, Vector2(260, 110), 50)
	ok.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	ok.offset_left = -130
	ok.offset_right = 130
	ok.offset_top = -150
	ok.offset_bottom = -40
	ok.visible = false
	root.add_child(ok)
	var ok_flag := [false]
	ok.pressed.connect(func(): ok_flag[0] = true)
	_rig = {"host": game, "layer": layer, "root": root, "bg": bg, "svc": svc, "vp": vp, "world": w,
		"rim": rim, "beam": beam, "beam_mesh": bm, "parts": parts, "part_mesh": pm, "flash": flash,
		"title": title, "ok": ok, "ok_flag": ok_flag, "figs": {}, "cam": cam}
	return _rig

## The toy for `hero` in the evolution world (built once per toy, hidden between uses).
static func _fig(r: Dictionary, hero: String) -> Node3D:
	var figs: Dictionary = r.figs
	var fig: Node3D = figs.get(hero)
	if fig == null or not is_instance_valid(fig):
		fig = Figures.hero(hero, 1.6)
		(r.world as Node3D).add_child(fig)
		figs[hero] = fig
	for k in figs:
		var other: Node3D = figs[k]
		if is_instance_valid(other):
			other.visible = other == fig
	fig.position = Vector3.ZERO
	fig.rotation = Vector3.ZERO
	# frame the whole toy, crown and spin included: a tall toy (Rex, Czernobog) gets the
	# camera pulled back and up; a standard toy keeps the shot it was laid out for
	var cam: Camera3D = r.get("cam")
	if cam and is_instance_valid(cam):
		var over := maxf(float(fig.get_meta("height", 1.6)) * 1.25 + 0.6 - 2.6, 0.0)
		cam.position = Vector3(0, 1.9 + over * 0.45, 6.4 + over * 1.9)
		cam.look_at(Vector3(0, 0.55 + over * 0.45, 0), Vector3.UP)
	return fig

static func _set_colour(r: Dictionary, tier: int) -> void:
	var col: Color = COLS[tier]
	(r.rim as OmniLight3D).light_color = col
	(r.beam_mesh as CylinderMesh).material = Art.glow_mat(Color(col.r, col.g, col.b, 0.22), 1.6)
	(r.part_mesh as SphereMesh).material = Art.glow_mat(col, 4.0)
	(r.title as Label).add_theme_color_override("font_color", col)

## Show the whole scene for a few frames behind the board's loading cover, so its
## shaders, light and particles are compiled before the first real evolution.
static func warm(game: Node, hero: String, frames: int = 3) -> void:
	var r := prepare(game)
	_set_colour(r, 3)
	var fig := _fig(r, hero)
	Figures.set_gear(fig, 3)
	(r.layer as CanvasLayer).visible = true
	(r.svc as Control).modulate.a = 1.0
	(r.bg as ColorRect).color.a = 0.88
	(r.beam as Node3D).scale = Vector3.ONE
	(r.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS
	(r.parts as CPUParticles3D).restart()
	(r.title as Label).text = "Crown rank!"
	for i in frames:
		await game.get_tree().process_frame
	_hide(r)

static func _hide(r: Dictionary) -> void:
	(r.layer as CanvasLayer).visible = false
	(r.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
	(r.parts as CPUParticles3D).emitting = false
	(r.ok as Control).visible = false
	for k in r.figs:
		var f: Node3D = r.figs[k]
		if is_instance_valid(f):
			f.visible = false

static func play(game: Node, hero: String, tier: int) -> void:
	var r := prepare(game)
	var layer: CanvasLayer = r.layer
	var root: Control = r.root
	var bg: ColorRect = r.bg
	var svc: Control = r.svc
	var rim: OmniLight3D = r.rim
	var beam: Node3D = r.beam
	var parts: CPUParticles3D = r.parts
	var flash: ColorRect = r.flash
	var title: Label = r.title
	var ok: Button = r.ok
	var ok_flag: Array = r.ok_flag
	# reset to the opening state
	_set_colour(r, tier)
	var fig := _fig(r, hero)
	Figures.set_gear(fig, tier - 1)
	root.modulate.a = 1.0
	bg.color = Color(0.02, 0.02, 0.08, 0.0)
	svc.modulate.a = 0.0
	flash.color = Color(1, 1, 1, 0)
	title.text = ""
	title.scale = Vector2.ONE
	title.modulate.a = 1.0
	beam.scale = Vector3(0.01, 1, 0.01)
	rim.light_energy = 3.0
	parts.emitting = false
	ok.visible = false
	ok_flag[0] = false
	(r.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS
	layer.visible = true

	var tree := game.get_tree()
	var tw := game.create_tween().set_parallel(true)
	tw.tween_property(bg, "color:a", 0.88, 0.5)
	tw.tween_property(svc, "modulate:a", 1.0, 0.5)
	tw.tween_property(beam, "scale", Vector3.ONE, 0.8).set_delay(0.4)
	await tw.finished
	_say(game, "Your toy is evolving!")
	title.text = "Forge-Up!"
	UIStyle.pop_in(title)
	_sfx(game, "streak")
	# spin up faster and faster, rising
	var t := 0.0
	while t < 2.2:
		var dt := fig.get_process_delta_time()
		t += dt
		fig.rotation.y += dt * (2.0 + t * 9.0)
		fig.position.y = 0.6 * smoothstep(0.0, 2.2, t)
		rim.light_energy = 3.0 + t * 3.0
		await tree.process_frame
	# flash and swap the form
	var tf := game.create_tween()
	tf.tween_property(flash, "color:a", 1.0, 0.12)
	await tf.finished
	_sfx(game, "level-up")
	_sfx(game, "boom")
	Figures.set_gear(fig, tier)
	fig.rotation.y = 0
	parts.restart()
	title.text = "%s rank!" % NAMES[tier]
	UIStyle.pop_in(title)
	_say(game, "%s rank!" % NAMES[tier])
	var tf2 := game.create_tween().set_parallel(true)
	tf2.tween_property(flash, "color:a", 0.0, 0.5)
	tf2.tween_property(fig, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await tf2.finished
	var t2 := 0.0
	while t2 < 1.4:
		var dt := fig.get_process_delta_time()
		t2 += dt
		fig.rotation.y = sin(t2 * 2.0) * 0.5
		await tree.process_frame
	ok.visible = true
	UIStyle.pop_in(ok)
	while not ok_flag[0]:
		fig.rotation.y += fig.get_process_delta_time() * 0.8
		await tree.process_frame
	var out := game.create_tween()
	out.tween_property(root, "modulate:a", 0.0, 0.3)
	await out.finished
	_hide(r)

static func _say(game: Node, line: String) -> void:
	if game.has_method("say"):
		game.say(line)

static func _sfx(game: Node, n: String) -> void:
	if game.has_method("sfx"):
		game.sfx(n)
