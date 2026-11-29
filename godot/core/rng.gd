class_name TFRng
extends RefCounted
## Port of src/logic/rng.js: small deterministic RNG (mulberry32).
## Produces IDENTICAL sequences to the JS Rng for the same seed. All JS 32-bit
## integer ops (Math.imul, >>>, ^) are emulated on 64-bit ints with masking.
## State is a plain int so it can be saved.

const M32 := 0xFFFFFFFF

var state: int = 0


func _init(seed: Variant = null) -> void:
	if seed == null:
		seed = floorf(Time.get_unix_time_from_system() * 1000.0)
	state = TFUtil.to_u32(seed)


## One mulberry32 step, pure: returns [new_state, value in [0, 1)].
static func step(st: int) -> Array:
	var a := (st + 0x6d2b79f5) & M32
	var t := TFUtil.imul32(a ^ (a >> 15), 1 | a)
	t = ((t + TFUtil.imul32(t ^ (t >> 7), 61 | t)) & M32) ^ t
	var out := (t ^ (t >> 14)) & M32
	return [a, float(out) / 4294967296.0]


func next() -> float:
	var r := step(state)
	state = r[0]
	return r[1]


## JS rng.int(min, max): an integer in [lo, hi].
func int_between(lo: int, hi: int) -> int:
	return lo + int(floorf(next() * float(hi - lo + 1)))


func pick(arr: Array) -> Variant:
	if arr.is_empty():
		next()
		return null
	return arr[int(floorf(next() * arr.size()))]


func shuffle(arr: Array) -> Array:
	var a := arr.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := int(floorf(next() * float(i + 1)))
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
	return a


## A Callable returning next(), for APIs that take `rnd` (core/modes.gd).
## Keep a reference to this TFRng while the Callable is in use: a Callable does not keep it alive.
func as_callable() -> Callable:
	return next
