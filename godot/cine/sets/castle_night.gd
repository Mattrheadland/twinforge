## The Castle at night, for the Chapter 2 arrival film (cine/styles/arrival_ch2.gd). The game's
## own Castle Courtyard (scenes/battle/arenas/castle.gd) with the night come down and the Gloom
## moved in:
##   - a moonlit night sky with stars, cool fog, frost sparkle in the air; the courtyard's two
##     torches still burn, so warm pools sit on the cobbles against the cold
##   - the KEEP beyond the gate in place of the sunlit inner yard: a 15 m stone face in the same
##     bevelled, weathered blocks as the walls (the one stone mesh), an arched door standing open
##     onto a cold violet glow, arched windows glowing the same, corbelled parapet and merlons with
##     a crenel in the middle (where the Hunter stands), corner bartizans with slate cones
##   - the TALLEST TOWER rising behind the keep on the left, the searchlight under its roof
##     (Searchlight below; the film places and sweeps it)
##   - a wall-walk on the gatehouse and curtain wall, so the view down from the keep roof is whole
##   - build_exterior(): the whole castle seen from outside for the establishing shot, on its hill
##     with a moat, drawbridge up, eight-sided curtain wall, four drum towers, the keep and the
##     tallest tower, pines down the slopes and hills on the horizon. It sits far off the courtyard
##     (the film's EXT), lit by the same moon, in the same weathered stone.
## Film props that move (the crane, the cages, the searchlight) are classes here too, so the
## film only places and drives them.
extends "res://scenes/battle/arenas/castle.gd"

const SELF := "res://cine/sets/castle_night.gd"
const GLOOM := "res://cine/sets/gloom.gd"

# the keep (courtyard set): its front face, half width, height, depth
const KEEP_Z := -15.0
const KEEP_W := 5.2
const KEEP_H := 15.0
const KEEP_D := 7.0
const DOOR_HW := 1.0           # the keep door's half width
const DOOR_SPRING := 2.4       # where its arch springs
# the tallest tower, behind the keep on the left (clear of it from the courtyard)
const TALL_AT := Vector3(-7.6, 0, -19.5)
const TALL_R := 1.8
const TALL_H := 24.0
const COLD := Color(0.62, 0.5, 1.0)          # the Gloom's cold violet light
const SLATE := Color("#3A3A62")              # slate roofs, blue-violet at night

# marks the film reads
var search_at := Vector3.ZERO      # the searchlight, under the tallest tower's roof
var door_light: OmniLight3D         # the cold glow spilling out of the keep door
var door_glow_m: ShaderMaterial     # the glow inside the door (the film brightens it)
var crenel := Vector3(0, KEEP_H, KEEP_Z - 0.6)   # where the Hunter stands on the roof

var _xmats := {}

func theme() -> Dictionary:
	var t: Dictionary = super.theme()
	# night: a deep blue zenith, a violet-blue horizon, a moon behind the castle (the film cheats
	# its light round to the front, the way films do), stars, thin cold cloud
	t["sky"] = {"zenith": Color("#050920"), "horizon": Color("#22306C"), "below": Color("#0C1234"),
		"sun_dir": Vector3(-0.32, 0.4, -0.86), "sun_col": Color(0.86, 0.92, 1.0), "sun_size": 0.9985,
		"halo": 0.9, "clouds": 0.42, "cloud_col": Color("#34418A"), "cloud_shade": Color("#0F173C"), "stars": 1.0}
	t["shafts"] = {"count": 3, "col": Color(0.55, 0.66, 1.0), "alpha": 0.06, "x": Vector2(-9.0, 3.0), "z": Vector2(-9.0, -5.0), "w": Vector2(1.0, 2.2), "len": 22.0}
	t["fog"] = Color("#141C4E")
	t["fog_amt"] = 0.55
	t["fog_begin"] = 26.0
	t["fog_end"] = 130.0
	t["fog_sky"] = 0.22
	t["fog_h"] = 0.5
	t["fog_hd"] = 0.15
	t["amb"] = Color("#4A58B0")
	t["amb_e"] = 0.32
	t["sun"] = Color(0.62, 0.72, 1.0)
	t["sun_e"] = 1.3
	t["sun_rot"] = Vector3(-40, 28, 0)
	t["fill"] = Color(0.5, 0.55, 1.0)
	t["fill_e"] = 0.35
	t["rim"] = Color(1.0, 0.66, 0.36)       # the torches behind the toys
	t["rim_e"] = 3.0
	t["exposure"] = 1.05
	t["glow_th"] = 0.9
	t["glow"] = 0.6
	t["contrast"] = 1.12
	t["sat"] = 1.04
	t["grime"] = 0.7
	t["stage"] = {"c": Vector3(0, 0, -6), "r": Vector2(14.0, 42.0), "dark": 0.3, "tint": Color(0.62, 0.68, 1.0)}
	# frost glittering in the air
	t["motes"] = [{"amount": 36, "col": Color(0.82, 0.9, 1.0), "energy": 1.6, "size": 0.03, "box": Vector3(12, 4, 8), "pos": Vector3(0, 3, -4), "turb_max": 0.08}]
	return t

# ------------------------------------------------------------------ the keep (courtyard)

## In place of the sunlit inner yard: the keep, its yard walls, the roof walk, the tallest tower.
func _inner_yard() -> void:
	# warm pools under the two torches (the cobble shader's glow points)
	for tx in torch_x:
		_pools.append([Vector3(float(tx), 0, -9.1), 2.3])
	_yard_walls()
	_keep_face()
	_keep_door()
	_keep_windows()
	_keep_roof()
	for sx in [-1.0, 1.0]:
		_bartizan(self, Vector3(sx * (KEEP_W + 0.35), 0, KEEP_Z - 0.1), 11.6, KEEP_H + 0.6, 0.85)
	_tall_tower()
	_walk_tops()

## course heights for big keep stones
func _big_courses(total: float) -> Array:
	var out := []
	var y := 0.0
	while y < total - 0.01:
		var h: float = [0.46, 0.52, 0.58, 0.5, 0.62, 0.55][rng.randi() % 6]
		if total - y - h < 0.3:
			h = total - y
		out.append([y + h * 0.5, h])
		y += h
	return out

## the stone face of the keep, with holes for the door and windows
func _keep_face() -> void:
	var core := mat(Color("#3E3A3A"), Color("#5E5852"), 0, KEEP_H, 0.95)
	box(Vector3(0, KEEP_H * 0.5, KEEP_Z - 0.45 - KEEP_D * 0.5), Vector3(KEEP_W * 2.0 - 0.1, KEEP_H, KEEP_D), core, Vector3.ZERO, 0.05)
	var z := KEEP_Z - 0.25
	var cs := _big_courses(KEEP_H)
	for r in cs.size():
		var y: float = cs[r][0]
		var ch: float = cs[r][1]
		var x := -KEEP_W
		var first := true
		while x < KEEP_W - 0.05:
			var w: float = [0.7, 0.8, 0.9, 1.0, 1.1, 0.85][rng.randi() % 6]
			if first and r % 2 == 1:
				w *= 0.5
			first = false
			w = minf(w, KEEP_W - x)
			if KEEP_W - x - w < 0.3:
				w = KEEP_W - x
			var cx := x + w * 0.5
			x += w
			if _keep_hole(cx, y, w, ch):
				continue
			var c := _stone_col(0.08, Vector3(cx, y, 3.0))
			var lo := c.darkened(0.16)
			if y < 1.0:
				lo = c.lerp(Color("#4E6A30"), clampf(0.7 - y * 0.6, 0.0, 0.7))
			_bb(Transform3D.IDENTITY, Vector3(cx, y, z + rng.randf_range(-0.03, 0.03)), Vector3(w - 0.06, ch - 0.06, 0.5), _stone(lo, c.lightened(0.02)),
				Vector3(0, rng.randf_range(-0.02, 0.02), rng.randf_range(-0.012, 0.012)), 0.05, 0.02, true, 1)
	# the right side's upper courses (seen from the roof shots) in the same stone
	var side := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(KEEP_W + 0.2, 0, KEEP_Z - 0.45 - KEEP_D * 0.5))
	for r in cs.size():
		var y: float = cs[r][0]
		var ch: float = cs[r][1]
		if y < 8.5:
			continue
		var x := -KEEP_D * 0.5
		while x < KEEP_D * 0.5 - 0.05:
			var w: float = [0.8, 0.9, 1.0, 1.1][rng.randi() % 4]
			w = minf(w, KEEP_D * 0.5 - x)
			var cx := x + w * 0.5
			x += w
			var c := _stone_col(0.12, Vector3(KEEP_W, y, cx))
			_bb(side, Vector3(cx, y, 0), Vector3(w - 0.06, ch - 0.06, 0.45), _stone(c.darkened(0.18), c), Vector3.ZERO, 0.05, 0.02, true, 1)

## the openings in the keep's face: the door (with room for its ring of arch stones) and the
## arched windows
const WINDOWS := [Vector4(-2.9, 5.6, 7.0, 0.42), Vector4(2.9, 5.6, 7.0, 0.42), Vector4(-2.9, 9.6, 11.0, 0.42),
	Vector4(2.9, 9.6, 11.0, 0.42), Vector4(0.0, 8.4, 10.4, 0.6), Vector4(0.0, 12.2, 13.2, 0.36)]

func _keep_hole(cx: float, y: float, w: float, ch: float) -> bool:
	var opens := [Vector4(0.0, -1.0, DOOR_SPRING, DOOR_HW)]
	opens.append_array(WINDOWS)
	for o: Vector4 in opens:
		var m := 0.45 if o.y < 0.0 else 0.2
		var xn := clampf(o.x, cx - w * 0.5, cx + w * 0.5)
		var dx := absf(xn - o.x)
		var r := o.w + m
		if dx >= r:
			continue
		var top := o.z + sqrt(maxf(r * r - dx * dx, 0.0))
		if y - ch * 0.5 < top and y + ch * 0.5 > o.y - m:
			return true
	return false

## the keep door: jambs and a ring of arch stones, the doors standing open, the cold glow inside
func _keep_door() -> void:
	var vm = _stone(Color("#8E8678"), Color("#B4AA98"))
	var z := KEEP_Z - 0.2
	for sx in [-1.0, 1.0]:
		var k := 0
		var y := 0.0
		while y < DOOR_SPRING - 0.05:
			var hh := 0.48 if k % 2 == 0 else 0.42
			hh = minf(hh, DOOR_SPRING - y)
			_bb(Transform3D.IDENTITY, Vector3(sx * (DOOR_HW + 0.22), y + hh * 0.5, z), Vector3(0.44 if k % 2 else 0.52, hh - 0.04, 0.56), vm, Vector3.ZERO, 0.05, 0.015, true, 1)
			y += hh
			k += 1
	for i in 11:
		var a := PI * (i + 0.5) / 11.0
		var big := i == 5
		var c := Vector3(cos(a) * (DOOR_HW + 0.24), DOOR_SPRING + sin(a) * (DOOR_HW + 0.24), z)
		_bb(Transform3D.IDENTITY, c, Vector3(0.34 if not big else 0.46, 0.48 if not big else 0.62, 0.58), vm, Vector3(0, 0, a - PI * 0.5), 0.05, 0.015)
	# the passage into the keep: dark stone, a violet glow far inside
	var pm := mat(Color("#1C1A20"), Color("#2C2830"), 0, 4, 0.95)
	for sx in [-1.0, 1.0]:
		box(Vector3(sx * (DOOR_HW + 0.12), 1.7, KEEP_Z - 1.4), Vector3(0.24, 3.4, 2.2), pm, Vector3.ZERO, 0.03)
	box(Vector3(0, DOOR_SPRING + DOOR_HW + 0.12, KEEP_Z - 1.4), Vector3(2.4, 0.24, 2.2), pm, Vector3.ZERO, 0.03)
	door_glow_m = mat(Color("#2A1E48"), Color("#5A44A0"), 0.0, 3.4, 0.6, COLD, 1.1).duplicate() as ShaderMaterial
	var back := _place(QuadMesh.new(), door_glow_m, Vector3(0, 1.7, KEEP_Z - 2.45), Vector3.ZERO, Vector3(2.2, 3.4, 1), false)
	back.set_meta("keep", true)
	# a stone floor sill and the two oak doors swung in (iron straps, studs)
	_bb(Transform3D.IDENTITY, Vector3(0, 0.06, KEEP_Z - 0.2), Vector3(2.3, 0.12, 0.6), vm, Vector3.ZERO, 0.03)
	var oak := mat(Color("#3A2616"), Color("#5A3E26"), 0, 2.4, 0.85)
	var iron := mat(Color("#24242A"), Color("#3E3E46"), 0, 2.4, 0.4)
	for sx in [-1.0, 1.0]:
		var hinge := Vector3(sx * DOOR_HW, 0, KEEP_Z - 0.48)
		var T0 := Transform3D(Basis(Vector3.UP, sx * 1.25), hinge)
		for k in 4:
			var px: float = -sx * (0.125 + k * 0.25)
			_pm(T0, rbox_mesh(Vector3(0.23, DOOR_SPRING - 0.06, 0.1), 0.02), Vector3(px, (DOOR_SPRING - 0.06) * 0.5 + 0.03, 0), oak)
		for yy in [0.45, 1.25, 2.05]:
			_pm(T0, rbox_mesh(Vector3(0.96, 0.08, 0.03), 0.01), Vector3(-sx * 0.5, yy, 0.06), iron)
	door_light = OmniLight3D.new()
	door_light.light_color = COLD
	door_light.light_energy = 1.6
	door_light.omni_range = 6.5
	door_light.omni_attenuation = 1.2
	door_light.shadow_enabled = false
	door_light.position = Vector3(0, 1.8, KEEP_Z - 0.6)
	add_child(door_light)
	_pools.append([Vector3(0, 0, KEEP_Z + 1.2), 1.6])

## arched windows: a sill, jamb stones, a small arch ring, the cold glow behind
func _keep_windows() -> void:
	var vm = _stone(Color("#8A8274"), Color("#ADA392"))
	var glow := mat(Color("#2A1E48"), Color("#4C3A8E"), 0, 15, 0.6, COLD, 0.9)
	var dark := mat(Color("#14121A"))
	var z := KEEP_Z - 0.2
	for o: Vector4 in WINDOWS:
		var hw := o.w
		box(Vector3(o.x, (o.y + o.z) * 0.5 + hw * 0.4, KEEP_Z - 0.62), Vector3(hw * 2.0 + 0.3, o.z - o.y + hw + 0.3, 0.2), dark, Vector3.ZERO, 0.02)
		box(Vector3(o.x, (o.y + o.z) * 0.5, KEEP_Z - 0.5), Vector3(hw * 2.0 - 0.06, o.z - o.y, 0.04), glow, Vector3.ZERO, 0.01, false)
		var ring := 5 if hw < 0.5 else 7
		for i in ring:
			var a := PI * (i + 0.5) / ring
			_bb(Transform3D.IDENTITY, Vector3(o.x + cos(a) * (hw + 0.12), o.z + sin(a) * (hw + 0.12), z), Vector3(0.22, 0.28, 0.5), vm, Vector3(0, 0, a - PI * 0.5), 0.04, 0.01)
		# the arch's glow (a half disc) above the glass
		var semi := _semi_disc(hw - 0.03, 10)
		var gi := _place(semi, glow, Vector3(o.x, o.z, KEEP_Z - 0.5), Vector3.ZERO, Vector3.ONE, false)
		gi.set_meta("keep", true)
		_bb(Transform3D.IDENTITY, Vector3(o.x, o.y - 0.08, z + 0.08), Vector3(hw * 2.0 + 0.4, 0.16, 0.62), vm, Vector3.ZERO, 0.03)
		for sx in [-1.0, 1.0]:
			var yy := o.y
			while yy < o.z - 0.05:
				var hh := minf(0.42, o.z - yy)
				_bb(Transform3D.IDENTITY, Vector3(o.x + sx * (hw + 0.12), yy + hh * 0.5, z), Vector3(0.24, hh - 0.04, 0.5), vm, Vector3.ZERO, 0.04, 0.01)
				yy += hh

func _semi_disc(r: float, n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, 1))
	for i in n:
		var a0 := PI * float(i) / n
		var a1 := PI * float(i + 1) / n
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(cos(a1) * r, sin(a1) * r, 0))
		st.add_vertex(Vector3(cos(a0) * r, sin(a0) * r, 0))
	return st.commit()

## the keep's roof: flags, a corbelled parapet along the front with the crenel in the middle,
## parapets down both sides
func _keep_roof() -> void:
	var flag := mat(Color("#3A3634"), Color("#4E4844"), KEEP_H - 0.3, KEEP_H, 0.95)
	box(Vector3(0, KEEP_H - 0.15, KEEP_Z - 0.45 - KEEP_D * 0.5), Vector3(KEEP_W * 2.0 + 0.3, 0.3, KEEP_D + 0.5), flag, Vector3.ZERO, 0.03)
	var cor = _stone(Color("#6E6A64"), Color("#8E8A82"))
	var n := 14
	for i in n:
		var x := -KEEP_W + 0.35 + i * (KEEP_W * 2.0 - 0.7) / (n - 1)
		_bb(Transform3D.IDENTITY, Vector3(x, KEEP_H - 0.25, KEEP_Z + 0.05), Vector3(0.3, 0.4, 0.5), cor, Vector3.ZERO, 0.04)
	var x0 := -KEEP_W - 0.15
	while x0 < KEEP_W + 0.1:
		_bb(Transform3D.IDENTITY, Vector3(x0 + 0.5, KEEP_H + 0.08, KEEP_Z - 0.12), Vector3(1.02, 0.22, 0.9), _stone(_stone_col(0.1), _stone_col(-0.02)), Vector3.ZERO, 0.04)
		x0 += 1.0
	# a low parapet wall, then merlons; the middle crenel is wide enough for the Hunter
	x0 = -KEEP_W - 0.1
	while x0 < KEEP_W:
		var w: float = [0.7, 0.85, 1.0][rng.randi() % 3]
		w = minf(w, KEEP_W + 0.1 - x0)
		_bb(Transform3D.IDENTITY, Vector3(x0 + w * 0.5, KEEP_H + 0.5, KEEP_Z - 0.18), Vector3(w - 0.05, 0.56, 0.5), _stone(_stone_col(0.1), _stone_col(0.0)), Vector3.ZERO, 0.04, 0.015, true, 1)
		x0 += w
	for xm in [-4.85, -3.55, -2.25, -0.95, 0.95, 2.25, 3.55, 4.85]:
		_bb(Transform3D.IDENTITY, Vector3(xm, KEEP_H + 1.2, KEEP_Z - 0.18), Vector3(0.82 if absf(xm) > 4.0 else 0.9, 0.84, 0.52), _stone(_stone_col(0.08, Vector3(xm, KEEP_H, 0)), _stone_col(-0.06, Vector3(xm, KEEP_H, 0))),
			Vector3(0, rng.randf_range(-0.03, 0.03), 0), 0.06, 0.02)
	for sx in [-1.0, 1.0]:
		var z0 := KEEP_Z - 0.6
		while z0 > KEEP_Z - KEEP_D - 0.4:
			_bb(Transform3D.IDENTITY, Vector3(sx * (KEEP_W - 0.05), KEEP_H + 0.5, z0 - 0.45), Vector3(0.5, 0.56, 0.9), _stone(_stone_col(0.1), _stone_col(0.0)), Vector3.ZERO, 0.04, 0.015, true, 1)
			z0 -= 0.95
		for k in 4:
			_bb(Transform3D.IDENTITY, Vector3(sx * (KEEP_W - 0.05), KEEP_H + 1.2, KEEP_Z - 1.2 - k * 1.6), Vector3(0.52, 0.84, 0.9), _stone(_stone_col(0.08), _stone_col(-0.06)), Vector3.ZERO, 0.06, 0.02)

## a corner turret: a corbelled stone drum on the keep's corner with a slate cone and a gold finial
func _bartizan(parent: Node3D, at: Vector3, y0: float, y1: float, r: float) -> void:
	var stone := _m(parent, Color("#5E5850"), Color("#7E766A"), at.y + y0, at.y + y1, 0.92)
	var prof := [Vector2(0.0, y0 - 1.3), Vector2(r * 0.3, y0 - 1.25), Vector2(r * 0.7, y0 - 0.8), Vector2(r * 0.95, y0 - 0.25),
		Vector2(r, y0), Vector2(r, y1), Vector2(r + 0.12, y1 + 0.02), Vector2(r + 0.12, y1 + 0.32), Vector2(0.0, y1 + 0.32)]
	_add(parent, _lathe(prof, 18, 0.0), stone, Transform3D(Basis.IDENTITY, at))
	var rh := r * 2.6
	var rp := []
	for i in 7:
		var t0 := float(i) / 7.0
		var t1 := float(i + 1) / 7.0
		rp.append(Vector2((r + 0.18) * (1.0 - t0) + 0.06, y1 + 0.3 + rh * t0))
		rp.append(Vector2((r + 0.18) * (1.0 - t1) + 0.01, y1 + 0.3 + rh * t1 - 0.02))
	rp.append(Vector2(0.0, y1 + 0.3 + rh))
	_add(parent, _lathe(rp, 24, 0.035), _m(parent, SLATE.darkened(0.35), SLATE.lightened(0.15), at.y + y1, at.y + y1 + rh, 0.55), Transform3D(Basis.IDENTITY, at))
	_add(parent, _ballm(0.11, 8), _m(parent, Color("#C8A040"), Color("#FFE08A"), 0, 60, 0.3), Transform3D(Basis.IDENTITY, at + Vector3(0, y1 + 0.42 + rh, 0)))
	# slit windows round the drum: dark, one glowing
	for k in 3:
		var a := PI * 0.5 + (k - 1) * 0.9
		var p := at + Vector3(cos(a) * (r + 0.01), (y0 + y1) * 0.5, sin(a) * (r + 0.01))
		var g := _m(parent, Color("#2A1E48"), Color("#4C3A8E"), 0, 60, 0.6, COLD, 0.9) if k == 1 else _m(parent, Color("#141218"))
		_add(parent, rbox_mesh(Vector3(0.16, 0.7, 0.06), 0.02), g, Transform3D(Basis(Vector3.UP, PI * 0.5 - a), p), false)

## the tallest tower: a stone drum in big blocks (only what the films can see), its crown and a
## tall slate cone; the searchlight sits on its face just under the corbels
func _tall_tower() -> void:
	var core := mat(Color("#3E3A38"), Color("#5A544E"), 0, TALL_H, 0.95)
	cyl(TALL_AT + Vector3(0, TALL_H * 0.5, 0), TALL_R * 0.97, TALL_R, TALL_H, core, 20)
	_drum_blocks(Transform3D(Basis.IDENTITY, TALL_AT), TALL_R, 9.0, TALL_H, PI * 0.42, 1.9)
	_crown(self, TALL_AT, TALL_R, TALL_H, Color("#4A3A78"), 4.8)
	search_at = TALL_AT + Vector3(0.55, TALL_H - 1.4, TALL_R + 0.25)
	# the searchlight's bracket: a little stone balcony on corbels
	var cor = _stone(Color("#6E6A64"), Color("#8E8A82"))
	for sx in [-1.0, 0.0, 1.0]:
		_bb(Transform3D.IDENTITY, search_at + Vector3(sx * 0.42, -0.62, -0.18), Vector3(0.24, 0.4, 0.6), cor, Vector3.ZERO, 0.03)
	_bb(Transform3D.IDENTITY, search_at + Vector3(0, -0.36, -0.1), Vector3(1.3, 0.14, 0.9), cor, Vector3.ZERO, 0.03)

## Stone blocks round a drum (into the stone mesh): courses from y_from to y_to, only round the
## arc `arc` (radians each side) of `face_a` (the angle that faces the cameras).
func _drum_blocks(T0: Transform3D, r: float, y_from: float, y_to: float, face_a: float, arc: float, wmin := 0.75, wmax := 1.05) -> void:
	var cs := _big_courses(y_to)
	for cI in cs.size():
		var y: float = cs[cI][0]
		var ch: float = cs[cI][1]
		if y + ch * 0.5 < y_from:
			continue
		var a := face_a - arc + rng.randf() * 0.3 / r
		while a < face_a + arc:
			var w := rng.randf_range(wmin, wmax)
			var da := w / r
			var am := a + da * 0.5
			a += da
			var p := Vector3(cos(am) * r, y, sin(am) * r)
			var c := _stone_col(0.08, T0 * p)
			_bb(T0, p, Vector3(w - 0.05, ch - 0.05, 0.45), _stone(c.darkened(0.16), c.lightened(0.02)), Vector3(0, PI * 0.5 - am, rng.randf_range(-0.012, 0.012)), 0.045, 0.016, true, 2)

## a drum's crown: corbels, a parapet band, merlons, then a tiled cone and a pennant pole
func _crown(parent: Node3D, at: Vector3, r: float, top: float, roof: Color, rh: float) -> void:
	var T0 := Transform3D(Basis.IDENTITY, at)
	var n := 16
	for k in n:
		var a := TAU * k / n
		_bb(T0, Vector3(cos(a) * (r + 0.12), top + 0.18, sin(a) * (r + 0.12)), Vector3(0.28, 0.36, 0.55), _stone(Color("#6E6A64"), Color("#8E8A82")), Vector3(0, PI * 0.5 - a, 0), 0.04)
	for k in n:
		var a := TAU * (k + 0.5) / n
		var rr := r + 0.3
		_bb(T0, Vector3(cos(a) * rr, top + 0.55, sin(a) * rr), Vector3(TAU * rr / n - 0.05, 0.38, 0.5), _stone(_stone_col(0.08), _stone_col(-0.04)), Vector3(0, PI * 0.5 - a, 0), 0.05, 0.015)
	for k in 8:
		var a := TAU * (k + 0.25) / 8.0
		var rr := r + 0.3
		_bb(T0, Vector3(cos(a) * rr, top + 1.12, sin(a) * rr), Vector3(0.9, 0.78, 0.5), _stone(_stone_col(0.08), _stone_col(-0.06)), Vector3(0, PI * 0.5 - a, 0), 0.06, 0.02)
	var prof: Array = []
	var rows := 10
	for i in rows:
		var t0 := float(i) / rows
		var t1 := float(i + 1) / rows
		prof.append(Vector2((r * 1.15) * (1.0 - t0) + 0.12, top + 0.6 + rh * t0))
		prof.append(Vector2((r * 1.15) * (1.0 - t1) + 0.02, top + 0.6 + rh * t1 - 0.02))
	prof.append(Vector2(0.0, top + 0.6 + rh))
	_add(parent, _lathe(prof, 36, 0.035), _m(parent, roof.darkened(0.35), roof.lightened(0.12), at.y + top + 0.6, at.y + top + 0.6 + rh, 0.55), T0)
	_add(parent, _ballm(0.16, 10), _m(parent, Color("#C8A040"), Color("#FFE08A"), 0, 80, 0.3), Transform3D(Basis.IDENTITY, at + Vector3(0, top + 0.65 + rh, 0)))
	_add(parent, _cylm(0.04, 0.04, 1.6, 6), _m(parent, Color("#CFCAC0")), Transform3D(Basis.IDENTITY, at + Vector3(0, top + rh + 1.4, 0)))
	var pr := PrismMesh.new()
	pr.size = Vector3(0.7, 1.1, 0.04)
	pr.left_to_right = 0.0
	var f := _add(parent, pr, _m(parent, Color("#5A3A9A"), Color("#7A5AC0")), Transform3D(Basis.from_euler(Vector3(0, 0, -PI * 0.5)), at + Vector3(0.56, top + rh + 1.9, 0)), false)
	if parent == self:
		f.set_meta("keep", true)
		sway(f, 1, 0.3, 2.5)

## the inner yard's side walls (gatehouse back to the keep), and the gatehouse's back face
func _yard_walls() -> void:
	var st := mat(Color("#4A4440"), Color("#666058"), 0, 7.0, 0.95)
	for sx in [-1.0, 1.0]:
		box(Vector3(sx * 4.75, 3.5, -13.7), Vector3(0.6, 7.0, 2.7), st, Vector3.ZERO, 0.04)
		for k in 3:
			_bb(Transform3D.IDENTITY, Vector3(sx * 4.75, 7.3, -12.7 - k * 0.95), Vector3(0.62, 0.6, 0.86), _stone(_stone_col(0.1), _stone_col(0.0)), Vector3.ZERO, 0.05, 0.015)
	# the gatehouse's back face, the passage left open
	for sx in [-1.0, 1.0]:
		box(Vector3(sx * 3.125, 3.6, -13.2), Vector3(2.75, 7.2, 0.3), st, Vector3.ZERO, 0.03)
	box(Vector3(0, 6.075, -13.2), Vector3(3.5, 2.25, 0.3), st, Vector3.ZERO, 0.03)

## wall-walks along the tops, so the view down from the keep roof has no hollow walls
func _walk_tops() -> void:
	var flag := mat(Color("#34302E"), Color("#46403C"), 5.0, 7.0, 0.95)
	box(Vector3(0, 6.62, -11.7), Vector3(6.2, 0.24, 3.0), flag, Vector3.ZERO, 0.03)
	for sx in [-1.0, 1.0]:
		box(Vector3(sx * 5.0, WALL_H + 0.02, WALL_Z - 1.0), Vector3(4.2, 0.2, 1.4), flag, Vector3.ZERO, 0.03)
		box(Vector3(sx * 13.5, WALL_H + 0.02, WALL_Z - 1.0), Vector3(3.2, 0.2, 1.4), flag, Vector3.ZERO, 0.03)
	for k in 5:
		_bb(Transform3D.IDENTITY, Vector3(-2.6 + k * 1.3, 7.15, -13.0), Vector3(0.75, 0.62, 0.5), _stone(_stone_col(0.1), _stone_col(-0.04)), Vector3.ZERO, 0.05, 0.02)

# ------------------------------------------------------------------ helpers (set or exterior)

## a kit material; for the exterior (any parent but the arena) a copy that the courtyard's
## stage darkening doesn't touch (the exterior sits far off the stage)
func _m(parent: Node3D, base: Color, top := Color(-1, 0, 0), y0 := 0.0, y1 := 3.0, rough := 0.7, glow := Color.BLACK, glow_e := 0.0) -> ShaderMaterial:
	var m := mat(base, top, y0, y1, rough, glow, glow_e)
	if parent == self:
		return m
	if not _xmats.has(m):
		var d := m.duplicate() as ShaderMaterial
		d.set_shader_parameter("stage_dark", 0.0)
		d.set_shader_parameter("stage_r", Vector2(1e5, 2e5))
		_xmats[m] = d
	return _xmats[m]

## a mesh under `parent` (the arena: it joins the web merge like any kit piece)
func _add(parent: Node3D, mesh: Mesh, m: Material, xf: Transform3D, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.transform = xf
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

# ------------------------------------------------------------------ the castle from outside

## The whole castle from outside, on its hill, for the establishing shot: built under `parent`
## (a node the film puts far off the courtyard). Returns the marks the film needs:
## {"top": hilltop centre, "search": searchlight point, "frost": [[pos, size, yaw], ...] for the
## frost on the walls the camera sees, "gate": the gate's centre}.
func build_exterior(parent: Node3D) -> Dictionary:
	var C := Vector3(0, 13.0, 0)
	var out := {"top": C, "frost": []}
	# the hill (and the plain round it), with the moat's ditch near the top
	var hill := [Vector2(600, -0.3), Vector2(150, 0.0), Vector2(95, 1.0), Vector2(62, 4.6), Vector2(44, 9.4), Vector2(31, 12.5),
		Vector2(25.5, 13.0), Vector2(25.0, 12.0), Vector2(21.6, 12.0), Vector2(21.0, 13.0), Vector2(0.0, 13.0)]
	_add(parent, _lathe(hill, 64, 0.0), _m(parent, Color("#16222A"), Color("#2A4034"), 0.0, 13.0, 0.97), Transform3D.IDENTITY, false)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("#0A1030")
	water.metallic = 0.7
	water.roughness = 0.08
	_add(parent, _lathe([Vector2(25.2, 12.45), Vector2(21.3, 12.45)], 64, 0.0), water, Transform3D.IDENTITY, false)
	# the stone: its own mesh, in the courtyard's weathered stone
	var keep_st := _stone_st
	_stone_st = SurfaceTool.new()
	_stone_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cam_dir := Vector3(-0.15, 0, 1).normalized()     # where the establishing camera looks from
	# the eight-sided curtain wall (a flat face to the front, with the gate in it)
	var R := 15.0
	var face_len := 2.0 * R * tan(PI / 8.0)
	var WH := 7.0
	var core := _m(parent, Color("#3E3A38"), Color("#56504A"), 13.0, 21.0, 0.95)
	for k in 8:
		var a := PI * 0.5 + k * PI / 4.0
		var nrm := Vector3(cos(a), 0, sin(a))
		var T0 := Transform3D(Basis(Vector3.UP, PI * 0.5 - a), C + nrm * R)
		_add(parent, rbox_mesh(Vector3(face_len + 0.6, WH, 1.4), 0.04), core, T0 * Transform3D(Basis.IDENTITY, Vector3(0, WH * 0.5, -0.75)))
		var seen := nrm.dot(cam_dir) > -0.25
		if seen:
			_xwall(T0, face_len, WH, k == 0)
			if k != 0:
				out.frost.append([T0 * Vector3(0, 2.2, 0.08), Vector2(face_len * 0.9, 4.4), PI * 0.5 - a])
		# coping and merlons all round (the skyline needs them)
		var x := -face_len * 0.5 + 0.5
		while x < face_len * 0.5 - 0.3:
			if seen or k % 2 == 0:
				_bb(T0, Vector3(x, WH + 0.6, 0.0), Vector3(1.0, 0.95, 0.7), _stone(_stone_col(0.08), _stone_col(-0.06)), Vector3.ZERO, 0.06, 0.02)
			x += 1.75
		if seen:
			var x2 := -face_len * 0.5
			while x2 < face_len * 0.5:
				_bb(T0, Vector3(x2 + 0.6, WH + 0.06, 0.05), Vector3(1.22, 0.22, 0.9), _stone(_stone_col(0.1), _stone_col(-0.02)), Vector3.ZERO, 0.04)
				x2 += 1.2
	out.frost.append([C + Vector3(-4.6, 2.4, R + 0.08), Vector2(5.0, 4.8), 0.0])
	out.frost.append([C + Vector3(4.6, 2.4, R + 0.08), Vector2(5.0, 4.8), 0.0])
	# the gatehouse: two half-round towers either side of the gate, the drawbridge up
	var G := C + Vector3(0, 0, R)
	out["gate"] = G
	_xgate(parent, G)
	# four big drum towers on the corners
	var vr := R / cos(PI / 8.0)
	for va in [PI * 0.5 - PI / 8.0, PI * 0.5 + PI / 8.0, PI + PI / 8.0 + PI / 4.0, -PI / 8.0 - PI / 4.0]:
		var at := C + Vector3(cos(va), 0, sin(va)) * vr
		var face := atan2(cam_dir.z, cam_dir.x)
		_add(parent, _cylm(2.55, 2.65, 11.0, 20), core, Transform3D(Basis.IDENTITY, at + Vector3(0, 5.5, 0)))
		_drum_blocks(Transform3D(Basis.IDENTITY, at), 2.6, 0.0, 11.0, face, 1.7, 1.0, 1.4)
		_crown(parent, at, 2.6, 11.0, SLATE, 5.2)
		for wy in [5.0, 8.2]:
			var wa := face + rng.randf_range(-0.5, 0.5)
			var wp := at + Vector3(cos(wa) * 2.75, wy, sin(wa) * 2.75)
			var lit := rng.randf() < 0.6
			_add(parent, rbox_mesh(Vector3(0.36, 0.9, 0.08), 0.03), _m(parent, Color("#2A1E48"), Color("#4C3A8E"), 0, 60, 0.6, COLD, 1.2) if lit else _m(parent, Color("#141218")),
				Transform3D(Basis(Vector3.UP, PI * 0.5 - wa), wp), false)
	# halls inside the bailey (their roofs show over the wall)
	for h in [[Vector3(5.5, 0, -6.0), Vector3(8.0, 5.0, 4.5), 0.2], [Vector3(-6.5, 0, 5.5), Vector3(6.0, 4.0, 4.0), -0.4], [Vector3(7.5, 0, 5.0), Vector3(5.0, 3.6, 3.6), 1.2]]:
		var hp: Vector3 = C + h[0]
		var hs: Vector3 = h[1]
		var hT := Transform3D(Basis(Vector3.UP, float(h[2])), hp)
		_add(parent, rbox_mesh(hs, 0.05), _m(parent, Color("#4A4440"), Color("#625A52"), 13.0, 19.0, 0.95), hT * Transform3D(Basis.IDENTITY, Vector3(0, hs.y * 0.5, 0)))
		var pr := PrismMesh.new()
		pr.size = Vector3(hs.z + 0.6, 2.6, hs.x + 0.4)
		_add(parent, pr, _m(parent, SLATE.darkened(0.3), SLATE.lightened(0.05), 13.0 + hs.y, 13.0 + hs.y + 2.6, 0.6), hT * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, hs.y + 1.3, 0)))
	# the keep
	var KC := C + Vector3(0, 0, -2.5)
	var kw := 6.0
	var kh := 18.0
	_add(parent, rbox_mesh(Vector3(kw * 2.0, kh, 9.0), 0.05), core, Transform3D(Basis.IDENTITY, KC + Vector3(0, kh * 0.5, -4.5)))
	var KT := Transform3D(Basis.IDENTITY, KC)
	var cs := _big_courses(kh)
	for r in cs.size():
		var y: float = cs[r][0]
		var ch: float = cs[r][1]
		var x := -kw
		while x < kw - 0.05:
			var w := minf(rng.randf_range(1.0, 1.5), kw - x)
			var cx := x + w * 0.5
			x += w
			var c := _stone_col(0.1, KC + Vector3(cx, y, 0))
			_bb(KT, Vector3(cx, y, 0.2), Vector3(w - 0.07, ch - 0.07, 0.45), _stone(c.darkened(0.18), c), Vector3.ZERO, 0.05, 0.02, true, 1)
	for xm in range(-5, 6, 2):
		_bb(KT, Vector3(float(xm), kh + 0.6, 0.15), Vector3(1.0, 0.95, 0.6), _stone(_stone_col(0.08), _stone_col(-0.06)), Vector3.ZERO, 0.06, 0.02)
	for wx in [-3.6, 0.0, 3.6]:
		for wy in [7.5, 12.5]:
			var lit: bool = not (wx > 1.0 and wy < 10.0)
			_add(parent, rbox_mesh(Vector3(0.9, 1.6, 0.1), 0.04), _m(parent, Color("#2A1E48"), Color("#4C3A8E"), 0, 60, 0.6, COLD, 1.3) if lit else _m(parent, Color("#141218")),
				Transform3D(Basis.IDENTITY, KC + Vector3(wx, wy, 0.45)), false)
	for sx in [-1.0, 1.0]:
		_bartizan(parent, KC + Vector3(sx * (kw + 0.3), 0, 0.1), kh - 3.8, kh + 0.5, 1.0)
	# the tallest tower, the searchlight under its roof
	var TA := C + Vector3(-7.5, 0, -6.0)
	var th := 27.0
	_add(parent, _cylm(2.0, 2.1, th, 20), core, Transform3D(Basis.IDENTITY, TA + Vector3(0, th * 0.5, 0)))
	_drum_blocks(Transform3D(Basis.IDENTITY, TA), 2.1, 6.0, th, atan2(cam_dir.z, cam_dir.x), 1.8, 1.0, 1.4)
	_crown(parent, TA, 2.1, th, Color("#4A3A78"), 6.0)
	out["search"] = TA + Vector3(0.4, th - 1.4, 2.35)
	var mesh := _stone_st.commit()
	_stone_st = keep_st
	var sm := ShaderMaterial.new()
	sm.shader = STONE_SH
	_stage(sm, true)
	sm.set_shader_parameter("stage_dark", 0.0)
	sm.set_shader_parameter("stage_r", Vector2(1e5, 2e5))
	sm.set_shader_parameter("torch_pts", PackedVector4Array([Vector4(0, -900, 0, 0.01), Vector4(0, -900, 0, 0.01)]))
	sm.set_shader_parameter("sky_hi", T.sky.zenith)
	sm.set_shader_parameter("sky_lo", T.sky.horizon)
	_add(parent, mesh, sm, Transform3D.IDENTITY)
	_xpines(parent, C)
	_xhills(parent)
	return out

## one face of the outer curtain wall in big blocks (the front one leaves the gate open)
func _xwall(T0: Transform3D, L: float, WH: float, gate: bool) -> void:
	var cs := _big_courses(WH)
	for r in cs.size():
		var y: float = cs[r][0]
		var ch: float = cs[r][1]
		var x := -L * 0.5 - (rng.randf() * 0.6 if r % 2 else 0.0)
		while x < L * 0.5 - 0.05:
			var w := rng.randf_range(1.0, 1.6)
			var x1 := minf(x + w, L * 0.5)
			var x0 := maxf(x, -L * 0.5)
			x += w
			if x1 - x0 < 0.3:
				continue
			var cx := (x0 + x1) * 0.5
			if gate and absf(cx) < 2.6 + (x1 - x0) * 0.5 and y - ch * 0.5 < 5.6:
				continue
			var c := _stone_col(0.06, T0 * Vector3(cx, y, 0))
			var lo := c.darkened(0.16)
			if y < 1.2:
				lo = c.lerp(Color("#3E5A2C"), 0.5)
			_bb(T0, Vector3(cx, y, -0.2), Vector3(x1 - x0 - 0.07, ch - 0.07, 0.5), _stone(lo, c), Vector3(0, 0, rng.randf_range(-0.01, 0.01)), 0.05, 0.02, true, 1)

## the outer gate: twin half-round towers, an arch, the drawbridge up on its chains, the
## dark gateway
func _xgate(parent: Node3D, G: Vector3) -> void:
	var T0 := Transform3D(Basis.IDENTITY, G)
	for sx in [-1.0, 1.0]:
		var at := G + Vector3(sx * 3.6, 0, 0.6)
		_add(parent, _cylm(1.9, 2.0, 10.0, 18), _m(parent, Color("#3E3A38"), Color("#56504A"), 13.0, 23.0, 0.95), Transform3D(Basis.IDENTITY, at + Vector3(0, 5.0, 0)))
		_drum_blocks(Transform3D(Basis.IDENTITY, at), 2.0, 0.0, 10.0, PI * 0.5, 1.5, 0.9, 1.2)
		_crown(parent, at, 2.0, 10.0, SLATE, 4.2)
	# the gate block between them, with the arch
	var gs = _stone(Color("#7E7668"), Color("#A49A88"))
	for r in 12:
		var y := 0.35 + r * 0.7
		var x := -1.9
		while x < 1.9:
			var w := minf(rng.randf_range(0.7, 1.1), 1.9 - x)
			var cx := x + w * 0.5
			x += w
			var xn := clampf(0.0, cx - w * 0.5, cx + w * 0.5)
			if absf(xn) < 2.0 and y - 0.35 < 3.0 + sqrt(maxf(4.0 - xn * xn, 0.0)):
				continue
			_bb(T0, Vector3(cx, y, 0.35), Vector3(w - 0.06, 0.64, 0.5), gs, Vector3.ZERO, 0.05, 0.02, true, 1)
	for i in 11:
		var a := PI * (i + 0.5) / 11.0
		_bb(T0, Vector3(cos(a) * 1.85, 3.0 + sin(a) * 1.85, 0.4), Vector3(0.42, 0.6, 0.55), gs, Vector3(0, 0, a - PI * 0.5), 0.05, 0.015)
	_add(parent, rbox_mesh(Vector3(3.2, 4.8, 0.3), 0.02), _m(parent, Color("#0E0C12")), T0 * Transform3D(Basis.IDENTITY, Vector3(0, 2.4, -0.2)), false)
	# the drawbridge, raised: oak planks in iron bands, standing in front of the arch
	var oak := _m(parent, Color("#3A2616"), Color("#5A3E26"), 12.0, 17.0, 0.85)
	var iron := _m(parent, Color("#24242A"), Color("#3E3E46"), 12.0, 17.0, 0.4)
	var DB := T0 * Transform3D(Basis(Vector3(1, 0, 0), -0.06), Vector3(0, 0.0, 0.95))
	for k in 8:
		_add(parent, rbox_mesh(Vector3(0.44, 4.6, 0.22), 0.03), oak, DB * Transform3D(Basis.IDENTITY, Vector3(-1.54 + k * 0.44, 2.3, 0)))
	for yy in [0.6, 2.2, 3.8]:
		_add(parent, rbox_mesh(Vector3(3.6, 0.14, 0.06), 0.02), iron, DB * Transform3D(Basis.IDENTITY, Vector3(0, yy, 0.13)))
	for sx in [-1.0, 1.0]:
		var a := DB * Vector3(sx * 1.6, 4.4, 0.12)
		var b := T0 * Vector3(sx * 2.3, 7.4, 0.6)
		var d := b - a
		var mid := (a + b) * 0.5
		var cm := _cylm(0.06, 0.06, d.length(), 6)
		var up := d.normalized()
		var side := up.cross(Vector3(0, 0, 1)).normalized()
		_add(parent, cm, iron, Transform3D(Basis(side, up, side.cross(up)), mid), false)

## pines over the hill and the plain: one tree mesh, many instances
func _xpines(parent: Node3D, C: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := [[0.0, 1.0], [1.4, 0.82], [2.6, 0.62], [3.6, 0.42]]
	for tr in tiers:
		var y0: float = tr[0]
		var r: float = tr[1]
		var prof := [Vector2(0.06, y0 + 0.6), Vector2(r * 1.6, y0 + 0.5), Vector2(r * 1.5, y0 + 0.35), Vector2(0.0, y0 + 2.4)]
		var arr := _lathe(prof, 9, 0.12).surface_get_arrays(0)
		var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in V.size():
			st.set_normal(N[i])
			st.add_vertex(V[i])
	var tree := st.commit()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tree
	var pts := []
	var r2 := RandomNumberGenerator.new()
	r2.seed = 2207
	for i in 260:
		var a := r2.randf() * TAU
		var d := r2.randf_range(27.0, 120.0)
		var front := absf(wrapf(a - PI * 0.5 - 0.18, -PI, PI)) < 0.45
		if front and d < 96.0:
			continue
		var x := cos(a) * d
		var z := sin(a) * d
		pts.append(Vector3(x, _hill_y(d), z))
	mm.instance_count = pts.size()
	for i in pts.size():
		var s := r2.randf_range(1.0, 1.6)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r2.randf() * TAU).scaled(Vector3(s, s * r2.randf_range(0.9, 1.25), s)), pts[i] - Vector3(0, 0.3, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _m(parent, Color("#0E2220"), Color("#244A3A"), 0.0, 22.0, 0.9)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)

## the hill's height at distance d from its top (matches the hill's profile)
func _hill_y(d: float) -> float:
	var prof := [Vector2(0.0, 13.0), Vector2(25.5, 13.0), Vector2(31, 12.5), Vector2(44, 9.4), Vector2(62, 4.6), Vector2(95, 1.0), Vector2(150, 0.0)]
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		if d <= b.x:
			return lerpf(a.y, b.y, (d - a.x) / maxf(0.001, b.x - a.x))
	return 0.0

## a ring of dark hills on the horizon, so the plain never meets the sky in a hard line
func _xhills(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72
	var fn := FastNoiseLite.new()
	fn.seed = 31
	fn.frequency = 0.9
	for j in n:
		var a0 := TAU * j / n
		var a1 := TAU * (j + 1) / n
		var h0 := 16.0 + 14.0 * fn.get_noise_1d(float(j) / n * 6.0)
		var h1 := 16.0 + 14.0 * fn.get_noise_1d(float(j + 1) / n * 6.0)
		var ri := 230.0
		var rp := 255.0
		var ro := 290.0
		var p := [Vector3(cos(a0) * ri, -1, sin(a0) * ri), Vector3(cos(a1) * ri, -1, sin(a1) * ri),
			Vector3(cos(a0) * rp, h0, sin(a0) * rp), Vector3(cos(a1) * rp, h1, sin(a1) * rp),
			Vector3(cos(a0) * ro, -1, sin(a0) * ro), Vector3(cos(a1) * ro, -1, sin(a1) * ro)]
		_quad(st, p[0], p[1], p[3], p[2], -Vector3(cos(a0), -0.6, sin(a0)))
		_quad(st, p[2], p[3], p[5], p[4], Vector3(cos(a0), 0.6, sin(a0)))
	_add(parent, st.commit(), _m(parent, Color("#0C1230"), Color("#1A2350"), 0.0, 30.0, 0.95), Transform3D.IDENTITY, false)

# ------------------------------------------------------------------ film props

## The searchlight: a lamp on a bracket throwing a purple beam that sweeps (its own clock, so it
## keeps sweeping across cuts and taps). aim() points it; power fades it.
class Searchlight extends Node3D:
	var pivot: Node3D
	var beam_m: ShaderMaterial
	var spot: SpotLight3D
	var lens_m: StandardMaterial3D
	var base_yaw := 0.0
	var pitch := -0.6
	var amp := 0.55
	var speed := 0.55
	var t := 0.0
	var length := 40.0
	var power := 1.0:
		set(v):
			power = v
			if beam_m:
				beam_m.set_shader_parameter("power", v)
			if spot:
				spot.light_energy = 9.0 * v
				spot.visible = v > 0.01

	func build(col: Color, len_m := 40.0, end_r := 3.4) -> void:
		length = len_m
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color("#2A2A32")
		iron.metallic = 0.6
		iron.roughness = 0.4
		var base := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 0.16
		bc.bottom_radius = 0.22
		bc.height = 0.5
		base.mesh = bc
		base.material_override = iron
		base.position = Vector3(0, -0.25, 0)
		add_child(base)
		pivot = Node3D.new()
		add_child(pivot)
		var drum := MeshInstance3D.new()
		var dc := CylinderMesh.new()
		dc.top_radius = 0.34
		dc.bottom_radius = 0.42
		dc.height = 0.7
		dc.radial_segments = 16
		drum.mesh = dc
		drum.material_override = iron
		drum.rotation = Vector3(PI * 0.5, 0, 0)
		pivot.add_child(drum)
		var lens := MeshInstance3D.new()
		var lc := CylinderMesh.new()
		lc.top_radius = 0.36
		lc.bottom_radius = 0.36
		lc.height = 0.04
		lc.radial_segments = 16
		lens.mesh = lc
		lens_m = StandardMaterial3D.new()
		lens_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lens_m.albedo_color = Color(col.r * 2.4, col.g * 2.4, col.b * 2.4)
		lens.material_override = lens_m
		lens.rotation = Vector3(PI * 0.5, 0, 0)
		lens.position = Vector3(0, 0, -0.37)
		pivot.add_child(lens)
		var P = load("res://cine/cine_props.gd")
		P.halo(pivot, Vector3(0, 0, -0.45), 2.2, col, 1.4, 1.0)
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.3
		cm.bottom_radius = end_r
		cm.height = len_m
		cm.radial_segments = 20
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		beam.mesh = cm
		beam_m = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 col : source_color = vec3(0.7, 0.4, 1.0);
uniform float power = 1.0;
uniform float h = 40.0;
varying float along;
void vertex() {
	along = clamp(0.5 - VERTEX.y / h, 0.0, 1.0);   // 0 at the lamp, 1 at the far end
}
void fragment() {
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float a = pow(face, 1.6) * (1.0 - along) * (1.0 - along) * smoothstep(0.0, 0.04, along);
	ALBEDO = col;
	ALPHA = clamp(a * 0.55 * power, 0.0, 1.0);
}
"""
		beam_m.shader = sh
		beam_m.set_shader_parameter("col", col)
		beam_m.set_shader_parameter("h", len_m)
		beam.material_override = beam_m
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# the cone's narrow end (+Y) at the lamp, the wide end out along the lamp's -Z
		beam.rotation = Vector3(PI * 0.5, 0, 0)
		beam.position = Vector3(0, 0, -len_m * 0.5 - 0.4)
		pivot.add_child(beam)
		spot = SpotLight3D.new()
		spot.light_color = col
		spot.spot_range = len_m * 1.2
		spot.spot_angle = rad_to_deg(atan(end_r / len_m)) * 1.1
		spot.spot_attenuation = 0.6
		spot.shadow_enabled = false
		spot.position = Vector3(0, 0, -0.4)
		pivot.add_child(spot)
		power = 1.0

	## point the middle of the sweep at `target`
	func aim(target: Vector3) -> void:
		var d := target - global_position
		base_yaw = atan2(-d.x, -d.z)
		pitch = atan2(d.y, Vector2(d.x, d.z).length())
		_apply()

	func _process(dt: float) -> void:
		t += dt * speed
		_apply()

	func _apply() -> void:
		if pivot:
			pivot.rotation = Vector3(pitch + 0.06 * sin(t * 1.7), base_yaw + amp * sin(t), 0)

## A wooden crane on the keep roof: a mast with braces, a jib that turns (`yaw`), a rope that
## pays out (`rope_len`) and a hook that swings a little on its own. Things hang from `hook`.
class Crane extends Node3D:
	var jib: Node3D
	var swing: Node3D
	var rope: MeshInstance3D
	var hook: Node3D
	var jib_len := 5.5
	var t := 0.0
	var sway_amt := 0.05
	var yaw := 0.0:
		set(v):
			yaw = v
			if jib:
				jib.rotation.y = v
	var rope_len := 2.0:
		set(v):
			rope_len = v
			_rope()

	func build(mast_h: float, jlen: float, wood: Material, iron: Material) -> void:
		jib_len = jlen
		var bx := func(size: Vector3, pos: Vector3, rot: Vector3, m: Material, par: Node3D) -> MeshInstance3D:
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = size
			mi.mesh = b
			mi.material_override = m
			mi.position = pos
			mi.rotation = rot
			par.add_child(mi)
			return mi
		# a cross foot and the mast, braced
		bx.call(Vector3(2.4, 0.22, 0.3), Vector3(0, 0.11, 0), Vector3.ZERO, wood, self)
		bx.call(Vector3(0.3, 0.22, 2.4), Vector3(0, 0.11, 0), Vector3.ZERO, wood, self)
		bx.call(Vector3(0.34, mast_h, 0.34), Vector3(0, mast_h * 0.5, 0), Vector3.ZERO, wood, self)
		for k in 4:
			var a := k * PI * 0.5
			var piv := Node3D.new()
			piv.rotation.y = a
			add_child(piv)
			bx.call(Vector3(0.14, 1.9, 0.14), Vector3(0.62, 0.85, 0), Vector3(0, 0, 0.62), wood, piv)
		for yy in [0.9, mast_h * 0.5, mast_h - 0.5]:
			bx.call(Vector3(0.42, 0.08, 0.42), Vector3(0, yy, 0), Vector3.ZERO, iron, self)
		jib = Node3D.new()
		jib.position = Vector3(0, mast_h, 0)
		add_child(jib)
		# the jib along +X with a counterweight behind, a tie rope to a king post
		bx.call(Vector3(jlen + 1.6, 0.28, 0.28), Vector3(jlen * 0.5 - 0.8, 0, 0), Vector3.ZERO, wood, jib)
		bx.call(Vector3(0.2, 1.3, 0.2), Vector3(0, 0.65, 0), Vector3.ZERO, wood, jib)
		bx.call(Vector3(0.7, 0.6, 0.6), Vector3(-1.2, -0.1, 0), Vector3.ZERO, iron, jib)
		var tie := Vector3(jlen - 0.2, 0.1, 0) - Vector3(0, 1.25, 0)
		var tm := MeshInstance3D.new()
		var tcm := CylinderMesh.new()
		tcm.top_radius = 0.025
		tcm.bottom_radius = 0.025
		tcm.height = tie.length()
		tm.mesh = tcm
		tm.material_override = iron
		tm.position = Vector3(0, 1.25, 0) + tie * 0.5
		tm.rotation.z = -atan2(tie.x, tie.y) + PI
		jib.add_child(tm)
		# a pulley wheel at the tip
		var wh := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.1
		tor.outer_radius = 0.2
		wh.mesh = tor
		wh.material_override = iron
		wh.position = Vector3(jlen, -0.05, 0)
		wh.rotation = Vector3(PI * 0.5, 0, 0)
		jib.add_child(wh)
		swing = Node3D.new()
		swing.position = Vector3(jlen, -0.15, 0)
		jib.add_child(swing)
		rope = MeshInstance3D.new()
		var rc := CylinderMesh.new()
		rc.top_radius = 0.03
		rc.bottom_radius = 0.03
		rc.height = 1.0
		rc.radial_segments = 6
		rope.mesh = rc
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color("#8A7A5A")
		rm.roughness = 0.9
		rope.material_override = rm
		swing.add_child(rope)
		hook = Node3D.new()
		swing.add_child(hook)
		var hk := MeshInstance3D.new()
		var ht := TorusMesh.new()
		ht.inner_radius = 0.08
		ht.outer_radius = 0.15
		hk.mesh = ht
		hk.material_override = iron
		hk.rotation = Vector3(0, 0, PI * 0.5)
		hook.add_child(hk)
		yaw = 0.0
		rope_len = 2.0

	func _rope() -> void:
		if rope == null:
			return
		rope.scale = Vector3(1, maxf(0.05, rope_len), 1)
		rope.position = Vector3(0, -rope_len * 0.5, 0)
		hook.position = Vector3(0, -rope_len - 0.12, 0)

	func _process(dt: float) -> void:
		t += dt
		if swing:
			swing.rotation = Vector3(sway_amt * sin(t * 1.9), 0, sway_amt * 0.6 * sin(t * 1.3 + 0.7))

## An iron cage with a captured toy's dark silhouette inside, lit from behind by a violet glow.
## `kind` picks the toy shape (a teddy, a tin soldier, a rocking horse, a jack-in-the-box, a robot,
## a duck). Hangs from its top ring (its origin), 1.9 m tall.
class Cage extends Node3D:
	func build(kind: int, iron: Material) -> void:
		var body := Node3D.new()
		body.position = Vector3(0, -2.05, 0)
		add_child(body)
		var r := 0.68
		var h := 1.75
		var ring_c := func(rt: float, rb: float, hh: float, pos: Vector3, seg: int) -> void:
			var mi := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = rt
			c.bottom_radius = rb
			c.height = hh
			c.radial_segments = seg
			c.rings = 1
			mi.mesh = c
			mi.material_override = iron
			mi.position = pos
			body.add_child(mi)
		ring_c.call(r + 0.05, r + 0.08, 0.12, Vector3(0, 0.06, 0), 18)
		ring_c.call(r * 0.2, r + 0.04, 0.32, Vector3(0, h + 0.16, 0), 18)
		for k in 12:
			var a := TAU * k / 12.0
			var bar := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.022
			bc.bottom_radius = 0.022
			bc.height = h
			bc.radial_segments = 5
			bc.rings = 1
			bar.mesh = bc
			bar.material_override = iron
			bar.position = Vector3(cos(a) * r, h * 0.5 + 0.06, sin(a) * r)
			body.add_child(bar)
		for yy in [0.75, 1.5]:
			var hoop := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = r - 0.02
			tm.outer_radius = r + 0.02
			tm.rings = 24
			tm.ring_segments = 4
			hoop.mesh = tm
			hoop.material_override = iron
			hoop.position = Vector3(0, yy, 0)
			body.add_child(hoop)
		var ring := MeshInstance3D.new()
		var rt := TorusMesh.new()
		rt.inner_radius = 0.1
		rt.outer_radius = 0.17
		ring.mesh = rt
		ring.material_override = iron
		ring.rotation = Vector3(PI * 0.5, 0, 0)
		ring.position = Vector3(0, h + 0.45, 0)
		body.add_child(ring)
		# the toy inside: a dark silhouette over a violet glow
		var G = load("res://cine/sets/gloom.gd")
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		G._c(st, 0.2)
		var xf := Transform3D(Basis(Vector3.UP, 0.4 * float(kind % 3) - 0.4).scaled(Vector3.ONE * 1.05), Vector3(0, 0.13, 0))
		match kind % 6:
			0: G.teddy(st, xf)
			1: G.soldier(st, xf)
			2: G.horse(st, xf)
			3: G.jack(st, xf)
			4: G.robot(st, xf)
			_: G.duck(st, xf)
		var toy := MeshInstance3D.new()
		toy.mesh = G.commit(st)
		var tm2 := StandardMaterial3D.new()
		tm2.albedo_color = Color(0.03, 0.025, 0.06)
		tm2.roughness = 0.5
		tm2.rim_enabled = true
		tm2.rim = 0.6
		tm2.rim_tint = 0.2
		toy.material_override = tm2
		toy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(toy)
		var P = load("res://cine/cine_props.gd")
		P.halo(body, Vector3(0, 0.85, 0), 2.0, Color(0.55, 0.3, 1.0), 0.9, 0.0)
