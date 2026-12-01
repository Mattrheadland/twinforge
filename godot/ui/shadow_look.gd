## Puts the Shadow Twin look (shaders/shadow_twin.gdshader) on a fighter or figure, or
## takes it off. Every MeshInstance3D under the node gets the same shared overlay
## material, so a fight adds one material, not one per mesh. Toys are kept between
## fights (scenes/battle/battle.gd), so the look is set again every time a toy enters.
class_name ShadowLook
extends RefCounted

static var _mat: ShaderMaterial

static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/shadow_twin.gdshader")
	return _mat

static func apply(n: Node, on: bool) -> void:
	if n == null:
		return
	var m: Material = material() if on else null
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_overlay = m
	for c in n.find_children("*", "MeshInstance3D", true, false):
		if _is_toy_part(n, c as MeshInstance3D):
			(c as MeshInstance3D).material_overlay = m

## Only the toy itself goes gloomy: not its ground shadow (a flat plane), and not the
## armour ring and gems that GearLook hangs on an evolved toy.
static func _is_toy_part(root: Node, c: MeshInstance3D) -> bool:
	if c.mesh is PlaneMesh or c.mesh is QuadMesh:
		return false
	var p := c.get_parent()
	while p != null and p != root:
		if p.name == "GearLook":
			return false
		p = p.get_parent()
	return true

static func is_on(n: Node) -> bool:
	if n is MeshInstance3D and (n as MeshInstance3D).material_overlay == _mat and _mat != null:
		return true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		if (c as MeshInstance3D).material_overlay != null and (c as MeshInstance3D).material_overlay == _mat:
			return true
	return false
