extends Node
## Probe: quit the app (or free the film) partway through a film; there must be no
## "resumed after await" warning or script error.
##   TF_FILM=ch1 TF_QUIT_AT=4.0 TF_QUIT_MODE=quit|free godot --headless --path . res://tools/quit_mid_probe.tscn
func _ready() -> void:
	_go.call_deferred()

func _go() -> void:
	var film := OS.get_environment("TF_FILM") if OS.get_environment("TF_FILM") != "" else "ch1"
	var at := float(OS.get_environment("TF_QUIT_AT")) if OS.get_environment("TF_QUIT_AT") != "" else 4.0
	var mode := OS.get_environment("TF_QUIT_MODE") if OS.get_environment("TF_QUIT_MODE") != "" else "quit"
	var host := Node.new()
	add_child(host)
	var run := func(): await Arrival.play(host, film, {"hero": "rex"})
	run.call()
	await get_tree().create_timer(at).timeout
	if mode == "free":
		host.queue_free()
		await get_tree().create_timer(1.0).timeout
		print("probe: freed film host, still running")
	print("probe: quitting")
	get_tree().quit(0)
