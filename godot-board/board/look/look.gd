## Shared look standard for every TwinForge scene (graphics thread, Nov 29).
## Board terrain, props and minigames belong to the board thread; this file holds the
## shared pieces: ground cover (grass, flowers, reeds, clutter) and, next, the shared
## light + post rig that the board, the campaign map and the battle arenas all use.
##
## Standard (keep to it in every scene):
## - Surfaces are sculpted and smooth-shaded; detail comes from textures and normal
##   maps, never from visible polygon facets.
## - Materials: albedo + roughness in alpha, tangent normal map, world-space mapping
##   for ground, triplanar for cliffs. Tints carry each world's palette.
## - Light: one warm key sun with shadows, a cool fill, colour ambient, baked AO.
##   No extra real-time lights on web; glow comes from emissive meshes.
## - Atmosphere: depth fog tinted to the sky horizon, mild glow on emissive only.
## Shared texture library: board/look/tex/<name>_albedo.png (roughness in alpha) and
## <name>_normal.png for planks, rug, grass, sand, rock, moss, mud, cobble, dirt, boardwalk.
class_name Look
extends RefCounted

## Ground cover per world, used by the bake (tools/bake.gd).
static func scatter_kinds(wi: int) -> Array:
	var S := ScatterBake
	var w := Color(1, 1, 1)
	match wi:
		0: # bedroom floor: marbles, buttons and dropped bits, no grass
			return [
				{"mesh": S.pebble(1), "density": 0.12, "cols": [Color("#E8473A"), Color("#3E7FE0"), Color("#F3C21E"), Color("#3DBA5A"), Color("#8E54D8"), Color("#FFFFFF")], "scale": Vector2(0.45, 0.75), "where": "top", "mat": "still", "path_gap": 1.4},
			]
		1: # castle meadow: lush grass, daisies and tulips
			return [
				{"mesh": S.blade_tuft(11, 0.3, 0.14, 11), "density": 3.2, "cols": [Color("#7DBF4A"), Color("#93CC52"), Color("#6AAE48")], "scale": Vector2(0.7, 1.2), "where": "top"},
				{"mesh": S.blade_tuft(9, 0.5, 0.1, 12, 0.35), "density": 0.6, "cols": [Color("#7DBF4A"), Color("#5E9E3E")], "scale": Vector2(0.8, 1.2), "where": "top"},
				{"mesh": S.flower(6, 0.32, Color("#FFFFFF"), Color("#FFD23A"), 13), "density": 0.35, "cols": [w], "scale": Vector2(0.8, 1.3), "where": "top"},
				{"mesh": S.flower(5, 0.36, Color("#FF6A8A"), Color("#FFE27A"), 14), "density": 0.2, "cols": [w], "scale": Vector2(0.8, 1.2), "where": "top"},
				{"mesh": S.pebble(2), "density": 0.12, "cols": [Color("#B4AEB8"), Color("#9A96A0")], "scale": Vector2(0.8, 1.8), "where": "top", "mat": "still"},
			]
		2: # pier: tall dune grass, shells and pebbles on the shore
			return [
				{"mesh": S.blade_tuft(9, 0.55, 0.1, 21, 0.4), "density": 0.6, "cols": [Color("#B8C878"), Color("#A8BC66"), Color("#C8D48A")], "scale": Vector2(0.7, 1.3), "where": "top"},
				{"mesh": S.blade_tuft(12, 0.35, 0.15, 22), "density": 1.4, "cols": [Color("#9CC25C"), Color("#B0CC6A")], "scale": Vector2(0.8, 1.2), "where": "top"},
				{"mesh": S.pebble(3), "density": 0.35, "cols": [Color("#FFE2D2"), Color("#F4D8B0"), Color("#FFFFFF"), Color("#C8B8A8")], "scale": Vector2(0.5, 1.1), "where": "shore", "mat": "still", "path_gap": 1.2},
			]
		3: # bog: reeds, moss grass, little mushrooms
			return [
				{"mesh": S.blade_tuft(8, 0.75, 0.08, 31, 0.2), "density": 0.5, "cols": [Color("#6E8E3E"), Color("#82A048"), Color("#5E7A36")], "scale": Vector2(0.7, 1.3), "where": "any"},
				{"mesh": S.blade_tuft(10, 0.38, 0.15, 32), "density": 2.4, "cols": [Color("#6E9A44"), Color("#5E8A3C"), Color("#86A44E")], "scale": Vector2(0.8, 1.3), "where": "top"},
				{"mesh": S.flower(7, 0.16, Color("#E8E2C8"), Color("#C89A5A"), 33), "density": 0.25, "cols": [w], "scale": Vector2(0.8, 1.6), "where": "top"},
			]
		4: # haunted forest: dark grass with glowing tips, glow caps
			return [
				{"mesh": S.blade_tuft(10, 0.45, 0.15, 41), "density": 2.6, "cols": [Color("#4E6A66"), Color("#56705E"), Color("#46605E")], "scale": Vector2(0.8, 1.35), "where": "top", "mat": "glow"},
				{"mesh": S.flower(6, 0.14, Color("#7AE8FF"), Color("#E0FAFF"), 42), "density": 0.3, "cols": [w], "scale": Vector2(0.8, 1.5), "where": "top", "mat": "glow"},
				{"mesh": S.flower(6, 0.14, Color("#C08CFF"), Color("#F0E0FF"), 43), "density": 0.2, "cols": [w], "scale": Vector2(0.8, 1.5), "where": "top", "mat": "glow"},
			]
	return []

static var _fol := {}

static func foliage(key: String) -> ShaderMaterial:
	if _fol.has(key):
		return _fol[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://board/look/foliage.gdshader")
	match key:
		"still":
			m.set_shader_parameter("wind", 0.0)
			m.set_shader_parameter("root_dark", 0.8)
			m.set_shader_parameter("tip_light", 1.05)
		"glow":
			m.set_shader_parameter("glow", 0.55)
			m.set_shader_parameter("glow_col", Color("#6CD8FF"))
	_fol[key] = m
	return m

## Adds the baked ground cover of world wi under parent.
static func add_scatter(wi: int, parent: Node3D) -> void:
	var p := "res://board/look/baked/scatter_%d.res" % wi
	if not ResourceLoader.exists(p):
		return
	var pack: Resource = load(p)
	var list: Array = pack.get_meta("list", [])
	for item in list:
		var buf: PackedFloat32Array = item[1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = item[0]
		var n := buf.size() / 16
		mm.instance_count = n
		for i in n:
			var k := i * 16
			mm.set_instance_transform(i, Transform3D(Basis(Vector3(buf[k], buf[k + 4], buf[k + 8]), Vector3(buf[k + 1], buf[k + 5], buf[k + 9]), Vector3(buf[k + 2], buf[k + 6], buf[k + 10])), Vector3(buf[k + 3], buf[k + 7], buf[k + 11])))
			mm.set_instance_color(i, Color(buf[k + 12], buf[k + 13], buf[k + 14], 1.0))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = foliage(item[2])
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)
