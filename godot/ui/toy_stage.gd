# A small 3D showroom for menus: one toy on a round toy-box plinth under a warm
# key light and a cool rim, slowly turning, with a soft purple sky behind.
# Reuses the battle's toy shader so the first fight doesn't compile it again.
class_name ToyStage
extends Node3D

var cam: Camera3D
var fighter: Fighter
var toy_id := ""
var spin := true
var _yaw := 0.6
var _t := 0.0
var _hop := 0.0
var env: Environment
var focus := Vector3(0, 1.0, 0)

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

func show_toy(id: String) -> void:
	if id == toy_id:
		hop()
		return
	toy_id = id
	if fighter:
		fighter.queue_free()
		fighter = null
	var m: Dictionary = Data.toy_model(id)
	if m.is_empty():
		return
	fighter = Fighter.new()
	add_child(fighter)
	fighter.setup(m.glb, load(m.albedo), load(m.normal), load(m.emit), TFLook.opts(id))
	fighter.facing = 1.0
	fighter.base_x = 0.0
	hop()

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
	fighter.offset = Vector3(0, h, 0)
	fighter.squash = -h * 0.12 + (0.06 if _hop > 0.85 else 0.0)
	fighter.jaw = 0.08 + h * 0.8
	fighter.arm_f = h * 1.2
	fighter.arm_b = h * 1.0
	fighter.pose(dt)
	fighter.rotation.y = _yaw
