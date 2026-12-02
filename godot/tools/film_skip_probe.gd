extends Node
## Probe: SKIP (and a tap) mid-shot in the opening film. Plays shots TF_CINE_FROM..TO, taps at
## TF_TAP="shot:secs" (fires what the shot still owes, the fire_all path) and presses SKIP at
## TF_SKIP="shot:secs" (held down for a second: a hold skips the whole film; a tap only moves on a
## line, tools/line_skip_probe.gd). Prologue.play must return skipped=true and the film must be gone.
##   TF_CINE_FROM=6 TF_CINE_TO=9 TF_TAP=6:6.0 TF_SKIP=7:2.0 TF_PROBE_HERO=witch \
##   godot --headless --path godot res://tools/film_skip_probe.tscn   (TF_PROBE_V5=1: the v5 film)
var _player: Node

func _ready() -> void:
	_go.call_deferred()

func _parse(v: String) -> Array:
	if not ":" in v:
		return []
	return [int(v.split(":")[0]), float(v.split(":")[1])]

func _go() -> void:
	var hero := OS.get_environment("TF_PROBE_HERO") if OS.get_environment("TF_PROBE_HERO") != "" else "rex"
	var tap := _parse(OS.get_environment("TF_TAP"))
	var sk := _parse(OS.get_environment("TF_SKIP"))
	var res := [false, false]
	var run := func():
		res[1] = await Prologue.play(self, {"hero": hero, "v5": OS.get_environment("TF_PROBE_V5") != ""})
		res[0] = true
	run.call()
	var frames := 0
	while not res[0] and frames < 20000:
		await get_tree().process_frame
		frames += 1
		if _player == null:
			for n in get_tree().root.find_children("*", "Node3D", true, false):
				if n.get_script() == preload("res://cine/cine_player.gd"):
					_player = n
			continue
		if not is_instance_valid(_player):
			continue
		var n := int(_player._shot.get("n", 0))
		if not tap.is_empty() and n == tap[0] and _player._t >= tap[1]:
			print("skip probe: tap in shot %d at %.2f" % [n, _player._t])
			_player._advance = true
			tap = []
		if not sk.is_empty() and n == sk[0] and _player._t >= sk[1]:
			print("skip probe: SKIP held in shot %d at %.2f" % [n, _player._t])
			_player._skip.button_down.emit()   # held: the ring fills and the film skips after HOLD_S
			sk = []
	for i in 30:
		await get_tree().process_frame
	var gone := get_node_or_null("PrologueFilm") == null
	print("skip probe: returned %s skipped %s film gone %s" % [res[0], res[1], gone])
	get_tree().quit(0 if res[0] and res[1] and gone else 1)
