# The arenas that have a 3D build (graphics thread). Kept apart from arenas.gd so a
# menu can list them without loading every arena's scripts and pictures: the arena
# grid used to load all nine arenas when Quick Fight opened (about a second's freeze
# the first time). arenas.gd checks that this list matches its BUILDERS.
const IDS: Array[String] = [
	"haunted-forest", "bedroom", "castle", "fishing-pier", "bog-shack",
	"skull-cove", "pumpkin-patch", "grandmas-woods", "star-bridge",
]
