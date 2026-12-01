# Arena factory (graphics thread). battle.gd calls Arenas.make(arena_id); the
# Haunted Forest is the original Arena, the rest are ArenaKit subclasses.
class_name Arenas

const BUILDERS := {
	"haunted-forest": preload("res://scenes/battle/arenas/haunted_forest.gd"),
	"bedroom": preload("res://scenes/battle/arenas/bedroom.gd"),
	"castle": preload("res://scenes/battle/arenas/castle.gd"),
	"fishing-pier": preload("res://scenes/battle/arenas/fishing_pier.gd"),
	"bog-shack": preload("res://scenes/battle/arenas/bog_shack.gd"),
	"skull-cove": preload("res://scenes/battle/arenas/skull_cove.gd"),
	"pumpkin-patch": preload("res://scenes/battle/arenas/pumpkin_patch.gd"),
	"grandmas-woods": preload("res://scenes/battle/arenas/grandmas_woods.gd"),
	"star-bridge": preload("res://scenes/battle/arenas/star_bridge.gd"),
}

## Menus list arenas from arena_ids.gd (cheap to load); keep it in step with BUILDERS.
static func ids_match() -> bool:
	var ids: Array = preload("res://scenes/battle/arena_ids.gd").IDS
	return ids.size() == BUILDERS.size() and ids.all(func(i): return BUILDERS.has(i))

static func make(arena_id: String) -> Arena:
	if OS.get_environment("TF_ARENA") != "":
		arena_id = OS.get_environment("TF_ARENA")
	if OS.has_feature("web"):
		for part in String(Game.query).trim_prefix("?").split("&"):
			if part.begins_with("arena="):
				arena_id = part.substr(6)
	if BUILDERS.has(arena_id):
		return BUILDERS[arena_id].new(arena_id)
	return Arena.new()
