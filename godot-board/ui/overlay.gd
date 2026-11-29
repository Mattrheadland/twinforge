## Shared full-screen overlay pieces: a dimmed backdrop and a glass panel.
class_name Overlay
extends RefCounted

static func dim(root: Control, alpha: float = 0.6) -> ColorRect:
	var d := ColorRect.new()
	d.color = Color(0.03, 0.04, 0.12, alpha)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(d)
	return d

static func centered_panel(root: Control, half: Vector2, tint: Color, alpha: float = 0.5) -> PanelContainer:
	var p := UIStyle.panel(tint, alpha)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -half.x
	p.offset_right = half.x
	p.offset_top = -half.y
	p.offset_bottom = half.y
	root.add_child(p)
	return p

static func wait_flag(node: Node, flag: Array) -> void:
	while not flag[0]:
		await node.get_tree().process_frame
