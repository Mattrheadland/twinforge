class_name TFUtil
extends RefCounted
## Small helpers that reproduce JavaScript semantics the battle rules rely on.
## Port support for src/logic/*.js (see core/battle.gd). Static functions only.

const M32 := 0xFFFFFFFF


## JS Math.round: halves round up toward +infinity (Math.round(-2.5) == -2).
## Returns an int for finite input (so hp / damage stay whole numbers), else the input.
static func jround(x: Variant) -> Variant:
	var f := float(x)
	if is_nan(f) or is_inf(f):
		return f
	var r := floorf(f)
	if f - r >= 0.5:
		r += 1.0
	return int(r)


## JS truthiness: null, false, 0, NaN and "" are falsy; objects and arrays are truthy.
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


## JS `a || b`.
static func jor(a: Variant, b: Variant) -> Variant:
	return a if truthy(a) else b


## JS `a ?? b` (null stands in for undefined too).
static func nn(a: Variant, b: Variant) -> Variant:
	return b if a == null else a


static func is_num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


## JS Number.isFinite(v): a number, not NaN or infinite.
static func is_finite_num(v: Variant) -> bool:
	if typeof(v) == TYPE_INT:
		return true
	if typeof(v) == TYPE_FLOAT:
		return not is_nan(v) and not is_inf(v)
	return false


## JS Number.isInteger(v).
static func is_integer_num(v: Variant) -> bool:
	if typeof(v) == TYPE_INT:
		return true
	return is_finite_num(v) and floor(v) == v


## JS unary plus (+v) for the values a save can hold.
static func to_num(v: Variant) -> float:
	match typeof(v):
		TYPE_NIL:
			return 0.0
		TYPE_BOOL:
			return 1.0 if v else 0.0
		TYPE_INT, TYPE_FLOAT:
			return float(v)
		TYPE_STRING, TYPE_STRING_NAME:
			var t := String(v).strip_edges()
			if t == "":
				return 0.0
			if t == "Infinity" or t == "+Infinity":
				return INF
			if t == "-Infinity":
				return -INF
			if t.is_valid_float() or t.is_valid_int():
				return t.to_float()
			return NAN
	return NAN


## JS `v | 0` (ToInt32).
static func to_i32(v: Variant) -> int:
	var f := to_num(v)
	if is_nan(f) or is_inf(f):
		return 0
	var i := int(f) if absf(f) < 9.0e18 else 0
	i = i & M32
	return i - 0x100000000 if i >= 0x80000000 else i


## JS `v >>> 0` (ToUint32).
static func to_u32(v: Variant) -> int:
	if typeof(v) == TYPE_INT:
		return v & M32
	var f := to_num(v)
	if is_nan(f) or is_inf(f):
		return 0
	var t := f
	if t >= 0.0:
		t = floor(t)
	else:
		t = ceil(t)
	if absf(t) >= 9.0e18:
		t = fmod(t, 4294967296.0)
	return int(t) & M32


## JS Math.imul on uint32-domain inputs; result in the uint32 domain (same bits).
static func imul32(a: int, b: int) -> int:
	a &= M32
	b &= M32
	var lo := (a * (b & 0xFFFF)) & M32
	var hi := ((a * (b >> 16)) & 0xFFFF) << 16
	return (lo + hi) & M32


## Deep copy (stands in for JSON.parse(JSON.stringify(x))).
static func clone(v: Variant) -> Variant:
	if v is Dictionary or v is Array:
		return v.duplicate(true)
	return v


## Shallow merge: a copy of `a` with the keys of `b` written over it ({...a, ...b}).
static func merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for k in b:
		out[k] = b[k]
	return out


## Dictionary or empty dictionary (JS `x || {}` for objects).
static func dict_or_empty(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


## Strict equality that never errors on mixed types (JS ===; ints and floats compare as numbers).
static func eq(a: Variant, b: Variant) -> bool:
	if is_num(a) and is_num(b):
		return float(a) == float(b)
	if (a is String or a is StringName) and (b is String or b is StringName):
		return String(a) == String(b)
	if typeof(a) != typeof(b):
		return false
	return a == b
