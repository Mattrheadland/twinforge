## Who's who for the board and the collection book. Mirrors src/data/characters.js
## (names, colours, worlds) so both builds agree. Pure data.
class_name Roster
extends RefCounted

const HEROES := {
	"rex": {"name": "Battle Rex", "model": "battle-rex", "color": Color("#E0453A"), "height": 1.0},
	"tree": {"name": "Spooky Tree", "model": "spooky-tree", "color": Color("#6B5A8E"), "height": 1.15},
	"rockfish": {"name": "Ragin' Rockfish", "model": "ragin-rockfish", "color": Color("#4E7BE0"), "height": 1.0},
	"arthur": {"name": "Young Arthur", "model": "young-arthur", "color": Color("#2F7FD0"), "height": 1.0},
	"witch": {"name": "Wicked Wanda", "model": "wanda-wickwhistle", "color": Color("#7A3FA0"), "height": 1.0},
	"nightwing": {"name": "Czernobog", "model": "czernobog", "color": Color("#3A2A6A"), "height": 1.3},
	"roo": {"name": "Remy Roo", "model": "remy-roo", "color": Color("#A8692E"), "height": 1.0},
	"bass": {"name": "William Bassford", "model": "billy-bass", "color": Color("#4E8A5A"), "height": 0.8},
}

## Wild creatures. `boss` is whose world they come from; `idle` names the figurine's
## own personality loop on the board (board/minions.gd).
const MINIONS := {
	"rexlet": {"name": "Rexlet", "boss": "rex", "color": Color("#E0453A"), "accent": Color("#8E9AAE"),
		"lore": "A baby battle-dino in a hand-me-down helmet.", "idle": "stomp"},
	"squirrel": {"name": "Sneaky Squirrel", "boss": "roo", "color": Color("#A8692E"), "accent": Color("#F2EDE4"),
		"lore": "A toy squirrel Remy loves to chase around the bedroom.", "idle": "peek"},
	"squire": {"name": "Tin Squire", "boss": "arthur", "color": Color("#8E9AAE"), "accent": Color("#D7263D"),
		"lore": "A wind-up tin soldier with a wooden sword.", "idle": "march"},
	"minnow": {"name": "Rock Minnow", "boss": "rockfish", "color": Color("#4E7BE0"), "accent": Color("#C4CAD8"),
		"lore": "A little armored fish that bounces on its tail.", "idle": "bounce"},
	"crab": {"name": "Bubble Crab", "boss": "bass", "color": Color("#E8503A"), "accent": Color("#FFE7A0"),
		"lore": "A sideways pier crab who sings along with Bassford.", "idle": "scuttle"},
	"frog": {"name": "Bog Frog", "boss": "witch", "color": Color("#2E9E44"), "accent": Color("#E07AB0"),
		"lore": "Wanda's hoppy helper from the pond.", "idle": "hop"},
	"sprout": {"name": "Spooky Sprout", "boss": "tree", "color": Color("#3A3346"), "accent": Color("#FF8A1F"),
		"lore": "A walking stump with a jack-o-lantern grin.", "idle": "waddle"},
	"imp": {"name": "Shadow Imp", "boss": "nightwing", "color": Color("#3A2A6A"), "accent": Color("#FF5A8A"),
		"lore": "A little horned toy with a big grin, always up to mischief.", "idle": "dance"},
	"bones": {"name": "Jitterbones", "boss": "nightwing", "color": Color("#E8E4F0"), "accent": Color("#B98CFF"),
		"lore": "A wobbly skeleton who can't stop dancing.", "idle": "jitter"},
}

## Worlds in board order, same as src/game/campaign.js WORLDS.
const WORLDS := [
	{"id": "bedroom", "name": "Bedroom", "minions": ["rexlet", "squirrel"], "mid": "roo", "boss": "rex"},
	{"id": "castle", "name": "Castle", "minions": ["squire"], "mid": "", "boss": "arthur"},
	{"id": "fishing-pier", "name": "Fishing Pier", "minions": ["minnow", "crab"], "mid": "bass", "boss": "rockfish"},
	{"id": "bog-shack", "name": "Bog Shack", "minions": ["frog"], "mid": "", "boss": "witch"},
	{"id": "haunted-forest", "name": "Haunted Forest", "minions": ["sprout", "imp", "bones"], "mid": "tree", "boss": "nightwing"},
]

static func display_name(id: String) -> String:
	if HEROES.has(id):
		return HEROES[id].name
	if MINIONS.has(id):
		return MINIONS[id].name
	return id

static func all_book_ids() -> Array:
	var out: Array = []
	for w in WORLDS:
		for m in w.minions:
			if not out.has(m):
				out.append(m)
		if w.mid != "" and not out.has(w.mid):
			out.append(w.mid)
		if not out.has(w.boss):
			out.append(w.boss)
	return out
