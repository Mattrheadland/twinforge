## Plays the board on its own: taps whatever button is showing (roll, fork, OK, shop,
## battle), logs each turn, and saves screenshots. Run under Xvfb with opengl3:
##   godot --rendering-driver opengl3 --path . -s res://board/tools/play_test.gd -- OUTDIR SECONDS
extends SceneTree

var game: Node
var out := "/tmp/playtest"
var limit := 240.0
var t := 0.0
var next_tap := 1.5
var next_shot := 2.0
var shots := 0
var log_lines: Array = []
var last_pos := -1
var errors := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		limit = float(args[1])
	DirAccess.make_dir_recursive_absolute(out)

func _start() -> void:
	var prog = root.get_node("Progress")
	prog.state = prog.new_state()
	Engine.time_scale = 2.0
	game = load("res://board/board_game.tscn").instantiate()
	root.add_child(game)

func _process(dt: float) -> bool:
	if game == null:
		_start()
		return false
	var real := dt / Engine.time_scale
	t += real
	if game.run is Dictionary and game.run.has("pos") and game.board is Dictionary and game.board.has("spaces"):
		var p: int = game.run.pos
		if p != last_pos:
			last_pos = p
			var sp: Dictionary = game.board.spaces[p]
			var prog = root.get_node("Progress")
			var rec: Dictionary = prog.toy_rec(prog.state, game.hero_id)
			_log("t=%.0f pos=%d world=%d type=%s stars=%d wins=%d tier=%d items=%s" % [t, p, sp.world, sp.type, int(prog.state.stars), int(rec.wins), prog.tier_for_wins(int(rec.wins)), str(game.run.items)])
	if t > next_tap:
		next_tap = t + 0.45
		_tap()
	if t > next_shot:
		next_shot = t + 6.0
		_shot()
	if t > limit or (game.run is Dictionary and game.run.get("done", false) and t > 10):
		_shot()
		_log("END t=%.0f done=%s" % [t, str(game.run.get("done", false))])
		var f := FileAccess.open(out + "/log.txt", FileAccess.WRITE)
		f.store_string("\n".join(log_lines))
		return true
	return false

func _log(s: String) -> void:
	print(s)
	log_lines.append(s)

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
		if tx in ["Book", "Map", "Toys"] or b.modulate.a < 0.5:
			continue
		if b.has_meta("buy"):
			pick = b # buy what we can afford
			break
		if pick == null:
			pick = b
	if pick:
		if pick.text == "This way!" or pick.has_meta("buy") or pick.text in ["Wow!", "OK!"]:
			_log("  tap '%s'" % pick.text)
			if pick.text == "Wow!":
				_shot()
		pick.pressed.emit()

func _shot() -> void:
	var img := root.get_viewport().get_texture().get_image()
	if img:
		img.save_png("%s/s%03d.png" % [out, shots])
		shots += 1
