## How tall each minion stands next to a toy, on the board and in a fight.
## Matt, Nov 29: minions "50-70%" of a toy's height. The little ones that come
## in threes sit near half a toy; the sturdier ones that come in pairs stand
## taller, with the Squire, a little knight, at the top of the range.
## Minions.build() makes figures of slightly different natural heights, so the
## scale here is worked out from each figure's own measured height.
class_name MinionSize
extends RefCounted

## Share of a toy's height, per minion.
const RATIO := {
	"crab": 0.50,
	"frog": 0.50,
	"minnow": 0.52,
	"sprout": 0.55,
	"imp": 0.58,
	"rexlet": 0.60,
	"squirrel": 0.62,
	"bones": 0.65,
	"squire": 0.70,
}
const DEFAULT := 0.6

## A toy token on the board is this tall (board_game.gd: Figures.hero(id, 1.35)).
const BOARD_TOY := 1.35
## A toy in a fight is about this tall (the fight models are ~1.9 high).
const FIGHT_TOY := 1.9

static var _natural := {}   # id -> measured height of a fresh, unscaled figure

static func ratio(id: String) -> float:
	return float(RATIO.get(id, DEFAULT))

## Uniform scale that makes this figure stand `ratio(id)` of a toy that is
## `toy_h` tall. `fig` is a just-built, unscaled figure of that id.
static func scale_for(id: String, fig: Node3D, toy_h: float) -> float:
	var h: float = _natural.get(id, 0.0)
	if h <= 0.0:
		h = height(fig)
		if h <= 0.0:
			return 1.0
		_natural[id] = h
	return ratio(id) * toy_h / h

## Height of every mesh under n, in n's own space.
static func height(n: Node3D) -> float:
	var acc := [null]
	_box(n, Transform3D.IDENTITY, acc, true)
	if acc[0] == null:
		return 0.0
	var b: AABB = acc[0]
	return b.end.y - maxf(b.position.y, 0.0)

static func _box(n: Node, xf: Transform3D, acc: Array, top: bool) -> void:
	var t := xf
	if n is Node3D and not top:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).visible and (n as MeshInstance3D).mesh != null:
		var a: AABB = t * (n as MeshInstance3D).mesh.get_aabb()
		acc[0] = a if acc[0] == null else (acc[0] as AABB).merge(a)
	for c in n.get_children():
		_box(c, t, acc, false)
