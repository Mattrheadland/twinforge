## The board inside the game, played by itself: boots the game straight onto the board
## (TF_QUERY="scene=board&auto"), taps the board's buttons, lets the game's own fight
## play itself (?auto), and checks the board comes back with the turn carried on.
## Run under Xvfb with opengl3:
##   TF_QUERY="scene=board&auto" godot --rendering-driver opengl3 --path . -s res://board/tools/port_loop.gd -- OUTDIR LOOPS SECONDS
extends SceneTree

var out := "/tmp/port_loop"
var loops := 2
var limit := 400.0
var t := 0.0
var next_tap := 3.0
var shots := 0
var fights := 0
var returns := 0
var last_screen := ""
var started := false
var board_seen := 0.0
var beat := 0.0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: loops = int(a[1])
	if a.size() > 2: limit = float(a[2])
	DirAccess.make_dir_recursive_absolute(out)

func _process(dt: float) -> bool:
	if not started:
		started = true
		var prog = root.get_node("Progress")
		prog.state = prog.new_state()
		change_scene_to_file("res://scenes/boot/boot.tscn")
		return false
	t += dt
	var g = root.get_node("Game")
	var screen: String = g.current_name
	if screen != last_screen:
		print("SCREEN %s t=%.1f" % [screen, t])
		if last_screen == "board" and screen in ["vs", "battle"]:
			fights += 1
			_shot("fight%d_board_before" % fights)
		if screen == "board" and last_screen == "battle":
			returns += 1
			board_seen = t
		last_screen = screen
	if t > beat:
		beat = t + 15.0
		var cur = g.current
		var ph = cur.get("phase") if cur and is_instance_valid(cur) else null
		print("BEAT t=%.0f fps=%d screen=%s phase=%s paused=%s" % [t, Engine.get_frames_per_second(), screen, str(ph), str(paused)])
		if screen == "board" and cur and cur.get("game"):
			var bs: Array = []
			_buttons(root, bs)
			var names := []
			for b in bs: names.append("%s(%.1f)" % [b.text, b.modulate.a])
			print("  busy=%s buttons=%s" % [str(cur.game.get("busy")), ", ".join(names)])
	if screen == "board" and returns > 0 and board_seen > 0.0 and t > board_seen + 4.0:
		_shot("fight%d_board_after" % returns)
		board_seen = 0.0
		if returns >= loops:
			print("LOOP_OK fights=%d returns=%d t=%.0f" % [fights, returns, t])
			return true
	if screen == "board" and t > next_tap:
		next_tap = t + 0.5
		_tap()
	if t > limit:
		_shot("timeout")
		print("LOOP_TIMEOUT fights=%d returns=%d screen=%s" % [fights, returns, screen])
		return true
	return false

func _buttons(n: Node, acc: Array) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	if n is Button and not (n as Button).disabled:
		acc.append(n)
	for c in n.get_children():
		_buttons(c, acc)

func _tap() -> void:
	var bs: Array = []
	_buttons(root, bs)
	var pick: Button = null
	for b in bs:
		var tx: String = b.text
		if tx in ["Book", "Map", "Toys", "Home"] or b.modulate.a < 0.5:
			continue
		if pick == null:
			pick = b
	if pick:
		pick.pressed.emit()

func _shot(name: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	if img:
		img.save_png("%s/%02d_%s.png" % [out, shots, name])
		shots += 1
