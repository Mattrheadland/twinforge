## The Finale's own pieces (locked script scene `finale`, "Every Toy Is Home"; the film is
## cine/styles/arrival_finale.gd). Own work, built in code, no art files:
##
##   pop_burst()   a Shadow Twin popping: a white-gold flash, a ring of gold sparkles and the
##                 tiny star Wanda hid inside it rising and twinkling away (she hid a star in
##                 every one, which is why they pop)
##   Chains        the iron chains round Wanda on Mount Gloom: two loops round her middle and
##                 a run down to a ring in the anvil; they glow gold and snap into flying links
##   ForgeSplit    the Gloom Forge cracking down the middle: a jagged gold seam climbs it, the
##                 fire turns gold, the two halves lean apart with blazing starlight between
##   ZooWall       the Gloom Zoo: a wall of 21 cages (7 x 3, the game's zoo screen) with a toy
##                 in each; every door swings open on its hinge, one after another
##   Rainbow       the rainbow line the toys ride home on: a six-band ribbon that streams along
##                 a curve (head and tail), with sparkles
##   GlassJar      Pip's jar: clear glass with a gold lid and a star on top
##   StarEngine    the glowing star engine Wanda forges for the Hunter's ship: a gold ring round
##                 a star core, three fins, a nozzle and a comet trail
##   Summit        the far end of the Star Bridge dressed for the end: the Gloom's grey rock
##                 spilling out of the rip past the landing pad, the grey drain over the sky
##                 (it lifts when colour floods back), the Forge Star's light pouring up the
##                 bridge, and steam where it touches Czernobog
##
## Cost on the iPhone (Compatibility), nothing here casts shadows: chains 1 draw (links 1 while
## they fly), forge split 2 halves + seam + light 4, zoo wall 3 (frames, doors as one multimesh,
## glow) + its toys, rainbow 1 + 1 sparkle system, jar 3, engine 4 + trail, summit 4 + steam.
## No real lights except one short-lived omni per pop (from Props.sparks).
extends RefCounted

const Props := preload("res://cine/cine_props.gd")
const GLOOM := "res://cine/sets/gloom.gd"
const SPACE := "res://cine/cine_space.gd"
const GOLD := Color(1.0, 0.78, 0.36)
const BANDS := [Color(1.0, 0.28, 0.3), Color(1.0, 0.6, 0.18), Color(1.0, 0.9, 0.3), Color(0.35, 0.9, 0.45), Color(0.3, 0.65, 1.0), Color(0.68, 0.42, 1.0)]

# ================================================================== the pop

## A Shadow Twin pops: flash, gold sparkles, and its hidden tiny star rises and twinkles out.
## `s` scales the whole thing (1.0 for a toy about 0.5 tall). Frees itself.
static func pop_burst(parent: Node3D, pos: Vector3, s := 1.0) -> void:
	Props.sparks(parent, pos, int(40 * clampf(s, 0.6, 2.0)), Color(2.6, 1.9, 0.7), 2.6 * s)
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	# the flash: a white-gold glow that blooms and fades
	# (a fog-proof billboard: the halo quad picks up a misty world's fog as a grey square)
	var fl := glow_card(root, 0.9 * s, Color(1.0, 0.92, 0.7))
	fl.scale = Vector3.ONE * 0.2
	var flm := fl.material_override as StandardMaterial3D
	var t: Tween = root.create_tween()
	t.set_parallel(true)
	t.tween_property(fl, "scale", Vector3.ONE * 1.5, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(flm, "albedo_color", Color(1.0, 0.92, 0.7, 0.0), 0.5).set_trans(Tween.TRANS_SINE)
	t.chain().tween_callback(fl.hide)
	# the tiny star she hid inside: it pops out, spins and floats up, twinkling
	var star := MeshInstance3D.new()
	star.mesh = Props.star_mesh(0.07 * s, 0.032 * s, 0.03 * s)
	star.material_override = Props.glow_mat(Color(1.0, 0.85, 0.45), 3.2)
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(star)
	glow_card(star, 0.32 * s, GOLD)
	star.scale = Vector3.ONE * 0.01
	var ts: Tween = star.create_tween()
	ts.tween_property(star, "scale", Vector3.ONE * 1.3, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ts.tween_property(star, "scale", Vector3.ONE, 0.15)
	ts.tween_property(star, "position", Vector3(0.05 * s, 1.1 * s, 0.0), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	ts.parallel().tween_property(star, "rotation:y", TAU * 1.5, 1.1)
	ts.tween_property(star, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	ts.tween_callback(root.queue_free)

## a soft glowing dot that always faces the camera, additive, and ignores fog
static func glow_card(parent: Node3D, size: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.no_depth_test = false
	m.albedo_texture = Props.soft_dot()
	m.albedo_color = col
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

# ================================================================== Wanda's chains

class Chains extends Node3D:
	var whole: MeshInstance3D
	var mat: StandardMaterial3D
	var link_mesh: Mesh
	var _links: Array = []        # [Transform3D (local)] every link, for the snap
	var glow := 0.0:
		set(v):
			glow = v
			if mat:
				mat.emission = Color(0.55, 0.3, 0.9).lerp(Color(1.0, 0.75, 0.3), clampf(v, 0.0, 1.0))
				mat.emission_energy_multiplier = 0.15 + 2.6 * v

	## `r`: the loops' radius round her; `ys`: the loops' heights (local); `anchor`: where the
	## loose run ends (local), at a ring in the anvil. `k`: link size.
	func build(r: float, ys: Array, anchor: Vector3, k := 0.1) -> void:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.55 * k
		tm.outer_radius = 1.0 * k
		tm.rings = 10
		tm.ring_segments = 6
		link_mesh = tm
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.22, 0.22, 0.24)
		mat.metallic = 0.6
		mat.roughness = 0.38
		mat.emission_enabled = true
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var add := func(xf: Transform3D) -> void:
			st.append_from(tm, 0, xf)
			_links.append(xf)
		var step := 1.55 * k
		for y in ys:
			var n := maxi(8, int(TAU * r / step))
			for i in n:
				var a := TAU * float(i) / n
				var p := Vector3(cos(a) * r, float(y), sin(a) * r)
				var tang := Vector3(-sin(a), 0, cos(a))
				# links alternate flat and upright, each lying along the loop
				var b := Basis(tang.cross(Vector3.UP).normalized(), Vector3.UP, tang)
				b = Basis(tang, PI * 0.5 * float(i % 2)) * b
				add.call(Transform3D(b.scaled(Vector3(1.0, 1.0, 1.45)), p))
		# the loose run: from the lower loop's back down to the anchor, sagging
		var start := Vector3(0, float(ys[ys.size() - 1]), 0) + (anchor - Vector3(0, float(ys[ys.size() - 1]), 0)).normalized() * r
		start.y = float(ys[ys.size() - 1])
		var L := start.distance_to(anchor)
		var n2 := maxi(4, int(L / step))
		for i in n2 + 1:
			var u := float(i) / n2
			var p := start.lerp(anchor, u) + Vector3(0, -0.35 * L * 0.3 * sin(u * PI), 0)
			var d := (anchor - start).normalized()
			var side := d.cross(Vector3.UP).normalized()
			var b := Basis(side, d.cross(side).normalized(), d)
			b = Basis(d, PI * 0.5 * float(i % 2)) * b
			add.call(Transform3D(b.scaled(Vector3(1.0, 1.0, 1.45)), p))
		# the iron ring it's fixed to
		st.append_from(tm, 0, Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5).scaled(Vector3.ONE * 1.8), anchor))
		st.generate_normals()
		whole = MeshInstance3D.new()
		whole.mesh = st.commit()
		whole.material_override = mat
		whole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(whole)
		glow = 0.0

	func reset() -> void:
		whole.visible = true
		visible = true
		glow = 0.0
		for c in get_children():
			if c != whole:
				c.queue_free()

	## SNAP: the chains burst into links that fly out and tumble down, then fade
	func snap(fx_parent: Node3D) -> void:
		whole.visible = false
		var fm := mat.duplicate() as StandardMaterial3D
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in range(0, _links.size(), 2):
			var xf: Transform3D = _links[i]
			var l := MeshInstance3D.new()
			l.mesh = link_mesh
			l.material_override = fm
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(l)
			l.transform = xf
			var out := Vector3(xf.origin.x, 0, xf.origin.z).normalized()
			if out.length() < 0.1:
				out = Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
			var v := out * rng.randf_range(1.2, 2.6) + Vector3(0, rng.randf_range(1.5, 3.2), 0)
			var p0: Vector3 = xf.origin
			var spin := Vector3(rng.randf_range(-9, 9), rng.randf_range(-9, 9), rng.randf_range(-9, 9))
			var b0: Basis = xf.basis
			var tw: Tween = l.create_tween()
			tw.tween_method(func(t: float):
				l.position = p0 + v * t + Vector3(0, -6.0 * t * t, 0)
				l.basis = b0 * Basis.from_euler(spin * t), 0.0, 1.1, 1.1)
			tw.tween_property(l, "scale", Vector3.ONE * 0.01, 0.25)
			tw.tween_callback(l.queue_free)
		var ft: Tween = fx_parent.create_tween()
		ft.tween_method(func(v: float):
			fm.emission_energy_multiplier = v, 3.0, 0.2, 1.0)

# ================================================================== the Gloom Forge cracks

class ForgeSplit extends Node3D:
	var halves: Array = []        # the two pivots (left, right)
	var iron_src: MeshInstance3D  # the forge's own iron mesh (hidden once it splits)
	var fire_src: MeshInstance3D
	var seam: MeshInstance3D
	var seam_m: ShaderMaterial
	var gap: MeshInstance3D
	var gap_m: ShaderMaterial
	var halo: MeshInstance3D
	var mats: Array = []
	var crack := 0.0:             # 0 whole .. 1 the seam all the way up
		set(v):
			crack = v
			if seam_m:
				seam_m.set_shader_parameter("grow", v)
	var split := 0.0:             # 0 together .. 1 leaning apart
		set(v):
			split = v
			_apply()

	## `forge`: the Gloom set's "Forge" node; `iron_m`, `fire_m`: its materials
	func build(forge: Node3D, iron_m: ShaderMaterial, fire_m: ShaderMaterial) -> void:
		for c in forge.get_children():
			if c is MeshInstance3D:
				var mi := c as MeshInstance3D
				if mi.material_override == iron_m:
					iron_src = mi
				elif mi.material_override == fire_m:
					fire_src = mi
		if iron_src == null:
			return
		# a copy of the forge's iron shader that keeps only one side of x = 0 (its own space)
		var sh := Shader.new()
		var code: String = iron_m.shader.code
		code = code.replace("void vertex() {", "uniform float clip_s = 1.0;\nvarying vec3 clip_lp;\nvoid vertex() {\n\tclip_lp = VERTEX;")
		code = code.replace("void fragment() {", "void fragment() {\n\tif (clip_lp.x * clip_s < -0.01) discard;")
		sh.code = code
		for s: float in [-1.0, 1.0]:
			var pv := Node3D.new()
			# each half rocks on the outer edge of its foot
			pv.position = Vector3(s * 4.6, 0, 0)
			add_child(pv)
			var m := iron_m.duplicate() as ShaderMaterial
			m.shader = sh
			m.set_shader_parameter("clip_s", s)
			mats.append(m)
			var mi := MeshInstance3D.new()
			mi.mesh = iron_src.mesh
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3(-s * 4.6, 0, 0)
			pv.add_child(mi)
			halves.append(pv)
		# the seam: a jagged gold line climbing the front of the furnace, over the arch
		seam = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.4, 13.0)
		seam.mesh = q
		seam_m = ShaderMaterial.new()
		var ss := Shader.new()
		ss.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float grow = 0.0;
uniform float energy = 1.0;
void fragment() {
	float y = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	// a zig-zag crack line, wider at the bottom
	float zz = (abs(fract(y * 7.0) - 0.5) - 0.25) * 0.5 + sin(y * 23.0) * 0.06;
	float d = abs(x - zz);
	float w = mix(0.1, 0.035, y);
	float core = 1.0 - smoothstep(w * 0.4, w, d);
	float glow = (1.0 - smoothstep(0.0, 0.7, d)) * 0.35;
	float front = smoothstep(grow + 0.02, grow - 0.02, y);
	float tip = (1.0 - smoothstep(0.0, 0.06, abs(y - grow))) * (1.0 - smoothstep(0.0, 0.3, d)) * step(0.01, grow) * step(grow, 0.99);
	ALBEDO = vec3(1.0, 0.8, 0.4) * (core * 3.0 + glow + tip * 4.0) * front * energy;
	ALPHA = 1.0;
}
"""
		seam_m.shader = ss
		seam.material_override = seam_m
		seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seam.position = Vector3(0, 6.5, 5.1)
		add_child(seam)
		# the gap between the halves: blazing starlight, a soft upright sheet
		gap = MeshInstance3D.new()
		var gq := QuadMesh.new()
		gq.size = Vector2(12.0, 14.0)
		gap.mesh = gq
		gap_m = ShaderMaterial.new()
		var gs := Shader.new()
		gs.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float amount = 0.0;
uniform float width = 0.1;
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float y = 1.0 - UV.y;
	float w = width * (0.4 + 0.6 * y);
	float core = 1.0 - smoothstep(w * 0.3, w, x);
	float soft = (1.0 - smoothstep(0.0, 1.0, x)) * 0.35;
	float fade = smoothstep(0.0, 0.08, y) * (1.0 - smoothstep(0.75, 1.0, y));
	ALBEDO = vec3(1.0, 0.82, 0.45) * (core * 2.6 + soft) * fade * amount;
	ALPHA = 1.0;
}
"""
		gap_m.shader = gs
		gap.material_override = gap_m
		gap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gap.position = Vector3(0, 6.0, 1.0)
		gap.rotation.y = PI * 0.5   # the sheet runs front to back through the split
		add_child(gap)
		var gap2 := MeshInstance3D.new()
		gap2.mesh = gq
		gap2.material_override = gap_m
		gap2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gap2.position = Vector3(0, 6.0, 1.0)
		add_child(gap2)            # and across, so it reads from the front too
		halo = Props.halo(self, Vector3(0, 4.0, 4.5), 16.0, GOLD, 0.0, 1.0)
		reset()

	func reset() -> void:
		crack = 0.0
		split = 0.0
		if iron_src:
			iron_src.visible = true
		if fire_src:
			fire_src.visible = true
		for h in halves:
			(h as Node3D).visible = false
		gap.visible = false

	func _apply() -> void:
		if halves.is_empty():
			return
		var on := split > 0.001
		iron_src.visible = not on
		for i in halves.size():
			var h := halves[i] as Node3D
			h.visible = on
			var s := -1.0 if i == 0 else 1.0
			h.rotation = Vector3(0, s * -0.08 * split, s * 0.2 * split)
		gap.visible = on
		gap_m.set_shader_parameter("amount", clampf(split * 3.0, 0.0, 1.0))
		gap_m.set_shader_parameter("width", 0.06 + 0.25 * split)
		(halo.material_override as ShaderMaterial).set_shader_parameter("energy", 1.6 * clampf(split * 2.0, 0.0, 1.0) + 0.5 * crack)

	## feed the halves the set's fake forge light (gloom.gd's _process does this for its own mats)
	func feed(src: ShaderMaterial) -> void:
		for m in mats:
			for k in ["glow_pos", "glow_e", "glow_r", "glow_col", "glow2_pos", "glow2_e"]:
				m.set_shader_parameter(k, src.get_shader_parameter(k))

# ================================================================== the Gloom Zoo

class ZooWall extends Node3D:
	const COLS := 7
	const ROWS := 3
	var cell := Vector2(1.5, 1.7)
	var doors: MultiMeshInstance3D
	var glow_m: ShaderMaterial
	var open: Array = []          # each door's swing 0 shut .. 1 wide
	var spots: Array = []         # each cage's floor centre (local)
	var freed := 0.0:             # 0 the purple gloom glow .. 1 gold
		set(v):
			freed = v
			if glow_m:
				glow_m.set_shader_parameter("freed", v)

	func build() -> void:
		var M = load(GLOOM)
		var w := COLS * cell.x
		var h := ROWS * cell.y
		var iron = M.rock_mat(Color(0.09, 0.09, 0.1), Color(0.24, 0.24, 0.25), 0.8)
		iron.set_shader_parameter("metal", 0.5)
		iron.set_shader_parameter("gloss", 0.4)
		iron.set_shader_parameter("strata", 0.0)
		iron.set_shader_parameter("rim_k", 0.7)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bx := func(c: Vector3, sz: Vector3) -> void:
			var bm := BoxMesh.new()
			bm.size = sz
			st.append_from(bm, 0, Transform3D(Basis.IDENTITY, c))
		# the back panel, shelves and posts of the cage wall
		bx.call(Vector3(0, h * 0.5, -0.62), Vector3(w + 0.4, h + 0.5, 0.18))
		for r in ROWS + 1:
			bx.call(Vector3(0, r * cell.y + 0.04, -0.28), Vector3(w + 0.3, 0.12, 0.8))
		for c in COLS + 1:
			bx.call(Vector3(-w * 0.5 + c * cell.x, h * 0.5, -0.28), Vector3(0.1, h + 0.1, 0.8))
		# a spiky crown along the top
		for i in COLS * 2 + 1:
			var x := -w * 0.5 + i * cell.x * 0.5
			M.ttube_into(st, [Vector3(x, h + 0.08, -0.3), Vector3(x, h + 0.38 + 0.18 * float(i % 2), -0.3), Vector3(x, h + 0.6 + 0.3 * float(i % 2), -0.3)], [0.07, 0.04, 0.0], 5)
		st.generate_normals()
		M.mi(self, st.commit(), iron)
		# a purple glow behind every cage (it turns gold as they open)
		var gq := QuadMesh.new()
		gq.size = Vector2(w, h)
		var gmi := MeshInstance3D.new()
		gmi.mesh = gq
		glow_m = ShaderMaterial.new()
		var gs := Shader.new()
		gs.code = """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform float freed = 0.0;
uniform vec2 grid = vec2(7.0, 3.0);
void fragment() {
	vec2 c = fract(UV * grid) - 0.5;
	float r = length(c * vec2(1.0, 1.15));
	float g = pow(max(0.0, 1.0 - r * 1.6), 1.6);
	vec3 gloom = vec3(0.32, 0.12, 0.6);
	vec3 gold = vec3(1.0, 0.75, 0.38);
	ALBEDO = mix(gloom, gold, freed) * (0.18 + 1.1 * g);
}
"""
		glow_m.shader = gs
		gmi.material_override = glow_m
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gmi.position = Vector3(0, h * 0.5, -0.5)
		add_child(gmi)
		# one door mesh (hinged on its left edge, at local x = 0): a frame, bars and a lock
		var ds := SurfaceTool.new()
		ds.begin(Mesh.PRIMITIVE_TRIANGLES)
		var dw := cell.x - 0.12
		var dh := cell.y - 0.14
		var dbx := func(c: Vector3, sz: Vector3) -> void:
			var bm := BoxMesh.new()
			bm.size = sz
			ds.append_from(bm, 0, Transform3D(Basis.IDENTITY, c))
		dbx.call(Vector3(dw * 0.5, 0.04, 0), Vector3(dw, 0.07, 0.07))
		dbx.call(Vector3(dw * 0.5, dh - 0.04, 0), Vector3(dw, 0.07, 0.07))
		dbx.call(Vector3(dw * 0.5, dh * 0.5, 0), Vector3(dw, 0.05, 0.05))
		for i in 6:
			var x := 0.04 + (dw - 0.08) * float(i) / 5.0
			var cy := CylinderMesh.new()
			cy.top_radius = 0.025
			cy.bottom_radius = 0.025
			cy.height = dh
			cy.radial_segments = 6
			cy.rings = 1
			ds.append_from(cy, 0, Transform3D(Basis.IDENTITY, Vector3(x, dh * 0.5, 0)))
		dbx.call(Vector3(dw - 0.12, dh * 0.5, 0.06), Vector3(0.16, 0.2, 0.06))
		ds.generate_normals()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ds.commit()
		mm.instance_count = COLS * ROWS
		doors = MultiMeshInstance3D.new()
		doors.multimesh = mm
		var dm = M.rock_mat(Color(0.14, 0.14, 0.15), Color(0.34, 0.34, 0.36), 1.2)
		dm.set_shader_parameter("metal", 0.6)
		dm.set_shader_parameter("gloss", 0.55)
		dm.set_shader_parameter("strata", 0.0)
		dm.set_shader_parameter("rim_k", 0.9)
		doors.material_override = dm
		doors.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(doors)
		for r in ROWS:
			for c in COLS:
				open.append(0.0)
				spots.append(Vector3(-w * 0.5 + (c + 0.5) * cell.x, (ROWS - 1 - r) * cell.y + 0.1, -0.2))
		_doors()

	## the hinge corner of cage i (local)
	func hinge(i: int) -> Vector3:
		var s: Vector3 = spots[i]
		return Vector3(s.x - cell.x * 0.5 + 0.06, s.y, 0.16)

	func _doors() -> void:
		for i in open.size():
			var a: float = -1.9 * float(open[i])
			doors.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a), hinge(i)))

	## swing door i open (a little bounce at the end)
	func swing(i: int, dur := 0.45) -> Tween:
		var t: Tween = create_tween()
		t.tween_method(func(v: float):
			open[i] = v
			_doors(), float(open[i]), 1.0, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return t

	func shut_all() -> void:
		for i in open.size():
			open[i] = 0.0
		_doors()
		freed = 0.0

	func open_all() -> void:
		for i in open.size():
			open[i] = 1.0
		_doors()

# ================================================================== the rainbow line

class Rainbow extends MeshInstance3D:
	var mat: ShaderMaterial
	var pts: Array = []
	var lens: Array = []
	var total := 0.0
	var sparkle: CPUParticles3D
	var head := 0.0:       # 0..1 how far along the front has streamed
		set(v):
			head = v
			if mat:
				mat.set_shader_parameter("head", v)
			_spark()
	var tail := 0.0:       # 0..1 the back end catching up (it streams away)
		set(v):
			tail = v
			if mat:
				mat.set_shader_parameter("tail", v)

	## `path`: points along the line (world, as the parent sits at the origin); `face`: the way
	## its broad side looks (toward the camera); `w`: its width
	func build(path: Array, face: Vector3, w: float) -> void:
		pts = path
		lens = [0.0]
		for i in range(1, pts.size()):
			lens.append(float(lens[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
		total = lens[lens.size() - 1]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows: Array = []
		for i in pts.size():
			var a: Vector3 = pts[maxi(0, i - 1)]
			var b: Vector3 = pts[mini(pts.size() - 1, i + 1)]
			var t := (b - a).normalized()
			var side := t.cross(face).normalized()
			var u: float = float(lens[i]) / total
			rows.append([pts[i] - side * w * 0.5, pts[i] + side * w * 0.5, u])
		for i in rows.size() - 1:
			var r0: Array = rows[i]
			var r1: Array = rows[i + 1]
			var q := [[r0[0], Vector2(0, r0[2])], [r0[1], Vector2(1, r0[2])], [r1[1], Vector2(1, r1[2])], [r1[0], Vector2(0, r1[2])]]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_uv(q[k][1])
				st.add_vertex(q[k][0])
		mesh = st.commit()
		mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float head = 0.0;
uniform float tail = 0.0;
uniform float energy = 1.0;
vec3 band(float x) {
	vec3 c[6] = vec3[6](vec3(1.0, 0.28, 0.3), vec3(1.0, 0.6, 0.18), vec3(1.0, 0.9, 0.3), vec3(0.35, 0.9, 0.45), vec3(0.3, 0.65, 1.0), vec3(0.68, 0.42, 1.0));
	float f = clamp(x, 0.0, 0.9999) * 6.0;
	int i = int(floor(f));
	int j = min(i + 1, 5);
	return mix(c[i], c[j], smoothstep(0.75, 1.0, fract(f)));
}
void fragment() {
	float u = UV.y;
	float on = smoothstep(head, head - 0.03, u) * smoothstep(tail - 0.03, tail, u);
	float edge = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	float shim = 0.85 + 0.15 * sin(u * 90.0 - TIME * 8.0);
	float lead = (1.0 - smoothstep(0.0, 0.05, abs(u - head))) * step(0.01, head) * 1.5;
	ALBEDO = (band(UV.x) * (1.1 * shim) + vec3(1.0, 0.95, 0.85) * lead) * on * edge * energy;
	ALPHA = 1.0;
}
"""
		mat.shader = sh
		material_override = mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sparkle = CPUParticles3D.new()
		sparkle.amount = 60
		sparkle.lifetime = 1.1
		sparkle.local_coords = false
		sparkle.emitting = false
		sparkle.direction = Vector3.UP
		sparkle.spread = 180.0
		sparkle.initial_velocity_min = 0.4
		sparkle.initial_velocity_max = 1.4
		sparkle.gravity = Vector3(0, -0.6, 0)
		sparkle.scale_amount_min = 0.5
		sparkle.scale_amount_max = 1.3
		var c := Curve.new()
		c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0))
		sparkle.scale_amount_curve = c
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.add_point(0.4, Color(1.0, 0.85, 0.5, 1))
		g.set_color(g.get_point_count() - 1, Color(0.8, 0.6, 1.0, 0))
		sparkle.color_ramp = g
		var q2 := QuadMesh.new()
		q2.size = Vector2(0.16, 0.16) * maxf(1.0, w)
		var qm := StandardMaterial3D.new()
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qm.vertex_color_use_as_albedo = true
		qm.albedo_texture = Props.soft_dot()
		q2.material = qm
		sparkle.mesh = q2
		add_child(sparkle)
		head = 0.0
		tail = 0.0

	## the point `u` (0..1) of the way along the line (world)
	func point(u: float) -> Vector3:
		var d := clampf(u, 0.0, 1.0) * total
		for i in range(1, lens.size()):
			if float(lens[i]) >= d:
				var k := (d - float(lens[i - 1])) / maxf(0.0001, float(lens[i]) - float(lens[i - 1]))
				return global_transform * (pts[i - 1] as Vector3).lerp(pts[i], k)
		return global_transform * (pts[pts.size() - 1] as Vector3)

	func _spark() -> void:
		if sparkle == null:
			return
		sparkle.emitting = head > 0.01 and head < 0.999 and visible
		if sparkle.emitting:
			sparkle.global_position = point(head)

# ================================================================== Pip's jar

class GlassJar extends Node3D:
	var glass: MeshInstance3D
	var lid: Node3D
	var ring: MeshInstance3D

	## `h`: the jar's height
	func build(h: float) -> void:
		var M = load(GLOOM)
		var k := h / 1.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# a round-shouldered jar, open at the bottom (it comes down over him), a short neck
		var prof := [Vector2(0.0, 0.43), Vector2(0.02, 0.45), Vector2(0.7, 0.45), Vector2(0.8, 0.42), Vector2(0.86, 0.36),
			Vector2(0.9, 0.33), Vector2(0.97, 0.33), Vector2(0.97, 0.0)]
		var sp := []
		for v in prof:
			sp.append(Vector2(v.x * k, v.y * k))
		M.lathe_y_into(st, sp, Vector3.ZERO, 32)
		var gm := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
uniform vec3 tint : source_color = vec3(0.86, 0.92, 1.0);
void fragment() {
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = tint * 0.3;
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	float strip = smoothstep(0.05, 0.0, abs(NORMAL.x + 0.5)) * 0.7;
	EMISSION = vec3(0.7, 0.8, 0.95) * (f * 0.55 + strip * 0.35);
	ALPHA = clamp(0.08 + f * 0.7 + strip * 0.5, 0.0, 0.9);
}
"""
		gm.shader = sh
		gm.render_priority = 4
		glass = M.mi(self, M.commit(st), gm)
		# the gold lid with a star on top
		lid = Node3D.new()
		add_child(lid)
		lid.position = Vector3(0, 0.97 * k, 0)
		var gold := Props.shiny(Color("#E8B04A"), 0.8, 0.28, Color(1.0, 0.7, 0.3), 0.25)
		Props.add_cyl(lid, Vector3(0, 0.045 * k, 0), 0.34 * k, 0.35 * k, 0.09 * k, gold, 28)
		var star := MeshInstance3D.new()
		star.mesh = Props.star_mesh(0.13 * k, 0.06 * k, 0.05 * k)
		star.material_override = Props.shiny(Color("#FFE08A"), 0.4, 0.3, Color(1.0, 0.8, 0.4), 1.4)
		star.position = Vector3(0, 0.2 * k, 0)
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lid.add_child(star)
		# the landing's flash ring
		ring = Props.halo(self, Vector3(0, 0.05 * k, 0), 2.2 * k, GOLD, 0.0, 1.0)

	func thunk() -> void:
		var m := ring.material_override as ShaderMaterial
		var t := ring.create_tween()
		t.tween_method(func(v: float): m.set_shader_parameter("energy", v), 2.4, 0.0, 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

# ================================================================== the star engine

class StarEngine extends Node3D:
	var core: MeshInstance3D
	var ring_n: Node3D
	var halo_mi: MeshInstance3D
	var trail: CPUParticles3D
	var core_m: StandardMaterial3D
	var glow := 1.0:
		set(v):
			glow = v
			if core_m:
				core_m.emission_energy_multiplier = 0.6 + 3.2 * v
				(halo_mi.material_override as ShaderMaterial).set_shader_parameter("energy", 1.5 * v)
	var _t := 0.0

	## `s`: about the engine's size (its ring's diameter); it faces -Z (the nozzle at +Z)
	func build(s: float) -> void:
		var gold := Props.shiny(Color("#E2A93E"), 0.85, 0.25, Color(1.0, 0.72, 0.3), 0.35)
		ring_n = Node3D.new()
		add_child(ring_n)
		var tm := TorusMesh.new()
		tm.inner_radius = 0.38 * s
		tm.outer_radius = 0.5 * s
		tm.rings = 24
		tm.ring_segments = 10
		var r := MeshInstance3D.new()
		r.mesh = tm
		r.material_override = gold
		r.rotation.x = PI * 0.5
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring_n.add_child(r)
		# three fins and the nozzle, one merged mesh
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 3:
			var a := TAU * float(i) / 3.0 + PI * 0.5
			var o := Vector3(cos(a), sin(a), 0)
			var bm := PrismMesh.new()
			bm.size = Vector3(0.22 * s, 0.34 * s, 0.05 * s)
			var b := Basis(Vector3(0, 0, 1), a - PI * 0.5)
			st.append_from(bm, 0, Transform3D(b, o * 0.52 * s + Vector3(0, 0, 0.18 * s)))
		var cone := CylinderMesh.new()
		cone.top_radius = 0.12 * s
		cone.bottom_radius = 0.24 * s
		cone.height = 0.36 * s
		cone.radial_segments = 16
		st.append_from(cone, 0, Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, 0, 0.3 * s)))
		st.generate_normals()
		var body := MeshInstance3D.new()
		body.mesh = st.commit()
		body.material_override = gold
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(body)
		core = MeshInstance3D.new()
		core.mesh = Props.star_mesh(0.34 * s, 0.16 * s, 0.14 * s)
		core_m = Props.shiny(Color("#FFE6A0"), 0.2, 0.3, Color(1.0, 0.82, 0.45), 2.4)
		core.material_override = core_m
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(core)
		halo_mi = Props.halo(self, Vector3.ZERO, 2.6 * s, GOLD, 1.5, 1.0)
		var noz := Props.halo(self, Vector3(0, 0, 0.5 * s), 0.9 * s, Color(1.0, 0.9, 0.6), 2.0, 0.0)
		noz.name = "nozzle"
		trail = CPUParticles3D.new()
		trail.amount = 70
		trail.lifetime = 0.9
		trail.local_coords = false
		trail.emitting = false
		trail.direction = Vector3(0, 0, 1)
		trail.spread = 14.0
		trail.initial_velocity_min = 0.3
		trail.initial_velocity_max = 0.9
		trail.gravity = Vector3.ZERO
		trail.scale_amount_min = 0.6
		trail.scale_amount_max = 1.4
		var c := Curve.new()
		c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0))
		trail.scale_amount_curve = c
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.95, 0.8, 1))
		g.add_point(0.3, Color(1.0, 0.75, 0.35, 0.9))
		g.set_color(g.get_point_count() - 1, Color(1.0, 0.5, 0.2, 0))
		trail.color_ramp = g
		var q := QuadMesh.new()
		q.size = Vector2(0.32, 0.32) * s
		var qm := StandardMaterial3D.new()
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qm.vertex_color_use_as_albedo = true
		qm.albedo_texture = Props.soft_dot()
		q.material = qm
		trail.mesh = q
		trail.position = Vector3(0, 0, 0.45 * s)
		add_child(trail)
		glow = 1.0

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		_t += dt
		ring_n.rotation.z = _t * 1.6
		core.rotation.z = -_t * 0.9
		var pulse := 1.0 + 0.08 * sin(_t * 6.0)
		core.scale = Vector3.ONE * pulse

# ================================================================== the summit

## The far end of the Star Bridge dressed for the end (built inside the opening's SpaceSet,
## whose landing pad is at its origin and whose bridge runs away down +Z to the toy box).
class Summit extends Node3D:
	var rock_m: ShaderMaterial
	var drain: MeshInstance3D       # the Gloom's grey hanging over the sky while the rip is open
	var drain_m: ShaderMaterial
	var beam: MeshInstance3D        # the Forge Star's light pouring up the bridge
	var beam_m: ShaderMaterial
	var steam: CPUParticles3D
	var sky := 0.0:                 # 0 drained grey .. 1 colour back
		set(v):
			sky = v
			if drain_m:
				drain_m.set_shader_parameter("amount", 1.0 - v)
				drain.visible = v < 0.999
	var light_k := 0.0:             # the starlight pouring in
		set(v):
			light_k = v
			if beam_m:
				beam_m.set_shader_parameter("amount", v)
				beam.visible = v > 0.001

	func build(shelf_at: Vector3) -> void:
		var M = load(GLOOM)
		rock_m = M.rock_mat(Color(0.1, 0.1, 0.11), Color(0.34, 0.34, 0.36), 0.35)
		rock_m.set_shader_parameter("strata", 0.3)
		rock_m.set_shader_parameter("rim_k", 0.75)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# a broken grey shelf of Gloom rock jutting out of the rip toward the pad
		var poly := PackedVector2Array()
		var rng := RandomNumberGenerator.new()
		rng.seed = 23
		for i in 18:
			var a := TAU * float(i) / 18.0
			var rr := rng.randf_range(0.8, 1.0)
			poly.append(Vector2(cos(a) * 6.5 * rr, sin(a) * 5.0 * rr))
		M.slab_into(st, poly, 0.9, 0.3, Transform3D(Basis.IDENTITY, shelf_at + Vector3(0, -0.45, 0)))
		# its underside: a jagged hanging rock
		M.peak_into(st, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.8)), shelf_at + Vector3(0, -0.8, 0)), 6.0, 9.0, 31, 20, 6, false)
		# crags and black spikes round its edge (behind and to the sides, never in front of him)
		for i in 9:
			var a := lerpf(-2.6, -0.5, float(i) / 8.0) + rng.randf_range(-0.1, 0.1)
			var r := rng.randf_range(4.2, 6.0)
			var base: Vector3 = shelf_at + Vector3(cos(a) * r * 1.2, -0.1, sin(a) * r)
			var hh := rng.randf_range(1.2, 3.4)
			M.ttube_into(st, [base, base + Vector3(rng.randf_range(-0.3, 0.3), hh * 0.5, 0), base + Vector3(rng.randf_range(-0.5, 0.5), hh, rng.randf_range(-0.3, 0.3))], [rng.randf_range(0.35, 0.6), 0.22, 0.0], 6)
		st.generate_normals()
		M.mi(self, st.commit(), rock_m)
		# the drain: a grey veil inside the sky sphere (the sky behind it stays as built)
		drain = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 200.0
		sm.height = 400.0
		sm.radial_segments = 32
		sm.rings = 16
		sm.flip_faces = true
		drain.mesh = sm
		drain_m = ShaderMaterial.new()
		var ds := Shader.new()
		ds.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float amount = 1.0;
void fragment() {
	ALBEDO = vec3(0.16, 0.15, 0.2);
	ALPHA = 0.72 * amount;
}
"""
		drain_m.shader = ds
		drain_m.render_priority = -20
		drain.material_override = drain_m
		drain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drain.extra_cull_margin = 16.0
		add_child(drain)
		# the starlight: a long soft gold shaft lying along the bridge, coming up from the toy box
		beam = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.6
		cm.bottom_radius = 0.6
		cm.height = 46.0
		cm.radial_segments = 20
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		beam.mesh = cm
		beam_m = ShaderMaterial.new()
		var bs := Shader.new()
		bs.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float amount = 0.0;
void fragment() {
	float f = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float along = UV.y;
	float fade = smoothstep(0.0, 0.35, along) * smoothstep(1.0, 0.85, along);
	float drift = 0.8 + 0.2 * sin(along * 40.0 - TIME * 3.0);
	ALBEDO = vec3(1.0, 0.8, 0.42) * pow(f, 1.6) * fade * drift * 0.55 * amount;
	ALPHA = 1.0;
}
"""
		beam_m.shader = bs
		beam.material_override = beam_m
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
		# steam where the light touches him
		steam = M.particles(self, 70, 2.2, Color(0.92, 0.92, 0.95, 0.5), Color(0.7, 0.7, 0.75, 0.0), 1.4, false)
		steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		steam.emission_box_extents = Vector3(1.6, 3.0, 0.8)
		steam.direction = Vector3(0, 1, 0.2)
		steam.spread = 25.0
		steam.initial_velocity_min = 0.8
		steam.initial_velocity_max = 1.8
		steam.scale_amount_min = 0.6
		steam.scale_amount_max = 1.6
		steam.preprocess = 0.0
		steam.emitting = false
		sky = 0.0
		light_k = 0.0

	## lay the shaft from `from` (down the bridge) to `to` (on him)
	func aim_beam(from: Vector3, to: Vector3) -> void:
		var mid := (from + to) * 0.5
		var d := (to - from)
		var cm := beam.mesh as CylinderMesh
		cm.height = d.length()
		var y := d.normalized()    # the narrow end (bottom) at `from`, the wide end on him
		var x := y.cross(Vector3.UP).normalized()
		if x.length() < 0.1:
			x = Vector3.RIGHT
		var z := x.cross(y).normalized()
		beam.global_transform = Transform3D(Basis(x, y, z), mid)
