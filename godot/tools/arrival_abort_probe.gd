## Probe (any arrival film, TF_PROBE_SCENE, default ch2; a copy of ch1_abort_probe.gd): the board's watchdog frees the film while its set is still building; the late build
## must stop quietly (no errors, no crash) and Arrival.play must return.
##   TF_PROBE_SCENE=ch2 godot --headless --path godot res://tools/arrival_abort_probe.tscn   (TF_ABORT_FRAME=n, default 1)
extends Node

func _ready() -> void:
	_go.call_deferred()

func _go() -> void:
	var scene := OS.get_environment("TF_PROBE_SCENE") if OS.get_environment("TF_PROBE_SCENE") != "" else "ch2"
	var hero := OS.get_environment("TF_PROBE_HERO") if OS.get_environment("TF_PROBE_HERO") != "" else "rex"
	var done := [false, false]
	var run := func():
		done[1] = await Arrival.play(self, scene, {"hero": hero})
		done[0] = true
	run.call()
	var n := int(OS.get_environment("TF_ABORT_FRAME")) if OS.get_environment("TF_ABORT_FRAME") != "" else 1
	for i in n:
		await get_tree().process_frame
	var f := get_node_or_null(Arrival.layer_name(scene))
	print("abort probe: freeing film at frame %d (cover up: %s)" % [n, f != null and f.get_node_or_null("Cover") != null])
	if f:
		f.free()
	for i in 120:
		await get_tree().process_frame
	print("abort probe: play returned %s (skipped=%s), film gone %s" % [done[0], done[1], get_node_or_null(Arrival.layer_name(scene)) == null])
	get_tree().quit(0 if get_node_or_null(Arrival.layer_name(scene)) == null else 1)
