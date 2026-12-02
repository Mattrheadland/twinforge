extends Node
## Probe: a tap and SKIP mid-shot in an arrival film (any chapter: TF_PROBE_SCENE, default ch2).
## Taps at TF_TAP="shot:secs" (fires what the shot still owes, the fire_all path) and holds SKIP
## at TF_SKIP="shot:secs" (a hold of about 1 s skips the whole film; a short tap only moves on a
## line, tools/arrival_line_skip_probe.gd). Arrival.play must return skipped=true and the film
## must be gone, with no errors from shots that were cut short.
##   TF_PROBE_SCENE=ch2 TF_TAP=2:3.0 TF_SKIP=5:4.0 TF_PROBE_HERO=payne \
##   godot --headless --path godot res://tools/arrival_skip_probe.tscn
## Defaults (no TF_TAP / TF_SKIP): tap in shot 2 at 3.0 s, SKIP held in shot 5 at 4.0 s.
var _player: Node

func _ready() -> void:
	_go.call_deferred()

func _parse(v: String, dflt: Array) -> Array:
	if not ":" in v:
		return dflt
	return [int(v.split(":")[0]), float(v.split(":")[1])]

func _go() -> void:
	var scene := OS.get_environment("TF_PROBE_SCENE") if OS.get_environment("TF_PROBE_SCENE") != "" else "ch2"
	var hero := OS.get_environment("TF_PROBE_HERO") if OS.get_environment("TF_PROBE_HERO") != "" else "rex"
	var tap := _parse(OS.get_environment("TF_TAP"), [2, 3.0])
	var sk := _parse(OS.get_environment("TF_SKIP"), [5, 4.0])
	var res := [false, false]
	var run := func():
		res[1] = await Arrival.play(self, scene, {"hero": hero})
		res[0] = true
	run.call()
	var frames := 0
	var tapped := false
	var held := false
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
			tapped = true
		if not sk.is_empty() and n == sk[0] and _player._t >= sk[1]:
			print("skip probe: SKIP held in shot %d at %.2f" % [n, _player._t])
			_player._skip.button_down.emit()   # held: the ring fills and the film skips after HOLD_S
			sk = []
			held = true
	for i in 30:
		await get_tree().process_frame
	var gone := get_node_or_null(Arrival.layer_name(scene)) == null
	print("skip probe: %s as %s: tapped %s, held %s, returned %s skipped %s film gone %s" % [scene, hero, tapped, held, res[0], res[1], gone])
	get_tree().quit(0 if res[0] and res[1] and gone and held else 1)
