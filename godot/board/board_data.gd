## The party board as a graph of spaces. Pure data + layout, no nodes, so tests can
## check it. board_world.gd turns it into the 3D diorama; board_logic.gd moves on it.
##
## Each world is a few path segments. A segment is a curve (control points, local to
## the world's origin) with a string of space codes spread evenly along it:
##   S start   f wild-creature fight   s star   l lucky (roll again)
##   $ star shop   g minigame   e world event (changes the board)   M mid boss gate   B boss gate
## A segment can fork into two branches that join again (a loop on the map). A branch
## can be locked behind a flag that an event or the shop's key opens.
class_name BoardData
extends RefCounted

## How much bigger the islands are laid out than they were first drawn (Dec 2026: "the
## game board seems a bit small"). Every hand-placed spot (path points, landmarks, props)
## is written in the old units and spread out by this on the ground (x and z only); heights
## and the size of things stay the same, so islands are wider, paths longer and there is
## room for more spaces, with the same art at the same size.
const LAYOUT := 1.3
const WORLD_GAP := 34.0 * LAYOUT

## A hand-placed spot: world origin plus an offset in the old units, spread by LAYOUT.
static func at(o: Vector3, x: float, y: float, z: float) -> Vector3:
	return o + Vector3(x * LAYOUT, y, z * LAYOUT)

## Per world: origin, segments in order. `from` = segment whose last space forks here
## (default: the previous segment), `join` = segment this branch runs into.
## `lock` = flag that must be set for the branch to be open.
## `event` = what the world's e space does (board_logic.gd).
const WORLD_DEFS := [
	{ # Bedroom: a train track loop over the rug and a block-tower climb
		"id": "bedroom", "event": "train", "origin": Vector3(0, 0, 0),
		"segs": [
			{"id": "a", "codes": "Slfs", "was": "Sfs", "pts": [Vector3(-12, 0, 3), Vector3(-9, 0, 5.5), Vector3(-5.5, 0, 4.5)]},
			{"id": "up", "codes": "egsf", "was": "egf", "from": "a", "join": "b",
				"pts": [Vector3(-3.5, 0.3, 1.5), Vector3(-2, 1.2, -2.5), Vector3(1.5, 1.6, -4.2), Vector3(4.5, 0.8, -1.5)]},
			{"id": "low", "codes": "$lsf", "was": "$lf", "from": "a", "join": "b",
				"pts": [Vector3(-3, 0, 6.5), Vector3(0, 0, 8), Vector3(3.5, 0, 7)]},
			{"id": "b", "codes": "MlfsfsB", "was": "MlfsB", "pts": [Vector3(6.5, 0, 3.5), Vector3(9, 0, 6), Vector3(12, 0.4, 4), Vector3(12.5, 1.6, 0), Vector3(10, 2.6, -2.5)]},
		]},
	{ # Castle: a spiral ramp that loops round the keep, opened by the drawbridge lever
		"id": "castle", "event": "drawbridge", "origin": Vector3(WORLD_GAP, 0, 0),
		"segs": [
			{"id": "a", "codes": "fles", "was": "fes", "pts": [Vector3(-12, 0, 2), Vector3(-9, 0, 5.5), Vector3(-5, 0, 5)]},
			{"id": "keep", "codes": "sgsls", "was": "sgss", "from": "a", "join": "b", "lock": "drawbridge",
				"pts": [Vector3(-3, 0.4, 2), Vector3(-1.5, 1.4, -2.5), Vector3(2.5, 2.4, -3.5), Vector3(4, 3.2, 0.5), Vector3(1, 3.6, 2.5)]},
			{"id": "road", "codes": "flsf", "was": "flf", "from": "a", "join": "b",
				"pts": [Vector3(-2.5, 0, 7), Vector3(1.5, 0, 8.5), Vector3(5, 0, 7)]},
			{"id": "b", "codes": "$flsB", "was": "$fB", "pts": [Vector3(7, 0, 4), Vector3(10, 0, 2.5), Vector3(11, 0.8, -1.5)]},
		]},
	{ # Fishing Pier: a boardwalk loop over the water and a locked boathouse shortcut
		"id": "fishing-pier", "event": "wave", "origin": Vector3(WORLD_GAP * 2, 0, 0),
		"segs": [
			{"id": "a", "codes": "fls$", "was": "fs$", "pts": [Vector3(-12, 0, 2), Vector3(-9, 0, 5.5), Vector3(-5.5, 0, 5)]},
			{"id": "boards", "codes": "eflsg", "was": "eflg", "from": "a", "join": "b",
				"pts": [Vector3(-3.5, -0.4, 7.5), Vector3(0, -0.45, 10), Vector3(4, -0.45, 9.5), Vector3(6, -0.35, 6.5)]},
			{"id": "boathouse", "codes": "sls", "was": "ss", "from": "a", "join": "b", "lock": "key",
				"pts": [Vector3(-3, 0, 2), Vector3(0.5, 0.2, 0.5), Vector3(4, 0, 2.5)]},
			{"id": "b", "codes": "MfslB", "was": "MfsB", "pts": [Vector3(8, 0, 4), Vector3(10.5, 0, 6), Vector3(12.5, 0.6, 3), Vector3(11.5, 1.6, -1)]},
		]},
	{ # Bog Shack: lily pads rise out of the pond when the frog croaks
		"id": "bog-shack", "event": "lilies", "origin": Vector3(WORLD_GAP * 3, 0, 0),
		"segs": [
			{"id": "a", "codes": "fsles", "was": "fles", "pts": [Vector3(-12, 0, 2), Vector3(-9.5, 0, 5.5), Vector3(-6, 0, 6), Vector3(-3.5, 0, 4)]},
			{"id": "pads", "codes": "sgls", "was": "sgs", "from": "a", "join": "b", "lock": "lilies",
				"pts": [Vector3(-1.5, -0.7, 2), Vector3(1.5, -0.7, 0.5), Vector3(4.5, -0.7, 2)]},
			{"id": "shore", "codes": "fs$lf", "was": "f$lf", "from": "a", "join": "b",
				"pts": [Vector3(-2, 0, 7), Vector3(1, 0, 8.5), Vector3(4.5, 0, 8), Vector3(6.5, 0, 6)]},
			{"id": "b", "codes": "slfB", "was": "sfB", "pts": [Vector3(8, 0, 3), Vector3(10.5, 0.6, 1), Vector3(11, 1.6, -2)]},
		]},
	{ # Haunted Forest: a firefly path that loops round the great glowing tree, then the mountain
		"id": "haunted-forest", "event": "fireflies", "origin": Vector3(WORLD_GAP * 4, 0, 0),
		"segs": [
			{"id": "a", "codes": "fslf", "was": "fsf", "pts": [Vector3(-12, 0, 2), Vector3(-9, 0, 5.5), Vector3(-5.5, 0, 5)]},
			{"id": "ring", "codes": "egsfl", "was": "egsl", "from": "a", "join": "b",
				"pts": [Vector3(-3.5, 0.2, 2), Vector3(-2.5, 0.8, -2.5), Vector3(1.5, 1.2, -4), Vector3(4.5, 0.6, -1)]},
			{"id": "glade", "codes": "fs$f", "was": "f$f", "from": "a", "join": "b",
				"pts": [Vector3(-2.5, 0, 7), Vector3(1, 0, 8.5), Vector3(4.5, 0, 6.5)]},
			{"id": "b", "codes": "MsflfsB", "was": "MsfsB", "pts": [Vector3(7, 0, 3), Vector3(10, 0, 5), Vector3(13, 0.8, 3), Vector3(13.5, 2.4, -0.5), Vector3(11, 4.2, -3.5)]},
		]},
]

## Build the board for a hero. Returns {spaces: Array[Dictionary], segs: Array[Dictionary]}.
## A space: {id, world, seg, type, pos: Vector3, next: Array[int], lock: String,
##           foe, giant, final, label}
static func build(hero: String) -> Dictionary:
	var spaces: Array = []
	var segs: Array = []
	var prev_world_last := -1
	for wi in WORLD_DEFS.size():
		var wd: Dictionary = WORLD_DEFS[wi]
		var world: Dictionary = Roster.WORLDS[wi]
		var origin: Vector3 = wd.origin
		var seg_spaces := {} # seg id -> Array of space ids
		var minion_i := 0
		for sd in wd.segs:
			var curve := _curve(sd.pts, origin)
			var ids: Array = []
			var codes: String = sd.codes
			var n := codes.length()
			var length := curve.get_baked_length()
			for k in n:
				var t := 0.5 if n == 1 else float(k) / float(n - 1)
				var sp := {
					"id": spaces.size(), "world": wi, "seg": "%d:%s" % [wi, sd.id],
					"type": "", "pos": curve.sample_baked(t * length, true), "next": [], "lock": "",
					"foe": "", "giant": false, "final": false, "event": wd.event,
				}
				var code := codes[k]
				if code == "S" and wi > 0:
					code = "s"
				_fill_type(sp, code, world, hero, minion_i, wi == WORLD_DEFS.size() - 1)
				if code == "f":
					minion_i += 1
				ids.append(sp.id)
				spaces.append(sp)
			for k in ids.size() - 1:
				spaces[ids[k]].next.append(ids[k + 1])
			if sd.get("lock", "") != "":
				spaces[ids[0]].lock = sd.lock
			seg_spaces[sd.id] = ids
			segs.append({"id": "%d:%s" % [wi, sd.id], "world": wi, "ids": ids, "curve": curve,
				"lock": sd.get("lock", ""), "from": sd.get("from", ""), "join": sd.get("join", "")})
		var mains: Array = []
		for sd in wd.segs:
			if not sd.has("from"):
				mains.append(sd.id)
		if prev_world_last >= 0:
			spaces[prev_world_last].next.append(seg_spaces[mains[0]][0])
		for mi in mains.size() - 1:
			var m: String = mains[mi]
			var forks := false
			for sd in wd.segs:
				if sd.get("from", "") == m:
					forks = true
					spaces[seg_spaces[m][-1]].next.append(seg_spaces[sd.id][0])
					spaces[seg_spaces[sd.id][-1]].next.append(seg_spaces[sd.join][0])
			if not forks:
				spaces[seg_spaces[m][-1]].next.append(seg_spaces[mains[mi + 1]][0])
		prev_world_last = seg_spaces[mains[-1]][-1]
	return {"spaces": spaces, "segs": segs}

## How much room the last world's boss needs, from the shared size table (ui/look.gd
## SIZE). 1.0 is the size the night forest was laid out for (Czernobog at 1.75, about
## 4.2 tall on the board); a bigger boss stands further back and keeps trees further off.
const BOSS_ROOM_SIZE := 1.75

static func final_boss_room() -> float:
	# loaded by path, not by class name, so the bake tool (no autoloads at compile time) can use it
	var look = load("res://ui/look.gd")
	if look == null:
		push_warning("final_boss_room: ui/look.gd did not load, using the laid-out size")
	var sizes: Dictionary = look.SIZE if look else {}
	var boss := str(Roster.WORLDS[Roster.WORLDS.size() - 1].boss)
	return maxf(1.0, float(sizes.get(boss, 1.0)) / BOSS_ROOM_SIZE)

## For saves made on the smaller board: old space id -> the same space's id now. Each path
## kept its old spaces in order ("was") with new ones slotted in between.
static func old_ids() -> Array:
	var out: Array = []
	var base := 0
	for wd in WORLD_DEFS:
		for sd in wd.segs:
			var codes: String = sd.codes
			var was: String = sd.get("was", codes)
			var j := 0
			for k in was.length():
				while j < codes.length() - 1 and codes[j] != was[k]:
					j += 1
				out.append(base + j)
				j += 1
			base += codes.length()
	return out

static func _spread(p: Vector3, origin: Vector3) -> Vector3:
	return at(origin, p.x, p.y, p.z)

static func _curve(pts: Array, origin: Vector3) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.1
	for i in pts.size():
		var p: Vector3 = _spread(pts[i], origin)
		var prv: Vector3 = _spread(pts[maxi(i - 1, 0)], origin)
		var nxt: Vector3 = _spread(pts[mini(i + 1, pts.size() - 1)], origin)
		var tan := (nxt - prv) * 0.22
		c.add_point(p, -tan, tan)
	return c

static func _fill_type(sp: Dictionary, code: String, world: Dictionary, hero: String, minion_i: int, final_world: bool) -> void:
	match code:
		"S": sp.type = "start"
		"f":
			sp.type = "fight"
			sp.foe = world.minions[minion_i % world.minions.size()]
		"s": sp.type = "star"
		"l": sp.type = "lucky"
		"$": sp.type = "shop"
		"g": sp.type = "minigame"
		"e": sp.type = "event"
		"M":
			sp.type = "boss"
			sp.foe = _mid_foe(world, hero)
		"B":
			sp.type = "boss"
			sp.foe = world.boss
			sp.final = final_world
			sp.giant = final_world
			if sp.foe == hero:
				if final_world:
					sp.foe = "tree"   # (Czernobog isn't a toy you can play; kept for safety)
				else:
					# you ARE this world's boss: its Shadow Twin can't be you, so another toy's
					# Shadow Twin from the Gloom Forge takes the gate (never a giant little toy)
					sp.foe = _standin(world, hero, [_mid_foe(world, hero)])

## Bosses are villains only (Matt, Dec 1): Czernobog, or the Shadow Twins the Gloom Forge
## makes of the toys. A gate that would be the player's own toy, or a world with no mid
## boss, gets another toy's Shadow Twin, never a giant copy of a little wild toy.
const STANDIN := {
	"bedroom": ["bass", "tree", "arthur"],
	"castle": ["roo", "bass", "tree"],
	"fishing-pier": ["roo", "arthur", "tree"],
	"bog-shack": ["tree", "roo", "bass"],
	"haunted-forest": ["witch", "rockfish", "arthur"],
}

static func _mid_foe(world: Dictionary, hero: String) -> String:
	var mid: String = world.mid
	if mid == "" or mid == hero:
		return _standin(world, hero, [])
	return mid

static func _standin(world: Dictionary, hero: String, avoid: Array) -> String:
	var order: Array = STANDIN.get(world.id, []) + Roster.HEROES.keys()
	for id in order:
		if id != hero and id != "nightwing" and id != world.boss and id != world.mid and not avoid.has(id):
			return id
	return "tree"

## The curve an edge a -> b travels along (for hopping and drawing the path).
## Inside a segment it is that segment's curve; between segments a gentle bezier.
static func edge_points(board: Dictionary, a: int, b: int, steps: int = 12) -> PackedVector3Array:
	var sa: Dictionary = board.spaces[a]
	var sb: Dictionary = board.spaces[b]
	var out := PackedVector3Array()
	if sa.seg == sb.seg:
		for seg in board.segs:
			if seg.id == sa.seg:
				var c: Curve3D = seg.curve
				var ta := c.get_closest_offset(sa.pos)
				var tb := c.get_closest_offset(sb.pos)
				for i in steps + 1:
					out.append(c.sample_baked(lerpf(ta, tb, float(i) / steps), true))
				return out
	var p0: Vector3 = sa.pos
	var p3: Vector3 = sb.pos
	var d := p3 - p0
	var lift := Vector3(0, maxf(0.0, d.length() * 0.06), 0)
	var p1 := p0 + d * 0.33 + lift
	var p2 := p0 + d * 0.66 + lift
	for i in steps + 1:
		var t := float(i) / steps
		var u := 1.0 - t
		out.append(u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3)
	return out
