# Dev: how the Forge Star meter climbs through real runs (board_core/forge_meter.gd).
#   godot --headless -s res://tools/forge_meter_sim.gd [-- runs]
# Plays whole boards with the real board and rules: dice 1-3, a random way at each fork,
# every fight won, events ridden. Prints the shard spaces landed on per world and the
# meter's average at each chapter gate (on arrival and once won) and at the Mountaintop.
extends SceneTree

func _initialize() -> void:
	var FM = load("res://board_core/forge_meter.gd")
	var P = load("res://board_core/progress.gd")
	var board: Dictionary = BoardData.build("rex")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7638
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 2000
	var nw: int = FM.worlds()
	var lands := []
	var at_gate := []
	var won_gate := []
	var short := []
	for w in nw:
		lands.append(0.0)
		at_gate.append(0.0)
		won_gate.append(0.0)
		short.append(0)
	var at_top := 0.0
	var gates: Array = FM.gate_ids()
	for t in n:
		var ps: Dictionary = P.new_state()
		var run := BoardLogic.new_run("rex")
		var guard := 0
		while not run.done and guard < 500:
			guard += 1
			if not BoardLogic.is_gate(board, run, run.pos):
				for h in 1 + rng.randi_range(0, 2):
					var opts := BoardLogic.options(board, run, run.pos)
					if opts.is_empty():
						break
					BoardLogic.hop(board, run, opts[rng.randi_range(0, opts.size() - 1)])
					if BoardLogic.is_gate(board, run, run.pos):
						break
			var id: int = run.pos
			if BoardLogic.is_gate(board, run, id):
				var gw: int = gates.find(id)
				if id == FM.final_gate():
					at_top += FM.fraction(ps)
					FM.catch_hunter_shard(ps)
				if gw >= 0:
					at_gate[gw] += FM.fraction(ps)
					if FM.world_light(FM.rec(ps), gw) < FM.WORLD_SHARE - 0.0001:
						short[gw] += 1
				BoardLogic.win_space(board, run)
				FM.win_gate(ps, id)
				if gw >= 0:
					won_gate[gw] += FM.fraction(ps)
				continue
			match BoardLogic.land(board, run):
				"star":
					if FM.take(ps, id):
						lands[FM.world_of(id)] += 1
				"fight":
					BoardLogic.win_space(board, run)
				"event":
					var ev: Dictionary = BoardLogic.do_event(board, run)
					if int(ev.to) >= 0:
						run.pos = int(ev.to)
	print("runs: %d, meter: %d worlds x %.0f%% + Hunter %.0f%%, shard step %.1f%%" % [n, nw, FM.WORLD_SHARE * 100, FM.HUNTER_SHARE * 100, FM.SHARD_STEP * 100])
	for w in nw:
		print("%-15s shard spaces landed %.2f | gate %-3d arrive %5.1f%%  won %5.1f%%  (short of its share on arrival: %d%%)" % [
			str(Roster.WORLDS[w].name), lands[w] / n, int(gates[w]), at_gate[w] / n * 100, won_gate[w] / n * 100, int(round(100.0 * short[w] / n))])
	print("Mountaintop arrive %.1f%%, after the catch 100%%" % (at_top / n * 100))
	quit()
