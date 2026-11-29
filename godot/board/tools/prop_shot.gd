## Lineup render of the modelled props (assets/props/*.glb) with game-like lighting.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . -s res://board/tools/prop_shot.gd [-- name ...]
## Saves /tmp/props_lineup.png and /tmp/props_close_<row>.png (or /tmp/props_pick.png for a pick list).
extends SceneTree

const ROWS := [
	["bedroom", ["block_a", "block_b", "block_c", "crayon", "ball", "ring_stack", "toy_tree", "marble", "house_toy"]],
	["castle", ["tower_keep", "tower_small", "wall_a", "wall_b", "hay_bale", "target", "tree_oak", "tree_pine", "bush", "rock_a", "rock_b", "flowers", "grass"]],
	["pier", ["lighthouse", "beach_hut", "cottage", "boathouse", "palm_a", "palm_b", "crate", "barrel", "umbrella", "rowboat", "dune_grass", "shell", "starfish"]],
	["bog", ["bog_shack", "cauldron", "cypress", "cattails", "lily_pad", "mushroom", "rock_a", "bush", "grass"]],
	["forest", ["tree_twisted", "tree_pine", "mushroom_glow", "crystal", "pumpkin", "jack", "lantern_post", "grass"]],
]
# per-row tints so the lineup shows props the way dress.gd colours them
const TINTS := {
	"bog/rock_a": Color(0.72, 0.67, 0.5), "bog/bush": Color(1.0, 0.78, 0.87), "bog/grass": Color(0.89, 0.72, 0.86),
	"forest/tree_pine": Color(0.74, 0.51, 1.1), "forest/grass": Color(0.74, 0.54, 1.22),
	"bedroom/toy_tree": Color("#3DBA5A"), "bedroom/marble": Color("#3E7FE0"),
	"bedroom/block_a": Color("#E8473A"), "bedroom/block_b": Color("#3E7FE0"), "bedroom/block_c": Color("#F3C21E"),
	"bedroom/crayon": Color("#3DBA5A"), "forest/crystal": Color("#8C6CFF"), "forest/mushroom_glow": Color("#7AE8FF"),
	"bedroom/house_toy": Color("#F6E2B8"), "pier/beach_hut": Color("#7EC4D8"), "pier/cottage": Color("#F2C25A"),
	"pier/boathouse": Color("#B07A48"),
}
const TINTS2 := {
	"bedroom/block_a": Color("#F3C21E"), "bedroom/block_b": Color("#E8473A"), "bedroom/block_c": Color("#3DBA5A"),
	"bedroom/crayon": Color("#BDF0C8"), "bedroom/house_toy": Color("#3E7FE0"), "pier/beach_hut": Color("#F4F1EA"),
	"pier/cottage": Color("#E8473A"), "pier/boathouse": Color("#3E62C8"),
}

var cam: Camera3D
var shots: Array = []
var frame := 0
var idx := 0

func _init() -> void:
	root.size = Vector2i(1600, 900)
	var pick := OS.get_cmdline_user_args()
	var rows: Array = ROWS
	if pick.size() > 0:
		rows = [["pick", pick]]
	_env()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gl := SurfaceTool.new()
	gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := 0.0
	var row_info: Array = []
	var maxw := 0.0
	for r in rows:
		var x := 0.0
		var depth := 0.0
		var hmax := 0.0
		var items: Array = []
		for nm in r[1]:
			if not PropLib.has(nm):
				continue
			var box := PropLib.aabb(nm)
			items.append([nm, box])
			x += box.size.x + 0.8
			depth = maxf(depth, box.size.z)
			hmax = maxf(hmax, box.size.y)
		var w := x
		maxw = maxf(maxw, w)
		x = -w * 0.5
		for it in items:
			var box: AABB = it[1]
			var key := "%s/%s" % [r[0], it[0]]
			if not TINTS.has(key):
				for k in TINTS:
					if String(k).ends_with("/" + it[0]):
						key = k
						break
			var px := x - box.position.x
			PropLib.add(st, gl, it[0], Transform3D(Basis(), Vector3(px, 0, z)), TINTS.get(key, Color.WHITE), TINTS2.get(key, Color.WHITE))
			x += box.size.x + 0.8
		row_info.append([r[0], z, w, hmax])
		z -= maxf(depth, 2.0) + 7.0
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Art.vmat(0.7, 0.28)
	root.add_child(mi)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://board/glow_vc.gdshader")
	var gi := MeshInstance3D.new()
	gi.mesh = gl.commit()
	gi.material_override = gm
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(gi)
	# ground
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	var floor := MeshInstance3D.new()
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#3E5A2E")
	fm.roughness = 1.0
	fm.metallic_specular = 0.0
	floor.material_override = fm
	root.add_child(floor)
	cam = Camera3D.new()
	cam.fov = 32
	cam.far = 500
	root.add_child(cam)
	cam.current = true
	var zc: float = (float(row_info[0][1]) + float(row_info[-1][1])) * 0.5
	var span: float = maxf(maxw, absf(float(row_info[-1][1]) - float(row_info[0][1])) * 1.6)
	if pick.size() > 0:
		var ri: Array = row_info[0]
		var d: float = maxf(ri[2] * 0.78, ri[3] * 2.4) + 1.0
		shots.append(["/tmp/props_pick.png", Vector3(0, ri[3] * 0.5 + d * 0.32, ri[1] + d), Vector3(0, ri[3] * 0.4, ri[1])])
	else:
		shots.append(["/tmp/props_lineup.png", Vector3(0, span * 0.85, zc + span * 1.25), Vector3(0, 0, zc - 1.0)])
		for ri in row_info:
			var d: float = maxf(ri[2] * 0.62, ri[3] * 2.6) + 2.0
			shots.append(["/tmp/props_close_%s.png" % ri[0], Vector3(0, ri[3] * 0.5 + d * 0.3, ri[1] + d), Vector3(0, ri[3] * 0.38, ri[1])])
	print("props tris: paint %d glow %d" % [mi.mesh.get_faces().size() / 3, gi.mesh.get_faces().size() / 3])

func _env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#9CC8F4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#B8D4FF")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.8
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("#FFE6C4")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 120.0
	sun.shadow_normal_bias = 1.0
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 140, 0)
	fill.light_color = Color("#B8C8FF")
	fill.light_energy = 0.3
	root.add_child(fill)

func _process(_dt: float) -> bool:
	frame += 1
	if frame == 1:
		_place()
	if frame % 10 == 0:
		root.get_texture().get_image().save_png(shots[idx][0])
		print("saved ", shots[idx][0])
		idx += 1
		if idx >= shots.size():
			return true
		_place()
	return false

func _place() -> void:
	cam.position = shots[idx][1]
	cam.look_at(shots[idx][2], Vector3.UP)
