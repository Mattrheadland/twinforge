# The evolution / armor look around a toy, as in the live game (stage3d.js
# makeGearLook): a glowing ring on the floor in the armor's colour (or the
# toy's accent once it has evolved) and small gems circling over its head, one
# per sparkle of its evolution. Nothing for a base-form toy in Classic armor.
# Sits under the Fighter so it goes when the fighter is reset, but follows it in
# world space: the ring stays on the floor when the toy hops or topples.
class_name GearLook
extends Node3D

var fighter: Fighter
var ring: MeshInstance3D
var gems: Array[MeshInstance3D] = []
var halo_k := 0.0
var floor_y := 0.0
var _t := 0.0

## Adds the look to fighter `f` for kitted character `def` (TFGear.kit_chars).
## Returns null when the toy has nothing to show.
static func attach(f: Fighter, def: Dictionary, floor := 0.0) -> GearLook:
	if f == null:
		return null
	var kit: Dictionary = def.get("kit", {}) if def.get("kit") is Dictionary else {}
	var evo: Dictionary = def.get("evolution", {}) if def.get("evolution") is Dictionary else {}
	var look: Dictionary = evo.get("look", {}) if evo.get("look") is Dictionary else {}
	var armor_color = kit.get("armorColor")
	var tier := int(evo.get("tier", 0))
	if not (armor_color is String and armor_color != "") and tier <= 0:
		return null
	for c in f.get_children():
		if c is GearLook:
			c.queue_free()
	var accent := Color(String(def.get("accent", def.get("color", "#FFC914"))))
	var col: Color = Color(armor_color) if armor_color is String and armor_color != "" else accent
	var hk := float(look.get("halo", 0.0))
	if armor_color is String and armor_color != "":
		hk = maxf(0.6, hk)
	var g := GearLook.new()
	g.fighter = f
	g.halo_k = hk
	g.floor_y = floor
	g.top_level = true
	g.name = "GearLook"
	f.add_child(g)
	g._build(col, accent, int(look.get("sparkle", 0)))
	return g

func _build(col: Color, accent: Color, sparkle: int) -> void:
	if halo_k > 0.0:
		ring = MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(1.9, 1.9)
		ring.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/halo.gdshader")
		m.set_shader_parameter("color", col)
		m.set_shader_parameter("strength", halo_k)
		ring.material_override = m
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
	for i in sparkle:
		var gem := MeshInstance3D.new()
		var s := SphereMesh.new()   # 4 sides, 2 rings: an octahedron, like the live gem
		s.radius = 0.075
		s.height = 0.22
		s.radial_segments = 4
		s.rings = 2
		gem.mesh = s
		var gm := StandardMaterial3D.new()
		var gc: Color = Glass.GOLD if i == 2 else accent
		gm.albedo_color = gc
		gm.metallic = 0.6
		gm.roughness = 0.2
		gm.emission_enabled = true
		gm.emission = gc
		gm.emission_energy_multiplier = 1.6
		gem.material_override = gm
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(gem)
		gems.append(gem)

func _process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(fighter):
		queue_free()
		return
	visible = fighter.is_visible_in_tree() and absf(fighter.tilt) < 1.0
	var big := float(fighter.get_meta("base_scale", 1.0))
	var p := fighter.global_position
	global_transform = Transform3D(Basis.IDENTITY, Vector3(p.x, floor_y + 0.03, p.z))
	if ring:
		ring.scale = Vector3.ONE * big
		ring.rotation.y = _t * 0.6
	if gems.is_empty():
		return
	var top := 1.9
	if fighter.mesh:
		top = fighter.mesh.get_aabb().end.y
	top = top * big + 0.28
	var lift := p.y - floor_y
	for i in gems.size():
		var a := _t * 1.43 + float(i) / gems.size() * TAU
		gems[i].position = Vector3(cos(a) * 0.36, top + lift + sin(_t * 3.3 + i) * 0.04, sin(a) * 0.36)
		gems[i].rotation.y = _t * 3.3
