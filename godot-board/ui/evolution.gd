## The full-screen evolution moment (review item 7): the screen goes dark, the toy spins
## up on a beam of light, a flash, and it lands in its new form with the new gear on.
## Rendered in its own little world so the board keeps its state underneath.
class_name Evolution
extends RefCounted

const NAMES := ["", "Spark", "Gold", "Crown"]
const COLS := [Color.WHITE, Color("#7FE8FF"), Color("#FFD23A"), Color("#FFE27A")]

static func play(game: Node, hero: String, tier: int) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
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
	vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(vp)
	var w := Node3D.new()
	vp.add_child(w)
	var col: Color = COLS[tier]
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#B8C4F0")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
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
	rim.light_color = col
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
	bm.material = Art.glow_mat(Color(col.r, col.g, col.b, 0.22), 1.6)
	beam.mesh = bm
	beam.position.y = 4.0
	beam.scale = Vector3(0.01, 1, 0.01)
	w.add_child(beam)
	var fig := Figures.hero(hero, 1.6)
	w.add_child(fig)
	Figures.set_gear(fig, tier - 1)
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
	pm.material = Art.glow_mat(col, 4.0)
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
	var title := UIStyle.label("", 96, col, 16)
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 40
	title.offset_bottom = 170
	root.add_child(title)

	var tree := game.get_tree()
	var tw := game.create_tween().set_parallel(true)
	tw.tween_property(bg, "color:a", 0.88, 0.5)
	tw.tween_property(svc, "modulate:a", 1.0, 0.5)
	tw.tween_property(beam, "scale", Vector3.ONE, 0.8).set_delay(0.4)
	await tw.finished
	_say(game, "Your toy is evolving!")
	title.text = "Evolving!"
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
	parts.emitting = true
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
	var ok := UIStyle.button("Wow!", UIStyle.GOLD, Vector2(260, 110), 50)
	ok.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	ok.offset_left = -130
	ok.offset_right = 130
	ok.offset_top = -150
	ok.offset_bottom = -40
	root.add_child(ok)
	UIStyle.pop_in(ok)
	var spin := [true]
	ok.pressed.connect(func(): spin[0] = false)
	while spin[0]:
		fig.rotation.y += fig.get_process_delta_time() * 0.8
		await tree.process_frame
	var out := game.create_tween()
	out.tween_property(root, "modulate:a", 0.0, 0.3)
	await out.finished
	layer.queue_free()

static func _say(game: Node, line: String) -> void:
	if game.has_method("say"):
		game.say(line)

static func _sfx(game: Node, n: String) -> void:
	if game.has_method("sfx"):
		game.sfx(n)
