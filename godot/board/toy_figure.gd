## A game toy (the fight's rigged model, paint and idle) standing on the board, facing +Z.
## Figures.hero makes these; the board scales the holder, this node keeps the toy breathing.
extends Node3D

var fighter: Fighter
var _box := AABB()        # this node's meshes in its own space, for in_view (found once)

func _ready() -> void:
	_pose(0.0)

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	if _box.size == Vector3.ZERO:
		_box = Figures._aabb(self, transform.affine_inverse())
	if not in_view(self, _box):
		return
	_pose(dt)

func _notification(what: int) -> void:
	# shown again (a hidden figure isn't posed): pose before the frame is drawn
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree() and is_visible_in_tree():
		_pose(get_process_delta_time())

func _pose(dt: float) -> void:
	if fighter == null:
		return
	fighter.pose(dt)
	fighter.rotation.y = -PI * 0.5 # the fight's toys face +X; the board wants them facing +Z

# ------------------------------------------------------------------ in view
# The board stands ~16 toy figures and ~20 creatures across five worlds, and the camera
# shows one stretch of one world. Posing all of them every frame was most of the board's
# per-frame script time on the phone, so a figure out of view keeps its last pose until it
# comes back. In view means its bounds, padded by its own height (its shadow, the sun is
# over 50 degrees up) and a metre more, touch the view of the camera that draws it. The
# camera moves before the figures' turn in a frame, so a figure coming into view is posed
# the same frame, before that frame is drawn: nothing that can be seen changes.

static var _view_frame := -1
static var _view_cam := 0
static var _view_planes: Array[Plane] = []

## True when `box` (in n's own space; empty = always) may be seen by n's viewport's camera.
static func in_view(n: Node3D, box: AABB) -> bool:
	if box.size == Vector3.ZERO:
		return true
	var vp := n.get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp else null
	if cam == null:
		return true
	var fr := Engine.get_process_frames()
	if fr != _view_frame or cam.get_instance_id() != _view_cam:
		_view_frame = fr
		_view_cam = cam.get_instance_id()
		_view_planes = cam.get_frustum()
	var wb: AABB = n.global_transform * box
	var c := wb.get_center()
	var r := wb.size.length() * 0.5 + maxf(wb.size.y, 1.0) + 1.0
	for pl in _view_planes:
		if pl.distance_to(c) > r:
			return false
	return true
