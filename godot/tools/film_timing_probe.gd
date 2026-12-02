extends Node
## Pacing check (script writer's floor, Dec 2): plays a film headless with TF_CINE_LOG=1 so
## cine_player prints each shot's line start, line length and end. Parse the log for totals.
##   TF_CINE_LOG=1 TF_FILM=prologue|<arrival id> TF_PROBE_HERO=rex godot --headless --fixed-fps 30 --path . res://tools/film_timing_probe.tscn
func _ready() -> void:
	_main.call_deferred()

func _main() -> void:
	var film := OS.get_environment("TF_FILM") if OS.get_environment("TF_FILM") != "" else "prologue"
	var hero := OS.get_environment("TF_PROBE_HERO") if OS.get_environment("TF_PROBE_HERO") != "" else "rex"
	if film == "prologue":
		await Prologue.play(self, {"hero": hero, "v5": true})
	else:
		await Arrival.play(self, film, {"hero": hero})
	print("film done")
	get_tree().quit(0)
