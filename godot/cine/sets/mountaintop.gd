## The Mountaintop, for the Chapter 6 film (locked script scene "mountaintop", cards ch6 and
## ch6_hiding): the summit at the top of the world in a storm, where the dark Star Bridge starts
## its climb into the sky, all the way to Mount Gloom in a frame of torn, colourless sky. Built
## in code (own work, no art files) on the arena kit, so the film gets the game's moonlit grade,
## rim lights and the web merge (every kit piece bakes into a couple of meshes on the phone).
##
##   the summit     a plateau of dark wet slate with a broken rocky lip, falling away in ridged
##                  cliffs into a sea of storm cloud; dark spires with pink crystals round the
##                  back (the board's mountaintop), boulders, and the bridge's foot: two stone
##                  pillars with gold star finials either side of the first glass step
##   StarBridge     the bridge itself: one mesh (glass deck, its edge, rails, posts and lamps)
##                  with one shader; dark obsidian glass until `lit` runs up it tile by tile in
##                  warm starlight (shot 13: "lighting it step by step to Mount Gloom")
##   Mount Gloom    at the bridge's far end: an upside-down mountain hanging in the sky with the
##                  dark Gloom Forge (one red mouth) on its flat top, and a post with chains for
##                  Wanda (the film stands the real Wanda there); SkyTear behind it: a jagged
##                  hole in the storm onto the Gloom's colourless sky, which can crack wider
##   the storm      the kit sky turned to storm, grey storm banks, the cloud sea, rain, lightning
##                  (`lightning()`: a bolt and a flash of the whole sky)
##
## Pieces the film builds on top (classes here, used by cine/styles/arrival_ch6.gd):
##   SpreadWings    Czernobog's folded wings (cine/sets/gloom.gd Giant) as one mesh that opens
##                  into huge spread bat wings (`spread` 0..1, done in the vertex shader)
##   GloomPillar    the column of gloom he rises out of, from the abyss beside the summit
##   GloomRope      a tendril of gloom from his hand to the Hunter that wraps him and can SNAP
##   GloomCoil      gloom ribbons curling round the Hunter (`amount`)
##   creep_mat()    the Hunter's armour turning glossy-dark from the feet up (`level` 0..1)
##   Slash          Arthur's Sacred Slice: a gold crescent sweeping through the air
##   LightSword     the great sword of light that comes down with it (the game's Sacred Slice)
##   StarBeam       the beam of starlight shooting up the mountain from far below
##
## Cost on the iPhone (Compatibility): the kit pieces bake into 2 meshes; summit 1, far peaks 1,
## cloud sea 1, storm banks 1 multimesh, bridge 1, finials 1, Mount Gloom 1, forge 3, tear 1,
## rain 1. No real lights beyond the arena's directional ones; the forge's red and the beam's
## gold are faked in the shaders.
extends ArenaKit

const Props := preload("res://cine/cine_props.gd")
const Gloom := preload("res://cine/sets/gloom.gd")

## the bridge's curve (a cubic Bezier): the first glass step at the summit .. Mount Gloom
const B0 := Vector3(0.0, 0.16, -7.3)
const B1 := Vector3(0.0, 3.2, -36.0)
const B2 := Vector3(9.0, 28.0, -92.0)
const B3 := Vector3(22.0, 50.0, -148.0)
const DECK_W := 2.5
const TILES := 96                       # glass tiles from the summit to Mount Gloom
const MOUNT := Vector3(23.6, 50.0, -158.5)   # the top of Mount Gloom (its flat top)
const MOUNT_R := 9.0
# (Mount Gloom's top is a shallow cone, 0.45 above MOUNT at its middle, so these sit on it, not in it)
const FORGE := Vector3(26.4, 50.2, -161.6)   # the Gloom Forge
const POST := Vector3(22.0, 50.32, -160.2)   # Wanda's post (her chains)
const TEAR_DIST := 72.0                      # the torn sky, this far behind Mount Gloom
const SUMMIT_R := 10.6                       # the plateau's broken edge

var bridge: MeshInstance3D
var bridge_m: ShaderMaterial
var finial_m: StandardMaterial3D
var tear: MeshInstance3D
var tear_m: ShaderMaterial
var forge_glow: MeshInstance3D
var forge_m: ShaderMaterial
var cloud_m: ShaderMaterial
var rain: CPUParticles3D
var banks_m: ShaderMaterial
var rock_m: ShaderMaterial
var mount_m: ShaderMaterial
var chain_root: Node3D
var _storm := 0.0                            # a lightning flash, fading (0..1)
var _bolts: Array = []

func _init(arena_id := "") -> void:
	# its own id, so the web merge cache never mixes this set with the fight arena's
	super("mountaintop-film" if arena_id != "" else "")

func theme() -> Dictionary:
	return {
		"fog": Color("#2C2A44"), "fog_amt": 0.55, "fog_begin": 24.0, "fog_end": 260.0, "fog_sky": 0.15,
		"contrast": 1.1, "sat": 1.0, "exposure": 0.95, "glow": 0.6,
		"sky": {"zenith": Color("#07070F"), "horizon": Color("#2E2B47"), "below": Color("#121120"),
			"sun_dir": Vector3(-0.3, 0.25, 0.9), "sun_col": Color(0.6, 0.6, 0.75), "sun_size": 0.99995, "halo": 0.08,
			"clouds": 0.95, "cloud_col": Color("#4A4762"), "cloud_shade": Color("#14131F"), "stars": 0.0, "nebula": 0.0},
		"amb": Color("#565A88"), "amb_e": 0.32,
		"sun": Color(0.7, 0.75, 1.0), "sun_e": 1.0, "sun_rot": Vector3(-38, 28, 0), "shadow_dist": 30.0,
		"fill": Color("#8E7CC8"), "fill_e": 0.35, "fill_rot": Vector3(-18, 200, 0),
		"rim": Color(0.82, 0.86, 1.0), "rim_e": 2.0, "rim_rot": Vector3(-22, 110, 0), "lift_e": 0.55,
		"ground": {"hill": 0.0, "c1": Color("#2A2B38"), "c2": Color("#2A2B38"), "c3": Color("#2A2B38"), "c4": Color("#2A2B38")},
	}

func dress() -> void:
	rng.seed = 6606
	# the kit's flat floor goes: the summit is its own rock, falling away on every side
	if ground_mat:
		for c in get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).material_override == ground_mat:
				(c as MeshInstance3D).visible = false
	rock_m = Gloom.rock_mat(Color(0.075, 0.078, 0.1), Color(0.34, 0.35, 0.42), 0.18)
	rock_m.set_shader_parameter("rim_col", Color(0.42, 0.44, 0.6))
	rock_m.set_shader_parameter("rim_k", 0.35)
	rock_m.set_shader_parameter("gloss", 0.35)   # wet with the rain
	rock_m.set_shader_parameter("strata", 0.45)
	_summit()
	_far_peaks()
	_rim_dressing()
	_bridge_foot()
	bridge = _star_bridge()
	_mount_gloom()
	tear = _sky_tear()
	_cloud_sea()
	_storm_banks()
	_rain()

# ------------------------------------------------------------------ the summit

## the summit's height at (x, z): flat where the toys stand, a broken lip round the edge
func summit_y(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var a := atan2(z, x)
	var n := 0.5 + 0.5 * sin(a * 7.0 + 1.3) * sin(a * 3.0 - 0.4) + 0.25 * sin(a * 13.0)
	if r < 6.8:
		return 0.025 * sin(x * 1.7 + z * 0.9) * sin(z * 2.1 - x * 0.6)
	if r < SUMMIT_R:
		var k := smoothstep(6.8, 9.4, r)
		return k * (0.25 + 0.75 * n) * 0.9 - smoothstep(9.6, SUMMIT_R, r) * 0.6
	return -1.0

func _summit() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 64
	var radii := [0.0, 1.4, 2.8, 4.2, 5.6, 6.8, 7.6, 8.3, 8.9, 9.4, 9.9, SUMMIT_R]
	var drop := [1.2, 2.6, 4.6, 7.5, 11.5, 17.0, 24.0, 33.0, 45.0, 60.0]
	var rows: Array = []
	# the plateau: rings round the middle, the outline broken by the lip
	for i in radii.size():
		var row: Array = []
		for j in segs:
			var a := TAU * float(j) / segs
			var wob := 1.0 + 0.06 * sin(a * 5.0 + 0.7) + 0.04 * sin(a * 11.0 + 2.1)
			var r: float = float(radii[i]) * (wob if float(radii[i]) > 7.0 else 1.0)
			var x := cos(a) * r
			var z := sin(a) * r
			row.append(Vector3(x, summit_y(x, z) if i < radii.size() - 1 else summit_y(x * 0.97, z * 0.97) - 0.7, z))
		rows.append(row)
	# the cliffs: ridged and gullied, widening as they fall into the cloud
	for d in drop:
		var row: Array = []
		for j in segs:
			var a := TAU * float(j) / segs
			var dd: float = d
			var ridge := 1.0 + 0.16 * sin(a * 6.0 + dd * 0.05) + 0.1 * sin(a * 13.0 - dd * 0.11) + rng.randf_range(-0.05, 0.05)
			var r := (SUMMIT_R + pow(dd, 0.92) * 1.15) * ridge
			row.append(Vector3(cos(a) * r, -dd + rng.randf_range(-0.4, 0.4) * minf(dd * 0.1, 1.5), sin(a) * r))
		rows.append(row)
	for i in rows.size() - 1:
		for j in segs:
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i][(j + 1) % segs]
			var c: Vector3 = rows[i + 1][(j + 1) % segs]
			var d2: Vector3 = rows[i + 1][j]
			var up := Vector3.UP if i < radii.size() - 1 else Vector3((a.x + b.x) * 0.5, 0.0, (a.z + b.z) * 0.5)
			if i > 0:
				Gloom.tri(st, a, b, c, up)
			Gloom.tri(st, a, c, d2, up)
	st.generate_normals()
	var mi := Gloom.mi(self, st.commit(), rock_m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Summit"

## jagged peaks poking out of the cloud sea all round, far off
func _far_peaks() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 16:
		var a := TAU * float(k) / 16.0 + rng.randf_range(-0.12, 0.12)
		var dist := rng.randf_range(120.0, 260.0)
		var at := Vector3(cos(a) * dist, -30.0, sin(a) * dist)
		var h := rng.randf_range(26.0, 58.0)
		var r := h * rng.randf_range(0.45, 0.7)
		_peak_into(st, at, r, h, k * 7 + 3)
	st.generate_normals()
	var m := Gloom.rock_mat(Color(0.05, 0.05, 0.075), Color(0.22, 0.22, 0.3), 0.06)
	m.set_shader_parameter("rim_col", Color(0.35, 0.36, 0.5))
	m.set_shader_parameter("rim_k", 0.3)
	Gloom.mi(self, st.commit(), m).name = "FarPeaks"

## a right-way-up mountain: ridges and gullies up to a broken point
func _peak_into(st: SurfaceTool, at: Vector3, r: float, h: float, sd: int) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = sd
	var segs := 12
	var rings := 6
	var tip := at + Vector3(rr.randf_range(-0.1, 0.1) * r, h, rr.randf_range(-0.1, 0.1) * r)
	var grid: Array = []
	for i in rings:
		var t := float(i) / rings
		var row: Array = []
		for j in segs:
			var a := TAU * float(j) / segs
			var ridge := 1.0 + 0.22 * sin(a * 3.0 + sd) + rr.randf_range(-0.12, 0.12)
			var q := at.lerp(tip, t) + Vector3(cos(a), 0, sin(a)) * r * pow(1.0 - t, 0.9) * ridge
			q.y += rr.randf_range(-0.04, 0.04) * h
			row.append(q)
		grid.append(row)
	for i in rings:
		for j in segs:
			var a: Vector3 = grid[i][j]
			var b: Vector3 = grid[i][(j + 1) % segs]
			var out := Vector3(a.x - at.x, 0, a.z - at.z)
			if i + 1 < rings:
				var c: Vector3 = grid[i + 1][(j + 1) % segs]
				var d: Vector3 = grid[i + 1][j]
				Gloom.tri(st, a, b, c, out)
				Gloom.tri(st, a, c, d, out)
			else:
				Gloom.tri(st, a, b, tip, out)

## dark spires with pink crystals round the back of the summit, boulders, a few dead trees
func _rim_dressing() -> void:
	var spire := mat(Color("#1E1C2A"), Color("#3A3650"), 0.0, 4.0, 0.55)
	var pink := glowmat(Color("#FF5A8A"), 2.6)
	var violet := glowmat(Color("#B07CFF"), 2.2)
	for k in 11:
		var a := TAU * float(k) / 11.0 + 0.15
		# leave the front (the camera side, +Z) and the bridge's foot (-Z) open
		if (a > 0.95 and a < 2.25) or (a > 4.35 and a < 5.05):
			continue
		var r := rng.randf_range(8.6, 10.0)
		var at := Vector3(cos(a) * r, 0.0, sin(a) * r)
		at.y = summit_y(at.x, at.z) - 0.3
		var h := rng.randf_range(2.4, 4.6)
		var lean := Vector3(sin(a) * 0.18, 0.0, -cos(a) * 0.18)
		cyl(at + Vector3(0, h * 0.5, 0), 0.0, rng.randf_range(0.45, 0.7), h, spire, 5, Vector3(lean.x, rng.randf() * TAU, lean.z))
		cyl(at + Vector3(0.35, h * 0.28, 0.2), 0.0, 0.3, h * 0.45, spire, 5, Vector3(-0.3, rng.randf() * TAU, 0.25))
		var cp := at + Vector3(rng.randf_range(-0.4, 0.4), h * 0.62, rng.randf_range(-0.4, 0.4))
		for g in 3:
			var gh := rng.randf_range(0.35, 0.7)
			cyl(cp + Vector3(rng.randf_range(-0.25, 0.25), gh * 0.4, rng.randf_range(-0.25, 0.25)), 0.0, gh * 0.22, gh,
				pink if (k + g) % 3 != 0 else violet, 5, Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6)), false)
	# boulders on the lip and a big one the ship's leg sits on
	var slate := Color("#2C2D3C")
	var slate_top := Color("#4C4E62")
	for k in 16:
		var a := TAU * float(k) / 16.0 + rng.randf_range(-0.15, 0.15)
		if a > 1.15 and a < 2.0:
			continue
		var r := rng.randf_range(7.6, 9.8)
		var at := Vector3(cos(a) * r, 0.0, sin(a) * r)
		at.y = summit_y(at.x, at.z) - 0.1
		rock(at, rng.randf_range(0.35, 0.9), slate, slate_top)
	rock(Vector3(-4.3, 0.05, -5.6), 0.75, slate, slate_top)
	rock(Vector3(3.6, 0.0, -4.8), 0.5, slate, slate_top)
	rock(Vector3(-6.2, 0.0, 1.8), 0.55, slate, slate_top)
	rock(Vector3(5.9, 0.0, 2.6), 0.45, slate, slate_top)
	# scree and pebbles on the flat
	for k in 40:
		var a := rng.randf() * TAU
		var r := rng.randf_range(3.5, 7.2)
		var at := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if at.z > 0.5 and absf(at.x) < 3.0:
			continue   # keep the team's ground clear
		rock(at, rng.randf_range(0.06, 0.16), slate, slate_top)
	# two dead trees bent by the wind
	var bark := mat(Color("#231E26"), Color("#3E3640"), 0.0, 2.5, 0.85)
	for tp in [[Vector3(-7.6, 0, -2.2), 1.0], [Vector3(7.9, 0, -1.0), -1.0]]:
		var base: Vector3 = tp[0]
		base.y = summit_y(base.x, base.z) - 0.1
		var s: float = tp[1]
		var pts := [base, base + Vector3(0.1 * s, 0.9, 0.05), base + Vector3(0.45 * s, 1.7, 0.15), base + Vector3(0.95 * s, 2.3, 0.1)]
		tube(Vector3.ZERO, pts, [0.16, 0.12, 0.08, 0.03], bark, 6)
		var br: Vector3 = pts[2]
		tube(Vector3.ZERO, [br, br + Vector3(-0.3 * s, 0.45, 0.2), br + Vector3(-0.35 * s, 0.85, 0.35)], [0.06, 0.04, 0.015], bark, 5)
		var br2: Vector3 = pts[1]
		tube(Vector3.ZERO, [br2, br2 + Vector3(0.5 * s, 0.25, -0.2), br2 + Vector3(0.85 * s, 0.3, -0.35)], [0.05, 0.03, 0.012], bark, 5)

## the bridge's foot: a low stone landing, two pillars with gold rings and star finials
func _bridge_foot() -> void:
	var stone := mat(Color("#34324A"), Color("#5A5674"), 0.0, 3.4, 0.6)
	var dark := mat(Color("#1C1A2A"), Color("#2E2C40"), 0.0, 1.0, 0.5)
	var gold := mat(Color("#B88A3A"), Color("#F2C870"), 0.0, 3.6, 0.3)
	box(Vector3(0, 0.07, -6.5), Vector3(4.6, 0.14, 1.9), stone, Vector3.ZERO, 0.05)
	box(Vector3(0, 0.12, -7.05), Vector3(3.2, 0.1, 0.8), dark, Vector3.ZERO, 0.03)
	finial_m = StandardMaterial3D.new()
	finial_m.albedo_color = Color("#C89A48")
	finial_m.metallic = 0.7
	finial_m.roughness = 0.3
	finial_m.emission_enabled = true
	finial_m.emission = Color("#FFB848")
	finial_m.emission_energy_multiplier = 0.15
	var star := Props.star_mesh(0.32, 0.14, 0.12)
	for sx in [-1.0, 1.0]:
		var at := Vector3(sx * 1.75, 0.0, -6.9)
		box(at + Vector3(0, 0.25, 0), Vector3(0.9, 0.5, 0.9), stone, Vector3.ZERO, 0.06)
		box(at + Vector3(0, 1.7, 0), Vector3(0.62, 2.6, 0.62), stone, Vector3(0, 0.0, 0.0), 0.08)
		for gy in [0.62, 2.1, 3.0]:
			box(at + Vector3(0, gy, 0), Vector3(0.7, 0.09, 0.7), gold, Vector3.ZERO, 0.03)
		box(at + Vector3(0, 3.12, 0), Vector3(0.8, 0.16, 0.8), stone, Vector3.ZERO, 0.05)
		cyl(at + Vector3(0, 3.3, 0), 0.09, 0.14, 0.24, gold, 10)
		var f := MeshInstance3D.new()
		f.mesh = star
		f.material_override = finial_m
		f.position = at + Vector3(0, 3.72, 0)
		f.rotation = Vector3(0, 0.0, sx * 0.2)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.set_meta("keep", true)
		add_child(f)
		spin(f, 1, 0.35 * sx)

# ------------------------------------------------------------------ the Star Bridge

## a point on the bridge deck's middle line (u 0 at the summit .. 1 at Mount Gloom)
static func bridge_point(u: float) -> Vector3:
	var a := B0.lerp(B1, u)
	var b := B1.lerp(B2, u)
	var c := B2.lerp(B3, u)
	return a.lerp(b, u).lerp(b.lerp(c, u), u)

static func bridge_dir(u: float) -> Vector3:
	return (bridge_point(minf(1.0, u + 0.004)) - bridge_point(maxf(0.0, u - 0.004))).normalized()

const BRIDGE_SH := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float lit = 0.0;         // how far up the bridge the starlight has run (0..1)
uniform float tiles = 96.0;
uniform float pulse = 0.0;       // a wave of light along it when it lights
varying vec2 bu;                 // x: u along the bridge, y: part (0 deck, 1 edge, 2 rail, 3 post, 4 lamp)
varying vec3 wp;
void vertex() {
	bu = UV2;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float u = bu.x;
	float part = bu.y;
	float tile = floor(u * tiles);
	float on = step(tile + 0.5, lit * tiles);                     // this tile is lit
	float fresh = on * (1.0 - smoothstep(0.0, 4.0, lit * tiles - tile));   // just lit: hot
	float n = texture(noise, wp.xz * 0.35).r;
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	vec3 glass = vec3(0.035, 0.03, 0.06);
	vec3 seam_dark = vec3(0.16, 0.1, 0.3);
	vec3 gold = vec3(1.0, 0.74, 0.36);
	vec3 alb = glass;
	vec3 em = vec3(0.0);
	float rough = 0.12;
	if (part < 0.5) {
		// the glass deck: tiles with thin seams, a faint violet starlight inside when dark
		float tu = fract(u * tiles);
		float seam = max(smoothstep(0.06, 0.0, tu), smoothstep(0.94, 1.0, tu));
		float side = smoothstep(0.08, 0.0, min(UV.x, 1.0 - UV.x));
		float lane = smoothstep(0.03, 0.0, abs(UV.x - 0.5));
		seam = max(seam, side);
		float sparkle = pow(texture(noise, vec2(UV.x * 3.0, u * tiles * 0.7)).r, 9.0) * 6.0;
		em += seam_dark * (seam * 1.3 + 0.1 + sparkle * 0.12) * (1.0 - on);
		em += gold * on * (0.22 + seam * 1.3 + lane * 0.35 + sparkle * 0.4) + vec3(1.0, 0.9, 0.7) * fresh * (0.9 + seam * 2.0);
		alb = mix(glass, vec3(0.3, 0.22, 0.12), on * 0.6);
	} else if (part < 1.5) {
		// the deck's edge: a thin bright line
		em += seam_dark * 2.2 * (1.0 - on) + gold * on * 1.6 + vec3(1.0, 0.9, 0.7) * fresh * 2.0;
	} else if (part < 3.5) {
		// rails and posts: dark iron, gilded once lit
		alb = mix(vec3(0.06, 0.055, 0.08), vec3(0.55, 0.4, 0.18), on);
		rough = mix(0.35, 0.25, on);
		em += gold * on * 0.12 + vec3(0.3, 0.25, 0.45) * fres * 0.4;
	} else {
		// the lamps: dead grey glass until the light reaches them, then little suns
		alb = mix(vec3(0.12, 0.11, 0.15), vec3(1.0, 0.85, 0.5), on);
		em += vec3(1.0, 0.78, 0.4) * on * (2.4 + fresh * 2.5) + vec3(0.35, 0.3, 0.6) * (1.0 - on) * 0.7;
	}
	em += vec3(0.4, 0.35, 0.6) * fres * 0.25 * (1.0 - on);
	ALBEDO = alb;
	ROUGHNESS = rough;
	SPECULAR = 0.7;
	METALLIC = part > 1.5 && part < 3.5 ? 0.6 : 0.0;
	EMISSION = em;
}
"""

func _star_bridge() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 240
	var frames: Array = []
	for i in n + 1:
		var u := float(i) / n
		var c := bridge_point(u)
		var f := bridge_dir(u)
		var side := f.cross(Vector3.UP).normalized()
		var upv := side.cross(f).normalized()
		frames.append([c, side, upv, u])
	var thick := 0.34
	# deck (top, bottom, edges)
	for i in n:
		var A: Array = frames[i]
		var B: Array = frames[i + 1]
		var hw := DECK_W * 0.5
		var a0: Vector3 = A[0] - A[1] * hw
		var a1: Vector3 = A[0] + A[1] * hw
		var b0: Vector3 = B[0] - B[1] * hw
		var b1: Vector3 = B[0] + B[1] * hw
		var dn: Vector3 = -A[2] * thick
		var ua := float(A[3])
		var ub := float(B[3])
		_q(st, a0, a1, b1, b0, A[2], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], [ua, ua, ub, ub], 0.0)
		_q(st, a0 + dn, b0 + dn, b1 + dn, a1 + dn, -A[2], [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [ua, ub, ub, ua], 1.0)
		_q(st, a0, b0, b0 + dn, a0 + dn, -A[1], [Vector2(0, 0), Vector2(0, 1), Vector2(0, 1), Vector2(0, 0)], [ua, ub, ub, ua], 1.0)
		_q(st, a1, a1 + dn, b1 + dn, b1, A[1], [Vector2(1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(1, 1)], [ua, ua, ub, ub], 1.0)
	# rails on both sides: posts every few tiles, a lamp on each post, a rail along their tops
	var post_h := 0.62
	for sx in [-1.0, 1.0]:
		var rail_pts: Array = []
		for i in range(0, n + 1, 1):
			var F: Array = frames[i]
			rail_pts.append([F[0] + F[1] * sx * (DECK_W * 0.5 - 0.08) + F[2] * post_h, float(F[3])])
		for i in n:
			_tube_seg(st, rail_pts[i][0], rail_pts[i + 1][0], 0.035, float(rail_pts[i][1]), 2.0)
		for i in range(0, n + 1, 5):
			var F: Array = frames[i]
			var base: Vector3 = F[0] + F[1] * sx * (DECK_W * 0.5 - 0.08)
			var u := float(F[3])
			_tube_seg(st, base, base + F[2] * (post_h + 0.05), 0.05, u, 3.0)
			_lamp(st, base + F[2] * (post_h + 0.16), 0.09, u)
	var mesh := st.commit()
	bridge_m = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = BRIDGE_SH
	bridge_m.shader = sh
	bridge_m.set_shader_parameter("noise", Props.noise())
	bridge_m.set_shader_parameter("tiles", float(TILES))
	var mi := Gloom.mi(self, mesh, bridge_m)
	mi.name = "StarBridge"
	mi.extra_cull_margin = 4.0
	return mi

## a quad into the bridge mesh: UV across/along, UV2 (u along the bridge, the part)
func _q(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3, uv: Array, us: Array, part: float) -> void:
	var P := [a, b, c, d]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_normal(nrm)
		st.set_uv(uv[k])
		st.set_uv2(Vector2(float(us[k]), part))
		st.add_vertex(P[k])

func _tube_seg(st: SurfaceTool, a: Vector3, b: Vector3, r: float, u: float, part: float) -> void:
	var t := (b - a).normalized()
	var s := t.cross(Vector3.UP)
	if s.length() < 0.1:
		s = t.cross(Vector3.RIGHT)
	s = s.normalized()
	var w := s.cross(t).normalized()
	var seg := 5
	for j in seg:
		var a0 := TAU * float(j) / seg
		var a1 := TAU * float(j + 1) / seg
		var d0 := s * cos(a0) + w * sin(a0)
		var d1 := s * cos(a1) + w * sin(a1)
		var P := [a + d0 * r, b + d0 * r, b + d1 * r, a + d1 * r]
		var N := [d0, d0, d1, d1]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_normal(N[k])
			st.set_uv(Vector2(0.5, 0.5))
			st.set_uv2(Vector2(u, part))
			st.add_vertex(P[k])

func _lamp(st: SurfaceTool, at: Vector3, r: float, u: float) -> void:
	# a little cut gem: two pyramids
	var top := at + Vector3(0, r * 1.5, 0)
	var bot := at - Vector3(0, r * 0.9, 0)
	var ring: Array = []
	for j in 6:
		var a := TAU * float(j) / 6.0
		ring.append(at + Vector3(cos(a) * r, 0, sin(a) * r))
	for j in 6:
		var p0: Vector3 = ring[j]
		var p1: Vector3 = ring[(j + 1) % 6]
		for tr in [[top, p1, p0], [bot, p0, p1]]:
			var nn: Vector3 = ((tr[1] - tr[0]).cross(tr[2] - tr[0])).normalized()
			for v in tr:
				st.set_normal(-nn)
				st.set_uv(Vector2(0.5, 0.5))
				st.set_uv2(Vector2(u, 4.0))
				st.add_vertex(v)

## light the bridge to `v` (0..1 of the way to Mount Gloom)
func set_lit(v: float) -> void:
	bridge_m.set_shader_parameter("lit", v)
	finial_m.emission_energy_multiplier = lerpf(0.15, 2.6, clampf(v * 25.0, 0.0, 1.0))

# ------------------------------------------------------------------ Mount Gloom and the torn sky

func _mount_gloom() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Gloom.peak_into(st, Transform3D(Basis.IDENTITY, MOUNT), MOUNT_R, 34.0, 77, 26, 9, true)
	# a crown of broken rock teeth round its rim, the back higher
	var rr := RandomNumberGenerator.new()
	rr.seed = 91
	for k in 18:
		var a := TAU * float(k) / 18.0
		var toward := atan2(B3.z - MOUNT.z, B3.x - MOUNT.x)
		if absf(wrapf(a - toward, -PI, PI)) < 0.5:
			continue   # the bridge comes in here
		var p := MOUNT + Vector3(cos(a), 0, sin(a)) * MOUNT_R * 0.93
		var h := rr.randf_range(1.2, 3.6)
		Gloom.peak_into(st, Transform3D(Basis(Vector3(1, 0, 0), PI), p + Vector3(0, -0.3, 0)), rr.randf_range(0.5, 1.0), h, 300 + k, 7, 3, false)
	mount_m = Gloom.rock_mat(Color(0.05, 0.05, 0.055), Color(0.26, 0.26, 0.28), 0.14)
	mount_m.set_shader_parameter("glow_pos", FORGE + Vector3(0, 1.0, 0.0))
	mount_m.set_shader_parameter("glow_e", 2.2)
	mount_m.set_shader_parameter("glow_r", 5.0)
	Gloom.mi(self, st.commit(), mount_m).name = "MountGloom"
	# the Gloom Forge: black iron, a squat hearth with a chimney, one red mouth
	var fst := SurfaceTool.new()
	fst.begin(Mesh.PRIMITIVE_TRIANGLES)
	Gloom.lathe_y_into(fst, [Vector2(0, 0), Vector2(1.6, 0), Vector2(1.7, 0.4), Vector2(1.5, 1.8), Vector2(1.1, 2.3), Vector2(0.55, 2.6), Vector2(0.5, 4.6), Vector2(0.7, 4.8), Vector2(0.7, 5.0), Vector2(0, 5.0)], FORGE, 16)
	Gloom.lathe_y_into(fst, [Vector2(0, 0), Vector2(0.5, 0), Vector2(0.55, 0.12), Vector2(0.45, 0.9), Vector2(0, 0.9)], FORGE + Vector3(-2.4, 0, 1.0), 10)
	var iron := Gloom.rock_mat(Color(0.03, 0.03, 0.035), Color(0.12, 0.12, 0.13), 0.4)
	iron.set_shader_parameter("gloss", 0.5)
	iron.set_shader_parameter("metal", 0.6)
	iron.set_shader_parameter("glow_pos", FORGE + Vector3(-1.2, 0.9, 1.0))
	iron.set_shader_parameter("glow_e", 2.5)
	iron.set_shader_parameter("glow_r", 2.5)
	Gloom.mi(self, Gloom.commit(fst), iron).name = "Forge"
	# its mouth, toward the bridge: a red glow
	var toward_b := (Vector3(B3.x, FORGE.y, B3.z) - FORGE).normalized()
	forge_glow = Props.halo(self, FORGE + toward_b * 1.75 + Vector3(0, 0.9, 0), 3.2, Color(1.0, 0.18, 0.06), 1.6, 0.0)
	forge_m = forge_glow.material_override
	var mouth := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 0.8)
	mouth.mesh = q
	mouth.material_override = Props.glow_mat(Color(1.0, 0.25, 0.08), 4.0)
	mouth.position = FORGE + toward_b * 1.66 + Vector3(0, 0.8, 0)
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mouth)
	mouth.look_at(mouth.position + toward_b, Vector3.UP)
	mouth.rotate_object_local(Vector3.UP, PI)
	var embers := Gloom.particles(self, 24, 2.4, Color(1.0, 0.35, 0.1), Color(0.6, 0.1, 0.05), 0.18)
	embers.position = FORGE + Vector3(0, 5.1, 0)
	embers.direction = Vector3.UP
	embers.spread = 25.0
	embers.initial_velocity_min = 0.6
	embers.initial_velocity_max = 1.4
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.4
	# Wanda's post and her chains (the film stands her beside it)
	chain_root = Node3D.new()
	chain_root.name = "Chains"
	add_child(chain_root)
	var cst := SurfaceTool.new()
	cst.begin(Mesh.PRIMITIVE_TRIANGLES)
	Gloom.ttube_into(cst, [POST, POST + Vector3(0, 1.4, 0), POST + Vector3(0, 1.75, 0)], [0.09, 0.08, 0.1], 8)
	var cm := Gloom.rock_mat(Color(0.05, 0.05, 0.06), Color(0.2, 0.2, 0.22), 0.6)
	cm.set_shader_parameter("metal", 0.7)
	cm.set_shader_parameter("gloss", 0.6)
	Gloom.mi(chain_root, Gloom.commit(cst), cm)

## A chain of links from `a` to `b` sagging by `sag` (Wanda's chains), into the Chains node.
func chain(a: Vector3, b: Vector3, sag: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(4, int(a.distance_to(b) / 0.07))
	for i in n:
		var t := (float(i) + 0.5) / n
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var d := (b - a).normalized()
		var bas := Basis.looking_at(d, Vector3.UP)
		if i % 2 == 1:
			bas = bas * Basis(Vector3(0, 0, 1), PI * 0.5)
		Gloom.ellipsoid_into(st, Transform3D(bas, p), Vector3(0.018, 0.03, 0.045), 6, 4)
	var m := Gloom.rock_mat(Color(0.06, 0.06, 0.07), Color(0.25, 0.25, 0.27), 0.6)
	m.set_shader_parameter("metal", 0.8)
	m.set_shader_parameter("gloss", 0.7)
	Gloom.mi(chain_root, st.commit(), m)

const TEAR_SH := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float open = 0.4;        // how wide the tear is (0 shut .. 1 wide)
uniform float flash = 0.0;       // it cracks: a white-violet flare round the edge
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p * vec2(1.0, 1.25));
	float a = atan(p.y, p.x);
	// a jagged edge: torn, with long cracks running out of it
	float j = texture(noise, vec2(a * 0.45, 0.2)).r * 0.55 + texture(noise, vec2(a * 2.1, 0.7)).r * 0.3;
	float crack = pow(abs(sin(a * 7.0 + 1.3)), 40.0) * 0.5 + pow(abs(sin(a * 11.0 - 0.6)), 60.0) * 0.4;
	float edge = open * (0.55 + j * 0.6) + crack * open * 0.6;
	float inside = smoothstep(edge + 0.012, edge - 0.012, r);
	float rim = smoothstep(0.07 + flash * 0.08, 0.0, abs(r - edge)) * (1.0 - inside * 0.4);
	// the Gloom's sky: no colour, a grey wash, slow mist and dead grey stars
	float mist = texture(noise, p * 0.6 + vec2(TIME * 0.006, 0.0)).r;
	vec3 g = mix(vec3(0.08), vec3(0.3), smoothstep(-0.8, 0.9, p.y + mist * 0.5));
	float star = step(0.985, texture(noise, p * 7.0 + 3.1).r) * 0.5;
	g += vec3(star);
	vec3 edge_col = mix(vec3(0.62, 0.36, 1.0), vec3(1.0, 0.95, 1.0), smoothstep(0.02, 0.0, abs(r - edge)));
	vec3 col = mix(g, edge_col * (1.2 + flash * 3.0), clamp(rim, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(inside + rim * 0.95, 0.0, 1.0);
}
"""

func _sky_tear() -> MeshInstance3D:
	var dir := (MOUNT - Vector3(0, 2, 0)).normalized()
	var at := MOUNT + dir * TEAR_DIST + Vector3(0, 6.0, 0)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(180, 150)
	mi.mesh = q
	tear_m = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = TEAR_SH
	tear_m.shader = sh
	tear_m.set_shader_parameter("noise", Props.noise())
	mi.material_override = tear_m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "SkyTear"
	add_child(mi)
	mi.position = at
	mi.look_at(at - dir, Vector3.UP)
	mi.extra_cull_margin = 50.0
	return mi

# ------------------------------------------------------------------ the storm

const CLOUD_SH := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float flash = 0.0;
uniform vec3 glow_pos = vec3(0.0, -24.0, 0.0);
uniform float glow_e = 0.0;
uniform vec3 deep : source_color = vec3(0.07, 0.065, 0.11);
uniform vec3 top : source_color = vec3(0.28, 0.27, 0.38);
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 q = wp.xz * 0.012;
	float n1 = texture(noise, q + vec2(TIME * 0.004, TIME * 0.002)).r;
	float n2 = texture(noise, q * 3.1 - vec2(TIME * 0.009, 0.0)).r;
	float n = n1 * 0.65 + n2 * 0.35;
	float billow = smoothstep(0.3, 0.8, n);
	vec3 c = mix(deep, top, billow);
	c += vec3(0.75, 0.75, 1.0) * flash * (0.25 + billow * 0.6);
	float d = length(wp.xz - glow_pos.xz);
	c += vec3(1.0, 0.75, 0.4) * glow_e * (12.0 / (d + 12.0)) * (0.4 + billow);
	ALBEDO = c;
}
"""

func _cloud_sea() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	mi.mesh = pm
	cloud_m = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = CLOUD_SH
	cloud_m.shader = sh
	cloud_m.set_shader_parameter("noise", Props.noise())
	mi.material_override = cloud_m
	mi.position = Vector3(0, -24.0, -100.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "CloudSea"
	add_child(mi)
	# a second, ragged layer a little higher, so the cliffs vanish into it
	var mi2 := MeshInstance3D.new()
	var pm2 := PlaneMesh.new()
	pm2.size = Vector2(240, 240)
	mi2.mesh = pm2
	var m2 := Props.storm_mat(0.55, 4.0, false)
	m2.set_shader_parameter("deep", Color(0.09, 0.085, 0.13))
	m2.set_shader_parameter("mid", Color(0.24, 0.23, 0.32))
	m2.set_shader_parameter("edge", Color(0.35, 0.34, 0.45))
	m2.set_shader_parameter("swirl", 0.12)
	mi2.material_override = m2
	mi2.position = Vector3(0, -15.0, -10.0)
	mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi2)

## great grey storm banks all round the sky (one multimesh of puffs)
func _storm_banks() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	var spots: Array = []
	for k in 22:
		var a := TAU * float(k) / 22.0 + rng.randf_range(-0.1, 0.1)
		var dist := rng.randf_range(140.0, 230.0)
		var y := rng.randf_range(10.0, 70.0)
		var p := Vector3(cos(a) * dist, y, sin(a) * dist)
		# keep the torn sky behind Mount Gloom clear
		var to_tear := (MOUNT - Vector3(0, 2, 0)).normalized()
		if p.normalized().dot(to_tear) > 0.9:
			continue
		spots.append([p, rng.randf_range(70.0, 130.0)])
	mm.instance_count = spots.size()
	for i in spots.size():
		var s: float = spots[i][1]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(s, s * 0.6, s)), spots[i][0]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	banks_m = Props.storm_mat(0.85, 2.0, true)
	banks_m.set_shader_parameter("deep", Color(0.06, 0.06, 0.09))
	banks_m.set_shader_parameter("mid", Color(0.2, 0.19, 0.27))
	banks_m.set_shader_parameter("edge", Color(0.42, 0.4, 0.55))
	banks_m.set_shader_parameter("swirl", 0.05)
	mmi.material_override = banks_m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.name = "StormBanks"
	add_child(mmi)

func _rain() -> void:
	rain = CPUParticles3D.new()
	rain.name = "Rain"
	rain.amount = 420
	rain.lifetime = 1.0
	rain.preprocess = 1.0
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(16, 0.5, 16)
	rain.direction = Vector3(0.12, -1.0, 0.05)
	rain.spread = 3.0
	rain.initial_velocity_min = 15.0
	rain.initial_velocity_max = 19.0
	rain.gravity = Vector3.ZERO
	var q := QuadMesh.new()
	q.size = Vector2(0.016, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.55, 0.6, 0.85, 0.32)
	q.material = m
	rain.mesh = q
	rain.position = Vector3(0, 14, 0)
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

## A lightning stroke from `from` to `to`, seen from `cam`: the bolt flickers twice and the whole
## sky, the clouds and the summit flash with it.
func lightning(cam: Camera3D, from: Vector3, to: Vector3) -> void:
	_storm = 1.0
	var bolt := MeshInstance3D.new()
	bolt.mesh = Props.bolt_mesh(from, to, cam.global_position, from.distance_to(to) * 0.006)
	bolt.material_override = Props.glow_mat(Color(0.85, 0.82, 1.0), 5.0)
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolt)
	bolt.global_transform = Transform3D.IDENTITY
	var tw: Tween = bolt.create_tween()
	tw.tween_property(bolt, "visible", false, 0.01).set_delay(0.08)
	tw.tween_property(bolt, "visible", true, 0.01).set_delay(0.06)
	tw.tween_interval(0.14)
	tw.tween_callback(bolt.queue_free)

func flash_sky(k := 1.0) -> void:
	_storm = maxf(_storm, k)

func _process(dt: float) -> void:
	_storm = move_toward(_storm, 0.0, dt * 2.6)
	var f := _storm * (0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.06))
	if cloud_m:
		cloud_m.set_shader_parameter("flash", f)
	if banks_m:
		banks_m.set_shader_parameter("flash", f * 0.6)
	if sky_mat:
		sky_mat.set_shader_parameter("cloud_col", Color("#4A4762").lerp(Color(0.85, 0.85, 1.0), f * 0.7))
	if rock_m:
		rock_m.set_shader_parameter("rim_k", 0.35 + f * 1.4)

# ================================================================== pieces for the film

const WING_SH := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float spread = 0.0;
uniform vec3 base_col : source_color = vec3(0.11, 0.105, 0.115);
uniform vec3 thin_col : source_color = vec3(0.34, 0.24, 0.46);
uniform vec3 sheen_col : source_color = vec3(0.42, 0.4, 0.46);
uniform vec3 rim_col : source_color = vec3(0.5, 0.5, 0.56);
uniform float rim_k = 0.9;
uniform float shade = 0.0;
uniform vec3 shadow_rim : source_color = vec3(0.62, 0.3, 1.0);
varying float bone;
void vertex() {
	VERTEX = mix(VERTEX, CUSTOM0.xyz, spread);
	NORMAL = normalize(mix(NORMAL, CUSTOM1.xyz, spread));
	bone = CUSTOM0.w;
}
void fragment() {
	vec2 uv = UV;
	float n1 = texture(noise, uv * vec2(2.0, 3.0)).r;
	float n2 = texture(noise, uv * vec2(9.0, 14.0) + 0.3).r;
	float v = 0.0;
	for (int i = 1; i < 4; i++) {
		float x = float(i) / 4.0 + (n1 - 0.5) * 0.12 + sin(uv.y * 9.0 + float(i)) * 0.015;
		v = max(v, smoothstep(0.012, 0.0, abs(uv.x - x)) * smoothstep(0.0, 0.25, uv.y));
	}
	float edge = smoothstep(0.08, 0.0, min(uv.x, 1.0 - uv.x));
	float thin = (1.0 - edge) * smoothstep(0.1, 0.9, uv.y) * (1.0 - bone);
	vec3 c = mix(base_col, base_col * 0.6, v * 0.8 * (1.0 - bone)) * (0.85 + 0.3 * n2);
	c = mix(c, vec3(0.04, 0.038, 0.045), bone);
	c *= 1.0 - shade;
	ALBEDO = c;
	ROUGHNESS = mix(0.55 - 0.2 * n2, 0.3, bone);
	SPECULAR = 0.45;
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.4);
	vec3 rc = mix(rim_col, shadow_rim, shade);
	vec3 em = rc * fres * rim_k * (1.0 + shade);
	em += sheen_col * pow(fres, 2.0) * 0.35 * (1.0 - shade);
	em += thin_col * thin * 0.55 * (1.0 - v) * (0.6 + 0.4 * n1) * (1.0 - shade * 0.7);
	EMISSION = em;
}
"""

## Czernobog's wings, folded as cine/sets/gloom.gd builds them, opening into great spread bat
## wings: one mesh holding both shapes (the spread one in CUSTOM0/CUSTOM1), mixed by `spread`
## in its shader. Hangs on his chest bone in place of the folded wings (which it hides).
class SpreadWings extends Node3D:
	var giant
	var mi: MeshInstance3D
	var m: ShaderMaterial
	var spread := 0.0:
		set(v):
			spread = v
			if m:
				m.set_shader_parameter("spread", v)

	func build(g) -> void:
		giant = g
		var host: Node3D = g.wings
		if host == null:
			return
		for c in host.get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).visible = false
		host.add_child(self)
		var off := Vector3(0, 0.96, 0) if host is BoneAttachment3D else Vector3.ZERO
		var A := _shape(false, off)
		var B := _shape(true, off)
		# the spread pose a little narrower than its full span, so it clears the bridge
		var vbn: PackedVector3Array = B[0]
		for i in vbn.size():
			vbn[i].z *= 0.74
		B[0] = vbn
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		var va: PackedVector3Array = A[0]
		var vb: PackedVector3Array = B[0]
		var na: PackedVector3Array = A[1]
		var nb: PackedVector3Array = B[1]
		var bones: PackedFloat32Array = A[3]
		var c0 := PackedFloat32Array()
		var c1 := PackedFloat32Array()
		c0.resize(vb.size() * 4)
		c1.resize(vb.size() * 4)
		for i in vb.size():
			c0[i * 4] = vb[i].x
			c0[i * 4 + 1] = vb[i].y
			c0[i * 4 + 2] = vb[i].z
			c0[i * 4 + 3] = bones[i]
			c1[i * 4] = nb[i].x
			c1[i * 4 + 1] = nb[i].y
			c1[i * 4 + 2] = nb[i].z
			c1[i * 4 + 3] = 0.0
		arr[Mesh.ARRAY_VERTEX] = va
		arr[Mesh.ARRAY_NORMAL] = na
		arr[Mesh.ARRAY_TEX_UV] = A[2]
		arr[Mesh.ARRAY_CUSTOM0] = c0
		arr[Mesh.ARRAY_CUSTOM1] = c1
		var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		mesh.custom_aabb = AABB(Vector3(-2.0, -1.5, -3.5), Vector3(4.0, 5.0, 7.0))
		m = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = load("res://cine/sets/mountaintop.gd").WING_SH
		m.shader = sh
		m.set_shader_parameter("noise", load("res://cine/cine_props.gd").noise())
		mi = MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
		add_child(mi)

	func _process(_dt: float) -> void:
		if m and giant and is_instance_valid(giant):
			m.set_shader_parameter("shade", float(giant.shade))

	## one wing shape (folded or spread), both sides: [verts, normals, uvs, bone flags]
	func _shape(open: bool, off: Vector3) -> Array:
		var M = load("res://cine/sets/gloom.gd")
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var flags := PackedFloat32Array()
		for s in [-1.0, 1.0]:
			var Z := func(v: Vector3) -> Vector3: return Vector3(v.x, v.y, v.z * s) - off
			var sh: Vector3 = Z.call(Vector3(-0.15, 1.45, 0.2))
			var el: Vector3 = Z.call(Vector3(-0.3, 1.95, 0.9) if open else Vector3(-0.4, 1.66, 0.5))
			var wr: Vector3 = Z.call(Vector3(-0.38, 2.42, 1.55) if open else Vector3(-0.3, 2.5, 0.36))
			var knuck: Array
			var tips: Array
			if open:
				knuck = [Z.call(Vector3(-0.4, 2.52, 1.66)), Z.call(Vector3(-0.47, 2.44, 1.7)), Z.call(Vector3(-0.53, 2.34, 1.66)), Z.call(Vector3(-0.5, 2.24, 1.58))]
				tips = [Z.call(Vector3(-0.42, 3.05, 2.65)), Z.call(Vector3(-0.62, 2.2, 2.85)), Z.call(Vector3(-0.72, 1.4, 2.5)), Z.call(Vector3(-0.6, 0.78, 1.6))]
			else:
				knuck = [Z.call(Vector3(-0.2, 2.3, 0.5)), Z.call(Vector3(-0.42, 2.22, 0.56)), Z.call(Vector3(-0.62, 2.18, 0.48)), Z.call(Vector3(-0.58, 2.28, 0.32))]
				tips = [Z.call(Vector3(0.1, 0.42, 0.8)), Z.call(Vector3(-0.3, 0.12, 0.94)), Z.call(Vector3(-0.78, 0.24, 0.62)), Z.call(Vector3(-0.62, 0.44, 0.3))]
			var n0 := _count(st)
			M.ttube_into(st, [sh, sh.lerp(el, 0.5), el], [0.075, 0.06, 0.058], 10)
			M.ttube_into(st, [el, el.lerp(wr, 0.5), wr], [0.058, 0.046, 0.052], 10)
			M.ellipsoid_into(st, Transform3D(Basis.IDENTITY, el), Vector3(0.072, 0.072, 0.072), 10, 6)
			M.ellipsoid_into(st, Transform3D(Basis.IDENTITY, wr), Vector3(0.064, 0.072, 0.064), 10, 6)
			M.ttube_into(st, M.curve(wr + Vector3(0, 0.04, 0), wr + Z.call(Vector3(0.03, 0.26, 0.07)) + off, wr + Z.call(Vector3(0.16, 0.3, 0.05)) + off, 6), [0.045, 0.038, 0.03, 0.02, 0.01, 0.0], 8)
			var fpts: Array = []
			for f in 4:
				var kn: Vector3 = knuck[f]
				var tp: Vector3 = tips[f]
				var bow := Vector3(-0.1 - 0.02 * f, 0.05, 0.0) if open else Vector3(-0.06 - 0.03 * f, 0.0, (0.14 - 0.02 * f) * s)
				var mid: Vector3 = kn.lerp(tp, 0.45) + bow
				var pts: Array = [wr] + M.curve(kn, mid, tp, 7)
				M.ttube_into(st, pts, [0.05, 0.044, 0.037, 0.03, 0.024, 0.018, 0.012, 0.005], 8)
				fpts.append(pts)
			var n1 := _count(st)
			for i in n1 - n0:
				flags.append(1.0)
			var body_line: Array = [sh, Z.call(Vector3(-0.2, 1.15, 0.18)), Z.call(Vector3(-0.22, 0.9, 0.17)), Z.call(Vector3(-0.24, 0.66, 0.15))]
			var edges: Array = [[sh, el, wr]] + fpts + [body_line]
			var bulge: Vector3 = (Vector3(-0.2, -0.04, 0.0) if open else Z.call(Vector3(-0.1, 0, -0.1)) + off)
			for e in edges.size() - 1:
				var EA: Array = _resample(edges[e], 12)
				var EB: Array = _resample(edges[e + 1], 12)
				for i in 11:
					for j in 6:
						var u0 := float(j) / 6.0
						var u1 := float(j + 1) / 6.0
						var v0 := float(i) / 11.0
						var v1 := float(i + 1) / 11.0
						var P := func(u: float, ii: int) -> Vector3:
							var pa: Vector3 = EA[ii]
							var pb: Vector3 = EB[ii]
							var p := pa.lerp(pb, u)
							p += bulge * sin(u * PI) * (0.35 + 0.65 * float(ii) / 11.0)
							if ii == 11:
								p += Vector3(0, 0.11, 0) * sin(u * PI)
							return p
						var q := [P.call(u0, i), P.call(u1, i), P.call(u1, i + 1), P.call(u0, i + 1)]
						var uv := [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]
						var nn: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
						for kk in [0, 1, 2, 0, 2, 3]:
							st.set_normal(nn)
							st.set_uv(uv[kk])
							st.add_vertex(q[kk])
							flags.append(0.0)
		var arr := st.commit_to_arrays()
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		return [arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_NORMAL], uvs, flags]

	func _count(st: SurfaceTool) -> int:
		var a := st.commit_to_arrays()
		var v = a[Mesh.ARRAY_VERTEX]
		return 0 if v == null else (v as PackedVector3Array).size()

	func _resample(pts: Array, n: int) -> Array:
		var L := [0.0]
		for i in range(1, pts.size()):
			L.append(float(L[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
		var total: float = L[L.size() - 1]
		var out := []
		var j := 0
		for i in n:
			var d := total * float(i) / (n - 1)
			while j < pts.size() - 2 and float(L[j + 1]) < d:
				j += 1
			var t: float = (d - float(L[j])) / maxf(0.00001, float(L[j + 1]) - float(L[j]))
			out.append((pts[j] as Vector3).lerp(pts[j + 1], clampf(t, 0.0, 1.0)))
		return out

const PILLAR_SH := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float amount = 1.0;
uniform float flash = 0.0;
void fragment() {
	float t = TIME;
	vec2 q = vec2(UV.x * 3.0 + UV.y * 0.6 + t * 0.05, UV.y * 1.6 - t * 0.18);
	float n1 = texture(noise, q).r;
	float n2 = texture(noise, q * 2.3 + vec2(0.3, -t * 0.1)).r;
	float n = n1 * 0.6 + n2 * 0.4;
	float side = pow(abs(dot(NORMAL, VIEW)), 0.6);
	float top = smoothstep(1.0, 0.55 + n * 0.25, UV.y) * smoothstep(0.02, 0.4 + n * 0.25, UV.y);
	float body = smoothstep(0.25, 0.65, n + side * 0.35) * top;
	vec3 c = mix(vec3(0.03, 0.01, 0.06), vec3(0.24, 0.07, 0.42), smoothstep(0.45, 0.9, n));
	c += vec3(0.75, 0.35, 1.0) * pow(smoothstep(0.62, 0.95, n), 3.0) * 0.9;
	c += vec3(0.9, 0.8, 1.0) * flash * n;
	ALBEDO = c;
	ALPHA = clamp(body * amount, 0.0, 1.0);
}
"""

## The column of gloom Czernobog rises out of: a churning purple-black pillar from the abyss,
## with puffs boiling round its top. `amount` 0..1 fades it in.
class GloomPillar extends Node3D:
	var col_m: ShaderMaterial
	var puffs: Array = []
	var puff_m: Array = []
	var amount := 0.0:
		set(v):
			amount = v
			visible = v > 0.005
			if col_m:
				col_m.set_shader_parameter("amount", v)
			for pm in puff_m:
				(pm as ShaderMaterial).set_shader_parameter("alpha", v * 0.9)
	var _t := 0.0

	func build(r: float, h: float) -> void:
		var P = load("res://cine/cine_props.gd")
		var c := CylinderMesh.new()
		c.top_radius = r * 1.35
		c.bottom_radius = r * 0.8
		c.height = h
		c.radial_segments = 20
		c.rings = 6
		c.cap_top = false
		c.cap_bottom = false
		var mi := MeshInstance3D.new()
		mi.mesh = c
		col_m = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = load("res://cine/sets/mountaintop.gd").PILLAR_SH
		col_m.shader = sh
		col_m.set_shader_parameter("noise", P.noise())
		mi.material_override = col_m
		mi.position = Vector3(0, h * 0.5, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var rr := RandomNumberGenerator.new()
		rr.seed = 13
		for i in 10:
			var pm = P.storm_mat(0.9, rr.randf() * 10.0, true)
			pm.set_shader_parameter("swirl", rr.randf_range(0.3, 0.7))
			var q := QuadMesh.new()
			var s := rr.randf_range(0.9, 1.5) * r * 1.6
			q.size = Vector2(s, s)
			var pmi := MeshInstance3D.new()
			pmi.mesh = q
			pmi.material_override = pm
			pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var a := TAU * float(i) / 10.0
			pmi.set_meta("home", Vector3(cos(a) * r * 1.1, h * rr.randf_range(0.82, 1.0), sin(a) * r * 1.1))
			pmi.set_meta("ph", rr.randf() * TAU)
			add_child(pmi)
			puffs.append(pmi)
			puff_m.append(pm)
		amount = 0.0

	func flash(v: float) -> void:
		col_m.set_shader_parameter("flash", v)

	func _process(dt: float) -> void:
		if not visible:
			return
		_t += dt
		for p in puffs:
			var home: Vector3 = p.get_meta("home")
			var ph: float = p.get_meta("ph")
			var a := _t * 0.25 + ph
			p.position = Vector3(home.x * cos(a * 0.3) - home.z * sin(a * 0.3), home.y + sin(a * 1.3) * 0.6, home.x * sin(a * 0.3) + home.z * cos(a * 0.3))

const ROPE_SH := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float fade = 1.0;
void fragment() {
	float n = texture(noise, vec2(UV.x * 1.5 + TIME * 0.2, UV.y * 4.0 - TIME * 0.9)).r;
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = vec3(0.02, 0.005, 0.04);
	ROUGHNESS = 0.3;
	SPECULAR = 0.6;
	EMISSION = mix(vec3(0.05, 0.012, 0.1), vec3(0.62, 0.28, 0.92), fres) * (0.45 + n * 0.75);
	ALPHA = clamp(fade * (0.75 + n * 0.5) * smoothstep(0.0, 0.25, n + fade - 0.3), 0.0, 1.0);
}
"""

## A tendril of gloom from `from_fn()` (his hand) to `to_fn()` (the Hunter), curling round its
## target in a few loops. `reach` 0..1 grows it out; snap(s) cuts it at s (0..1 along it): the
## near half whips back to his hand, the far half falls away and fades.
class GloomRope extends MeshInstance3D:
	var from_fn: Callable
	var to_fn: Callable
	var radius := 0.12
	var coil_r := 0.45
	var coil_h := 1.1
	var reach := 0.0
	var m: ShaderMaterial
	var _cut := -1.0
	var _snap_t := 0.0
	var _t := 0.0
	var _frozen: Array = []

	func _init() -> void:
		top_level = true
		m = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = load("res://cine/sets/mountaintop.gd").ROPE_SH
		m.shader = sh
		m.set_shader_parameter("noise", load("res://cine/cine_props.gd").noise())
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		extra_cull_margin = 20.0

	func reset() -> void:
		_cut = -1.0
		_snap_t = 0.0
		reach = 0.0
		m.set_shader_parameter("fade", 1.0)

	func snap(at := 0.55) -> void:
		_frozen = _path()
		_cut = at
		_snap_t = 0.0

	func is_snapped() -> bool:
		return _cut >= 0.0

	func _path() -> Array:
		var a: Vector3 = from_fn.call()
		var b: Vector3 = to_fn.call()
		var pts: Array = []
		var n := 44
		var mid := a.lerp(b, 0.5) + Vector3(0, a.distance_to(b) * 0.18, 0)
		for i in n:
			var t := float(i) / (n - 1)
			var p: Vector3
			if t < 0.7:
				var k := t / 0.7
				var c := b + Vector3(0, coil_h + 0.4, 0)
				p = a.lerp(mid, k).lerp(mid.lerp(c, k), k)
				var side := (b - a).cross(Vector3.UP).normalized()
				p += side * sin(k * 9.0 + _t * 2.2) * 0.35 * sin(k * PI) + Vector3(0, cos(k * 7.0 - _t * 1.7) * 0.25 * sin(k * PI), 0)
			else:
				# round and round the target, coiling down
				var k := (t - 0.7) / 0.3
				var ang := k * TAU * 2.2 + _t * 0.8
				p = b + Vector3(cos(ang) * coil_r, coil_h + 0.4 - k * coil_h, sin(ang) * coil_r)
			pts.append(p)
		return pts

	func _process(dt: float) -> void:
		_t += dt
		if not visible or not from_fn.is_valid() or not to_fn.is_valid():
			return
		var pts: Array
		if _cut < 0.0:
			pts = _path()
			var keep := int(clampf(reach, 0.0, 1.0) * pts.size())
			pts = pts.slice(0, maxi(keep, 2))
			mesh = _tube([pts])
			return
		_snap_t += dt
		var k := clampf(_snap_t / 0.6, 0.0, 1.0)
		var a: Vector3 = from_fn.call()
		var cut_i := int(_cut * _frozen.size())
		var near: Array = []
		for i in cut_i:
			# whips back toward his hand
			var q: Vector3 = _frozen[i]
			var back := a.lerp(q, 1.0 - k * 0.85 * (float(i) / maxf(1.0, cut_i)))
			near.append(back + Vector3(0, sin(float(i) * 0.5 + _snap_t * 18.0) * 0.4 * (1.0 - k), 0))
		var far: Array = []
		for i in range(cut_i, _frozen.size()):
			var q: Vector3 = _frozen[i]
			far.append(q + Vector3(0, -_snap_t * _snap_t * 3.0, 0) + (q - _frozen[cut_i]) * _snap_t * 0.4)
		m.set_shader_parameter("fade", 1.0 - clampf(_snap_t / 1.1, 0.0, 1.0))
		mesh = _tube([near, far])
		if _snap_t > 1.2:
			visible = false

	func _tube(strips: Array) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := false
		for pts in strips:
			if pts.size() < 2:
				continue
			any = true
			var n: int = pts.size()
			var radii: Array = []
			for i in n:
				var t := float(i) / (n - 1)
				radii.append(radius * (0.45 + 0.75 * sin(t * PI * 0.9 + 0.3)) * (1.0 if i < n - 1 else 0.3))
			load("res://cine/sets/gloom.gd").ttube_into(st, pts, radii, 7)
		if not any:
			return ArrayMesh.new()
		return st.commit()

const COIL_SH := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float amount = 0.0;
uniform float spin = 0.0;
void vertex() {
	float a = spin * (0.6 + UV.y * 0.8);
	float c = cos(a);
	float s = sin(a);
	VERTEX.xz = mat2(vec2(c, -s), vec2(s, c)) * VERTEX.xz;
	VERTEX.xz *= 1.0 + 0.08 * sin(TIME * 3.0 + UV.y * 9.0);
}
void fragment() {
	float n = texture(noise, vec2(UV.x * 2.0 - TIME * 0.4, UV.y * 3.0 + TIME * 0.2)).r;
	float reveal = smoothstep(amount * 1.1, amount * 1.1 - 0.15, UV.x);
	float edge = 1.0 - abs(UV.y * 2.0 - 1.0);
	vec3 c = mix(vec3(0.03, 0.01, 0.06), vec3(0.34, 0.13, 0.55), pow(n, 2.5));
	ALBEDO = c;
	ALPHA = clamp(reveal * edge * (0.25 + n * 0.6), 0.0, 1.0);
}
"""

## Gloom ribbons curling round the Hunter (shot 7), climbing as `amount` grows.
class GloomCoil extends MeshInstance3D:
	var m: ShaderMaterial
	var amount := 0.0:
		set(v):
			amount = v
			visible = v > 0.005
			if m:
				m.set_shader_parameter("amount", v)
	var _t := 0.0

	func build(r: float, h: float) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for rib in 3:
			var n := 60
			var ph := TAU * float(rib) / 3.0
			for i in n:
				var t0 := float(i) / n
				var t1 := float(i + 1) / n
				var pts := []
				for t in [t0, t1]:
					var tt: float = t
					var ang: float = ph + tt * TAU * 2.4
					var rr: float = r * (1.15 - 0.35 * tt)
					var y: float = h * tt
					pts.append([Vector3(cos(ang) * rr, y, sin(ang) * rr), Vector3(cos(ang) * rr, y + h * 0.13, sin(ang) * rr), tt])
				var q := [pts[0][0], pts[1][0], pts[1][1], pts[0][1]]
				var uv := [Vector2(t0, 0), Vector2(t1, 0), Vector2(t1, 1), Vector2(t0, 1)]
				for k in [0, 1, 2, 0, 2, 3]:
					st.set_normal(Vector3.UP)
					st.set_uv(uv[k])
					st.add_vertex(q[k])
		mesh = st.commit()
		m = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = load("res://cine/sets/mountaintop.gd").COIL_SH
		m.shader = sh
		m.set_shader_parameter("noise", load("res://cine/cine_props.gd").noise())
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		amount = 0.0

	func _process(dt: float) -> void:
		if not visible:
			return
		_t += dt
		m.set_shader_parameter("spin", _t * 1.4)

const CREEP_SH := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float level = 0.0;       // how far up him the dark has crept (0 feet .. 1 over his head)
uniform float base_y = 0.0;      // his feet (world)
uniform float height = 1.4;      // his height (world)
uniform vec3 gloom : source_color = vec3(0.025, 0.01, 0.06);
uniform vec3 edge : source_color = vec3(0.62, 0.22, 1.0);
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float h = (wpos.y - base_y) / height;
	float n = texture(noise, wpos.xz * 2.5 + vec2(wpos.y * 1.7, TIME * 0.1)).r;
	float front = level * 1.12 - 0.06 + (n - 0.5) * 0.14;
	float a = smoothstep(front + 0.03, front - 0.03, h);
	float line = smoothstep(0.05, 0.0, abs(h - front)) * step(0.01, level);
	float fres = clamp(pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * 1.3, 0.0, 1.0);
	float ripple = 0.5 + 0.5 * sin(wpos.y * 9.0 - TIME * 2.4);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.18;
	SPECULAR = 0.7;
	EMISSION = mix(gloom * (0.9 + 0.1 * ripple), edge * 0.55, fres) + edge * line * 1.4;
	ALPHA = clamp(max(a * mix(0.95, 0.99, fres), line * 0.8), 0.0, 1.0);
}
"""

## the Hunter's armour turning glossy-dark from the feet up: a material_overlay (level 0..1)
static func creep_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = CREEP_SH
	m.shader = sh
	m.set_shader_parameter("noise", Props.noise())
	return m

const SLASH_SH := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float t = 0.0;           // the head of the cut sweeping along it (0..1.3)
uniform float energy = 1.0;
void fragment() {
	float head = t;
	float d = head - UV.x;
	float trail = smoothstep(0.0, 0.02, d) * (1.0 - smoothstep(0.0, 0.55, d));
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float core = pow(across, 3.0);
	vec3 c = mix(vec3(1.0, 0.6, 0.18), vec3(1.0, 0.97, 0.85), core);
	ALBEDO = c * trail * (across * 1.2 + core * 2.0) * energy * 2.2;
}
"""

## Arthur's Sacred Slice as it flies: a crescent of gold light that sweeps through the air.
## sweep(dur) runs it once and fades.
class Slash extends MeshInstance3D:
	var m: ShaderMaterial
	func build(r: float, arc: float, w: float) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 40
		for i in n:
			var t0 := float(i) / n
			var t1 := float(i + 1) / n
			var a0 := -arc * 0.5 + arc * t0
			var a1 := -arc * 0.5 + arc * t1
			var w0 := w * sin(t0 * PI) + 0.01
			var w1 := w * sin(t1 * PI) + 0.01
			var q := [Vector3(cos(a0) * (r - w0), sin(a0) * (r - w0), 0), Vector3(cos(a1) * (r - w1), sin(a1) * (r - w1), 0),
				Vector3(cos(a1) * (r + w1), sin(a1) * (r + w1), 0), Vector3(cos(a0) * (r + w0), sin(a0) * (r + w0), 0)]
			var uv := [Vector2(t0, 0), Vector2(t1, 0), Vector2(t1, 1), Vector2(t0, 1)]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.BACK)
				st.set_uv(uv[k])
				st.add_vertex(q[k])
		mesh = st.commit()
		m = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = load("res://cine/sets/mountaintop.gd").SLASH_SH
		m.shader = sh
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visible = false

	func sweep(dur := 0.32) -> void:
		visible = true
		m.set_shader_parameter("t", 0.0)
		m.set_shader_parameter("energy", 1.0)
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float): m.set_shader_parameter("t", v), 0.0, 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float): m.set_shader_parameter("energy", v), 1.0, 0.0, 0.45)
		tw.tween_callback(func(): visible = false)

## The great sword of light that comes down out of the storm with the slice (the game's Sacred
## Slice: a giant sword plunges from the sky): a gold blade, guard and hilt, all glow.
class LightSword extends Node3D:
	var glow: MeshInstance3D
	func build(s: float) -> void:
		var P = load("res://cine/cine_props.gd")
		var blade: Material = P.glow_mat(Color(1.0, 0.9, 0.6), 3.2)
		var gold: Material = P.glow_mat(Color(1.0, 0.7, 0.25), 2.6)
		var parts := [[Vector3(0.22, 2.4, 0.05), Vector3(0, -0.2, 0), blade], [Vector3(0.8, 0.12, 0.12), Vector3(0, 1.05, 0), gold],
			[Vector3(0.1, 0.5, 0.1), Vector3(0, 1.38, 0), gold]]
		for pt in parts:
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = pt[0]
			mi.mesh = b
			mi.material_override = pt[2]
			mi.position = pt[1]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
		var tip := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.16
		c.bottom_radius = 0.0
		c.height = 0.36
		c.radial_segments = 4
		tip.mesh = c
		tip.material_override = blade
		tip.position = Vector3(0, -1.58, 0)
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tip)
		var pommel := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.1
		sm.height = 0.2
		pommel.mesh = sm
		pommel.material_override = gold
		pommel.position = Vector3(0, 1.7, 0)
		add_child(pommel)
		glow = P.halo(self, Vector3(0, 0.0, 0.1), 3.6, Color(1.0, 0.82, 0.45), 1.3, 1.0)
		scale = Vector3.ONE * s
		visible = false

## The beam of starlight that shoots up the mountain from far below (shot 13): a gold column
## running up the cliff from the cloud sea to the bridge's foot. `run` 0..1 is how far up.
class StarBeam extends Node3D:
	var col: MeshInstance3D
	var m: ShaderMaterial
	var head: MeshInstance3D
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var run := 0.0:
		set(v):
			run = v
			_apply()

	func build(a: Vector3, b: Vector3, r: float) -> void:
		var P = load("res://cine/cine_props.gd")
		from = a
		to = b
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r * 1.6
		c.height = 1.0
		c.radial_segments = 12
		c.cap_top = false
		c.cap_bottom = false
		col = MeshInstance3D.new()
		col.mesh = c
		m = ShaderMaterial.new()
		m.shader = load("res://cine/shaders/beam.gdshader")
		m.set_shader_parameter("noise", P.noise())
		m.set_shader_parameter("color", Color(1.0, 0.78, 0.4))
		col.material_override = m
		col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(col)
		head = P.halo(self, Vector3.ZERO, r * 10.0, Color(1.0, 0.85, 0.5), 1.8, 1.0)
		run = 0.0

	func _apply() -> void:
		visible = run > 0.001
		if col == null:
			return
		var tip := from.lerp(to, clampf(run, 0.0, 1.0))
		var d := tip - from
		var L := maxf(0.01, d.length())
		var y := d / L
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		col.global_transform = Transform3D(Basis(x, y * L, z), from + d * 0.5)
		head.global_position = tip
		m.set_shader_parameter("amount", 1.4)
