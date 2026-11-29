## Shared light + post rig, look "B" (graphics thread, Nov 29).
## Influence: Road to Vostok and PVKK (both Godot) for believable light, richer surface
## response and atmosphere, kept bright and kid-friendly. Look "A" is the current look
## and stays the default until Matt locks one in.
##
## Pick the look:  web URL ?look=b  |  user arg --look=b  |  env TF_LOOK=b  |  LightRig.force = "b"
## (same inputs as the board's Look.is_b(), so one toggle flips ground, props and light)
## Everything here runs on the Compatibility (WebGL2) renderer: no SSAO/SSR/volumetric
## fog; the "realism" comes from light balance, shadow quality, filmic tone mapping,
## a colour grade LUT, height haze, bloom on real highlights and a light sharpen pass.
class_name LightRig
extends Node

static var force := ""

## Per-world tuning for B: key warmth, key boost, ambient (sky) colour and level,
## haze colour lift and density.
const B := [
	{"warm": Color("#FFEAD0"), "key": 1.3, "amb": Color("#9FBCE6"), "amb_e": 0.30, "haze": 0.010, "haze_h": 3.0},
	{"warm": Color("#FFEAC8"), "key": 1.35, "amb": Color("#A4C4EC"), "amb_e": 0.30, "haze": 0.009, "haze_h": 3.0},
	{"warm": Color("#FFEFD2"), "key": 1.40, "amb": Color("#A8D2F0"), "amb_e": 0.32, "haze": 0.010, "haze_h": 2.6},
	{"warm": Color("#FFD9A0"), "key": 1.25, "amb": Color("#9AAE90"), "amb_e": 0.30, "haze": 0.018, "haze_h": 2.2},
	{"warm": Color("#E6DCFF"), "key": 1.25, "amb": Color("#7A68A8"), "amb_e": 0.55, "haze": 0.012, "haze_h": 2.4, "sat": 0.95},
]

var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var world_x := Callable()

static func mode() -> String:
	if force != "":
		return force
	if Look.is_b():
		return "b"
	var e := OS.get_environment("TF_LOOK")
	if e != "":
		return e.to_lower()
	for a in OS.get_cmdline_user_args():
		if a == "--look=b":
			return "b"
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search", true)
		if q is String and "look=b" in q:
			return "b"
	return "a"

## Call once after the scene's environment and lights exist. Does nothing in look A.
static func attach(parent: Node, e: Environment, key: DirectionalLight3D, fill_light: DirectionalLight3D, world_of: Callable = Callable()) -> LightRig:
	if mode() != "b":
		return null
	var r := LightRig.new()
	r.name = "LightRigB"
	r.env = e
	r.sun = key
	r.fill = fill_light
	r.world_x = world_of
	r._setup()
	parent.add_child(r)
	return r

func _setup() -> void:
	# filmic tone mapping with highlight roll-off (AgX tested: too grey for a kids' game)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	# bloom only on real highlights (sun glints, emissive), soft
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_hdr_scale = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# grade: gentle S-curve, warm highlights, cool shadows, saturation kept up for kids
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.2
	env.adjustment_color_correction = _grade_lut()
	# atmosphere: distance haze plus low height haze that pools in hollows and over water
	env.fog_enabled = true
	env.fog_density = 0.010
	env.fog_sky_affect = 0.0
	env.fog_height = -0.4
	env.fog_height_density = 0.08
	# light: key a little lower for longer, shaped shadows; crisper, deeper shadow cascades
	sun.rotation_degrees = Vector3(-42, -34, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 2.2
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	sun.light_specular = 1.25
	# fill becomes sky bounce: cooler, weaker, from above-behind
	if fill:
		fill.rotation_degrees = Vector3(-60, 150, 0)
		fill.light_color = Color("#A8C4FF")
		fill.light_energy = 0.22
		fill.light_specular = 0.0
	_post_pass()

## Screen pass: soft vignette, light sharpen (surface detail reads), faint grain.
func _post_pass() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://board/look/post_b.gdshader")
	rect.material = m
	layer.add_child(rect)
	add_child(layer)

func _process(_dt: float) -> void:
	# the scene sets its own per-world sun/ambient each frame; B rebalances on top
	var w := 0.0
	if world_x.is_valid():
		w = float(world_x.call())
	var i := clampi(int(floor(w)), 0, 4)
	var j := mini(i + 1, 4)
	var f := smoothstep(0.55, 0.95, w - i)
	var a: Dictionary = B[i]
	var b: Dictionary = B[j]
	sun.light_color = sun.light_color * a.warm.lerp(b.warm, f)
	sun.light_energy = sun.light_energy * lerpf(a.key, b.key, f)
	env.ambient_light_color = env.ambient_light_color.lerp(a.amb.lerp(b.amb, f), 0.6)
	env.ambient_light_energy = lerpf(a.amb_e, b.amb_e, f)
	env.fog_density = lerpf(a.haze, b.haze, f) * 0.22
	env.fog_height_density = lerpf(a.haze, b.haze, f) * 3.0
	env.adjustment_saturation = lerpf(a.get("sat", 1.2), b.get("sat", 1.2), f)
	env.fog_height = Terrain.WATER + lerpf(a.haze_h, b.haze_h, f) * 0.3

## 16^3 grade LUT built in code.
static func _grade_lut() -> ImageTexture3D:
	var n := 16
	var imgs: Array[Image] = []
	for bz in n:
		var img := Image.create(n, n, false, Image.FORMAT_RGB8)
		for gy in n:
			for rx in n:
				var c := Vector3(rx, gy, bz) / float(n - 1)
				var l := c.dot(Vector3(0.2126, 0.7152, 0.0722))
				# split tone: cool in shadows, warm in highlights, small amounts
				var sh := 1.0 - smoothstep(0.0, 0.45, l)
				var hi := smoothstep(0.55, 1.0, l)
				c += Vector3(-0.006, 0.002, 0.012) * sh
				c += Vector3(0.03, 0.012, -0.02) * hi
				# soft S-curve on luminance
				var l2 := l + 0.06 * sin((l - 0.5) * TAU) * -0.5 * (1.0 - absf(l - 0.5) * 2.0)
				c += Vector3.ONE * (l2 - l)
				c = c.clamp(Vector3.ZERO, Vector3.ONE)
				img.set_pixel(rx, gy, Color(c.x, c.y, c.z))
		imgs.append(img)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, n, n, n, false, imgs)
	return t
