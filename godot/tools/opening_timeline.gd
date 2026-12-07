# Prints the opening film's shot list with each shot's timing (camera move, line start, line
# length, hold, end) and the total, as the player will run it (transitions not counted).
#   godot --headless --path godot -s res://tools/opening_timeline.gd   (TF_HERO=witch for a run)
extends SceneTree

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	for i in 2:
		await process_frame
	var Pro = load("res://cine/prologue.gd")
	var host := Node.new()
	root.add_child(host)
	var hero := OS.get_environment("TF_HERO")
	if hero == "":
		hero = "rex"
	var run := func(): await Pro.play(host, {"hero": hero, "v5": true})
	run.call()
	var player: Node = null
	for i in 2000:
		await process_frame
		var f := host.get_node_or_null("PrologueFilm")
		if f and f.get_node_or_null("Cover") == null:
			for n in f.find_children("*", "", true, false):
				if "shots" in n and "_line_on" in n:
					player = n
			if player and player.shots.size() > 0:
				break
	if player == null:
		print("no film")
		quit(1)
		return
	var total := 0.0
	for sh in player.shots:
		var n := int(sh.get("n", 0))
		var c: Dictionary = sh.get("cam", {})
		var move := float(c.get("move", 0.0))
		var L: Dictionary = player.lines.get(n, {})
		var pace: Dictionary = L.get("pace", {})
		var spoken: bool = str(L.get("text", "")) != "" and sh.get("line", true)
		var end := 0.0
		var la := 0.0
		var ll := 0.0
		if spoken:
			la = float(sh.get("line_at", move + float(sh.get("settle", pace.get("settle_s", 0.6)))))
			ll = player._voice_len(n, float(pace.get("speak_est_s", 3.0)))
			end = la + ll + float(sh.get("hold", pace.get("hold_after_s", 1.0)))
		else:
			end = float(sh.get("len", move + float(sh.get("settle", pace.get("settle_s", 0.6))) + float(sh.get("hold", pace.get("hold_after_s", 1.0)))))
		end = maxf(end, float(sh.get("min_len", 0.0)))
		total += end
		print("shot %2d%s move %4.1f line %s end %5.2f  total %6.1f  %s" % [n, "" if sh.get("line", true) else "*", move,
			("%.2f+%.2f" % [la, ll]) if spoken else "   -     ", end, total, str(sh.get("tag", ""))])
	print("TOTAL %.1f s (%d shots)" % [total, player.shots.size()])
	quit(0)
