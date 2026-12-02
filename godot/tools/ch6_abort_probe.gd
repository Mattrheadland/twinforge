## Probe (the Mountaintop film, a copy of ch1_abort_probe.gd): the board's watchdog frees the film
## while its set is still building; the late build must stop quietly (no errors, no crash) and
## Arrival.play must return. Frees it at each of several frames in turn. Once the film is playing
## (cover gone) only the stage must go: the shared player's coroutine then ends with Godot's
## "class instance is gone" note and play() never returns, as for ch1 (the board waits on its own
## _film_over signal, not on play()).
##   godot --headless --path godot res://tools/ch6_abort_probe.tscn   (TF_PROBE_ID=ch6|ch6_hiding,
##   TF_ABORT_FRAME=n for one frame only)
extends Node

func _ready() -> void:
	_go.call_deferred()

func _go() -> void:
	var id := OS.get_environment("TF_PROBE_ID") if OS.get_environment("TF_PROBE_ID") != "" else "ch6"
	var frames := [1, 2, 4, 8, 20, 60]
	if OS.get_environment("TF_ABORT_FRAME") != "":
		frames = [int(OS.get_environment("TF_ABORT_FRAME"))]
	var bad := 0
	for n in frames:
		var done := [false, false]
		var run := func():
			done[1] = await Arrival.play(self, id, {"hero": "rex"})
			done[0] = true
		run.call()
		for i in n:
			await get_tree().process_frame
		var f := get_node_or_null(Arrival.layer_name(id))
		var building: bool = f != null and f.get_node_or_null("Cover") != null
		print("abort probe %s: freeing film at frame %d (cover up: %s)" % [id, n, f != null and f.get_node_or_null("Cover") != null])
		if f:
			f.free()
		for i in 120:
			await get_tree().process_frame
			if done[0]:
				break
		var gone := get_node_or_null(Arrival.layer_name(id)) == null
		print("abort probe %s: play returned %s (skipped=%s), film gone %s" % [id, done[0], done[1], gone])
		if not gone or (building and not done[0]):
			bad += 1
		for i in 10:
			await get_tree().process_frame
	print("abort probe %s: %d of %d ok" % [id, frames.size() - bad, frames.size()])
	get_tree().quit(0 if bad == 0 else 1)
