class_name TFWords
extends RefCounted
## Port of src/logic/words.js. Word banks for the reading and spelling questions.
## The lists live in res://data/words.json (a copy of public/words.json); set_words()
## fills the shared static containers below from it, exactly like the JS setWords().
##
## Godot difference: the JS game fetches words.json at start-up (loadWords). Here the
## file is read synchronously the first time words_ready() is asked (auto_load), or
## explicitly with load_words(). Set auto_load = false to keep the "letters only until
## the words arrive" behaviour (tests use that).

const DEFAULT_PATH := "res://data/words.json"

static var PICS: Dictionary = {}
static var STARTS: Dictionary = {}
static var ENDS: Dictionary = {}
static var SIGHT: Dictionary = {"easy": [], "more": []}
static var RHYMES: Array = []
static var CVC: Array = []
static var LONG_WORDS: Array = []
static var SPELL: Array = []
static var SPELL_LONG: Array = []  # 4 letters (frog, drum, nest...)
static var SPELL_LONGER: Array = []  # 5 letters (truck, train, plant...)
## every picture word (a Dictionary used as a set: word -> true)
static var ALL_WORDS: Dictionary = {}

static var auto_load := true
static var _tried := false

## C and K make the same sound (cat, kite): never offer one as the wrong answer for the other.
const SAME_SOUND := {"C": ["K"], "K": ["C"]}
## Letters whose sounds a beginner rarely mixes up — used at easier levels.
const EASY_STARTS := ["B", "C", "D", "F", "L", "M", "P", "S", "T", "Z"]
const VOWELS := ["a", "e", "i", "o", "u"]
const CONSONANTS := ["b", "c", "d", "f", "g", "h", "j", "k", "l", "m", "n", "p", "r", "s", "t", "v", "w", "z"]
## Toy names for little story problems.
const STORY_NAMES := ["Rex", "Remy", "Billy", "Arthur", "Wanda"]
const WORD_LABEL := {"yoyo": "yo-yo"}


static func words_ready() -> bool:
	if ALL_WORDS.is_empty() and auto_load and not _tried:
		load_words()
	return ALL_WORDS.size() > 0


## JS setWords(d). Keeps the same merge semantics (STARTS/ENDS/SIGHT are merged in,
## PICS and the lists are replaced).
static func set_words(d: Dictionary) -> void:
	PICS.clear()
	PICS.merge(d.get("PICS", {}), true)
	STARTS.merge(d.get("STARTS", {}), true)
	ENDS.merge(d.get("ENDS", {}), true)
	SIGHT.merge(d.get("SIGHT", {}), true)
	_replace(RHYMES, d.get("RHYMES", []))
	_replace(CVC, d.get("CVC", []))
	_replace(LONG_WORDS, d.get("LONG_WORDS", []))
	_replace(SPELL, d.get("SPELL", []))
	_replace(SPELL_LONG, d.get("SPELL_LONG", []))
	_replace(SPELL_LONGER, d.get("SPELL_LONGER", []))
	ALL_WORDS.clear()
	for w in PICS.keys():
		ALL_WORDS[w] = true


static func _replace(list: Array, src: Variant) -> void:
	list.clear()
	if src is Array:
		list.append_array(src)


## Reads the word list (JS loadWords). Returns true when it loaded.
static func load_words(path: String = DEFAULT_PATH) -> bool:
	_tried = true
	if not FileAccess.file_exists(path):
		push_warning("word list unavailable, letter questions only: %s" % path)
		return false
	var text := FileAccess.get_file_as_string(path)
	var d = JSON.parse_string(text)
	if not (d is Dictionary):
		push_warning("word list unreadable, letter questions only")
		return false
	set_words(d)
	return true


static func word_label(w: Variant) -> String:
	var s := TFQRng.jstr(w)
	return WORD_LABEL.get(s, s)
