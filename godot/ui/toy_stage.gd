# A small 3D showroom for menus: one toy on a round toy-box plinth under a warm
# key light and a cool rim, slowly turning, with a soft purple sky behind.
# Reuses the battle's toy shader so the first fight doesn't compile it again.
class_name ToyStage
extends Node3D

const STAGE_MAX := 1.75
# Hold the toy shaders for the whole session. Loaded only by the toys themselves,
# they were freed whenever a screen had no toy on it (the new title, settings), and
# the next toy display rebuilt every compiled variant: a ~0.65 s draw on the test
# GPU each time the toy picker or win screen opened from the title.
const _KEEP := [preload("res://shaders/toy.gdshader"), preload("res://shaders/proc_toy.gdshader"),
	preload("res://shaders/ink.gdshader"), preload("res://shaders/bubble.gdshader"), preload("res://shaders/halo.gdshader")]
const FRAME_H := 2.1   # tallest toy the screens' own camera framing fits
const GIANT_ROOM := 0.7   # a giant's head may rise this far above a standard toy's before the camera pulls back
var cam: Camera3D
var _cam_home := Transform3D()
var _cam_set := false
var fighter: Fighter
var toy_id := ""
var spin := true
var _yaw := 0.6
var _t := 0.0
var _hop := 0.0
var env: Environment
var focus := Vector3(0, 1.0, 0)
# show-off moves (gallery): added on top of the idle sway and hop, tweened by the screen
var ex_x := 0.0      # lunge forward
var ex_arm := 0.0    # arm swing
var ex_lean := 0.0
var ex_jaw := 0.0
var ex_spin := 0.0   # extra turn
var ex_glow := 0.0   # charge glow, in the move's colour
var glow_color := Color.WHITE
var shield: MeshInstance3D

## Put a ToyStage on screen between the menu backdrop (layer -1) and the menu
## buttons (layer 1): its own transparent viewport on canvas layer 0.
static func mount(parent: Node) -> ToyStage:
	var cl := CanvasLayer.new()
	cl.layer = 0
	parent.add_child(cl)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(box)
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	box.add_child(vp)
	var st := ToyStage.new()
	vp.add_child(st)
	return st

func _ready() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	# drawn into a see-through viewport (see mount) so the menu's 2D backdrop
	# shows behind the toy; works the same on the web renderer
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.5, 0.8)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	we.environment = env
	add_child(we)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.86, 0.7)
	key.light_energy = 1.6
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 12.0
	add_child(key)
	key.look_at_from_position(Vector3.ZERO, Vector3(-0.5, -0.7, -0.6), Vector3.UP)
	var rim := OmniLight3D.new()
	rim.light_color = Color(0.55, 0.65, 1.0)
	rim.light_energy = 3.0
	rim.omni_range = 8.0
	rim.position = Vector3(1.5, 3.0, -2.5)
	add_child(rim)
	var plinth := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.25
	cyl.bottom_radius = 1.4
	cyl.height = 0.3
	cyl.radial_segments = 48
	plinth.mesh = cyl
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.34, 0.2, 0.62)
	pm.roughness = 0.35
	pm.rim_enabled = true
	pm.rim = 0.4
	plinth.material_override = pm
	plinth.position = Vector3(0, -0.15, 0)
	add_child(plinth)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.24
	tor.outer_radius = 1.34
	tor.rings = 48
	ring.mesh = tor
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Glass.GOLD
	rm.emission_enabled = true
	rm.emission = Glass.GOLD
	rm.emission_energy_multiplier = 1.4
	ring.material_override = rm
	ring.position = Vector3(0, 0.0, 0)
	add_child(ring)
	cam = Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	cam.position = Vector3(0, 1.55, 6.2)
	cam.look_at(focus, Vector3.UP)
	cam.make_current()

## `def` is the kitted character (TFGear.kit_chars) when the toy should show its
## armor ring and evolution gems.
func show_toy(id: String, def := {}) -> void:
	if id == toy_id:
		set_look(def)
		hop()
		return
	toy_id = id
	if fighter:
		fighter.queue_free()
		fighter = null
	var m: Dictionary = Data.toy_model(id)
	if m.is_empty():
		return
	fighter = ProcFighter.make_toy(id)
	add_child(fighter)
	if fighter is ProcFighter:   # the Galactic Hunter stands taller than the stage frames
		fighter.fit = minf(1.0, 2.0 / maxf(0.5, fighter.mesh.get_aabb().end.y))
	# each toy at its fight size (ui/look.gd SIZE: Czernobog towers, Remy is
	# dog-sized), capped so the biggest still fits the stage's frame
	# A menu shows one toy alone, so a giant is eased in (half its extra height) and the camera
	# pulls back less: Czernobog still towers over his plinth and every toy keeps its order by size,
	# but he isn't shrunk to a speck. Small toys (Remy, Bassford, Arthur) show at their true size.
	var full := TFLook.size(id)
	var sz := minf(full if full <= 1.0 else 1.0 + (full - 1.0) * 0.5, STAGE_MAX)
	if sz != 1.0:
		fighter.set_meta("base_scale", sz)
	_frame(sz)
	fighter.facing = 1.0
	fighter.base_x = 0.0
	set_look(def)
	hop()

## Pull the camera back for a toy taller than the screen's framing, so a big
## toy (Czernobog) shows whole and towers over a smaller-looking plinth.
func _frame(sz: float) -> void:
	if not _cam_set:   # the screen set its own camera right after mount
		_cam_home = cam.transform
		_cam_set = true
	var top := 2.0
	if fighter.mesh:
		top = maxf(0.5, fighter.mesh.get_aabb().end.y)
	if fighter is ProcFighter:
		top *= fighter.fit
	# scale the camera about the point it looks at, level with the toy: the
	# whole picture zooms out round the screen's centre by k, just enough to
	# bring the toy's head down to where a standard toy's reaches
	var fwd := -_cam_home.basis.z
	var t := 6.0 if absf(fwd.z) < 0.001 else -_cam_home.origin.z / fwd.z
	var q := _cam_home.origin + fwd * t
	var cy := minf(q.y, FRAME_H - 0.5)
	# a giant is allowed to stand taller than the standard frame (the screens have headroom), so he
	# reads bigger than a standard toy instead of being zoomed down to the same height
	var head := FRAME_H + (GIANT_ROOM if top * sz > FRAME_H else 0.0)
	var k := maxf(1.0, (top * sz - cy) / (head - cy))
	cam.transform = Transform3D(_cam_home.basis, q + (_cam_home.origin - q) * k)

## Show (or clear) the armor ring and evolution gems for kitted character `def`.
func set_look(def: Dictionary) -> void:
	if not fighter:
		return
	for c in fighter.get_children():
		if c is GearLook:
			c.queue_free()
	if not def.is_empty():
		GearLook.attach(fighter, def)

func hop() -> void:
	_hop = 1.0
	if fighter:
		fighter.flash = 0.35

func _process(dt: float) -> void:
	_t += dt
	if not fighter:
		return
	if spin:
		# sway around a front three-quarter view so the face stays toward the kid
		_yaw = -0.95 + sin(_t * 0.55) * 0.5
	_hop = move_toward(_hop, 0.0, dt * 2.2)
	var h := sin(_hop * PI) * 0.35
	fighter.offset = Vector3(ex_x, h, 0)
	fighter.squash = -h * 0.12 + (0.06 if _hop > 0.85 else 0.0)
	fighter.jaw = 0.08 + h * 0.8 + ex_jaw
	fighter.arm_f = h * 1.2 + ex_arm
	fighter.arm_b = h * 1.0 + ex_arm * 0.6
	fighter.lean = ex_lean
	if ex_glow > 0.01:
		fighter.flash = maxf(fighter.flash, ex_glow * (0.55 + 0.25 * sin(_t * 18.0)))
		fighter.mat.set_shader_parameter("flash_color", glow_color)
	fighter.pose(dt)
	if fighter.has_meta("base_scale"):   # pose() sets the scale each frame; the size goes on top
		fighter.scale *= float(fighter.get_meta("base_scale"))
	fighter.rotation.y = _yaw + ex_spin
	if shield and shield.visible:
		shield.global_position = fighter.global_position + Vector3(0, 1.0, 0)

## Turn the toy by hand (drag on the gallery stage); stops the slow sway.
func turn(d: float) -> void:
	spin = false
	_yaw += d

## A see-through bubble round the toy in colour `col` (a guard move); hide with show_shield(false).
func show_shield(on: bool, col := Color("#4EA8DE")) -> void:
	if on and shield == null:
		shield = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.25
		sm.height = 2.5
		shield.mesh = sm
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/bubble.gdshader")
		shield.material_override = m
		shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shield)
	if shield:
		(shield.material_override as ShaderMaterial).set_shader_parameter("color", col)
		shield.visible = on
