class_name TFChallengesUpper
extends RefCounted
## Port of src/logic/challenges-upper.js. Upper rungs of the question ladder: levels 6-8
## (ages 6-10). Every question here has FOUR choices. Each is validated before it is
## shown; make_upper retries (up to 20) exactly like the JS, so rng sequences match.
## rng: any object with next() or a Callable returning [0,1) (see TFQRng.rnext).

const UPPER_MATH := {
	6: ["add20", "sub20", "missingAdd", "tens", "add20", "sub20"],
	7: ["add100", "sub100", "groups", "skip", "missingAdd", "tens"],
	8: ["times", "times", "divide", "fraction", "twoStep", "groups"],
}
const UPPER_READ := {
	6: ["digraph", "sentence", "digraph", "sentence", "word", "sight", "spell"],
	7: ["bigWord", "comprehend", "comprehend", "sentence", "digraph", "spell"],
	8: ["vocab", "vocab", "paragraph", "paragraph", "comprehend", "spell"],
}
## Sets as Dictionaries (kind -> true), in JS insertion order.
const UPPER_MATH_KINDS := {
	"add20": true, "sub20": true, "missingAdd": true, "tens": true, "add100": true, "sub100": true,
	"groups": true, "skip": true, "times": true, "divide": true, "fraction": true, "twoStep": true,
}
const UPPER_KINDS := {
	"add20": true, "sub20": true, "missingAdd": true, "tens": true, "add100": true, "sub100": true,
	"groups": true, "skip": true, "times": true, "divide": true, "fraction": true, "twoStep": true,
	"digraph": true, "sentence": true, "bigWord": true, "comprehend": true, "vocab": true, "paragraph": true,
}

const OPTS := 4

const FRACTIONS := {2: "half", 3: "a third", 4: "a quarter"}
## words with a picture that start or end with sh, ch, th or wh
const DIGRAPH_WORDS := {
	"start": {"ship": "sh", "shell": "sh", "chair": "ch", "chain": "ch", "whale": "wh"},
	"end": {"fish": "sh", "watch": "ch", "tooth": "th"},
}
const DIGRAPHS := ["sh", "ch", "th", "wh"]
const SENTENCES := ["I see a {w}.", "The {w} is red.", "Can you get the {w}?", "A {w} is on the bed.", "I have a big {w}."]
const COLORS := ["red", "blue", "green", "yellow", "purple"]
const THINGS := ["ball", "hat", "kite", "boat", "cup", "drum"]
const PLACES := ["park", "beach", "farm", "zoo", "shop"]
const SAME := [["big", "large"], ["small", "tiny"], ["happy", "glad"], ["fast", "quick"], ["start", "begin"], ["shout", "yell"], ["scared", "afraid"], ["tired", "sleepy"], ["smart", "clever"], ["jump", "leap"]]
const OPPOSITE := [["hot", "cold"], ["up", "down"], ["full", "empty"], ["loud", "quiet"], ["open", "closed"], ["early", "late"], ["wet", "dry"], ["day", "night"], ["first", "last"], ["push", "pull"]]


static func _n(rng) -> float: return TFQRng.rnext(rng)
static func _i(rng, lo: int, hi: int) -> int: return TFQRng.rint(rng, lo, hi)
static func _p(rng, arr: Array) -> Variant: return TFQRng.rpick(rng, arr)
static func _s(rng, arr: Array) -> Array: return TFQRng.rshuffle(rng, arr)


## Four different numbers: the answer and near misses.
static func _num_opts(answer: int, rng, near: Array = [1, 2], lo: int = 0, hi: int = 200, extra: Array = []) -> Array:
	var opts: Array = [answer]
	for e in _s(rng, extra.duplicate()):
		if opts.size() < OPTS and TFQRng.is_int(e) and e >= lo and e <= hi and not opts.has(int(e)):
			opts.append(int(e))
	var guard := 0
	while opts.size() < OPTS:
		guard += 1
		if guard > 200:
			break
		var c: int = answer + int(_p(rng, near)) * (-1 if _n(rng) < 0.5 else 1)
		if c >= lo and c <= hi and not opts.has(c):
			opts.append(c)
	var c2 := lo
	while opts.size() < OPTS:
		if not opts.has(c2):
			opts.append(c2)
		c2 += 1
	return _s(rng, opts)


## Four different words or pictures: the answer and three others from a pool.
static func _word_opts(answer: Variant, pool: Array, rng) -> Array:
	var others := _s(rng, pool.filter(func(w): return w != answer)).slice(0, OPTS - 1)
	return _s(rng, [answer] + others)


# ---------------- math ----------------
static func _add20(lv: int, rng) -> Dictionary:
	var a := _i(rng, 4, 12)
	var b := _i(rng, maxi(1, 11 - a), 20 - a)
	var n := a + b
	return {"kind": "add20", "show": "%d + %d = ?" % [a, b], "say": "%d plus %d?" % [a, b], "a": a, "b": b, "n": n, "answer": n,
		"options": _num_opts(n, rng, [1, 2, 10], 0, 30, [a - b if a - b > 0 else n + 1])}


static func _sub20(lv: int, rng) -> Dictionary:
	var a := _i(rng, 11, 20)
	var b := _i(rng, 2, 9)
	var n := a - b
	return {"kind": "sub20", "show": "%d − %d = ?" % [a, b], "say": "%d take away %d?" % [a, b], "a": a, "b": b, "n": n, "answer": n,
		"options": _num_opts(n, rng, [1, 2, 10], 0, 30, [a + b])}


static func _missing_add(lv: int, rng) -> Dictionary:
	var total: int
	if lv >= 7:
		total = _i(rng, 12, 20)
	else:
		var r := _i(rng, 8, 15)  # the array literal is built before the pick
		total = int(_p(rng, [10, 10, r]))
	var a := _i(rng, 1, total - 1)
	var n := total - a
	return {"kind": "missingAdd", "show": "%d + ? = %d" % [a, total], "say": "%d plus what makes %d?" % [a, total], "a": a, "b": total, "n": n, "answer": n,
		"options": _num_opts(n, rng, [1, 2], 0, 20, [total])}


## Tens and ones. Level 6 draws ten-frames; level 7 writes it out, sometimes flipped or with a trade.
static func _tens(lv: int, rng) -> Dictionary:
	var t := _i(rng, 2, 8 if lv >= 7 else 5)
	var twist: String = _p(rng, ["plain", "flip", "flip", "trade"]) if lv >= 7 else "plain"
	var o: int = _i(rng, 10, 19) if twist == "trade" else _i(rng, 1 if twist == "flip" else 0, 9)
	var n := t * 10 + o
	var ones := "%d %s" % [o, "one" if o == 1 else "ones"]
	var tens := "%d tens" % t
	var show := ("%s and %s" % [ones, tens]) if twist == "flip" else ("%s and %s" % [tens, ones])
	var extra: Array
	if twist == "trade":
		extra = [t * 10 + (o - 10), n + 10, t + o]
	elif twist == "flip":
		extra = [o * 10 + t, t + o, n + 10]
	else:
		extra = [o * 10 + t, t + o]
	return {"kind": "tens", "form": "text" if lv >= 7 else "frames", "twist": twist, "show": show, "say": "%s. What number?" % show,
		"a": t, "b": o, "n": n, "answer": n, "options": _num_opts(n, rng, [1, 10], 10, 99, extra)}


static func _add100(lv: int, rng) -> Dictionary:
	var a := _i(rng, 12, 68)
	var b := _i(rng, 5, 99 - a)
	var n := a + b
	return {"kind": "add100", "show": "%d + %d = ?" % [a, b], "say": "%d plus %d?" % [a, b], "a": a, "b": b, "n": n, "answer": n,
		"options": _num_opts(n, rng, [1, 10], 0, 100, [n - 10, n + 10])}


static func _sub100(lv: int, rng) -> Dictionary:
	var a := _i(rng, 30, 99)
	var b := _i(rng, 5, a - 10)
	var n := a - b
	return {"kind": "sub100", "show": "%d − %d = ?" % [a, b], "say": "%d take away %d?" % [a, b], "a": a, "b": b, "n": n, "answer": n,
		"options": _num_opts(n, rng, [1, 10], 0, 100, [n + 10, n - 10])}


static func _groups(lv: int, rng) -> Dictionary:
	var g := _i(rng, 2, 5 if lv >= 8 else 4)
	var per := _i(rng, 2, 5)
	var n := g * per
	return {"kind": "groups", "show": "%d groups of %d" % [g, per], "say": "%d groups of %d. How many in all?" % [g, per], "a": g, "b": per, "n": n, "answer": n,
		"options": _num_opts(n, rng, [1, 2], 1, 30, [g + per, n + per])}


static func _skip(lv: int, rng) -> Dictionary:
	var step: int = _p(rng, [2, 5, 10])
	var start := step * _i(rng, 0, 4 if step == 10 else 6)
	var seq: Array = []
	for i in 5:
		seq.append(start + i * step)
	var hole := _i(rng, 2, 4)
	var answer: int = seq[hole]
	seq[hole] = null
	var near := _s(rng, [answer + 1, answer - 1, answer + 2, answer - 2, answer + step + 1, answer - step - 1, answer + 3]).filter(
		func(c): return c >= 0 and not seq.has(c))
	var uniq: Array = []
	for c in near:
		if not uniq.has(c):
			uniq.append(c)
	return {"kind": "skip", "step": step, "seq": seq, "hole": hole, "dir": "up", "say": "Count by %ds. What number is missing?" % step, "n": answer, "answer": answer,
		"prompt": "Count by %ds. What is missing?" % step, "options": _s(rng, [answer] + uniq.slice(0, OPTS - 1))}


static func _times(lv: int, rng) -> Dictionary:
	var a := _i(rng, 2, 10)
	var b := _i(rng, 2, 10)
	var n := a * b
	return {"kind": "times", "show": "%d × %d = ?" % [a, b], "say": "%d times %d?" % [a, b], "a": a, "b": b, "n": n, "answer": n,
		"options": _num_opts(n, rng, [a, b, 1], 0, 100, [a + b, n + a, n - b])}


static func _divide(lv: int, rng) -> Dictionary:
	var b := _i(rng, 2, 10)
	var n := _i(rng, 2, 10)
	var a := b * n
	return {"kind": "divide", "show": "%d ÷ %d = ?" % [a, b], "say": "%d shared into %d equal groups. How many in each?" % [a, b], "a": a, "b": b, "n": n, "answer": n,
		"options": _num_opts(n, rng, [1, 2], 1, 20, [b, a - b])}


static func _fraction(lv: int, rng) -> Dictionary:
	var d: int = _p(rng, [2, 2, 3, 4])
	var n := _i(rng, 2, 10)
	var a := d * n
	# JS: a / 2 !== n ? a / 2 : n + d  (a / 2 may be x.5, which numOpts then skips)
	var half: Variant = (a / 2) if a % 2 == 0 else (a / 2.0)
	var extra2: Variant = half if half != n else n + d
	return {"kind": "fraction", "show": "%s of %d" % [FRACTIONS[d], a], "say": "What is %s of %d?" % [FRACTIONS[d], a], "a": a, "b": d, "n": n, "answer": n,
		"options": _num_opts(n, rng, [1, 2], 1, 40, [a - n, extra2])}


static func _two_step(lv: int, rng) -> Dictionary:
	var name: String = _p(rng, TFWords.STORY_NAMES)
	var bags := _i(rng, 2, 5)
	var per := _i(rng, 2, 6)
	var give := _i(rng, 1, bags * per - 2)
	var n := bags * per - give
	return {"kind": "twoStep", "name": name, "a": bags, "b": per, "give": give, "n": n, "answer": n, "prompt": "How many are left?",
		"show": "%s has %d bags with %d marbles in each. %s gives away %d. How many are left?" % [name, bags, per, name, give],
		"options": _num_opts(n, rng, [1, 2], 0, 60, [bags * per, bags + per - give, n + give])}


# ---------------- reading ----------------
static func _digraph(lv: int, rng) -> Dictionary:
	var pos := "start" if _n(rng) < 0.6 else "end"
	var word: String = _p(rng, DIGRAPH_WORDS[pos].keys().filter(func(w): return TFWords.PICS.has(w)))
	var answer: String = DIGRAPH_WORDS[pos][word]
	var se := "start" if pos == "start" else "end"
	# the word is spoken, not printed: "ship" on the card would show the sh
	return {"kind": "digraph", "pos": pos, "word": word, "pic": TFWords.PICS.get(word), "answer": answer, "options": _s(rng, DIGRAPHS.duplicate()),
		"prompt": "Which sound does it %s with?" % se, "say": "%s. Which sound does it %s with?" % [word, se]}


static func _sentence(lv: int, rng) -> Dictionary:
	var pool := TFWords.CVC.filter(func(w): return TFWords.PICS.has(w) and w != "bed")
	var word: String = _p(rng, pool)
	var show: String = String(_p(rng, SENTENCES)).replace("{w}", word)
	return {"kind": "sentence", "word": word, "answer": word, "show": show, "options": _word_opts(word, pool, rng),
		"prompt": "Read it. Find the picture."}


static func _big_word(lv: int, rng) -> Dictionary:
	var pool := TFWords.SPELL_LONGER.filter(func(w): return TFWords.PICS.has(w))
	var word: String = _p(rng, pool)
	return {"kind": "bigWord", "word": word, "answer": word, "show": word, "options": _word_opts(word, pool, rng), "prompt": "Read the word. Find its picture."}


static func _two(list: Array, rng) -> Array:
	return _s(rng, list.duplicate()).slice(0, 2)


static func _opts_with(answer: Variant, also_in_text: Variant, pool: Array, rng) -> Array:
	var uniq: Array = []
	for w in pool:
		if not uniq.has(w):
			uniq.append(w)
	var rest := _s(rng, uniq.filter(func(w): return w != answer and w != also_in_text)).slice(0, OPTS - 2)
	return _s(rng, [answer, also_in_text] + rest)


static func _comprehend(lv: int, rng) -> Dictionary:
	var nn := _two(TFWords.STORY_NAMES, rng)
	var cc := _two(COLORS, rng)
	var tt := _two(THINGS.filter(func(t): return TFWords.PICS.has(t)), rng)
	var show := "%s has a %s %s. %s has a %s %s." % [nn[0], cc[0], tt[0], nn[1], cc[1], tt[1]]
	var ask: String = _p(rng, ["color", "thing", "who"])
	var second := _n(rng) < 0.5  # ask about the second toy as often as the first
	var i := 1 if second else 0
	var o := 0 if second else 1
	var name: String = nn[i]
	var color: String = cc[i]
	var thing: String = tt[i]
	if ask == "color":
		return {"kind": "comprehend", "ask": ask, "show": show, "word": thing, "answer": color, "options": _opts_with(color, cc[o], COLORS, rng), "prompt": "What color is the %s?" % thing}
	if ask == "who":
		return {"kind": "comprehend", "ask": ask, "show": show, "word": thing, "answer": name, "options": _opts_with(name, nn[o], TFWords.STORY_NAMES, rng), "prompt": "Who has the %s?" % thing}
	return {"kind": "comprehend", "ask": ask, "show": show, "word": thing, "answer": thing, "options": _opts_with(thing, tt[o], THINGS, rng), "prompt": "What does %s have?" % name}


## A short story for 8-10s: order, who did what, details, and a little sum.
static func _paragraph(lv: int, rng) -> Dictionary:
	var ab := _two(TFWords.STORY_NAMES, rng)
	var pp := _two(PLACES, rng)
	var cc := _two(COLORS, rng)
	var tt := _two(THINGS, rng)
	var a: String = ab[0]
	var b: String = ab[1]
	var k1 := _i(rng, 2, 6)
	var k2 := _i(rng, 2, 6)
	if k1 == k2:
		k2 = 2 if k1 == 6 else k1 + 1
	var show := "%s and %s went to the %s, then the %s. %s found a %s %s. %s found a %s %s. %s got %d shells and %s got %d." % [
		a, b, pp[0], pp[1], a, cc[0], tt[0], b, cc[1], tt[1], a, k1, b, k2]
	var ask: String = _p(rng, ["first", "last", "who", "color", "total", "more"])
	var sum := str(k1 + k2)
	var q: Array
	match ask:
		"first": q = ["Where did they go first?", pp[0], pp[1], PLACES]
		"last": q = ["Where did they go last?", pp[1], pp[0], PLACES]
		"who": q = ["Who found the %s?" % tt[1], b, a, TFWords.STORY_NAMES]
		"color": q = ["What color was %s's %s?" % [a, tt[0]], cc[0], cc[1], COLORS]
		"total": q = ["How many shells did they get in all?", sum, str(maxi(k1, k2)),
			[str(k1 + k2 + 1), str(k1 + k2 - 1), str(k1), str(k2), str(absi(k1 - k2))]]
		_: q = ["Who got more shells?", a if k1 > k2 else b, b if k1 > k2 else a, TFWords.STORY_NAMES]
	return {"kind": "paragraph", "ask": ask, "show": show, "word": tt[0], "k1": k1, "k2": k2, "answer": q[1], "options": _opts_with(q[1], q[2], q[3], rng), "prompt": q[0]}


static func _vocab(lv: int, rng) -> Dictionary:
	var same := _n(rng) < 0.5
	var list: Array = SAME if same else OPPOSITE
	var pi := int(floor(_n(rng) * list.size()))  # rng.pick(list), keeping the index for `p !== pair`
	var pair: Array = list[pi]
	var word: String
	var answer: String
	if _n(rng) < 0.5:
		word = pair[0]; answer = pair[1]
	else:
		word = pair[1]; answer = pair[0]
	var pool: Array = []
	for i in SAME.size():
		if not (same and i == pi):
			pool.append_array(SAME[i])
	for i in OPPOSITE.size():
		if not (not same and i == pi):
			pool.append_array(OPPOSITE[i])
	return {"kind": "vocab", "mode": "same" if same else "opposite", "word": word, "answer": answer, "show": word, "options": _word_opts(answer, pool, rng),
		"prompt": ("Which word means the same as “%s”?" % word) if same else ("Which word is the opposite of “%s”?" % word),
		"say": ("Which word means the same as %s?" % word) if same else ("Which word is the opposite of %s?" % word)}


static func _maker(kind: String) -> Callable:
	match kind:
		"add20": return _add20
		"sub20": return _sub20
		"missingAdd": return _missing_add
		"tens": return _tens
		"add100": return _add100
		"sub100": return _sub100
		"groups": return _groups
		"skip": return _skip
		"times": return _times
		"divide": return _divide
		"fraction": return _fraction
		"twoStep": return _two_step
		"digraph": return _digraph
		"sentence": return _sentence
		"bigWord": return _big_word
		"comprehend": return _comprehend
		"paragraph": return _paragraph
		"vocab": return _vocab
	return Callable()


# ---------------- validation ----------------
static func _four(ch: Dictionary) -> bool:
	var opts = ch.get("options")
	if not (opts is Array) or opts.size() != OPTS:
		return false
	var seen := {}
	var hits := 0
	var ans := TFQRng.jstr(ch.get("answer"))
	for o in opts:
		var s := TFQRng.jstr(o)
		seen[s] = true
		if s == ans:
			hits += 1
	return seen.size() == OPTS and hits == 1


static func _nums(ch: Dictionary, lo: int = 0) -> bool:
	for o in ch.options:
		if not (TFQRng.is_int(o) and o >= lo):
			return false
	return true


static func _pair_lists() -> Array:
	return SAME + OPPOSITE


static func validate_upper(ch: Variant) -> bool:
	if not (ch is Dictionary) or not UPPER_KINDS.has(ch.get("kind")) or not _four(ch):
		return false
	var a = ch.get("a")
	var b = ch.get("b")
	var ans = ch.get("answer")
	match ch.kind:
		"add20": return a + b == ans and ans > 10 and ans <= 20 and _nums(ch)
		"sub20": return a - b == ans and a > 10 and a <= 20 and ans >= 1 and _nums(ch)
		"missingAdd": return a + ans == b and ans >= 1 and _nums(ch)
		"tens": return a * 10 + b == ans and _nums(ch, 10) and (ch.get("form") == "text" or b <= 9)
		"add100": return a + b == ans and ans <= 100 and _nums(ch)
		"sub100": return a - b == ans and ans >= 1 and _nums(ch)
		"groups": return a * b == ans and _nums(ch, 1)
		"skip":
			var seq: Array = ch.seq
			var hole: int = ch.hole
			if seq[hole] != null or seq.count(null) != 1:
				return false
			var first: int = (seq[1] - ch.step) if hole == 0 else seq[0]
			for i in seq.size():
				var x = seq[i]
				if x == null:
					if first + i * ch.step != ans:
						return false
				elif x != first + i * ch.step:
					return false
			if not _nums(ch):
				return false
			for o in ch.options:
				if seq.has(o):
					return false
			return true
		"times": return a * b == ans and _nums(ch)
		"divide": return float(a) / float(b) == float(ans) and TFQRng.is_int(ans) and _nums(ch, 1)
		"fraction": return float(a) / float(b) == float(ans) and FRACTIONS.has(int(b) if TFQRng.is_int(b) else -1) and _nums(ch, 1)
		"twoStep": return a * b - ch.give == ans and ans >= 1 and _nums(ch)
		"digraph":
			var dw: Dictionary = DIGRAPH_WORDS.get(ch.get("pos"), {})
			if not (dw.has(ch.get("word")) and dw[ch.word] == ans and TFQRng.truthy(ch.get("pic"))):
				return false
			for o in ch.options:
				if not DIGRAPHS.has(o):
					return false
			return true
		"sentence", "bigWord":
			if not (ans == ch.get("word") and String(ch.show).contains(ch.word)):
				return false
			for o in ch.options:
				if not TFWords.PICS.has(o):
					return false
			return true
		"comprehend", "paragraph":
			if typeof(ch.get("show")) != TYPE_STRING:
				return false
			if ch.get("ask") == "total":
				return String(ans).is_valid_int() and int(ans) == ch.k1 + ch.k2
			# the answer is in the story, and so is at least one wrong choice (read, don't spot)
			if not _in_text(ans, ch.show):
				return false
			var n := 0
			for o in ch.options:
				if _in_text(o, ch.show):
					n += 1
			return n >= 2
		"vocab":
			var w = ch.get("word")
			var ok := false
			for p in _pair_lists():
				if p.has(w) and p.has(ans) and w != ans:
					ok = true
					break
			if not ok:
				return false
			var cnt := 0
			for o in ch.options:
				for p in _pair_lists():
					if p.has(w) and p.has(o) and o != w:
						cnt += 1
						break
			return cnt == 1
	return false


static func _in_text(o: Variant, show: String) -> bool:
	var re := RegEx.new()
	re.compile("\\b" + TFQRng.jstr(o) + "\\b")
	return re.search(show) != null


## makes an upper-level question; TFChallenges calls this for the kinds above
static func make_upper(kind: String, lv: int, rng) -> Dictionary:
	var maker := _maker(kind)
	for i in 20:
		var ch: Dictionary = maker.call(lv, rng)
		ch["level"] = lv
		ch["optType"] = opt_type_of(kind)
		if not TFQRng.truthy(ch.get("prompt")):
			ch["prompt"] = "What is the answer?"
		if validate_upper(ch):
			return ch
	push_error("invalid %s challenge" % kind)
	return {}


static func opt_type_of(kind: String) -> String:
	if kind in ["sentence", "bigWord"]:
		return "pic"
	if kind in ["digraph", "vocab", "paragraph", "comprehend"]:
		return "word"
	return "num"
