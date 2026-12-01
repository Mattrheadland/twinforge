# The party board inside the game. The board's own code and art live under
# res://board/ (and res://board_core/ for its save rules). On the web the art
# comes as a second download, board.pck, next to the game's own pack, so neither
# file passes GitHub's size limit; it's fetched and mounted the first time the
# board opens, behind a loading cover.
#
# Fights go through the game's own battle: Game.start_battle(from = "board").
# The board waits, parked and paused under a holder off the root, while the fight
# runs (the same idea as the battle keeping its forest), and Game hands the result back through
# setup(args).result, which picks the turn up where it stopped.
extends Node

const BOARD_GAME := "res://board/board_game.gd"
const SLOT_PICK := preload("res://scenes/board/slot_pick.gd")
const PACK := "board.pck"
# a file only the board's pack has: the board's code ships in the game's pack (so its
# class names are known), its art in board.pck
const PACK_MARK := "res://board/baked/shore.png"

static var _mounted := false
static var _keep: Node = null     # the board, parked while its fight runs

var _args := {}
var game: Node
var _pending := {}                # the board's battle request while a fight runs
var _cover: CanvasLayer
var _bar: ProgressBar
var _note: Label
var _req: HTTPRequest
var _why := ""   # what went wrong, shown small under the message so a phone screenshot says why

func setup(args: Dictionary) -> void:
	_args = args

# A board parked from a fight that was quit belongs to the player who was playing:
# on a switch of player or a start-over it's let go, not resumed for someone else.
static func drop_kept() -> void:
	if _keep and is_instance_valid(_keep):
		var h := _keep.get_parent()
		_keep.queue_free()
		if h and h.name == "KeptBoard":
			h.queue_free()
	_keep = null

# The board's screens are laid out for a 1280 x 720 canvas (the game's are 1920 x 1080);
# it lays the canvas out that way while it's up and gives the game's back when it goes.
const BOARD_CANVAS := Vector2i(1280, 720)
var _canvas_before := Vector2i.ZERO
var _scale3d_before := 1.0

func _enter_tree() -> void:
	var root := get_tree().root
	_canvas_before = root.content_scale_size
	_scale3d_before = root.scaling_3d_scale
	root.content_scale_size = BOARD_CANVAS

func _exit_tree() -> void:
	var root := get_tree().root
	if _canvas_before != Vector2i.ZERO:
		root.content_scale_size = _canvas_before
	root.scaling_3d_scale = _scale3d_before

func _ready() -> void:
	Sound.stop_music()
	if _keep and is_instance_valid(_keep):
		_resume(_keep)
		return
	_keep = null
	if not await _mount():
		return
	# three save slots: pick one (or start a new board) each time the board opens
	if not _args.has("result"):
		var pick: int = await SLOT_PICK.choose(self)
		if pick < 0 or not is_inside_tree():
			if is_inside_tree():
				Game.goto("modes")
			return
		Progress.use_slot(Progress.state, pick)
		Progress.save_game()
	game = load(BOARD_GAME).new()
	game.name = "BoardGame"
	add_child(game)
	_hook_home()

# Hooks the board up to this screen: its fights and its Home button. Run again when
# the board comes back from a fight, because the screen it was hooked to is gone.
func _hook_home() -> void:
	if not game.battle_requested.is_connected(_on_battle):
		game.battle_requested.connect(_on_battle)
	var hud = game.get("hud")
	if hud and hud.has_signal("home_pressed") and not hud.home_pressed.is_connected(_home):
		hud.home_pressed.connect(_home)

func _home() -> void:
	if game.get("busy") or game.get("extra_roll"):
		return
	Sound.sfx("select")
	Game.goto("modes")

# ---------------------------------------------------------------- fights

func _on_battle(req: Dictionary) -> void:
	_pending = req
	var hero := String(req.get("hero", "rex"))
	if Data.toy_model(hero).is_empty():
		hero = String(Data.playable_ids()[0]) if Data.playable_ids().size() > 0 else "rex"
	# the last boss is fought on the Star Bridge (story chapter 6), the rest in their world's arena
	var arena := "star-bridge" if bool(req.get("final", false)) and Data.arenas.get("arenas", {}).has("star-bridge") else arena_of(req.get("world", 0))
	Game.start_battle({"hero": hero, "foe": board_foe(String(req.get("foe", ""))), "arena": arena,
		"boss": bool(req.get("boss", false)), "from": "board"})

## The fight's foe for a board foe. Bosses are game toys and minions fight as
## themselves (scenes/battle/minion_fighter.gd); an unknown minion falls back to
## the toy it serves.
static func board_foe(foe: String) -> String:
	if not Data.toy_model(foe).is_empty() or Data.minions.has(foe):
		return foe
	var m: Dictionary = Roster.MINIONS.get(foe, {})
	var boss := String(m.get("boss", ""))
	if boss != "" and not Data.toy_model(boss).is_empty():
		return boss
	return Game.opponent_for("")

## The board's worlds are the game's arenas with the same ids.
static func arena_of(world) -> String:
	if world is String and Data.arenas.get("arenas", {}).has(world):
		return world
	var i := int(world)
	if i >= 0 and i < Roster.WORLDS.size():
		return String(Roster.WORLDS[i].id)
	return "haunted-forest"

## The board's result shape from the game's fight result.
static func board_result(r: Dictionary) -> Dictionary:
	return {"won": String(r.get("result", "")) == "win", "exchanges": int(r.get("turns", 0)),
		"stars": int(r.get("stars", 0)), "xp": int(r.get("xp", 0))}

# Game.goto calls this just before it frees the screen. While a fight is pending the
# board waits in the tree, parked under a holder off the root: paused, hidden, with
# its sky and light pulled out (only one environment may be live) and its screens
# turned off, so it comes back exactly as it was. Kept in the tree, not taken out,
# because the turn's own coroutines keep waiting on the tree's frames meanwhile.
func release() -> void:
	if not (game and is_instance_valid(game)) or _pending.is_empty():
		return
	var holder := Node.new()
	holder.name = "KeptBoard"
	holder.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().root.add_child(holder)
	game.reparent(holder, false)
	if game is Node3D:
		(game as Node3D).visible = false
	var parked := {"hidden": [], "layers": [], "envs": []}
	_park(game, parked)
	holder.set_meta("parked", parked)
	_keep = game

static func _park(n: Node, parked: Dictionary) -> void:
	for c in n.get_children():
		if c is WorldEnvironment:
			parked.envs.append([c, n])
			n.remove_child(c)
			continue
		if c is CanvasLayer:
			if (c as CanvasLayer).visible:
				(c as CanvasLayer).visible = false
				parked.layers.append(c)
		elif c is Node3D and not (n is Node3D):
			# a 3D branch under a plain node (the light rig) doesn't take the board's hiding
			if (c as Node3D).visible:
				(c as Node3D).visible = false
				parked.hidden.append(c)
		elif c is Camera3D and (c as Camera3D).current:
			(c as Camera3D).current = false
		_park(c, parked)

func _resume(g: Node) -> void:
	game = g
	_keep = null
	var holder := game.get_parent()
	var parked: Dictionary = holder.get_meta("parked", {}) if holder else {}
	game.reparent(self, false)
	if game is Node3D:
		(game as Node3D).visible = true
	for e in parked.get("envs", []):
		if is_instance_valid(e[0]) and is_instance_valid(e[1]):
			e[1].add_child(e[0])
	for l in parked.get("layers", []):
		if is_instance_valid(l):
			l.visible = true
	for h in parked.get("hidden", []):
		if is_instance_valid(h):
			h.visible = true
	if holder and holder.name == "KeptBoard":
		holder.queue_free()
	_hook_home()
	if game.get("cam") is Camera3D:
		(game.cam as Camera3D).make_current.call_deferred()
	# a fight left without a result (quit to the menu) counts as a good try
	var r: Dictionary = _args.get("result", {})
	game.battle_done.call_deferred(board_result(r))

# ---------------------------------------------------------------- the board's pack

func _mount() -> bool:
	if _mounted or ResourceLoader.exists(PACK_MARK):
		_mounted = true
		return true
	_show_cover()
	var path := await _fetch_pack()
	if path != "":
		if not ProjectSettings.load_resource_pack(path, false):
			_why = "pack would not open"
		elif not ResourceLoader.exists(PACK_MARK):
			_why = "pack opened but the board art is missing"
		else:
			_mounted = true
			_cover.queue_free()
			return true
	_note.text = "The board didn't load. Check the connection and try again."
	var why := Glass.label("Details: " + (_why if _why != "" else "unknown"), 26, Color(1, 1, 1, 0.7), 4)
	why.position = Vector2(0, 560)
	why.size = Vector2(1920, 50)
	_cover.add_child(why)
	if _bar:
		_bar.visible = false
	var again := Glass.pill("TRY AGAIN", Color("#2E9E44"), Vector2(420, 120), 56)
	again.position = Vector2(960 - 440, 760)
	again.pressed.connect(func(): Game.goto("board", _args))
	_cover.add_child(again)
	var back := Glass.pill("BACK", Color("#3E7FE0"), Vector2(360, 120), 56)
	back.position = Vector2(960 + 40, 760)
	back.pressed.connect(func(): Game.goto("modes"))
	_cover.add_child(back)
	return false

# Where board.pck is: next to index.pck on the web (fetched into memory, not the
# saved user folder), or a path from TF_BOARD_PCK for native test runs.
func _fetch_pack() -> String:
	if not OS.has_feature("web"):
		var p := OS.get_environment("TF_BOARD_PCK")
		return p if p != "" and FileAccess.file_exists(p) else ""
	var dest := "/tmp/" + PACK
	# On the web the pack is fetched by the page itself and handed straight to the game's
	# file system, so the 100 MB never passes through the game's own memory. Going through
	# the game (HTTPRequest -> a byte array -> a file) held two or three copies at once in
	# memory that can only grow, and an iPhone refused it.
	var ok := str(JavaScriptBridge.eval("""(() => {
		if (typeof engine === 'undefined' || !engine.copyToFS) return 'no';
		const st = window.tfBoard = { state: 'run', got: 0, total: 0, err: '' };
		(async () => {
			const r = await fetch(new URL(window.tfBoardPck || '%s', location.href).href);   // the page names the shared, hashed copy
			if (!r.ok) throw new Error('server said ' + r.status);
			st.total = +(r.headers.get('content-length') || 0);
			const rd = r.body.getReader();
			let buf = st.total > 0 ? new Uint8Array(st.total) : null, parts = [];
			for (;;) {
				const { done, value } = await rd.read();
				if (done) break;
				if (buf && st.got + value.length <= buf.length) buf.set(value, st.got);
				else { if (buf) { parts.push(buf.subarray(0, st.got)); buf = null; } parts.push(value); }
				st.got += value.length;
			}
			if (!buf) { buf = new Uint8Array(st.got); let o = 0; for (const p of parts) { buf.set(p, o); o += p.length; } parts = null; }
			else if (st.got < buf.length) throw new Error('download stopped at ' + st.got + ' of ' + buf.length);
			engine.copyToFS('%s', buf.buffer);
			buf = null;
			st.state = 'done';
		})().catch((e) => { st.state = 'fail'; st.err = String((e && e.message) || e).slice(0, 120); });
		return 'yes';
	})()""" % [PACK, dest], true))
	if ok != "yes":
		return await _fetch_pack_http(dest)
	var t := 0.0
	while true:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t < 0.2:
			continue
		t = 0.0
		var st := str(JavaScriptBridge.eval("(() => { const s = window.tfBoard || {}; return [s.state, s.got, s.total, s.err].join('|'); })()", true)).split("|")
		if st.size() < 4:
			_why = "lost track of the download"
			return ""
		if _bar and float(st[2]) > 0.0:
			_bar.value = clampf(float(st[1]) / float(st[2]), 0.0, 1.0)
		if st[0] == "done":
			return dest if FileAccess.file_exists(dest) else _fail("saved file missing")
		if st[0] == "fail":
			return _fail("download: " + st[3] + " (" + str(int(float(st[1]) / 1048576.0)) + " MB in)")
	return ""

func _fail(why: String) -> String:
	_why = why
	return ""

# The old way, kept for a page without the engine handle: through the game's own memory.
func _fetch_pack_http(dest: String) -> String:
	var url := str(JavaScriptBridge.eval("new URL(window.tfBoardPck || '%s', location.href).href" % PACK, true))
	DirAccess.make_dir_recursive_absolute("/tmp")
	_req = HTTPRequest.new()
	# the web build's HTTPRequest leaves download_file empty, so take the body and write it
	_req.download_chunk_size = 1 << 20
	_req.timeout = 0.0
	add_child(_req)
	if _req.request(url) != OK:
		return _fail("request did not start")
	var res: Array = await _req.request_completed
	_req.queue_free()
	_req = null
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS or int(res[1]) != 200:
		return _fail("http result %d code %d" % [int(res[0]), int(res[1])])
	var f := FileAccess.open(dest, FileAccess.WRITE)
	if f == null:
		return _fail("could not write the file")
	f.store_buffer(res[3])
	f.close()
	return dest

func _show_cover() -> void:
	_cover = CanvasLayer.new()
	_cover.layer = 50
	Glass.center_layer(_cover)
	add_child(_cover)
	var back := CanvasLayer.new()
	back.layer = 49
	add_child(back)
	back.add_child(Backdrop.new())
	var title := Glass.label("PARTY BOARD", 110, Glass.GOLD, 26)
	title.position = Vector2(0, 300)
	title.size = Vector2(1920, 150)
	_cover.add_child(title)
	_note = Glass.label("Unpacking the toy box...", 44, Color.WHITE, 10)
	_note.position = Vector2(0, 470)
	_note.size = Vector2(1920, 70)
	_cover.add_child(_note)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.position = Vector2(960 - 400, 580)
	_bar.size = Vector2(800, 34)
	_bar.max_value = 1.0
	_cover.add_child(_bar)
	back.set_meta("cover_back", true)
	_cover.tree_exited.connect(back.queue_free)

func _process(_dt: float) -> void:
	if _req and _bar:
		var total := _req.get_body_size()
		_bar.value = float(_req.get_downloaded_bytes()) / float(total) if total > 0 else 0.0
