# Headless test: the Gloom (cine/sets/gloom.gd), Czernobog's world for v5 shots 1 to 3 (and the
# view through the rip, shot 19). Builds the set and checks its main pieces, Czernobog's rig and
# pose, the hands and jar, the three shots, and the ?cine=gloom preview link.
#   godot --headless --path godot -s res://tests/test_gloom_set.gd
extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	_main.call_deferred()

func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)

func _tris(n: MeshInstance3D) -> int:
	if n == null or not (n.mesh is ArrayMesh) or n.mesh.get_surface_count() == 0:
		return 0
	return n.mesh.surface_get_array_len(0) / 3

func _main() -> void:
	var G = load("res://cine/sets/gloom.gd")
	ok(G != null, "gloom.gd loads")
	var root := Node3D.new()
	get_root().add_child(root)
	var g = G.make(root)
	ok(g != null and g.get_parent() == root, "make() builds the set under its parent")
	ok(g.global_position == G.AT and not g.visible, "it stands far off at AT, hidden until a shot shows it")
	ok(g.sky != null and g.sky.mesh is SphereMesh and (g.sky.mesh as SphereMesh).radius == G.SKY_R, "the sky sphere")
	ok(g.sky_m.shader == G.SKY, "the sky has the Gloom sky shader (dead stars, the crack)")
	ok(g.key != null and not g.key.shadow_enabled and g.under != null and not g.under.shadow_enabled, "two directional lights, no shadows")
	var lights: int = g.find_children("*", "OmniLight3D", true, false).size() + g.find_children("*", "SpotLight3D", true, false).size()
	ok(lights == 0, "no point or spot lights (the forge and eyes light by shader)")
	var meshes: Array = g.find_children("*", "MeshInstance3D", true, false)
	var big := 0
	for m in meshes:
		if _tris(m) > 10000:
			big += 1
		ok((m as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow casting: " + str(m.get_path()))
	ok(big >= 1, "the scenery is merged into big meshes, not hundreds of parts")
	ok(g.far_m != null and g.mount_m != null and g.throne_m != null and g.iron_m != null and g.toy_m != null, "rock, Mount Gloom, throne, forge iron and frozen-toy materials")
	ok(g.get_node_or_null("Forge") != null, "the Gloom Forge")
	ok(g.fire_m != null and g.fire_m.shader == G.FIRE, "the forge's red fire")
	ok(g.embers is CPUParticles3D and g.smoke is CPUParticles3D and g.ash is CPUParticles3D, "embers, smoke and the ash that falls up")
	ok(g.toy_spots.size() >= 9, "the frozen toys round the forge (%d)" % g.toy_spots.size())
	var fp: Vector3 = g.forge_point()
	ok(fp.distance_to(G.AT + G.FORGE) < 8.0, "the forge's glow point is at its mouth")
	ok(g.star != null and (g.star_point() - G.AT).normalized().dot(G.CRACK_DIR.normalized()) > 0.95 and g.star_point().distance_to(G.AT) > 60.0, "the Forge Star twinkles far up in the crack")
	var fv: Dictionary = g.far_view()
	ok(fv.has("pos") and fv.has("look") and fv.has("fov"), "a far view key for shot 19")
	# Czernobog
	var z = g.giant
	ok(z != null and z.get_parent() == g, "Czernobog is in the set")
	ok(ResourceLoader.exists(G.GIANT_GLB), "his model exists")
	ok(z.skel != null and z._ok, "his rig loaded (head and chest bones)")
	ok(absf(z.k * 1.893 - G.GIANT_H) < 0.01 and G.GIANT_H > 8.0 * 1.5, "he's a giant (%.1f m, toys about 1.5)" % G.GIANT_H)
	ok(z.wings != null and z.wing_m != null and z.wing_m.shader == G.WING, "his big folded wings")
	ok(z.eye_halo.size() == 2, "two eyes")
	var tail: int = z.skel.find_bone("tail")
	ok(tail >= 0 and z.skel.get_bone_pose_scale(tail).x < 0.01, "his model's small wings folded away")
	var e0: Vector3 = z.eye_point()
	ok(e0.y - z.global_position.y > G.GIANT_H * 0.75, "his eyes are up in his head")
	# pose: the head turns up to the crack, the arms come up with the jar
	var h0: Quaternion = z.skel.get_bone_pose_rotation(z.skel.find_bone("head"))
	var f0: Vector3 = z.fist_point("arm_back")
	z.look = 1.0
	z.arms = 1.0
	z._pose()
	ok(not z.skel.get_bone_pose_rotation(z.skel.find_bone("head")).is_equal_approx(h0), "looking up turns his head")
	var f1: Vector3 = z.fist_point("arm_back")
	ok(f1.y > f0.y + 1.5, "the arms come up (fist %.1f -> %.1f m)" % [f0.y - z.global_position.y, f1.y - z.global_position.y])
	# the hands and the jar
	var hd = g.hands
	ok(hd != null and hd.low != null and hd.high != null and not hd.visible, "his two detailed hands, hidden until the close shot")
	ok(hd.jar != null and hd.jar.gloom_m.shader == G.SWIRL, "the little jar with the swirling purple gloom")
	hd.jar.fill = 0.6
	ok(absf(float(hd.jar.gloom_m.get_shader_parameter("fill")) - 0.6) < 0.001, "the jar fills")
	hd.jar.seal = 1.0
	ok(absf(hd.jar.stopper.position.y - 0.66) < 0.01, "the stopper presses home")
	hd.lay_stream()
	ok(hd.stream.mesh != null, "the gloom stream pours into the neck")
	# the shots
	var Fake := FakeStyle.new()
	Fake.gloom = g
	var S: Array = G.shots(Fake)
	var ns := []
	for s in S:
		ns.append(int(s.n))
	ok(ns == [1, 2, 3], "shots 1, 2 and 3")
	ok(S[0].get("in", {}).get("kind", "") == "dip" and float(S[0].in.get("open", 0.0)) > 2.0, "shot 1 fades up slowly from black")
	ok(S[1].has("line_at") and S[2].has("line_at"), "shots 2 and 3 carry Czernobog's lines")
	var st = load("res://cine/styles/style_v5.gd")
	ok(2 in st.V5_SPOKEN and 3 in st.V5_SPOKEN, "style_v5 voices shots 2 and 3")
	for n in [2, 3]:
		ok(ResourceLoader.exists(st.V5_VOICE % n), "voice clip for shot %d" % n)
	ok(ResourceLoader.exists(G.MUSIC), "the backwards music box track")
	# the preview links
	var cs := FileAccess.get_file_as_string("res://cine/cine_screen.gd")
	ok(cs.contains('"gloom":') and cs.contains('part.get("to", 3)'), "?cine=gloom is v5 shots 1 to 3")
	root.queue_free()
	print("gloom set: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

class FakeStyle:
	var gloom
	var p = null
	var arena = null
	var space = null
	var cockpit = null
