## Shared look standard for every TwinForge scene (graphics pass, Nov 29).
## One place for ground materials per world, prop material rules and the light rig,
## so the board, the campaign map and the battle arenas all match.
##
## Standard (keep to it in every scene):
## - Surfaces are sculpted and smooth-shaded; detail comes from textures and normal
##   maps, never from visible polygon facets.
## - Materials: albedo + roughness in alpha, tangent normal map, world-space mapping
##   for ground, triplanar for cliffs. Tints carry each world's palette.
## - Light: one warm key sun with shadows, a cool fill, colour ambient, baked AO in
##   vertex alpha. No extra real-time lights on web; glow comes from emissive meshes.
## - Atmosphere: depth fog tinted to the sky horizon, mild glow on emissive only.
class_name Look
extends RefCounted

const TEX := "res://board/look/tex/%s_%s.png"

# per world: top, alt (second surface), path, sand, cliff, tints and scales
const WORLDS := [
	{ # bedroom: wooden floorboards, woven rugs, red carpet runner for the path
		"top": "planks", "alt": "rug", "path": "rug", "sand": "sand", "cliff": "planks",
		"top_tint": Color(1.0, 0.95, 0.9), "alt_tint": Color("#78A6F0"), "path_tint": Color("#E0483C"),
		"sand_tint": Color("#F4E2B8"), "cliff_tint": Color("#B07A4E"), "cliff_tint2": Color("#8E5E3A"),
		"top_scale": 2.6, "alt_scale": 0.9, "path_scale": 0.9, "sand_scale": 3.0, "cliff_scale": 3.0,
		"alt_border": 0.14, "border_tint": Color("#F6E7C8"), "macro": 0.08,
		"path_border": 0.12, "path_border_tint": Color("#F3C21E"),
	},
	{ # castle: meadow, flower patches, cobble path, grey carved stone
		"top": "grass", "alt": "grass", "path": "cobble", "sand": "sand", "cliff": "rock",
		"top_tint": Color("#9ED36A"), "alt_tint": Color("#C8E27A"), "path_tint": Color("#E6D3B0"),
		"sand_tint": Color("#EADBA8"), "cliff_tint": Color("#A9A4B2"), "cliff_tint2": Color("#8C8698"),
		"top_scale": 3.2, "alt_scale": 2.4, "path_scale": 1.8, "sand_scale": 3.0, "cliff_scale": 3.4,
		"macro": 0.12,
	},
	{ # fishing pier: dune sand with beach grass, boardwalk path, sandstone
		"top": "sand", "alt": "grass", "path": "boardwalk", "sand": "sand", "cliff": "rock",
		"top_tint": Color("#F7E3B0"), "alt_tint": Color("#B8D27A"), "path_tint": Color(1, 1, 1),
		"sand_tint": Color("#FBEBC4"), "cliff_tint": Color("#DDAE74"), "cliff_tint2": Color("#C18E5C"),
		"top_scale": 3.4, "alt_scale": 2.6, "path_scale": 2.2, "sand_scale": 3.4, "cliff_scale": 3.4,
		"macro": 0.1,
	},
	{ # bog: moss cushions, mud pools, boardwalk path, brown stone
		"top": "moss", "alt": "mud", "path": "boardwalk", "sand": "mud", "cliff": "rock",
		"top_tint": Color("#8CBC5E"), "alt_tint": Color("#B09A72"), "path_tint": Color("#D8C8A8"),
		"sand_tint": Color("#8E7A58"), "cliff_tint": Color("#8E7A62"), "cliff_tint2": Color("#6E5C48"),
		"top_scale": 2.8, "alt_scale": 3.0, "path_scale": 2.2, "sand_scale": 3.0, "cliff_scale": 3.2,
		"macro": 0.14,
	},
	{ # haunted forest: night moss, dark grass, glowing lavender cobble, purple stone
		"top": "moss", "alt": "grass", "path": "cobble", "sand": "dirt", "cliff": "rock",
		"top_tint": Color("#6E8A88"), "alt_tint": Color("#5E7468"), "path_tint": Color("#B8A8E8"),
		"sand_tint": Color("#7A7090"), "cliff_tint": Color("#6A5E88"), "cliff_tint2": Color("#4E4468"),
		"top_scale": 2.8, "alt_scale": 2.6, "path_scale": 1.8, "sand_scale": 3.0, "cliff_scale": 3.2,
		"macro": 0.12,
	},
]

static var _cache := {}

## Look option for side-by-side review: "a" = the current look, "b" = the extra
## detail and realism pass (worn path edges, grime, moss, puddles, leaf litter,
## drifting motes). Pick B with the user arg --look=b or the web URL ?look=b.
static var variant := ""

## Locked look (Matt, Nov 29): look A's bright light and colour, plus B's surface
## detail (worn path edges, litter, moss, puddles, light moonbeams and mist in the
## forest and bog). The full B light rig stays reachable with --look=b for reference.
static func detail() -> bool:
	return true

static func is_b() -> bool:
	if variant == "":
		variant = "a"
		if OS.get_environment("TF_LOOK").to_lower() == "b":
			variant = "b"
		for a in OS.get_cmdline_user_args():
			if a == "--look=b":
				variant = "b"
		if OS.has_feature("web"):
			var q: Variant = JavaScriptBridge.eval("window.location.search", true)
			if q is String and (q as String).contains("look=b"):
				variant = "b"
	return variant == "b"

# option B per world: moss on stone tops, puddles on the path, edge grime colour,
# worn-centre strength and leaf litter colours
const WORLDS_B := [
	{"moss_amt": 0.0, "puddle_amt": 0.0, "grime_col": Color("#5A3E2A"), "wear": 0.5, "dust": Color("#FFF2D0")},
	{"moss_amt": 0.55, "puddle_amt": 0.6, "grime_col": Color("#4E4A30"), "wear": 0.8, "dust": Color("#FFF6C8")},
	{"moss_amt": 0.3, "puddle_amt": 0.0, "grime_col": Color("#6E5A3E"), "wear": 0.7, "dust": Color("#FFFFFF")},
	{"moss_amt": 1.0, "puddle_amt": 1.0, "grime_col": Color("#3A3222"), "wear": 0.5, "dust": Color("#E8FFB0")},
	{"moss_amt": 0.7, "puddle_amt": 0.8, "grime_col": Color("#2E2838"), "wear": 0.4, "dust": Color("#C8B8FF")},
]

static func tex(name: String, kind: String) -> Texture2D:
	var p := TEX % [name, kind]
	if ResourceLoader.exists(p):
		return load(p)
	return null

static func ground(wi: int) -> ShaderMaterial:
	if _cache.has(wi):
		return _cache[wi]
	var d: Dictionary = WORLDS[wi]
	var m := ShaderMaterial.new()
	m.shader = load("res://board/look/ground.gdshader")
	for slot in ["top", "alt", "path", "sand", "cliff"]:
		m.set_shader_parameter(slot + "_alb", tex(d[slot], "albedo"))
		m.set_shader_parameter(slot + "_nrm", tex(d[slot], "normal"))
	for k in d:
		if d[k] is Color or d[k] is float:
			m.set_shader_parameter(k, d[k])
	m.set_shader_parameter("water_y", Terrain.WATER)
	m.set_shader_parameter("lattice", _lattice())
	if detail():
		m.set_shader_parameter("detail_b", 1.0)
		var b: Dictionary = WORLDS_B[wi]
		for k in b:
			m.set_shader_parameter(k, b[k])
	_cache[wi] = m
	return m

static var _lat: Texture2D
## The ground noise lattice (baked by tools/bake.gd, see GroundBake.noise_lattice).
static func _lattice() -> Texture2D:
	if _lat == null:
		var img: Image = load("res://board/look/baked/noise_lattice.res")
		_lat = ImageTexture.create_from_image(img)
	return _lat

## Ground cover per world, used by the bake (tools/bake.gd).
static func scatter_kinds(wi: int) -> Array:
	var S := ScatterBake
	var w := Color(1, 1, 1)
	match wi:
		0: # bedroom floor: marbles, buttons and dropped bits, no grass
			return [
				{"mesh": S.pebble(1), "density": 0.35, "cols": [Color("#E8473A"), Color("#3E7FE0"), Color("#F3C21E"), Color("#3DBA5A"), Color("#8E54D8"), Color("#FFFFFF")], "scale": Vector2(0.7, 1.3), "where": "top", "mat": "still", "path_gap": 1.4},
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

## Option B extra litter per world (baked separately so A stays untouched).
static func scatter_kinds_b(wi: int) -> Array:
	var S := ScatterBake
	match wi:
		0: # bedroom: toy bricks and dust by the skirting, marbles at the rug edge
			return [
				{"mesh": S.brick(51), "density": 0.10, "cols": [Color("#E8473A"), Color("#3E7FE0"), Color("#F3C21E"), Color("#3DBA5A"), Color("#FFFFFF")], "scale": Vector2(1.92, 2.88), "where": "top", "mat": "still", "path_gap": 1.3},
				{"mesh": S.pebble(52), "density": 0.25, "cols": [Color("#7FD0FF"), Color("#FF8AC8"), Color("#FFE27A")], "scale": Vector2(0.84, 1.32), "where": "top", "mat": "still", "path_gap": 0.95, "path_max": 1.5},
			]
		1: # castle: stones spilling from the cobble path, fallen leaves, twigs
			return [
				{"mesh": S.blade_tuft(9, 0.26, 0.12, 65), "density": 1.6, "cols": [Color("#7DBF4A"), Color("#93CC52"), Color("#A8C860")], "scale": Vector2(0.7, 1.1), "where": "top", "path_gap": 0.55, "path_max": 1.0},
				{"mesh": S.pebble(53), "density": 0.9, "cols": [Color("#C8C2B8"), Color("#A8A29A"), Color("#D8D0C0")], "scale": Vector2(0.84, 2.16), "where": "top", "mat": "still", "path_gap": 0.75, "path_max": 1.35},
				{"mesh": S.leaf(54), "density": 0.35, "cols": [Color("#D8A040"), Color("#C86A30"), Color("#9AB848"), Color("#E8C050")], "scale": Vector2(1.92, 3.12), "where": "top", "mat": "still", "path_gap": 0.8},
				{"mesh": S.twig(55), "density": 0.06, "cols": [Color("#8A6A48"), Color("#6E5238")], "scale": Vector2(1.68, 2.88), "where": "top", "mat": "still", "path_gap": 1.0},
			]
		2: # pier: shells along the boardwalk, driftwood and sea glass on the shore
			return [
				{"mesh": S.pebble(56), "density": 0.6, "cols": [Color("#FFF0E0"), Color("#F8D8C0"), Color("#E8E0D0")], "scale": Vector2(0.72, 1.44), "where": "top", "mat": "still", "path_gap": 0.8, "path_max": 1.4},
				{"mesh": S.twig(57, 0.5), "density": 0.12, "cols": [Color("#C8B8A0"), Color("#B0A08A"), Color("#D8CCB8")], "scale": Vector2(1.92, 3.36), "where": "shore", "mat": "still", "path_gap": 1.0},
				{"mesh": S.pebble(58), "density": 0.18, "cols": [Color("#8AD8C8"), Color("#A8E0F0"), Color("#C0F0B0")], "scale": Vector2(0.72, 1.20), "where": "shore", "mat": "still", "path_gap": 1.0},
			]
		3: # bog: soggy leaves, sticks, dark stones at the boardwalk edge
			return [
				{"mesh": S.blade_tuft(9, 0.3, 0.12, 66), "density": 1.4, "cols": [Color("#6E9A44"), Color("#86A44E")], "scale": Vector2(0.7, 1.1), "where": "top", "path_gap": 0.6, "path_max": 1.0},
				{"mesh": S.leaf(59), "density": 0.6, "cols": [Color("#8A6A38"), Color("#6E5A30"), Color("#9A8040"), Color("#5E6E30")], "scale": Vector2(1.92, 3.36), "where": "any", "mat": "still", "path_gap": 0.8},
				{"mesh": S.twig(60), "density": 0.12, "cols": [Color("#5E4A32"), Color("#4A3A28")], "scale": Vector2(1.92, 3.36), "where": "top", "mat": "still", "path_gap": 1.0},
				{"mesh": S.pebble(61), "density": 0.5, "cols": [Color("#7A6E5A"), Color("#5E5444")], "scale": Vector2(0.96, 2.16), "where": "top", "mat": "still", "path_gap": 0.8, "path_max": 1.4},
				# the open mud: reed stubs, sticks and pebbles half sunk in it
				{"mesh": S.blade_tuft(7, 0.36, 0.1, 70), "density": 0.5, "cols": [Color("#7A8A40"), Color("#8E9A4A"), Color("#6A7438")], "scale": Vector2(0.8, 1.3), "where": "shore", "path_gap": 0.8},
				{"mesh": S.twig(71), "density": 0.18, "cols": [Color("#4A3A28"), Color("#5E4A32")], "scale": Vector2(1.92, 3.36), "where": "shore", "mat": "still", "path_gap": 1.0},
			]
		4: # haunted forest: purple and rust leaf litter, gnarled sticks, glowing pebbles
			return [
				{"mesh": S.blade_tuft(9, 0.3, 0.12, 67), "density": 1.4, "cols": [Color("#4E6A66"), Color("#56705E")], "scale": Vector2(0.7, 1.1), "where": "top", "mat": "glow", "path_gap": 0.6, "path_max": 1.0},
				{"mesh": S.leaf(62), "density": 0.7, "cols": [Color("#8A5AA8"), Color("#A85A48"), Color("#6A4A88"), Color("#B8784A")], "scale": Vector2(1.92, 3.36), "where": "top", "mat": "still", "path_gap": 0.8},
				{"mesh": S.twig(63), "density": 0.14, "cols": [Color("#4A3E52"), Color("#3A3042")], "scale": Vector2(1.92, 3.60), "where": "top", "mat": "still", "path_gap": 1.0},
				{"mesh": S.pebble(64), "density": 0.3, "cols": [Color("#9A8ED0"), Color("#7A70A8")], "scale": Vector2(0.84, 1.92), "where": "top", "mat": "still", "path_gap": 0.75, "path_max": 1.3},
				# the bare earth between the trees: a deep carpet of fallen leaves and dead sticks
				{"mesh": S.leaf(68), "density": 0.5, "cols": [Color("#4E3462"), Color("#5E3430"), Color("#3E2E52"), Color("#6A4430"), Color("#4A3A5A")], "scale": Vector2(1.2, 2.4), "where": "shore", "mat": "still", "path_gap": 0.8},
				{"mesh": S.twig(69, 0.5), "density": 0.22, "cols": [Color("#4A3E52"), Color("#3A3042"), Color("#5A4A44")], "scale": Vector2(1.92, 3.6), "where": "shore", "mat": "still", "path_gap": 1.0},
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

static func _scatter_list(p: String) -> Array:
	if not ResourceLoader.exists(p):
		return []
	var pack: Resource = load(p)
	return pack.get_meta("list", [])

## Adds the baked ground cover of world wi under parent.
## Items that draw the same mesh with the same material in the same chunk (the pebble
## kinds of option A and B are one shape) share one MultiMesh, so a chunk costs fewer draw
## calls; the instances and their order are unchanged. The baked buffers are already in
## MultiMesh layout (12 floats of transform, 4 of colour), so they are handed over whole.
static func add_scatter(wi: int, parent: Node3D) -> void:
	var list: Array = _scatter_list("res://board/look/baked/scatter_%d.res" % wi)
	if detail():
		list = list + _scatter_list("res://board/look/baked/scatter_b_%d.res" % wi)
	var groups := {}   # key -> [mesh, material key, PackedFloat32Array]
	var order: Array = []
	var shape_of := {} # mesh -> shape key (identical geometry gives the same key)
	var indexed_of := {} # mesh -> the same mesh indexed
	for item in list:
		var buf: PackedFloat32Array = item[1]
		if buf.is_empty():
			continue
		var mesh: Mesh = item[0]
		if not shape_of.has(mesh):
			shape_of[mesh] = _shape_key(mesh)
			indexed_of[mesh] = indexed(mesh)
		var chunk := Vector2i(floori(buf[3] / ScatterBake.CHUNK), floori(buf[11] / ScatterBake.CHUNK))
		var key := "%s|%s|%s" % [shape_of[mesh], item[2], chunk]
		if not groups.has(key):
			groups[key] = [indexed_of[mesh], item[2], PackedFloat32Array()]
			order.append(key)
		groups[key][2].append_array(buf)
	for key in order:
		var g: Array = groups[key]
		var buf: PackedFloat32Array = g[2]
		# the instance colour's alpha was always set to 1
		for k in range(15, buf.size(), 16):
			buf[k] = 1.0
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = g[0]
		mm.instance_count = buf.size() / 16
		mm.buffer = buf
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = foliage(g[1])
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)

## The mesh with identical corners shared (indexed), so each is shaded once: same
## triangles, same pixels. Older bakes wrote unindexed meshes; new ones come indexed.
static func indexed(m: Mesh) -> Mesh:
	var am := m as ArrayMesh
	if am == null or am.get_surface_count() != 1 or am.surface_get_array_index_len(0) > 0:
		return m
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.index()
	var out := st.commit()
	out.surface_set_material(0, am.surface_get_material(0))
	return out

## A key that is the same for meshes with identical geometry.
static func _shape_key(m: Mesh) -> String:
	var a := m.surface_get_arrays(0)
	var bytes := PackedByteArray()
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]:
		var v = a[k]
		if v != null:
			bytes.append_array(var_to_bytes(v))
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return "%d_%s" % [bytes.size(), h.finish().hex_encode()]

static var _prop_mat: Material
## Material for the baked board props: the crisp toy-paint shader when the surface detail is
## on (it always is in the locked look), the plain vertex-colour material otherwise.
static func prop_mat() -> Material:
	if not detail():
		return Art.vmat(0.7, 0.28)
	if _prop_mat == null:
		var m := ShaderMaterial.new()
		m.shader = load("res://board/look/prop.gdshader")
		_prop_mat = m
	return _prop_mat
