# A pack of weaker minions in one fight, RPG style (Matt, Nov 29: "more of a you
# vs. 3 or 2 kind of thing"). core/battle.gd keeps the pack's health as one pool
# split evenly (TFBattle.pack_of); this stages it: the extra figures stand in a
# loose wedge behind the front one, cheer it on when it attacks, and when the
# front one's share runs out it topples and the next steps up to take its place
# as battle.gd's F.foe. Small health bars under the foe's name show each member.
class_name MinionPack
extends RefCounted

const BEHIND := [Vector2(1.05, -1.15), Vector2(1.25, 0.95)]   # (x back, z) per rank behind the front
const STEP_UP := 0.45   # seconds to walk into the front spot
const FALL_TIME := 0.8  # seconds for a fallen member to tumble away

var b                    # the battle scene (scenes/battle/battle.gd)
var id := ""
var n := 1
var members: Array = []  # MinionFighter, front to back; members[i] is pack member i
var front := 0           # index of the member battle.gd fights as F.foe
var front_x := 0.0
var _hype: Array = []
var _falling := {}       # MinionFighter -> seconds since it fell
var _bars: Array = []    # [{fill, frame}] per member

func _init(battle, foe_id: String, size: int) -> void:
	b = battle
	id = foe_id
	n = size
	var lead: MinionFighter = b.F.foe
	front_x = lead.base_x
	members = [lead]
	var toys: Dictionary = b._kept.get("toys", {})
	for k in range(1, n):
		var key := "%s#%d" % [id, k]
		var f: MinionFighter = toys.get(key)
		if is_instance_valid(f):
			f.reparent(b, false)
			f.reset()
		else:
			f = MinionFighter.new()
			b.add_child(f)
			f.setup_minion(id)
			toys[key] = f
		if lead.has_meta("base_scale"):
			f.set_meta("base_scale", lead.get_meta("base_scale"))
		elif f.has_meta("base_scale"):
			f.remove_meta("base_scale")
		var spot: Vector2 = BEHIND[(k - 1) % BEHIND.size()]
		f.facing = -1.0
		f.base_x = front_x + spot.x * float((k + 1) / 2)
		f.home_z = spot.y
		f.visible = true
		if f.blob == null and lead.blob != null:
			f.add_blob((lead.blob.mesh as PlaneMesh).size.x * 0.5, (lead.blob.material_override as StandardMaterial3D).albedo_texture)
		members.append(f)
	b._kept["toys"] = toys
	_hype.resize(n)
	_hype.fill(0.0)
	_make_bars()

# ------------------------------------------------------------------ frame

## Poses the members battle.gd doesn't (the ones behind, and any falling).
func pose(dt: float) -> void:
	for i in members.size():
		var f: MinionFighter = members[i]
		if not is_instance_valid(f) or f == b.F.foe:
			continue
		if _falling.has(f):
			_fall_pose(f, dt)
			continue
		if not f.visible:
			continue
		_hype[i] = move_toward(_hype[i], 0.0, dt * 1.6)
		var h: float = _hype[i]
		var bounce := absf(sin(b.t * 9.0 + i)) * h
		f.offset = Vector3(0, bounce * 0.35, 0)
		f.jaw = 0.08 + h * 0.5
		f.arm_f = -0.2 + h * 1.4
		f.arm_b = 0.25 + h * 1.2
		f.head = h * 0.25
		f.lean = 0.0
		f.squash = -bounce * 0.06
		f.tilt = 0.0
		f.pose(dt)
		if f.has_meta("base_scale"):
			f.scale *= float(f.get_meta("base_scale"))

func _fall_pose(f: MinionFighter, dt: float) -> void:
	# knocked back off the front spot, topples, then shrinks away in its own dust
	var u: float = _falling[f] + dt
	_falling[f] = u
	var k := clampf(u / FALL_TIME, 0.0, 1.0)
	f.tilt = ease(minf(k * 1.6, 1.0), 2.2) * 1.42 * (1.0 if f.facing < 0 else -1.0)
	f.offset = Vector3(0.9 * ease(k, 0.4), sin(minf(k * 1.6, 1.0) * PI) * 0.35, -0.35 * k)
	f.jaw = 0.5
	f.pose(dt)
	var shrink := 1.0 - smoothstep(0.55, 1.0, k)
	f.scale *= maxf(shrink, 0.001)
	if k >= 1.0:
		_falling.erase(f)
		f.visible = false
		if f.blob:
			f.blob.visible = false
		b.fx.dust(Vector3(f.global_position.x, 0.02, f.global_position.z), 18)

# ------------------------------------------------------------------ events

## The ones behind cheer the front one on as it attacks.
func hype() -> void:
	for i in members.size():
		if i > front and is_instance_valid(members[i]) and members[i].visible:
			_hype[i] = 1.0

## A `pack_ko` event: the front member (and any more a big hit carried into)
## topples; while some stand, the next walks up and becomes F.foe. When none
## are left the last one is left for battle.gd's own KO.
func fall(e: Dictionary) -> void:
	var alive := int(e.get("alive", 0))
	var fell := int(e.get("fell", 1))
	var last_falls := alive == 0
	for j in fell:
		if last_falls and j == fell - 1:
			break   # battle.gd's _ko topples the very last one
		var f: MinionFighter = members[front]
		b.F["foe"] = members[front + 1]
		_falling[f] = 0.0
		f.fig.hit()
		b.fx.dust(Vector3(f.global_position.x, 0.02, f.global_position.z), 26)
		b.fx.stars(f.global_position + Vector3(0, 0.9, 0), 14)
		Sound.sfx("fall")
		b.word("DOWN!", f.global_position + Vector3(0, 1.6, 0), Color("#FFE36A"), 0.8)
		front += 1
		_dim_bar(front - 1)
	if last_falls:
		return
	# the next one steps up into the front spot
	var nf: MinionFighter = b.F.foe
	b.D.foe.recoil = 0.0
	b.D.foe.dizzy = 0.0
	b.D.foe.guard = 0.0
	nf.facing = -1.0
	var tw: Tween = b.create_tween().set_parallel(true)
	tw.tween_property(nf, "base_x", front_x, STEP_UP).set_delay(0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(nf, "home_z", 0.0, STEP_UP).set_delay(0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await b.wait(0.3)
	nf.fig.cheer()
	await b.wait(STEP_UP + 0.15)

## The foe bar shows the front member's share; the small bars show everyone.
func set_hp(s: Dictionary, instant := false) -> void:
	var p: Dictionary = TFBattle.pack_of(s)
	var hps: Array = p.hps
	var i := clampi(front, 0, hps.size() - 1)
	b.hud.set_hp("foe", float(hps[i]), float(p.per), instant)
	for k in _bars.size():
		var fill: Panel = _bars[k].fill
		var w := 132.0 * clampf(float(hps[k]) / maxf(1.0, float(p.per)), 0.0, 1.0)
		if instant:
			fill.size.x = w
		else:
			b.create_tween().tween_property(fill, "size:x", w, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if float(hps[k]) <= 0.0:
			_dim_bar(k)

## Hand the extra members to the battle's holder so they outlive this scene.
func release(hold: Node3D) -> void:
	for f in members:
		if is_instance_valid(f) and f.get_parent() == b and f != b.F.get("foe"):
			f.reparent(hold, false)

# ------------------------------------------------------------------ bars

func _make_bars() -> void:
	var host: Control = b.hud.right_root
	var x0 := 1920.0 - 40.0 - 20.0
	for k in n:
		var x := x0 - float(n - k) * 150.0
		var frame := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.06, 0.12, 0.85)
		sb.border_color = Glass.GOLD
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(9)
		frame.add_theme_stylebox_override("panel", sb)
		frame.position = Vector2(x, 236)
		frame.size = Vector2(140, 26)
		host.add_child(frame)
		var fill := Panel.new()
		var fs := StyleBoxFlat.new()
		fs.bg_color = Color(0.36, 0.9, 0.4)
		fs.set_corner_radius_all(6)
		fill.add_theme_stylebox_override("panel", fs)
		fill.position = Vector2(x + 4, 240)
		fill.size = Vector2(132, 18)
		host.add_child(fill)
		_bars.append({"frame": frame, "fill": fill})

func _dim_bar(k: int) -> void:
	if k < 0 or k >= _bars.size():
		return
	(_bars[k].frame as Panel).modulate = Color(1, 1, 1, 0.35)
	(_bars[k].fill as Panel).size.x = 0.0
