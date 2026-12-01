# Dev (graphics thread): cost of every toy's attacks and super, move by move.
#   CPU:  godot --headless --fixed-fps 60 --rendering-method gl_compatibility --path . -s res://tools/afx_probe.gd -- rex,tree [slots]
#   GPU:  xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --resolution 640x294 --path . -s res://tools/afx_probe.gd -- rex
# Each move plays twice (cold right after the fight's warm-up, then warm).
# Prints per move: max/avg frame ms, frames over 4 ms, peak draws (GPU run),
# peak live particles, lights, fx meshes, and resource growth on the warm run.
extends SceneTree

var toys := ["rex", "tree", "rockfish", "arthur", "witch", "nightwing", "roo", "bass", "crookhook", "jackknife", "wolfgang", "payne"]
var slots := ["quick", "p0", "p1", "p2", "special"]
var rs = RenderingServer
var seen := {}   # particle node id -> frame first seen visible
var frame_no := 0
var FPS := int(OS.get_environment("PROBE_FPS")) if OS.get_environment("PROBE_FPS") != "" else 60

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "":
		toys = Array(a[0].split(","))
	if a.size() > 1 and a[1] != "":
		slots = Array(a[1].split(","))
	_go.call_deferred()

func _count(n: Node, acc: Dictionary) -> void:
	if n is Node3D and not (n as Node3D).visible:
		return
	if n is OmniLight3D or n is SpotLight3D:
		if (n as Light3D).visible and (n as Light3D).light_energy > 0.01:
			acc.lights += 1
	elif n is GPUParticles3D:
		var p := n as GPUParticles3D
		var id := p.get_instance_id()
		if not seen.has(id):
			seen[id] = frame_no
		acc.seen_ids[id] = true
		if (frame_no - int(seen[id])) / float(FPS) <= p.lifetime:
			acc.parts += p.amount
	elif n is MeshInstance3D:
		acc.meshes += 1
		if (n as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			acc.shadow_fx += 1
	elif n is Label3D:
		acc.labels += 1
	for c in n.get_children():
		_count(c, acc)

func _tally(acc: Dictionary) -> void:
	acc["seen_ids"] = {}
	_count(root, acc)
	for id in seen.keys():
		if not acc.seen_ids.has(id):
			seen.erase(id)
	acc.erase("seen_ids")

func _go() -> void:
	var foe_default := "bass"
	var root_node := Node.new()
	root.add_child(root_node)
	for hero in toys:
		var foe: String = foe_default if hero != foe_default else "rex"
		var B = load("res://scenes/battle/battle.gd")
		var b = B.new()
		b.setup({"hero": hero, "foe": foe, "arena": "haunted-forest"})
		root_node.add_child(b)
		for i in FPS * 7:
			await process_frame
		var def: Dictionary = b.chars[hero]
		var set: Array = TFStrike.strike_set(def)
		for pass_i in (1 if OS.get_environment("PROBE_ONEPASS") != "" else 2):
			for slot in slots:
				var move: Dictionary
				match slot:
					"quick": move = TFBattle.move_for(def, "quick")
					"special": move = TFBattle.move_for(def, "special")
					_:
						var k := int(String(slot).substr(1))
						if k >= set.size():
							continue
						move = set[k]
				if b.hud: b.hud.visible = false
				if b.qlayer: b.qlayer.visible = false
				b.phase = "hero"
				b.locked = true
				# reset health so nobody faints mid-probe
				var state := {"done": false}
				var res0 := Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
				var obj0 := Performance.get_monitor(Performance.OBJECT_COUNT)
				var run := func():
					if slot == "special":
						await b._special("hero", "foe", move, {}, func(): pass)
					else:
						await b._attack("hero", "foe", move, {}, func(): pass, Color(-1, 0, 0), "first")
					state.done = true
				var dts := []
				var worst_at := 0
				var peak := {"lights": 0, "parts": 0, "meshes": 0, "labels": 0, "draws": 0, "prims": 0, "shadow_fx": 0}
				var base := {"lights": 0, "parts": 0, "meshes": 0, "labels": 0, "shadow_fx": 0}
				_tally(base)
				var base_draws := 0
				for i in 4:
					await process_frame
					base_draws = maxi(base_draws, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
				var last := Time.get_ticks_usec()
				run.call()
				var f := 0
				var tail := 0
				while tail < FPS / 2 and f < FPS * 12:
					await process_frame
					var now := Time.get_ticks_usec()
					dts.append((now - last) / 1000.0)
					last = now
					f += 1
					var acc := {"lights": 0, "parts": 0, "meshes": 0, "labels": 0, "shadow_fx": 0}
					frame_no += 1
					_tally(acc)
					for k in acc:
						peak[k] = maxi(peak[k], acc[k] - base[k])
					peak.draws = maxi(peak.draws, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
					peak.prims = maxi(peak.prims, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
					if state.done:
						tail += 1
				for i in FPS * 3 / 2:
					await process_frame
				var res1 := Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
				var obj1 := Performance.get_monitor(Performance.OBJECT_COUNT)
				var mx := 0.0
				var sum := 0.0
				var over := 0
				for i in dts.size():
					sum += dts[i]
					if dts[i] > mx:
						mx = dts[i]
						worst_at = i
					if dts[i] > 4.0:
						over += 1
				print("AFX %s %s %-6s %-22s base=%d max=%.1f@%d avg=%.2f over4=%d frames=%d draws=%d prims=%d parts=%d lights=%d meshes=%d labels=%d shadowfx=%d dres=%d dobj=%d" % [
					("cold" if pass_i == 0 else "warm"), hero, slot, String(move.get("name", "")), base_draws, mx, worst_at, sum / maxf(1, dts.size()), over, dts.size(),
					peak.draws, peak.prims, peak.parts, peak.lights, peak.meshes, peak.labels, peak.shadow_fx, int(res1 - res0), int(obj1 - obj0)])
		b.queue_free()
		for i in 10:
			await process_frame
	quit()
