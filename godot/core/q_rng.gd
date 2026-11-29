class_name TFQRng
extends RefCounted
## Private port of src/logic/rng.js (mulberry32) used by the question system.
## Produces IDENTICAL sequences to the JS Rng for the same seed: all 32-bit JS ops
## (Math.imul, >>>, |0) are emulated on 64-bit ints with masking.
## The question modules only ever call next(); any rng object with next() (or a
## Callable returning [0,1)) works with them, so core/rng.gd can be used instead.

const M32 := 0xFFFFFFFF

var state: int = 0


func _init(seed: Variant = null) -> void:
	if seed == null:
		seed = Time.get_unix_time_from_system() * 1000.0
	state = to_u32(seed)


## JS `x >>> 0` for a number (truncates, wraps mod 2^32).
static func to_u32(v: Variant) -> int:
	var f := float(v)
	if is_nan(f) or is_inf(f):
		return 0
	var i: int
	if absf(f) < 9.0e18:
		i = int(f)  # truncates toward zero
	else:
		i = int(fmod(f, 4294967296.0))
	return posmod(i, 4294967296)


## Math.imul(a, b) on unsigned 32-bit patterns; returns the low 32 bits (unsigned).
static func imul(a: int, b: int) -> int:
	a &= M32
	b &= M32
	var lo := (a * (b & 0xFFFF)) & M32
	var hi := ((a * (b >> 16)) & 0xFFFF) << 16
	return (lo + hi) & M32


func next() -> float:
	state = (state + 0x6d2b79f5) & M32
	var a := state
	var t := imul(a ^ (a >> 15), 1 | a)
	t = ((t + imul(t ^ (t >> 7), 61 | t)) & M32) ^ t
	return float((t ^ (t >> 14)) & M32) / 4294967296.0


func int_range(lo: int, hi: int) -> int:
	return lo + int(floor(next() * (hi - lo + 1)))


func pick(arr: Array) -> Variant:
	if arr.is_empty():
		next()
		return null
	return arr[int(floor(next() * arr.size()))]


func shuffle(arr: Array) -> Array:
	var a := arr.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := int(floor(next() * (i + 1)))
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
	return a


# ---------- helpers the question modules use on ANY rng ----------
# rng may be: an object with next() (TFQRng, core/rng.gd's TFRng...), an object with
# next_float(), or a Callable returning a float in [0,1). int/pick/shuffle are built
# on next() exactly as src/logic/rng.js does, so sequences match the JS game.

static func rnext(rng: Variant) -> float:
	if rng is Callable:
		return float((rng as Callable).call())
	if rng.has_method("next"):
		return float(rng.next())
	if rng.has_method("next_float"):
		return float(rng.next_float())
	push_error("TFQRng: rng has no next()")
	return 0.0


static func rint(rng: Variant, lo: int, hi: int) -> int:
	return lo + int(floor(rnext(rng) * (hi - lo + 1)))


static func rpick(rng: Variant, arr: Array) -> Variant:
	var i := int(floor(rnext(rng) * arr.size()))
	return arr[i] if i < arr.size() else null


static func rshuffle(rng: Variant, arr: Array) -> Array:
	var a := arr.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := int(floor(rnext(rng) * (i + 1)))
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
	return a


## JS Math.round: floor(x + 0.5), returned as int.
static func jround(x: float) -> int:
	return int(floor(x + 0.5))


## JS String(x) for the values the question system uses (ints print without ".0").
static func jstr(v: Variant) -> String:
	if v == null:
		return "null"
	match typeof(v):
		TYPE_FLOAT:
			var f: float = v
			if is_nan(f):
				return "NaN"
			if is_inf(f):
				return "Infinity" if f > 0 else "-Infinity"
			if f == floor(f) and absf(f) < 1e21:
				return str(int(f))
			return str(f)
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_ARRAY:
			var parts := PackedStringArray()
			for x in v:
				parts.append("" if x == null else jstr(x))
			return ",".join(parts)
	return str(v)


## JS truthiness for plain values.
static func truthy(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL:
			return false
		TYPE_BOOL:
			return v
		TYPE_INT:
			return v != 0
		TYPE_FLOAT:
			return v != 0.0 and not is_nan(v)
		TYPE_STRING, TYPE_STRING_NAME:
			return String(v) != ""
	return true


static func is_num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


## Number.isInteger
static func is_int(v: Variant) -> bool:
	if typeof(v) == TYPE_INT:
		return true
	if typeof(v) == TYPE_FLOAT:
		return not is_inf(v) and not is_nan(v) and v == floor(v)
	return false


## JS `v | 0` (ToInt32).
static func to_i32(v: Variant) -> int:
	var f := 0.0
	match typeof(v):
		TYPE_INT, TYPE_FLOAT:
			f = float(v)
		TYPE_BOOL:
			f = 1.0 if v else 0.0
		TYPE_STRING:
			var s := String(v).strip_edges()
			if s == "":
				f = 0.0
			elif s.is_valid_float():
				f = s.to_float()
			else:
				return 0
		_:
			return 0
	var u := to_u32(f)
	return u - 4294967296 if u >= 2147483648 else u
