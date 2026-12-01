class_name TFChallenges
extends RefCounted
## Port of src/logic/challenges.js. Learning challenges, deterministic given an rng;
## every challenge is validated before it is shown. Picture-first: the game reads
## ch.say aloud (voice clips are keyed from the exact `say` text, falling back to
## `prompt`; see src/audio/voice-key.js), so every say/prompt/reveal string here is
## kept byte-for-byte identical to the JS.
## rng: any object with next() (TFQRng, TFRng) or a Callable returning [0,1).
## Returned Dictionaries keep the JS camelCase keys (optType, pickStart, oneMore...).

const COUNT_ITEMS := ["block", "star", "ball", "duck"]
const SHAPES := ["circle", "square", "triangle", "star", "heart", "diamond"]
const TOKEN_COLORS := ["red", "blue", "yellow", "green", "purple"]
const NUMBER_WORDS := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
const PLURAL := {"block": "blocks", "star": "stars", "ball": "balls", "duck": "ducks"}

const COUNT_RANGE := {1: [1, 5], 2: [3, 8], 3: [5, 10], 4: [8, 15], 5: [10, 20]}
const FLASH_RANGE := {1: [1, 4], 2: [1, 5], 3: [2, 6], 4: [3, 8], 5: [4, 10]}

const MATH_KINDS := {
	1: ["count", "count", "shape", "compare", "flash"],
	2: ["count", "shape", "compare", "pattern", "numeral", "flash"],
	3: ["count", "numeral", "add", "pattern", "compare", "oneMore", "seq", "flash"],
	4: ["count", "numeral", "add", "sub", "pattern", "oneMore", "seq", "bigger", "story"],
	5: ["count", "add", "sub", "numeral", "compare", "oneMore", "seq", "bigger", "story", "teen"],
	6: ["add20", "sub20", "missingAdd", "tens", "add20", "sub20"],
	7: ["add100", "sub100", "groups", "skip", "missingAdd", "tens"],
	8: ["times", "times", "divide", "fraction", "twoStep", "groups"],
	9: ["addBig", "subBig", "times", "times", "divide", "missingTimes"],
	10: ["addBig", "subBig", "timesBig", "divideBig", "missingTimes", "twoStep"],
}
const READ_KINDS := {
	1: ["letter"],
	2: ["letter", "starts", "pickStart", "spell", "spell"],
	3: ["letter", "starts", "pickStart", "rhyme", "missing", "spell", "spell"],
	4: ["letter", "starts", "rhyme", "word", "ends", "missing", "sight", "spell", "spell"],
	5: ["letter", "rhyme", "word", "ends", "missing", "sight", "spell", "spell"],
	6: ["digraph", "sentence", "digraph", "sentence", "word", "sight", "spell"],
	7: ["bigWord", "comprehend", "comprehend", "sentence", "digraph", "spell"],
	8: ["vocab", "vocab", "paragraph", "paragraph", "comprehend", "spell"],
	9: ["spellBig", "spellBig", "infer", "infer", "vocab", "paragraph"],
	10: ["spellBig", "affix", "affix", "infer", "infer", "paragraph"],
}

## The ladder a grown-up sees: L1-L8 over the ten levels. Levels 9-10 (grades 3-4) are
## Godot-only (Dec 1 2026); 1-8 still match src/logic/challenges.js.
const LADDER := {
	1: {"rung": "L1", "ages": "3-4"}, 2: {"rung": "L2", "ages": "4-5"},
	3: {"rung": "L3", "ages": "5-6"}, 4: {"rung": "L3", "ages": "5-6"}, 5: {"rung": "L3", "ages": "5-6"},
	6: {"rung": "L4", "ages": "6-7"}, 7: {"rung": "L5", "ages": "7-8"}, 8: {"rung": "L6", "ages": "8-10"},
	9: {"rung": "L7", "ages": "8-9"}, 10: {"rung": "L8", "ages": "9-10"},
}
const MAX_CHALLENGE_LEVEL := 10

const SHAPES_L1 := ["circle", "square", "triangle", "star", "heart"]
const FAMILY := {"round": "COGQDUS", "straight": "EFHILT", "diagonal": "AKMNVWXYZ", "mixed": "BPRJ"}
const UPPER := ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"]
const CONFUSABLE := [
	["b", "d", "p"], ["p", "q", "b"], ["m", "n", "u"], ["n", "h", "u"],
	["a", "o", "e"], ["c", "e", "o"], ["i", "l", "t"], ["v", "w", "y"],
]
const MIRRORS := [["b", "d", "p", "q"], ["m", "w"], ["n", "u"]]
## Capitals whose small letter is the same shape, only smaller: no case match for these.
const SAME_SHAPE_CASE := "CJKOPSUVWXYZ"
const SPELL_MODE := {1: "copy", 2: "copy", 3: "peek", 4: "peek", 5: "sound", 6: "sound", 7: "sound", 8: "sound"}

## Which question types can practise the same skill in a different form.
const REVIEW_AS := {
	"starts": ["pickStart", "starts"], "pickStart": ["starts", "pickStart"],
	"word": ["missing", "word", "spell"], "missing": ["word", "missing", "spell"], "spell": ["missing", "spell", "word"],
	"add": ["story", "add"], "sub": ["story", "sub"], "story": ["add", "sub", "story"],
	"count": ["flash", "numeral", "count"], "flash": ["count", "flash"], "numeral": ["count", "numeral"],
}

const EVERYDAY_TEXT := "bad bag ban bed beg bet bid big bin bit bog bop bud bug bum bun but cab cad cam can cap cot cub cud cut dab dad dam den dig dim din dip dog dot dub dug fab fad fan fat fed fib fig fin fit fix fog fun fur gab gag gap gas get gig got gum gun gut had ham has hat hen hid him hip his hit hog hop hot hub hug hum hut jab jam jet jig job jog jot jug jut kid kin kit lab lad lag lap led leg let lid lip lit log lot lug mad man map mat men met mix mob mom mop mud mug mum nab nag nap net nip nod not nun nut pad pal pan pat peg pen pet pig pin pit pod pop pot pub pug pun pup put rag ram ran rap rat red rib rid rig rim rip rob rod rot rub rug run rut sad sag sap sat set sip sit sob sod sun sup tab tag tan tap ten tin tip tog top tot tub tug van vat vet wag wax web wed wet wig win wit yak yam yap yes yet zap zip fist fast must just jump lamp list mist nest best pest rest test vest west belt melt felt gift lift sift hand band land sand bend lend mend send tend wind kind mind find bump dump hump lump pump"

## Letters in the player's own name show up a little more often early on.
static var FAVORITES: Array = []
static var _everyday: Dictionary = {}
static var _kinds: Dictionary = {}


static func _n(rng) -> float: return TFQRng.rnext(rng)
static func _i(rng, lo: int, hi: int) -> int: return TFQRng.rint(rng, lo, hi)
static func _p(rng, arr: Array) -> Variant: return TFQRng.rpick(rng, arr)
static func _s(rng, arr: Array) -> Array: return TFQRng.rshuffle(rng, arr)


static func _upper(kind: Variant) -> bool:
	return TFChallengesUpper.UPPER_KINDS.has(kind)


static func clamp_level(l: Variant) -> int:
	var f := float(l) if TFQRng.truthy(l) and TFQRng.is_num(l) else 1.0
	return maxi(1, mini(MAX_CHALLENGE_LEVEL, TFQRng.jround(f)))


## off: question types a grown-up switched off. If that leaves nothing, the level's normal mix is used.
static func _allowed(list: Array, off: Variant) -> Array:
	if off is Array and not off.is_empty():
		var keep := list.filter(func(k): return not off.has(k))
		return keep if not keep.is_empty() else list
	return list


static func _forced(force: Variant) -> bool:
	return TFQRng.truthy(force)


# ---------------- math ----------------
static func make_math(level: Variant, rng, force: Variant = null, off: Variant = null) -> Dictionary:
	var lv := clamp_level(level)
	var kind: String = force if _forced(force) else _p(rng, _allowed(MATH_KINDS[lv], off))
	if _upper(kind):
		return TFChallengesUpper.make_upper(kind, maxi(6, lv), rng)
	return _math_maker(kind).call(mini(5, lv), rng)


static func _number_options(n: int, lv: int, rng, lo: int = 0, hi: int = 20) -> Array:
	var spread: Array = [2, 3, 4] if lv <= 2 else ([1, 2, 3] if lv == 3 else [1, 2])
	var opts: Array = [n]
	var guard := 0
	while opts.size() < 3:
		guard += 1
		if guard > 100:
			break
		var c: int = n + int(_p(rng, spread)) * (-1 if _n(rng) < 0.5 else 1)
		if c >= lo and c <= hi and not opts.has(c):
			opts.append(c)
	var c2 := lo
	while opts.size() < 3:
		if not opts.has(c2):
			opts.append(c2)
		c2 += 1
	return _s(rng, opts)


static func make_counting(level: Variant, rng) -> Dictionary:
	var lv := clamp_level(level)
	var r: Array = COUNT_RANGE[lv]
	var n := _i(rng, r[0], r[1])
	var item: String = _p(rng, COUNT_ITEMS)
	return _checked({
		"kind": "count", "level": lv, "prompt": "How many?", "say": "How many %s?" % PLURAL[item], "optType": "num",
		"item": item, "n": n, "answer": n, "options": _number_options(n, lv, rng, 1, 20),
	})


## Quick look: the dots show for a moment, then hide (subitizing).
static func _make_flash(lv: int, rng) -> Dictionary:
	var r: Array = FLASH_RANGE[lv]
	var n := _i(rng, r[0], r[1])
	return _checked({
		"kind": "flash", "level": lv, "prompt": "Quick look! How many dots?", "say": "Quick look! How many dots?", "optType": "num",
		"n": n, "answer": n, "ms": 1600 if lv <= 2 else (1300 if lv == 3 else 1100), "options": _number_options(n, maxi(lv, 3), rng, 1, 12),
	})


static func _make_add(lv: int, rng) -> Dictionary:
	var mx := 5 if lv <= 3 else 10
	var a := _i(rng, 1, mx - 1)
	var b := _i(rng, 1, mx - a)
	var n := a + b
	var item: String = _p(rng, COUNT_ITEMS)
	return _checked({
		"kind": "add", "level": lv, "prompt": "%d and %d more. How many altogether?" % [a, b], "optType": "num",
		"item": item, "a": a, "b": b, "n": n, "answer": n, "options": _number_options(n, lv, rng, 1, 20),
	})


static func _make_sub(lv: int, rng) -> Dictionary:
	var mx := 5 if lv <= 4 else 10
	var a := _i(rng, 2, mx)
	var b := _i(rng, 1, a - 1)
	var n := a - b
	var item: String = _p(rng, COUNT_ITEMS)
	return _checked({
		"kind": "sub", "level": lv, "prompt": "%d take away %d. How many are left?" % [a, b], "optType": "num",
		"item": item, "a": a, "b": b, "n": n, "answer": n, "options": _number_options(n, lv, rng, 0, 20),
	})


## Little story problems starring the toys.
static func _make_story(lv: int, rng) -> Dictionary:
	var name: String = _p(rng, TFWords.STORY_NAMES)
	var item: String = _p(rng, COUNT_ITEMS)
	var things: String = PLURAL[item]
	var add := _n(rng) < 0.5
	var a: int
	var b: int
	var n: int
	var prompt: String
	var mx := 6 if lv <= 4 else 10
	if add:
		a = _i(rng, 1, mx - 1)
		b = _i(rng, 1, mini(4, mx - a))
		n = a + b
		prompt = "%s has %d %s. %s finds %d more. How many now?" % [name, a, item if a == 1 else things, name, b]
	else:
		a = _i(rng, 3, mx)
		b = _i(rng, 1, mini(4, a - 1))
		n = a - b
		prompt = "%s has %d %s. %d roll%s away. How many are left?" % [name, a, things, b, "s" if b == 1 else ""]
	return _checked({
		"kind": "story", "level": lv, "op": "add" if add else "sub", "name": name, "prompt": prompt, "optType": "num",
		"item": item, "a": a, "b": b, "n": n, "answer": n, "options": _number_options(n, lv, rng, 0, 20),
	})


static func _make_numeral(lv: int, rng) -> Dictionary:
	var hi := 5 if lv <= 2 else (8 if lv == 3 else (10 if lv == 4 else 12))
	var n := _i(rng, 1, hi)
	return _checked({
		"kind": "numeral", "level": lv, "prompt": "Find the group with %d." % n, "say": "Find the group with %s." % NUMBER_WORDS[n], "optType": "group",
		"n": n, "answer": n, "options": _number_options(n, mini(lv, 3), rng, 1, hi + 3),
	})


## One more / one less than a number.
static func _make_one_more(lv: int, rng) -> Dictionary:
	var less := lv >= 4 and _n(rng) < 0.5
	var hi := 10 if lv <= 4 else 19
	var n := _i(rng, 2, hi) if less else _i(rng, 1, hi - 1)
	var answer := n - 1 if less else n + 1
	var opts: Array = [answer]
	if not opts.has(n):
		opts.append(n)
	var other: Array = [answer - 1, n + 1] if less else [answer + 1, n - 1]
	for c in _s(rng, other):
		if opts.size() < 3 and c >= 0 and not opts.has(c):
			opts.append(c)
	var c2 := answer + 2
	while opts.size() < 3:
		if not opts.has(c2):
			opts.append(c2)
		c2 += 1
	return _checked({
		"kind": "oneMore", "level": lv, "dir": "less" if less else "more", "n": n, "answer": answer,
		"prompt": ("What is one less than %d?" % n) if less else ("What is one more than %d?" % n), "optType": "num",
		"options": _s(rng, opts),
	})


## The missing number in a row (1 2 _ 4 5). Level 5 sometimes counts down.
static func _make_seq(lv: int, rng) -> Dictionary:
	var length := 5
	var down := lv >= 5 and _n(rng) < 0.35
	var top := 10 if lv <= 3 else (15 if lv == 4 else 20)
	var start := _i(rng, length, top) if down else _i(rng, 1, top - length + 1)
	var seq: Array = []
	for i in length:
		seq.append(start - i if down else start + i)
	var hole := _i(rng, 1, length - 2) if lv <= 3 else _i(rng, 1, length - 1)
	var answer: int = seq[hole]
	seq[hole] = null
	var opts: Array = [answer]
	for c in _s(rng, [answer - 1, answer + 1, answer + 2, answer - 2]):
		if opts.size() < 3 and c >= 0 and not seq.has(c) and not opts.has(c):
			opts.append(c)
	var c2 := answer + 3
	while opts.size() < 3:
		if not seq.has(c2) and not opts.has(c2):
			opts.append(c2)
		c2 += 1
	return _checked({
		"kind": "seq", "level": lv, "dir": "down" if down else "up", "seq": seq, "hole": hole, "answer": answer,
		"prompt": "Counting down. Which number is missing?" if down else "Which number is missing?", "optType": "num",
		"options": _s(rng, opts),
	})


## Which number is bigger (or smaller)? Numerals only.
static func _make_bigger(lv: int, rng) -> Dictionary:
	var smaller := lv >= 5 and _n(rng) < 0.4
	var hi := 10 if lv <= 4 else 20
	var vals: Array = []
	while vals.size() < 3:
		var v := _i(rng, 1, hi)
		if not vals.has(v):
			vals.append(v)
	var sorted := vals.duplicate()
	sorted.sort()
	# clear gaps at level 4
	if lv <= 4 and (sorted[1] - sorted[0] < 2 or sorted[2] - sorted[1] < 2):
		return _make_bigger(lv, rng)
	var answer: int = sorted[0] if smaller else sorted[2]
	return _checked({
		"kind": "bigger", "level": lv, "mode": "smallest" if smaller else "biggest", "answer": answer,
		"prompt": "Which number is the smallest?" if smaller else "Which number is the biggest?", "optType": "num",
		"options": _s(rng, sorted),
	})


## Teen numbers: a full ten-frame plus some more.
static func _make_teen(lv: int, rng) -> Dictionary:
	var n := _i(rng, 11, 19)
	return _checked({
		"kind": "teen", "level": lv, "n": n, "answer": n, "prompt": "Ten and some more. How many?", "say": "Ten, and some more. How many?", "optType": "num",
		"options": _number_options(n, 4, rng, 10, 20),
	})


static func _make_compare(lv: int, rng) -> Dictionary:
	var fewest := lv >= 3 and _n(rng) < 0.5
	var hi := 6 if lv <= 2 else 9
	var gap := 2 if lv <= 2 else 1
	var vals: Variant = null
	for g in 50:
		var v: Array = [_i(rng, 1, hi), _i(rng, 1, hi), _i(rng, 1, hi)]
		v.sort()
		if v[1] - v[0] >= gap and v[2] - v[1] >= gap:
			vals = v
			break
	if vals == null:
		vals = [1, 3, 5]
	var answer: int = vals[0] if fewest else vals[2]
	return _checked({
		"kind": "compare", "level": lv, "mode": "fewest" if fewest else "most",
		"prompt": "Which has the fewest?" if fewest else "Which has the most?", "optType": "group",
		"answer": answer, "options": _s(rng, vals),
	})


## Shapes by name: "Find the triangle" is spoken.
static func _make_shape(lv: int, rng) -> Dictionary:
	var bank: Array = SHAPES_L1 if lv <= 1 else SHAPES
	var target: String = _p(rng, bank)
	var others := _s(rng, bank.filter(func(s): return s != target)).slice(0, 2)
	var color: String = _p(rng, TOKEN_COLORS)
	return _checked({
		"kind": "shape", "level": lv, "mode": "hear", "prompt": "Listen, then pick.", "say": "Find the %s." % target, "reveal": "Find the %s" % target, "optType": "shape",
		"target": target, "color": color, "answer": target, "options": _s(rng, [target] + others),
	})


static func _make_pattern(lv: int, rng) -> Dictionary:
	# AB, ABB, ABC by level; tokens are "shape:color"
	var unit_len: int = 2 if lv <= 2 else (int(_p(rng, [2, 3])) if lv == 3 else 3)
	var shapes := _s(rng, SHAPES.slice(0, 4))
	var colors := _s(rng, TOKEN_COLORS)
	var pool: Array = []
	for i in 3:
		pool.append("%s:%s" % [shapes[i], colors[i]])
	var unit: Array
	if unit_len == 2:
		unit = [pool[0], pool[1]]
	elif lv == 3:
		unit = [pool[0], pool[1], pool[1]]
	else:
		unit = [pool[0], pool[1], pool[2]]
	var length: int = unit.size() * 2 + (1 if unit.size() == 2 else 0)
	var seq: Array = []
	for i in length:
		seq.append(unit[i % unit.size()])
	var answer: String = unit[length % unit.size()]
	var distract: Array = []
	for t in pool + ["%s:%s" % [shapes[3], colors[3]]]:
		if not distract.has(t):
			distract.append(t)
	distract = distract.filter(func(t): return t != answer)
	var inner := _s(rng, distract).slice(0, 2)
	return _checked({
		"kind": "pattern", "level": lv, "prompt": "What comes next?", "optType": "token",
		"seq": seq, "answer": answer, "options": _s(rng, [answer] + inner),
	})


static func _math_maker(kind: String) -> Callable:
	match kind:
		"count": return make_counting
		"flash": return _make_flash
		"shape": return _make_shape
		"compare": return _make_compare
		"pattern": return _make_pattern
		"numeral": return _make_numeral
		"add": return _make_add
		"sub": return _make_sub
		"story": return _make_story
		"oneMore": return _make_one_more
		"seq": return _make_seq
		"bigger": return _make_bigger
		"teen": return _make_teen
	push_error("unknown math kind %s" % kind)
	return Callable()


# ---------------- reading ----------------
static func make_reading(level: Variant, rng, force: Variant = null, off: Variant = null) -> Dictionary:
	var lv := clamp_level(level)
	# letter matches need no word list, so they cover the first moments
	var kind: String
	if not TFWords.words_ready():
		kind = "letter"
	else:
		kind = force if _forced(force) else _p(rng, _allowed(READ_KINDS[lv], off))
	if _upper(kind):
		return TFChallengesUpper.make_upper(kind, maxi(6, lv), rng)
	# older kinds asked above level 5 (word, sight, spell) play at their level-5 form
	return _read_maker(kind).call(mini(5, lv) if kind == "letter" else lv, rng)


static func _family_of(l: String) -> Variant:
	var u := l.to_upper()
	for k in FAMILY:
		if String(FAMILY[k]).contains(u):
			return k
	return null


static func _look_alike(a: String, b: String) -> bool:
	var la := a.to_lower()
	var lb := b.to_lower()
	for s in CONFUSABLE + MIRRORS:
		if s.has(la) and s.has(lb):
			return true
	return false


## JS setFavoriteLetters(name): unique capital letters of the player's name.
static func set_favorite_letters(name: Variant) -> void:
	var s := (TFQRng.jstr(name) if TFQRng.truthy(name) else "").strip_edges()
	var re := RegEx.new()
	re.compile("(?i)^player \\d+$")
	FAVORITES = []
	if s == "" or re.search(s) != null:
		return
	for ch in s.to_upper():
		var c := ch.unicode_at(0)
		if c >= 65 and c <= 90 and not FAVORITES.has(ch):
			FAVORITES.append(ch)


static func _same_sound(a: String, b: String) -> bool:
	if a == b:
		return true
	var list = TFWords.SAME_SOUND.get(a.to_upper())
	return list != null and list.has(b.to_upper())


## Letters, without ever matching a letter to itself.
static func make_letter(level: Variant, rng) -> Dictionary:
	var lv := clamp_level(level)
	var target: String
	var options: Array
	var shown: Variant = null
	var mode := "hear"
	var option_case := "upper"
	var prompt := "Listen, then pick."
	var say: String
	var case_match := lv == 3 or (lv == 4 and _n(rng) < 0.5)
	if lv >= 5:
		var set_: Array = _p(rng, CONFUSABLE)
		target = _p(rng, set_)
		options = set_.duplicate()
		option_case = "lower"
		say = "Find the small letter %s." % target.to_upper()
	else:
		var pool: Array
		if case_match:
			pool = UPPER.filter(func(l): return not SAME_SHAPE_CASE.contains(l))
		elif lv <= 2:
			pool = UPPER + FAVORITES
		else:
			pool = UPPER.duplicate()
		var t: String = _p(rng, pool)
		# shapes far apart at level 1; never a mirror/flip twin below level 5
		var others := UPPER.filter(func(l): return l != t and (lv >= 2 or _family_of(l) != _family_of(t)) and (lv < 3 or not _look_alike(l, t)))
		var distractors := _s(rng, others).slice(0, 2)
		if lv <= 2:
			target = t
			options = [t] + distractors
			say = "Find the letter %s." % t
		elif lv == 3:
			mode = "case"
			target = t.to_lower()
			shown = t
			options = ([t] + distractors).map(func(x): return x.to_lower())
			option_case = "lower"
			prompt = "Find its small letter."
			say = "Find its small letter."
		elif case_match:
			mode = "case"
			target = t
			shown = t.to_lower()
			options = [t] + distractors
			prompt = "Find its big letter."
			say = "Find its big letter."
		else:
			target = t.to_lower()
			options = ([t] + distractors).map(func(x): return x.to_lower())
			option_case = "lower"
			say = "Find the small letter %s." % t
	var name := target.to_upper()
	var ch := {
		"kind": "letter", "level": lv, "mode": mode, "prompt": prompt, "say": say, "optType": "letter",
		"target": target, "shown": shown, "answer": target, "optionCase": option_case,
	}
	if mode == "hear":
		ch["reveal"] = "Find the letter “%s”" % (target if option_case == "lower" else name)
	ch["options"] = _s(rng, options)
	return _checked(ch)


## "What does cat start with?" — a picture, three letters.
static func _make_starts(lv: int, rng) -> Dictionary:
	var letters: Array = TFWords.EASY_STARTS if lv <= 3 else TFWords.STARTS.keys()
	var l: String = _p(rng, letters)
	var word: String = _p(rng, TFWords.STARTS[l])
	var pool := TFWords.STARTS.keys().filter(func(x): return not _same_sound(x, l) and (lv >= 3 or _family_of(x) != _family_of(l)))
	var opts: Array = [l] + _s(rng, pool).slice(0, 2)
	return _checked({
		"kind": "starts", "level": lv, "prompt": "What sound does it start with?", "say": "What sound does %s start with?" % TFWords.word_label(word), "optType": "letter",
		"word": word, "pic": TFWords.PICS.get(word), "answer": l, "options": _s(rng, opts),
	})


## "Which one starts with M?" — a letter, three pictures.
static func _make_pick_start(lv: int, rng) -> Dictionary:
	var letters: Array = TFWords.EASY_STARTS if lv <= 2 else TFWords.STARTS.keys()
	var l: String = _p(rng, letters)
	var answer: String = _p(rng, TFWords.STARTS[l])
	var other_letters := _s(rng, TFWords.STARTS.keys().filter(func(x): return not _same_sound(x, l) and (lv >= 3 or _family_of(x) != _family_of(l)))).slice(0, 2)
	var others: Array = []
	for x in other_letters:
		others.append(_p(rng, TFWords.STARTS[x]))
	return _checked({
		"kind": "pickStart", "level": lv, "prompt": "Which one starts with %s?" % l, "say": "Which picture starts with %s?" % l, "optType": "pic",
		"letter": l, "answer": answer, "options": _s(rng, [answer] + others),
	})


## "What does drum end with?" — a picture, three lowercase letters.
static func _make_ends(lv: int, rng) -> Dictionary:
	var l: String = _p(rng, TFWords.ENDS.keys())
	var word: String = _p(rng, TFWords.ENDS[l])
	var opts: Array = [l] + _s(rng, TFWords.ENDS.keys().filter(func(x): return x != l)).slice(0, 2)
	return _checked({
		"kind": "ends", "level": lv, "prompt": "What sound does it end with?", "say": "What sound does %s end with?" % TFWords.word_label(word), "optType": "letter",
		"word": word, "pic": TFWords.PICS.get(word), "answer": l, "options": _s(rng, opts),
	})


static func _make_rhyme(lv: int, rng) -> Dictionary:
	var gi := int(floor(_n(rng) * TFWords.RHYMES.size()))  # rng.pick(RHYMES), keeping the index
	var group: Array = TFWords.RHYMES[gi]
	var ab := _s(rng, group).slice(0, 2)
	var a: String = ab[0]
	var b: String = ab[1]
	var rest: Array = []
	for i in TFWords.RHYMES.size():
		if i != gi:
			rest.append(TFWords.RHYMES[i])
	var others: Array = []
	for g in _s(rng, rest).slice(0, 2):
		others.append(_p(rng, g))
	return _checked({
		"kind": "rhyme", "level": lv, "prompt": "What rhymes with %s?" % a, "optType": "pic",
		"word": a, "pic": TFWords.PICS.get(a), "answer": b, "options": _s(rng, [b] + others),
	})


## Read a word, find its picture. Longer words join at level 5.
static func _make_word(lv: int, rng) -> Dictionary:
	var bank: Array = (TFWords.CVC + TFWords.LONG_WORDS) if lv >= 5 else TFWords.CVC
	var w: String = _p(rng, bank)
	var pool := bank.filter(func(x): return x != w)
	if lv >= 5:
		var close := pool.filter(func(x): return x[0] == w[0] or x[x.length() - 1] == w[w.length() - 1] or _at(x, 1) == _at(w, 1))
		if close.size() >= 2:
			pool = close
	return _checked({
		"kind": "word", "level": lv, "prompt": "Read the word. Find its picture.", "optType": "pic",
		"word": w, "answer": w, "options": _s(rng, [w] + _s(rng, pool).slice(0, 2)),
	})


static func _at(s: String, i: int) -> String:
	return s[i] if i < s.length() else ""


## Fill in the missing letter: c_t.
static func _make_missing(lv: int, rng) -> Dictionary:
	var word: String = _p(rng, TFWords.SPELL)
	var pos: int = 0 if lv <= 3 else (int(_p(rng, [0, 2])) if lv == 4 else int(_p(rng, [0, 1, 2])))
	var answer := word[pos]
	var options := _letter_choices(word, pos, rng)
	return _checked({
		"kind": "missing", "level": lv, "prompt": "Which letter is missing?", "say": "%s. Which letter is missing?" % word, "optType": "letter",
		"word": word, "pic": TFWords.PICS.get(word), "pos": pos, "answer": answer, "options": options,
	})


static func _everyday_set() -> Dictionary:
	if _everyday.is_empty():
		for w in EVERYDAY_TEXT.split(" "):
			_everyday[w] = true
	return _everyday


## Three letters for one spot in a word: the right one plus two that don't make another real word.
static func _letter_choices(word: String, pos: int, rng) -> Array:
	var answer := word[pos]
	var made := func(x: String) -> String: return word.substr(0, pos) + x + word.substr(pos + 1)
	var base: Array = TFWords.VOWELS if TFWords.VOWELS.has(answer) else TFWords.CONSONANTS
	var pool := base.filter(func(x): return x != answer and not _same_sound(x, answer) and not TFWords.ALL_WORDS.has(made.call(x)))
	var ev := _everyday_set()
	var plain := _s(rng, pool.filter(func(x): return not ev.has(made.call(x))))
	var backup := _s(rng, pool.filter(func(x): return ev.has(made.call(x))))
	return _s(rng, [answer] + (plain + backup).slice(0, 2))


static func spell_bank(lv: int) -> Array:
	if lv <= 2:
		return TFWords.SPELL.duplicate()
	if lv <= 4:
		return TFWords.SPELL + TFWords.SPELL_LONG
	return TFWords.SPELL + TFWords.SPELL_LONG + TFWords.SPELL_LONGER


## Spell a word one letter at a time (each step offers three letters).
static func _make_spell(lv: int, rng) -> Dictionary:
	var mode: String = SPELL_MODE[lv]
	var word: String = _p(rng, spell_bank(lv))
	var steps: Array = []
	for i in word.length():
		steps.append({"answer": word[i], "options": _letter_choices(word, i, rng)})
	var chars := PackedStringArray()
	for i in word.length():
		chars.append(word[i])
	var letters := ", ".join(chars)
	var ch := {"kind": "spell", "level": lv, "mode": mode}
	match mode:
		"copy":
			ch["prompt"] = "Spell it with small letters."
			ch["say"] = "%s. Spell %s with small letters: %s." % [word, word, letters]
		"peek":
			ch["prompt"] = "Look, then spell it."
			ch["say"] = "Look at the word %s. Now spell %s." % [word, word]
		_:
			# the word only, never its letters: saying them would give the spelling away
			ch["prompt"] = "Listen, then spell it."
			ch["reveal"] = "Spell “%s”" % word
			ch["say"] = "Listen: %s. Spell %s." % [word, word]
	ch["optType"] = "letter"
	ch["word"] = word
	ch["printed"] = word.to_upper() if mode == "copy" else word
	ch["pic"] = TFWords.PICS.get(word)
	ch["answer"] = word
	ch["steps"] = steps
	ch["options"] = steps[0].options
	ch["ms"] = 1600 + 350 * word.length() if mode == "peek" else 0  # how long the word stays up
	return _checked(ch)


## First sight words: the game says the word, the child finds it among three.
static func _make_sight(lv: int, rng) -> Dictionary:
	var bank: Array = (TFWords.SIGHT.easy + TFWords.SIGHT.more) if lv >= 5 else TFWords.SIGHT.easy
	var w: String = _p(rng, bank)
	var pool := bank.filter(func(x): return x.to_lower() != w.to_lower())
	if lv >= 5:
		var close := pool.filter(func(x): return x[0].to_lower() == w[0].to_lower() or x.length() == w.length())
		if close.size() >= 2:
			pool = close
	return _checked({
		"kind": "sight", "level": lv, "prompt": "Listen, then pick.", "reveal": "Find the word: “%s”" % w, "say": "Find the word: %s." % w, "optType": "word",
		"word": w, "answer": w, "options": _s(rng, [w] + _s(rng, pool).slice(0, 2)),
	})


static func _read_maker(kind: String) -> Callable:
	match kind:
		"letter": return make_letter
		"starts": return _make_starts
		"pickStart": return _make_pick_start
		"ends": return _make_ends
		"rhyme": return _make_rhyme
		"word": return _make_word
		"missing": return _make_missing
		"spell": return _make_spell
		"sight": return _make_sight
	push_error("unknown reading kind %s" % kind)
	return Callable()


# ---------------- shared ----------------
static func _all_nums(opts: Array, lo: Variant = null, hi: Variant = null) -> bool:
	for o in opts:
		if not TFQRng.is_int(o):
			return false
		if lo != null and o < lo:
			return false
		if hi != null and o > hi:
			return false
	return true


static func _starts_has(l: Variant, w: Variant) -> bool:
	var list = TFWords.STARTS.get(l)
	return list != null and list.has(w)


static func validate(ch: Variant) -> bool:
	if not (ch is Dictionary) or ch.is_empty():
		return false
	var kind = ch.get("kind")
	if _upper(kind):
		return TFChallengesUpper.validate_upper(ch)
	if kind == "spell":
		var steps = ch.get("steps")
		var word = ch.get("word")
		if not (spell_bank(5).has(word) and ch.get("mode") in ["copy", "peek", "sound"] and steps is Array and steps.size() == String(word).length()):
			return false
		for i in steps.size():
			var s: Dictionary = steps[i]
			var so: Array = s.options
			var uniq := {}
			for o in so:
				uniq[o] = true
			if not (s.answer == word[i] and so.size() == 3 and uniq.size() == 3 and so.count(s.answer) == 1):
				return false
		return TFQRng.truthy(ch.get("pic"))
	var options = ch.get("options")
	if not (options is Array) or options.size() != 3:
		return false
	var seen := {}
	var hits := 0
	var ans_s := TFQRng.jstr(ch.get("answer"))
	for o in options:
		var s := TFQRng.jstr(o)
		seen[s] = true
		if s == ans_s:
			hits += 1
	if seen.size() != 3 or hits != 1:
		return false
	var answer = ch.get("answer")
	var n = ch.get("n")
	match kind:
		"count":
			return TFQRng.is_int(n) and n >= 1 and n <= 20 and answer == n and _all_nums(options, 1, 20)
		"flash":
			return answer == n and n >= 1 and n <= 10 and _all_nums(options, 1)
		"add":
			return ch.a + ch.b == answer and answer <= 10
		"sub":
			if not (ch.a - ch.b == answer and answer >= 1):
				return false
			for o in options:
				if o < 0:
					return false
			return true
		"story":
			var v = (ch.a + ch.b) if ch.get("op") == "add" else (ch.a - ch.b)
			return v == answer and answer >= 1 and answer <= 10 and _all_nums(options, 0)
		"numeral":
			return answer == n and _all_nums(options, 1)
		"oneMore":
			return answer == n + (-1 if ch.get("dir") == "less" else 1) and answer >= 1 and _all_nums(options, 0)
		"seq":
			var seq: Array = ch.seq
			var hole: int = ch.hole
			if seq[hole] != null or seq.count(null) != 1:
				return false
			var step := -1 if ch.get("dir") == "down" else 1
			var first: int = (seq[1] - step) if hole == 0 else seq[0]
			for i in seq.size():
				var x = seq[i]
				if x == null:
					if first + i * step != answer:
						return false
				elif x != first + i * step:
					return false
			if not _all_nums(options, 0):
				return false
			for o in options:
				if seq.has(o):
					return false
			return true
		"bigger":
			var sorted: Array = options.duplicate()
			sorted.sort()
			return answer == (sorted[0] if ch.get("mode") == "smallest" else sorted[2])
		"teen":
			return answer == n and n >= 11 and n <= 19 and _all_nums(options, 10, 20)
		"compare":
			var sorted2: Array = options.duplicate()
			sorted2.sort()
			return answer == (sorted2[0] if ch.get("mode") == "fewest" else sorted2[2])
		"shape":
			return SHAPES.has(ch.get("target")) and answer == ch.target and ch.get("mode") == "hear" and ch.get("say") == "Find the %s." % ch.target
		"pattern":
			return ch.get("seq") is Array and ch.seq.size() >= 4
		"letter":
			for o in options:
				if typeof(o) != TYPE_STRING or o.length() != 1:
					return false
			if ch.get("mode") == "hear":
				return not TFQRng.truthy(ch.get("shown")) and TFQRng.jstr(ch.get("say")).ends_with(" %s." % String(answer).to_upper())
			return ch.get("mode") == "case" and ch.get("shown") != answer and typeof(ch.get("shown")) == TYPE_STRING and String(ch.shown).to_lower() == String(answer).to_lower() and not SAME_SHAPE_CASE.contains(String(answer).to_upper())
		"starts":
			if not (_starts_has(answer, ch.get("word")) and TFQRng.truthy(ch.get("pic"))):
				return false
			var c := 0
			for o in options:
				if _starts_has(o, ch.word) or _same_sound(o, answer):
					c += 1
			return c == 1
		"pickStart":
			var letter = ch.get("letter")
			for o in options:
				if not TFWords.PICS.has(o):
					return false
			var c2 := 0
			for o in options:
				var hit: bool = TFWords.STARTS[letter].has(o)
				if not hit:
					for s in TFWords.SAME_SOUND.get(letter, []):
						if _starts_has(s, o):
							hit = true
							break
				if hit:
					c2 += 1
			return c2 == 1 and TFWords.STARTS[letter].has(answer)
		"ends":
			var e = TFWords.ENDS.get(answer)
			var w := String(ch.get("word"))
			return e != null and e.has(w) and w[w.length() - 1] == answer and TFQRng.truthy(ch.get("pic"))
		"rhyme":
			var w2 = ch.get("word")
			var ok := false
			for g in TFWords.RHYMES:
				if g.has(w2) and g.has(answer):
					ok = true
					break
			if not ok:
				return false
			var c3 := 0
			for o in options:
				for g in TFWords.RHYMES:
					if g.has(w2) and g.has(o):
						c3 += 1
						break
			if c3 != 1:
				return false
			for o in options:
				if not TFWords.PICS.has(o):
					return false
			return true
		"word":
			if not (TFWords.CVC.has(answer) or TFWords.LONG_WORDS.has(answer)):
				return false
			for o in options:
				if not TFWords.PICS.has(o):
					return false
			return true
		"missing":
			var w3 := String(ch.get("word"))
			var pos: int = ch.pos
			if not (TFWords.SPELL.has(w3) and w3[pos] == answer and TFQRng.truthy(ch.get("pic"))):
				return false
			for o in options:
				if o != answer and TFWords.ALL_WORDS.has(w3.substr(0, pos) + o + w3.substr(pos + 1)):
					return false
			return true
		"sight":
			if not (TFWords.SIGHT.easy + TFWords.SIGHT.more).has(answer):
				return false
			var low := {}
			for o in options:
				low[String(o).to_lower()] = true
			return low.size() == 3
	return false


static func _checked(ch: Dictionary) -> Dictionary:
	if not validate(ch):
		push_error("invalid %s challenge" % ch.get("kind"))
	return ch


static func is_correct(ch: Dictionary, choice: Variant) -> bool:
	return TFQRng.jstr(choice) == TFQRng.jstr(ch.get("answer"))


## Wrong-answer count -> quality used by the battle rules.
static func quality_for(wrongs: int) -> String:
	return "indep" if wrongs == 0 else ("hint" if wrongs == 1 else "support")


## When a wrong tap brings help (Matt, Dec 1): ages 3-5 hear the hint after the first wrong
## tap and see the answer after the second; older children get one more try on their own
## first (hint after the second wrong tap, answer after the third).
static func help_for(pathway: Variant) -> Dictionary:
	if pathway is String and (pathway == "growing" or pathway == "older"):
		return {"hint": 2, "show": 3}
	return {"hint": 1, "show": 2}


## Wrong taps -> quality with that help: first try 'indep', the answer shown 'support',
## anything between 'hint'. For ages 3-5 this is quality_for.
static func quality_with_help(wrongs: int, help: Dictionary) -> String:
	if wrongs <= 0:
		return "indep"
	return "support" if wrongs >= int(help.show) else "hint"


## Every question type -> { domain, from } (the first level it shows up at).
static func kinds() -> Dictionary:
	if _kinds.is_empty():
		for pair in [["math", MATH_KINDS], ["reading", READ_KINDS]]:
			var table: Dictionary = pair[1]
			for lv in range(1, MAX_CHALLENGE_LEVEL + 1):
				for k in table[lv]:
					if not _kinds.has(k):
						_kinds[k] = {"domain": pair[0], "from": lv}
	return _kinds


static func kinds_at(domain: String, level: Variant) -> Array:
	var table: Dictionary = MATH_KINDS if domain == "math" else READ_KINDS
	var out: Array = []
	for k in table[clamp_level(level)]:
		if not out.has(k):
			out.append(k)
	return out


## A question's identity (what "the same question again" means).
static func key_of(ch: Dictionary) -> String:
	var parts := PackedStringArray()
	for k in ["kind", "word", "a", "b", "n", "target", "letter", "dir", "mode", "pos", "item"]:
		var v = ch.get(k)
		parts.append("" if v == null else TFQRng.jstr(v))
	var seq = ch.get("seq")
	parts.append(TFQRng.jstr(seq) if seq is Array else "")
	var ans = ch.get("answer")
	parts.append("" if ans == null else TFQRng.jstr(ans))
	return "|".join(parts)


## The skill behind a question (what a review should practise, in a new form).
static func skill_of(ch: Dictionary) -> String:
	var a := TFQRng.jstr(ch.get("answer"))
	match ch.get("kind"):
		"rhyme":
			var idx := -1
			for i in TFWords.RHYMES.size():
				if TFWords.RHYMES[i].has(ch.get("word")):
					idx = i
					break
			return "rhyme:%d" % idx
		"starts":
			return "start:%s" % a
		"pickStart":
			return "start:%s" % TFQRng.jstr(ch.get("letter"))
		"letter":
			return "letter:%s" % a.to_lower()
		"ends":
			return "end:%s" % a
		"word", "missing", "spell":
			return "word:%s" % TFQRng.jstr(ch.get("word"))
		"sight":
			return "sight:%s" % a
		"add", "story", "sub":
			return "fact:%s" % a
		"count", "flash", "numeral":
			return "number:%s" % a
	return "%s:%s" % [TFQRng.jstr(ch.get("kind")), a]
