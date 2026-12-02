## Probe: the board's watchdog frees the film while its set is still building; the late build
## must stop quietly (no errors, no crash) and Prologue.play must return.
##   godot --headless --path godot res://tools/film_abort_probe.tscn   (TF_ABORT_FRAME=n, default 1;
##   TF_PROBE_V5=1 for the locked v5 film)
extends Node

func _ready() -> void:
	_go.call_deferred()

func _go() -> void:
	var done := [false, false]
	var run := func():
		done[1] = await Prologue.play(self, {"hero": "rex", "v5": OS.get_environment("TF_PROBE_V5") != ""})
		done[0] = true
	run.call()
	var n := int(OS.get_environment("TF_ABORT_FRAME")) if OS.get_environment("TF_ABORT_FRAME") != "" else 1
	for i in n:
		await get_tree().process_frame
	var f := get_node_or_null("PrologueFilm")
	print("abort probe: freeing film at frame %d (cover up: %s)" % [n, f != null and f.get_node_or_null("Cover") != null])
	if f:
		f.free()
	for i in 120:
		await get_tree().process_frame
	print("abort probe: play returned %s (skipped=%s), film gone %s" % [done[0], done[1], get_node_or_null("PrologueFilm") == null])
	get_tree().quit(0 if get_node_or_null("PrologueFilm") == null else 1)
