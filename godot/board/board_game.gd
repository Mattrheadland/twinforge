## The party board, played. Rolls, hops, forks, landings, events, boss arrivals,
## battles (handed to the fight screen through battle_requested, or a stand-in),
## rewards and evolutions. Rules live in BoardLogic/Progress; this file only plays them.
class_name BoardGame
extends Node3D

## Asks the fight screen for a battle. req: {hero, foe, giant, boss, final, world, space}.
## The handler must call battle_done(result) when it ends; result: {won, exchanges, boss}.
signal battle_requested(req: Dictionary)
signal _battle_finished(result: Dictionary)
signal _film_over

const CAM_OFFSET := Vector3(0, 7.2, 9.6)
const CAM_LOOK := Vector3(0, 0.6, -1.6)

var board: Dictionary
var run: Dictionary
var hero_id := "rex"
var world: BoardWorld
var hud: BoardHUD
var cam: Camera3D
var token: Node3D
var die: Node3D
var count3d: Label3D
var figures := {}       # space id -> Node3D (minion figure or boss model)
var arrows: Array = []
var rnd := RandomNumberGenerator.new()
var cam_mode := "follow" # follow | roam | shot
# free look (the Map button): where the camera looks and how far back it stands
var roam_center := Vector3.ZERO
var roam_dist := 34.0
var roam_min := Vector3.ZERO
var roam_max := Vector3.ZERO
var _touches := {}      # finger index -> screen position, while looking around
var _pinch_d := 0.0
var _pinch_mid := Vector2.ZERO
var cam_target_pos := Vector3.ZERO
var cam_target_look := Vector3.ZERO
var cam_look := Vector3.ZERO
var busy := false
var extra_roll := false   # waiting on a Lucky space's extra roll: menus stay shut
var music: AudioStreamPlayer
var voice: AudioStreamPlayer
var sfx_pool: Array = []
var sfx_base_db := -4.0
var voice_keys := {}
var said_turn := 0
var last_world := -1
var minigame_turn := 0
var trail: CPUParticles3D
var warmed := false
var streams := {}       # audio name -> AudioStream (music and effects, loaded once)
var voice_streams := {} # voice key -> AudioStream (loaded once)
var die_meshes := {}    # golden (bool) -> MeshInstance3D, both built once
var star_mesh: Mesh
var arrow_mesh: Mesh
var shock_mesh: TorusMesh
var frozen: Dictionary = {} # set while an overlay covers the board (see _freeze_board)
var still_vp: SubViewport   # renders the board's still for _freeze_board (kept, reused)
var still_cam: Camera3D
static var _reserved := false
# a headless run has no renderer to say what's on screen, so figures never rest there
var _renders := DisplayServer.get_name() != "headless"

func _ready() -> void:
	rnd.randomize()
	_audio()
	hud = BoardHUD.new()
	add_child(hud)
	hud.roll_pressed.connect(_on_roll)
	hud.book_pressed.connect(_on_book)
	hud.map_pressed.connect(_on_map)
	hud.hero_pressed.connect(_on_heroes)
	cam = Camera3D.new()
	cam.fov = 52
	cam.far = 600
	add_child(cam)
	cam.current = true
	if _is_web():
		_fit_3d_resolution()
		get_tree().root.size_changed.connect(_fit_3d_resolution)
	var st: Dictionary = Progress.state
	hero_id = str(st.get("hero", "rex"))
	if not Roster.HEROES.has(hero_id):
		hero_id = "rex"
	var sv := get_node_or_null("/root/Save")
	if sv and sv.data is Dictionary and not TFStory.can_play(sv.data, hero_id):
		hero_id = "rex"   # a starter: always home
		for id in Roster.HEROES.keys():
			if TFStory.can_play(sv.data, id):
				hero_id = id
				break
	start_board(hero_id)

func _is_web() -> bool:
	return OS.has_feature("web") or OS.get_environment("TF_WEB_TEST") != ""

## Render the 3D board below native resolution on a phone's large canvas (same rule as
## the fight scene); the UI stays sharp because it is drawn separately.
func _fit_3d_resolution() -> void:
	if not is_inside_tree():
		return # waiting off the tree while a fight runs
	var w := float(DisplayServer.window_get_size().x)
	var top := 1.0 if (OS.has_feature("web_ios") or OS.has_feature("web_android")) else 0.8   # phones: full size, see battle.gd
	get_viewport().scaling_3d_scale = clampf(1800.0 / maxf(w, 1.0), 0.5, top)

# ------------------------------------------------------------------ setup

func start_board(hero: String) -> void:
	busy = true   # ROLL stays off until the first turn starts
	if hud:
		hud.show_roll(false)
	hero_id = hero
	Progress.state["hero"] = hero
	for f in figures.values():
		if is_instance_valid(f):
			f.queue_free()
	figures.clear()
	board = BoardData.build(hero)
	var runs: Dictionary = Progress.state.get("board_runs", {})
	var saved = runs.get(hero, null)
	# a finished board starts fresh next time, so it can be played again with the same toy
	BoardLogic.upgrade(saved, board)
	run = saved if BoardLogic.valid(saved, board) and not bool(saved.get("done", false)) else BoardLogic.new_run(hero)
	# The world (islands, sea, sky, gates) is the same for every toy: build it once and,
	# on a toy switch, only set its gates to this run's state.
	var opened := {"drawbridge": bool(run.flags.get("drawbridge", false)), "lilies": bool(run.flags.get("lilies", false)), "key": false}
	for k in run.flags.keys():
		if str(k).begins_with("key_used_"):
			opened["key"] = true
	if world == null:
		world = BoardWorld.new()
		add_child(world)
		world.setup(board)
		for lock in ["drawbridge", "lilies", "key"]:
			if opened[lock]:
				world.set_open(lock, true, true)
	else:
		for lock in world.gates.keys():
			var want: bool = opened.get(lock, false)
			if bool(world.gates[lock].open) != want:
				world.set_open(lock, want, true)
				if lock == "lilies" and not want:
					# a freshly built world keeps the sunk pads hidden
					for n: Node3D in world.lily_nodes:
						n.visible = false
	_place_figures()
	_dim_shards()
	_make_token()
	_make_die()
	var sp: Dictionary = board.spaces[run.pos]
	token.global_position = _stand(sp.pos)
	last_world = sp.world
	_snap_camera()
	_refresh_hud()
	if not warmed and OS.get_environment("TF_NOWARM") == "":
		await _warm_up()
	warmed = true
	_play_music("board")
	await get_tree().create_timer(0.5).timeout
	if run.done:
		hud.tap_card("You won the whole board!", "Pick another toy to play again.", UIStyle.GOLD)
	await _story_start(sp)
	await _forge_next()
	_turn()

# ------------------------------------------------------------------ warm-up

## Compile every material, mesh and particle program the board will show, once, behind a
## loading cover, so nothing hitches the first time it appears (a new world, a star, the
## boss shockwave, the trail, the evolution, a minigame). Same idea as the fight scene's.
func _warm_up() -> void:
	if _is_web():
		_reserve_memory()
	var cover := CanvasLayer.new()
	cover.layer = 100
	add_child(cover)
	var bg := ColorRect.new()
	bg.color = Color(0.078, 0.067, 0.102)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	cover.add_child(bg)
	var l := UIStyle.label("Getting the board ready...", 64, UIStyle.GOLD, 12)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cover.add_child(l)
	await get_tree().process_frame
	cam_mode = "shot"
	# 1. every world, from the map view and from close by (ground, props, scatter, glow,
	#    figures and bosses, water and sky as they look there)
	for wi in BoardData.WORLD_DEFS.size():
		var o: Vector3 = BoardData.WORLD_DEFS[wi].origin
		_warm_view(o + Vector3(0, 24, 25), o + Vector3(0, 0, -1))
		await get_tree().process_frame
		await get_tree().process_frame
		_warm_view(BoardData.at(o, -6, 7, 13), BoardData.at(o, -3, 0.5, 3))
		await get_tree().process_frame
	# 2. everything that only appears on an event, in front of the camera at the token
	var at := token.global_position
	_warm_view(at + CAM_OFFSET, at + CAM_LOOK)
	var temp: Array[Node] = []
	die.visible = true
	die.global_position = at + Vector3(0, 2.4, 0)
	die.scale = Vector3.ONE
	for g in die_meshes:
		var dm: MeshInstance3D = die_meshes[g]
		dm.visible = true
		dm.position = Vector3(-0.6 if g else 0.6, 0, 0)
	var star := Art.mesh_instance(_star_mesh(), Art.glow_mat(UIStyle.GOLD, 1.6), self, at + Vector3(1.4, 1.6, 0))
	temp.append(star)
	var arrow := _arrow(at + Vector3(-1.4, 0, 0))
	temp.append(arrow)
	_shockwave(at)
	var trail_was := trail.emitting
	trail.emitting = true
	count3d.text = "0123456" # rasterise the count's digits once
	count3d.visible = true
	# every toy, as a board figure and with the top gear (ring, sparks, cape, crown, aura)
	var ids: Array = Roster.HEROES.keys()
	for i in ids.size():
		var hf := Figures.hero(str(ids[i]), 1.35)
		add_child(hf)
		hf.global_position = at + Vector3((i - (ids.size() - 1) * 0.5) * 0.9, 0, 1.6)
		temp.append(hf)
		if str(ids[i]) == hero_id:
			Figures.set_gear(hf, 3)
	# a creature's poof cloud
	var mf := Minions.build("rexlet")
	add_child(mf)
	mf.global_position = at + Vector3(0, 0, 1.0)
	if mf.has_method("poof"):
		mf.poof()
	# the evolution scene (built here once, reused by every evolution) and the minigame
	# stages, drawn under the cover
	Evolution.prepare(self)
	var stages := Minigames.prewarm(cover)
	for n in stages:
		if n.is_inside_tree():
			cover.move_child(n, 0)
	await Evolution.warm(self, hero_id, 4)
	# 3. every book and picker portrait, rendered together, so the book never renders one
	await Figures.prewarm_portraits(self, Roster.all_book_ids() + Roster.HEROES.keys())
	# the board still that minigames and evolutions sit on (allocates its render target)
	_freeze_board(true)
	await get_tree().process_frame
	_freeze_board(false)
	# 4. the board's songs and sound effects: on a phone a sound's first play decodes the
	#    whole file at once (the boss song stalled the boss reveal), so decode them here
	if _is_web():
		for st in streams.values():
			if st and not AudioServer.is_stream_registered_as_sample(st):
				AudioServer.register_stream_as_sample(st)
	# put it all back
	for n in temp:
		if is_instance_valid(n):
			n.queue_free()
	for n in stages:
		if is_instance_valid(n):
			if n.is_inside_tree():
				n.queue_free()
			else:
				n.free()
	die.visible = false
	for g in die_meshes:
		var dm: MeshInstance3D = die_meshes[g]
		dm.visible = false
		dm.position = Vector3.ZERO
	trail.emitting = trail_was
	count3d.visible = false
	cam_mode = "follow"
	_snap_camera()
	await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(bg, "color:a", 0.0, 0.25)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.2)
	tw.tween_callback(cover.queue_free)

func _warm_view(pos: Vector3, look: Vector3) -> void:
	cam_target_pos = pos
	cam_target_look = look
	cam.global_position = pos
	cam_look = look
	cam.look_at(look, Vector3.UP)
	world.follow(cam)

## Grow the page's memory once behind the cover (as the fight scene does): web memory
## only grows, and growing it mid-game can stall a phone.
func _reserve_memory() -> void:
	if _reserved:
		return
	_reserved = true
	var block := PackedByteArray()
	block.resize(128 * 1048576)
	block.clear()

## While a full-screen overlay (minigame, evolution) covers the board, stop drawing and
## animating the 3D board: render one still of it into a texture (no GPU readback), show
## that under the HUD, and turn the main viewport's 3D off, all in the same frame (the
## still's viewport is drawn before the main one, so the board is drawn once that frame
## and never again until on=false puts it all back).
func _freeze_board(on: bool) -> void:
	var main := get_viewport()
	if on:
		if not frozen.is_empty():
			return
		if still_vp == null:
			still_vp = SubViewport.new()
			still_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			still_cam = Camera3D.new()
			still_vp.add_child(still_cam)
			add_child(still_vp)
			still_vp.world_3d = main.find_world_3d()
			still_cam.current = true
		still_vp.size = DisplayServer.window_get_size()
		still_vp.msaa_3d = main.msaa_3d
		still_vp.screen_space_aa = main.screen_space_aa
		still_vp.scaling_3d_mode = main.scaling_3d_mode
		still_vp.scaling_3d_scale = main.scaling_3d_scale
		still_cam.fov = cam.fov
		still_cam.near = cam.near
		still_cam.far = cam.far
		still_cam.h_offset = cam.h_offset
		still_cam.v_offset = cam.v_offset
		still_cam.environment = cam.environment
		still_cam.attributes = cam.attributes
		still_cam.global_transform = cam.global_transform
		still_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var still := TextureRect.new()
		still.texture = still_vp.get_texture()
		still.set_anchors_preset(Control.PRESET_FULL_RECT)
		still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		still.stretch_mode = TextureRect.STRETCH_SCALE
		still.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.root.add_child(still)
		hud.root.move_child(still, 0)
		frozen = {"still": still}
		main.disable_3d = true
		for n in _board_nodes():
			n.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		if frozen.is_empty():
			return
		main.disable_3d = false
		for n in _board_nodes():
			n.process_mode = Node.PROCESS_MODE_INHERIT
		(frozen.still as Node).queue_free()
		frozen = {}

## The animated parts of the 3D board (world, token, creature figures).
func _board_nodes() -> Array[Node]:
	var out: Array[Node] = []
	if world:
		out.append(world)
	if token:
		out.append(token)
	for f in figures.values():
		if is_instance_valid(f):
			out.append(f)
	return out

func _make_token() -> void:
	if token:
		token.queue_free()
	token = Figures.hero(hero_id, 1.35)
	add_child(token)
	var fx := (world.get_node_or_null("MapFx") as MapFx) if world else null
	if fx:
		fx.fit_token(float(token.get_meta("height", 1.35)))
	Figures.set_gear(token, Progress.shown_tier(Progress.state, hero_id))
	count3d = Label3D.new()
	count3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	count3d.font = UIStyle.font()
	count3d.font_size = 220
	count3d.outline_size = 40
	count3d.outline_modulate = UIStyle.INK
	count3d.pixel_size = 0.005
	count3d.position = Vector3(0, maxf(2.6, _token_h() + 0.7), 0)
	count3d.no_depth_test = true
	count3d.visible = false
	token.add_child(count3d)
	if trail:
		trail.queue_free()
	trail = CPUParticles3D.new()
	trail.amount = 24
	trail.lifetime = 0.8
	trail.emitting = int(run.items.get("trail", 0)) > 0
	var sm := SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.14
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = Art.glow_mat(Color("#FFE27A"), 3.0)
	trail.mesh = sm
	trail.local_coords = false
	trail.direction = Vector3.UP
	trail.spread = 60
	trail.initial_velocity_min = 0.3
	trail.initial_velocity_max = 0.8
	trail.gravity = Vector3(0, -0.5, 0)
	trail.color_ramp = _fade_ramp()
	trail.position = Vector3(0, 0.3, 0)
	token.add_child(trail)

func _fade_ramp() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	return g

func _make_die() -> void:
	if die:
		return # built once; both faces sets live under it
	die = Node3D.new()
	add_child(die)
	die.visible = false
	for golden in [false, true]:
		var mi := _build_die_mesh(golden)
		mi.visible = false
		die_meshes[golden] = mi

## Show the white or the golden die (both meshes are built once, in _make_die).
func _show_die_mesh(golden: bool) -> void:
	for g in die_meshes:
		var mi: MeshInstance3D = die_meshes[g]
		mi.visible = g == golden

func _build_die_mesh(golden: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := Color("#FFC21A") if golden else Color("#FFFFFF")
	var pipc := Color("#E8473A") if not golden else Color("#5A2E0A")
	Art.add_bevel_box(st, Vector3.ZERO, Vector3.ONE * 0.9, 0.16, body)
	# faces: +Z, -Z, +X, -X, +Y, -Y
	var vals := _die_values(golden)
	var faces := [Basis(), Basis(Vector3.UP, PI), Basis(Vector3.UP, PI / 2), Basis(Vector3.UP, -PI / 2), Basis(Vector3.RIGHT, -PI / 2), Basis(Vector3.RIGHT, PI / 2)]
	for f in 6:
		var b: Basis = faces[f]
		for p in _pip_layout(vals[f]):
			var pos: Vector3 = b * Vector3(p.x * 0.24, p.y * 0.24, 0.452)
			Art.add_prism(st, pos, 0.1, 0.1, 0.02, 12, pipc, Color(0, 0, 0, 0), 0.0, b * Basis(Vector3.RIGHT, PI / 2))
	var mi := Art.mesh_instance(st.commit(), Art.vmat(0.3, 0.4), die)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi

func _die_values(golden: bool) -> Array:
	return [1, 6, 2, 5, 3, 4] if golden else [1, 1, 2, 2, 3, 3]

func _pip_layout(n: int) -> Array:
	match n:
		1: return [Vector2.ZERO]
		2: return [Vector2(-1, 1), Vector2(1, -1)]
		3: return [Vector2(-1, 1), Vector2.ZERO, Vector2(1, -1)]
		4: return [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]
		5: return [Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1)]
		_: return [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, -1), Vector2(1, -1)]

func _place_figures() -> void:
	for sp in board.spaces:
		if sp.foe == "" or BoardLogic.is_cleared(run, sp.id):
			continue
		var f: Node3D
		if sp.type == "boss" and Roster.HEROES.has(sp.foe):
			f = Figures.hero(sp.foe, 2.4 if sp.final else 2.0, Vector2(1.0, 99.0))
		else:
			f = Minions.build(sp.foe, sp.giant)
			if not sp.giant:   # 50-70% of a toy token (board/minion_size.gd)
				f.scale = Vector3.ONE * MinionSize.scale_for(sp.foe, f, MinionSize.BOARD_TOY)
		add_child(f)
		var back := _behind(sp)
		f.global_position = back
		f.look_at(back + Vector3(0, 0, 1) + (cam_dir_flat() * 0.0), Vector3.UP, true)
		figures[sp.id] = f
		_watch_on_screen(f)

## A figure off screen doesn't need its idle animation: give it an on-screen notifier
## around its model, and _rest_off_screen() pauses its per-frame posing while it's out of
## view (it picks up where it was when the camera comes back; nothing on screen changes).
func _watch_on_screen(f: Node3D) -> void:
	var inv := f.global_transform.affine_inverse()
	var box := AABB()
	var first := true
	for vi in f.find_children("*", "VisualInstance3D", true, false):
		var b: AABB = inv * ((vi as VisualInstance3D).global_transform * (vi as VisualInstance3D).get_aabb())
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(Vector3(-1, 0, -1), Vector3(2, 2.5, 2))
	var n := VisibleOnScreenNotifier3D.new()
	n.name = "OnScreen"
	n.aabb = box.grow(maxf(box.size.length() * 0.25, 0.3))
	f.add_child(n)

func _rest_off_screen() -> void:
	if frozen.size() > 0 or not _renders:
		return
	for f in figures.values():
		if not is_instance_valid(f):
			continue
		var n := f.get_node_or_null("OnScreen") as VisibleOnScreenNotifier3D
		if n == null:
			continue
		var want := Node.PROCESS_MODE_INHERIT if n.is_on_screen() else Node.PROCESS_MODE_DISABLED
		if f.process_mode != want:
			f.process_mode = want

## Where a space's figure stands: just behind the space, away from the camera.
func _behind(sp: Dictionary) -> Vector3:
	var big: bool = sp.type == "boss"
	var back := 1.0
	if big:
		back = 1.6 * (BoardData.final_boss_room() if sp.final else 1.0)
	var p: Vector3 = sp.pos + Vector3(0, 0, -back)
	var g := world.ground(p.x, p.z)
	p.y = maxf(g, sp.pos.y) + 0.02
	if sp.pos.y < -0.3:
		p.y = sp.pos.y + 0.08
	return p

func cam_dir_flat() -> Vector3:
	return Vector3(0, 0, 1)

func _stand(p: Vector3) -> Vector3:
	return p + Vector3(0, 0.08, 0)

# ------------------------------------------------------------------ audio and voice

## A grown-up's volume setting (0..1) from the game's save, as a dB offset.
func _vol_db(key: String) -> float:
	var sv := get_node_or_null("/root/Save")
	if sv == null:
		return 0.0
	return linear_to_db(maxf(0.0001, float(sv.setting(key, 1.0))))

func _audio() -> void:
	music = AudioStreamPlayer.new()
	music.volume_db = -9.0 + _vol_db("music")
	add_child(music)
	voice = AudioStreamPlayer.new()
	voice.volume_db = 0.0 + _vol_db("voice")
	add_child(voice)
	# 8 voices: a mini game can stack a run of balloon pops on top of a chime and a cheer
	sfx_base_db = -4.0 + _vol_db("sfx")
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = sfx_base_db
		add_child(p)
		sfx_pool.append(p)
	if FileAccess.file_exists("res://board/assets/voice/lines.json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://board/assets/voice/lines.json"))
		if j is Dictionary:
			voice_keys = j
	# load every music track and effect once, up front (a load mid-turn stalls a phone,
	# and the boss track used to load right at the boss reveal)
	for f in ResourceLoader.list_directory("res://board/assets/audio"):
		if f.get_extension() == "mp3":
			_stream(f.get_basename())
	for k in voice_keys.values():
		_voice_stream(str(k))

## A sound from assets/audio (else the game's shared effects in res://audio/sfx), loaded once and kept.
func _stream(name: String) -> AudioStream:
	if streams.has(name):
		return streams[name]
	var path := "res://board/assets/audio/%s.mp3" % name
	if not ResourceLoader.exists(path):
		path = "res://audio/sfx/%s.mp3" % name
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	streams[name] = s
	return s

## A recorded voice line, loaded once and kept.
func _voice_stream(key: String) -> AudioStream:
	if voice_streams.has(key):
		return voice_streams[key]
	var path := "res://board/assets/voice/%s.mp3" % key
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	voice_streams[key] = s
	return s

func _play_music(name: String) -> void:
	var s: AudioStream = _stream(name)
	if s == null or music.stream == s:
		return
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = name != "victory"
	music.stream = s
	music.play()

## Play an effect. pitch bends it (a rising run of pops), vol_db sits it lower or higher in the mix.
func sfx(name: String, pitch: float = 1.0, vol_db: float = 0.0) -> void:
	var s: AudioStream = _stream(name)
	if s == null:
		return
	var pick: AudioStreamPlayer = null
	for p in sfx_pool:
		if not p.playing:
			pick = p
			break
	if pick == null:
		# every voice busy: take over the one nearest its end, so a fresh sound never cuts a new one
		pick = sfx_pool[0]
		var most := -1.0
		for p in sfx_pool:
			var len_s: float = p.stream.get_length() if p.stream != null else 0.0
			var done: float = p.get_playback_position() / maxf(0.01, len_s)
			if done > most:
				most = done
				pick = p
	pick.stream = s
	pick.pitch_scale = pitch
	pick.volume_db = sfx_base_db + vol_db
	pick.play()

## Routine callouts Emma doesn't voice (Matt, Dec 1: she shouldn't narrate every little
## thing like "tap roll" or counting). They still show as a caption; she speaks story beats
## and big moments only (bosses, giants, wins, new worlds, locked gates, mini game rules).
const QUIET := ["Your turn! Tap roll!", "One!", "Two!", "Three!", "Four!",
	"Five!", "Six!", "You used your key!", "You got a star!",
	"Lucky! Roll again!", "Welcome to the star shop!", "You bought it!", "Minigame time!",
	"Your collection book!", "Pick your toy!", "Battle time!"]
const SHOP_HELLO := "Welcome to the star shop! Tap a picture to hear what it does."
## Cues a child who can't read yet still needs, voiced only the first time or two each board
## session and caption only after that (second tester's logic pass, Dec 1): the fork hint is
## the only sign a fork wants a tap, and each world event opens a new path.
const ONCE := {"Which way? Tap an arrow!": 2, "All aboard the toy train!": 1, "Here comes a big wave!": 1,
	"Follow the fireflies!": 1, "The drawbridge is open!": 1, "The lily pads popped up!": 1,
	SHOP_HELLO: 1}
var _voiced_n := {}
func say(line: String, hold: float = 2.4, voiced: bool = true) -> void:
	hud.caption(line, hold)
	if not voiced:
		return
	if ONCE.has(line):
		var n := int(_voiced_n.get(line, 0))
		_voiced_n[line] = n + 1
		if n >= int(ONCE[line]):
			return
	elif QUIET.has(line):
		return
	var key: String = voice_keys.get(line, "")
	var s: AudioStream = _voice_stream(key) if key != "" else null
	if s:
		Sound.stop_voice()
		voice.stream = s
		voice.play()
	else:
		voice.stop()
		Sound.say(line)   # a line the board has no recording of: Emma's clips from the game

# ------------------------------------------------------------------ camera

func _snap_camera() -> void:
	_update_cam_target()
	cam.global_position = cam_target_pos
	cam_look = cam_target_look
	cam.look_at(cam_look, Vector3.UP)

func _update_cam_target() -> void:
	if not token:
		return
	match cam_mode:
		"follow":
			var t := token.global_position
			cam_target_pos = t + CAM_OFFSET
			cam_target_look = t + CAM_LOOK
		"roam":
			cam_target_pos = roam_center + _roam_dir(roam_dist) * roam_dist
			cam_target_look = roam_center

func _process(dt: float) -> void:
	if cam == null or token == null:
		return
	_update_cam_target()
	var k := 1.0 - exp(-dt * (2.2 if cam_mode == "shot" else (roam_k if cam_mode == "roam" else 3.5)))
	cam.global_position = cam.global_position.lerp(cam_target_pos, k)
	cam_look = cam_look.lerp(cam_target_look, k)
	cam.look_at(cam_look, Vector3.UP)
	if world:
		world.follow(cam)
	_rest_off_screen()
	for a in arrows:
		if is_instance_valid(a):
			a.position.y = a.get_meta("base_y") + 0.18 * sin(Time.get_ticks_msec() * 0.006)
			a.rotation.y += dt * 2.0

func _shot(pos: Vector3, look: Vector3, wait: float) -> void:
	if cam_mode == "roam":
		_end_roam()
	cam_mode = "shot"
	cam_target_pos = pos
	cam_target_look = look
	await get_tree().create_timer(wait).timeout

func _follow() -> void:
	if cam_mode == "roam":
		_end_roam()
	cam_mode = "follow"

# ------------------------------------------------------------------ free look (Map)

const ROAM_PITCH_NEAR := 44.4   # degrees down at a close look (the old map view's tilt)
const ROAM_PITCH_FAR := 60.0    # a steeper, more top-down look once the whole board is in view
const ROAM_NEAR := 7.0       # closest free-look zoom (the play view is ~12 from the toy)
const ROAM_MID := 34.0          # the old map view's distance; the tilt starts to steepen past it
const ROAM_GLIDE := 2.0         # camera ease for the fly-out to the overview (slow, like a film shot)
const ROAM_FOLLOW := 10.0       # camera ease while a finger moves it (quick, feels direct)
var roam_far := 80.0            # set from the board's width and the screen shape: the whole board fits
var roam_k := ROAM_FOLLOW

## The camera's direction from the point it looks at, for a given zoom: the old map tilt
## up close, easing to a steeper look as it pulls out to the whole board.
func _roam_dir(d: float) -> Vector3:
	var t := smoothstep(ROAM_MID, maxf(roam_far, ROAM_MID + 1.0), d)
	var a := deg_to_rad(lerpf(ROAM_PITCH_NEAR, ROAM_PITCH_FAR, t))
	return Vector3(0, sin(a), cos(a))

## How far out the camera must be for the whole board to fit across this screen.
func _overview_dist() -> float:
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(vs.y, 1.0)
	var half_w := (roam_max.x - roam_min.x) * 0.5
	var tan_h := tan(deg_to_rad(cam.fov * 0.5)) * aspect
	return clampf(half_w / maxf(tan_h, 0.1) * 1.06, ROAM_MID + 6.0, 150.0)

func _start_roam() -> void:
	# fly out to the whole board; pinch in and drag from there
	if roam_min == roam_max:
		roam_min = Vector3(INF, 0, INF)
		roam_max = Vector3(-INF, 0, -INF)
		for sp in board.spaces:
			var p: Vector3 = sp.pos
			roam_min = Vector3(minf(roam_min.x, p.x), 0, minf(roam_min.z, p.z))
			roam_max = Vector3(maxf(roam_max.x, p.x), 0, maxf(roam_max.z, p.z))
		roam_min -= Vector3(3, 0, 3)
		roam_max += Vector3(3, 0, 3)
	roam_far = _overview_dist()
	roam_center = (roam_min + roam_max) * 0.5
	roam_dist = roam_far
	roam_k = ROAM_GLIDE
	_touches.clear()
	cam_mode = "roam"
	hud.set_roam(true)
	hud.caption("Pinch anywhere to zoom in. Drag to look around. Tap Back to see your toy.", 3.5)

func _end_roam() -> void:
	_touches.clear()
	hud.set_roam(false)

## Keeps the look on the board: close in, the point the camera looks at may go anywhere
## over the islands (and a little past their edges); zoomed right out, the whole board
## stays in the middle of the screen, so it never slides off into empty sea.
const ROAM_EDGE := 6.0
func _clamp_roam() -> void:
	roam_k = ROAM_FOLLOW   # a finger is moving it now: follow quickly
	roam_dist = clampf(roam_dist, ROAM_NEAR, roam_far * 1.12)
	var c := (roam_min + roam_max) * 0.5
	var half := (roam_max - roam_min) * 0.5 + Vector3(ROAM_EDGE, 0, ROAM_EDGE)
	half *= lerpf(1.0, 0.13, smoothstep(roam_far * 0.45, roam_far, roam_dist))
	roam_center.x = clampf(roam_center.x, c.x - half.x, c.x + half.x)
	roam_center.z = clampf(roam_center.z, c.z - half.z, c.z + half.z)
	roam_center.y = 0.0

## The spot on the ground (sea level) under a screen point, for where the free-look camera
## is heading (not where it is mid-glide), so a finger stays on the same bit of board.
func _roam_ground(p: Vector2) -> Vector3:
	var vs := get_viewport().get_visible_rect().size
	var eye := roam_center + _roam_dir(roam_dist) * roam_dist
	var f := (roam_center - eye).normalized()
	var right := f.cross(Vector3.UP).normalized()
	var up := right.cross(f)
	var tv := tan(deg_to_rad(cam.fov * 0.5))
	var nx := 2.0 * p.x / maxf(vs.x, 1.0) - 1.0
	var ny := 1.0 - 2.0 * p.y / maxf(vs.y, 1.0)
	var ray := f + right * nx * tv * (vs.x / maxf(vs.y, 1.0)) + up * ny * tv
	ray.y = minf(ray.y, -0.05)   # a point at or above the horizon: take a far point instead
	return eye + ray * (-eye.y / ray.y)

## Zoom by `factor` (under 1 = closer) about a screen point, so what is under it stays put.
func _roam_zoom_at(p: Vector2, factor: float) -> void:
	var before := _roam_ground(p)
	roam_dist = clampf(roam_dist * factor, ROAM_NEAR, roam_far * 1.12)
	roam_center += before - _roam_ground(p)

## Look around: one finger (or the mouse) drags the board, two fingers pinch to zoom at the
## pinch and slide to pan, the mouse wheel zooms at the pointer. Only while the Map view is
## open; taps on buttons are left alone.
func _unhandled_input(e: InputEvent) -> void:
	if cam_mode != "roam":
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			if not hud.over_button(t.position):
				_touches[t.index] = t.position
		else:
			_touches.erase(t.index)
		_pinch_d = _pinch_span()
		_pinch_mid = _pinch_centre()
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if not _touches.has(d.index):
			return
		var was: Vector2 = _touches[d.index]
		_touches[d.index] = d.position
		if _touches.size() >= 2:
			var span := _pinch_span()
			var mid := _pinch_centre()
			var grab := _roam_ground(_pinch_mid)
			if _pinch_d > 1.0 and span > 1.0:
				roam_dist = clampf(roam_dist * _pinch_d / span, ROAM_NEAR, roam_far * 1.12)
			roam_center += grab - _roam_ground(mid)
			_pinch_d = span
			_pinch_mid = mid
		else:
			roam_center += _roam_ground(was) - _roam_ground(d.position)
		_clamp_roam()
	elif e is InputEventMouseButton and e.pressed:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_roam_zoom_at(mb.position, 0.9)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_roam_zoom_at(mb.position, 1.1)
		_clamp_roam()
	elif e is InputEventMagnifyGesture:
		var mg := e as InputEventMagnifyGesture
		_roam_zoom_at(mg.position, 1.0 / maxf(mg.factor, 0.01))
		_clamp_roam()
	elif e is InputEventPanGesture:
		var pg := e as InputEventPanGesture   # two-finger trackpad slide
		var c := get_viewport().get_visible_rect().size * 0.5
		roam_center += _roam_ground(c) - _roam_ground(c + pg.delta * 8.0)
		_clamp_roam()

func _pinch_centre() -> Vector2:
	if _touches.size() < 2:
		return Vector2.ZERO
	var v: Array = _touches.values()
	return ((v[0] as Vector2) + (v[1] as Vector2)) * 0.5

func _pinch_span() -> float:
	if _touches.size() < 2:
		return 0.0
	var v: Array = _touches.values()
	return (v[0] as Vector2).distance_to(v[1])

# ------------------------------------------------------------------ HUD

func _refresh_hud() -> void:
	var st: Dictionary = Progress.state
	var rec := Progress.toy_rec(st, hero_id)
	hud.set_hero(Roster.display_name(hero_id), Progress.tier_for_wins(int(rec.wins)), int(rec.wins))
	hud.set_stars(int(st.stars))
	hud.set_forge(ForgeMeter.fraction(st))
	hud.set_items(run.items)

func _save() -> void:
	var runs: Dictionary = Progress.state.get("board_runs", {})
	runs[hero_id] = run
	Progress.state["board_runs"] = runs
	# the save slot remembers where this board stands and when it was last played
	var w := 0
	if board and int(run.get("pos", 0)) < board.spaces.size():
		w = int(board.spaces[int(run.pos)].world)
	Progress.stash(Progress.state, w, int(Time.get_unix_time_from_system()))
	Progress.save_game()

# ------------------------------------------------------------------ turn flow

func _turn() -> void:
	busy = false
	_follow()
	if run.done:
		hud.show_roll(false)
		return
	# a fight left from last time (lost battle): fight again before rolling
	var golden := int(run.items.get("golden_die", 0)) > 0
	if BoardLogic.is_gate(board, run, run.pos):
		# still on a boss gate after a lost fight: the button starts the fight, no die
		hud.show_roll(true, false, "FIGHT!")
		say("Let's go again!")
		return
	hud.show_roll(true, golden)
	if said_turn < 2 or rnd.randf() < 0.2:
		say("Your turn! Tap roll!")
	said_turn += 1

func _on_roll() -> void:
	if busy:
		return
	busy = true
	_follow()   # tapping ROLL while looking around goes straight back to the toy
	hud.show_roll(false)
	sfx("press")
	if BoardLogic.is_gate(board, run, run.pos):
		# still standing on a boss gate (the fight was lost): fight again, no walking past it
		await _land()
		_save()
		_refresh_hud()
		_turn()
		return
	var golden := int(run.items.get("golden_die", 0)) > 0
	var n := BoardLogic.roll(run, rnd.randf)
	await _roll_die(n, golden)
	_refresh_hud()
	await _move(n)
	await _land()
	_save()
	_refresh_hud()
	_turn()

func _roll_die(n: int, golden: bool) -> void:
	_show_die_mesh(golden)
	die.visible = true
	var top := token.global_position + Vector3(0, maxf(2.9, _token_h() + 1.0), 0)
	die.global_position = token.global_position + Vector3(0, 0.6, 0)
	die.scale = Vector3.ONE * 0.2
	sfx("whoosh")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(die, "global_position", top, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(die, "scale", Vector3.ONE * 1.1, 0.35)
	var spin_t := 0.0
	while spin_t < 0.9:
		var dt := get_process_delta_time()
		spin_t += dt
		die.rotate(Vector3(1, 0.7, 0.3).normalized(), dt * 16.0)
		await get_tree().process_frame
	# land on a face showing n, turned toward the camera
	var vals := _die_values(golden)
	var face := vals.find(n)
	var normals := [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]
	var want := (cam.global_position - die.global_position).normalized()
	var fn: Vector3 = normals[face]
	var q := Quaternion(fn, want)
	# a die squashed flat has no turn to tween from; give it its size back first
	if die.scale.length() < 0.05:
		die.scale = Vector3.ONE * 1.1
	die.basis = die.basis.orthonormalized().scaled(die.scale) if die.basis.determinant() != 0.0 else Basis.from_scale(die.scale)
	var tw2 := create_tween()
	tw2.tween_property(die, "quaternion", q, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw2.finished
	sfx("land", 1.2)
	say(["", "One!", "Two!", "Three!", "Four!", "Five!", "Six!"][n], 1.6)
	_bounce(die, 1.35)
	# let the face be read before anything covers it (on a phone the old 0.45 s flash
	# was easy to miss, and the hop count then always ended on 1)
	await get_tree().create_timer(0.6).timeout
	count3d.text = str(n)
	count3d.modulate = UIStyle.GOLD
	count3d.visible = true
	_bounce(count3d, 1.6)
	var tw3 := create_tween()
	tw3.tween_interval(0.7)
	tw3.tween_property(die, "scale", Vector3.ZERO, 0.2)
	await tw3.finished
	die.visible = false
	count3d.visible = false
	count3d.modulate = Color.WHITE

func _bounce(n: Node3D, big: float = 1.3) -> void:
	n.scale = Vector3.ONE * big
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _move(steps: int) -> void:
	var left := steps
	while left > 0:
		var all_next: Array = board.spaces[run.pos].next
		var opts := BoardLogic.options(board, run, run.pos)
		if opts.is_empty():
			break
		var to: int = opts[0]
		if all_next.size() > 1:
			if opts.size() < all_next.size():
				var locked: Array = all_next.filter(func(x): return not opts.has(x))
				for l in locked:
					var lk: String = board.spaces[l].lock
					if lk == "key":
						say("This gate is locked. A key opens it.")
			if opts.size() > 1:
				to = await _ask_fork(opts)
		var used_key: bool = board.spaces[to].lock == "key" and not run.flags.get("key_used_%d" % to, false)
		await _hop(run.pos, to)
		BoardLogic.hop(board, run, to)
		if used_key:
			world.set_open("key", true)
			say("You used your key!")
			sfx("gem")
			_refresh_hud()
		left -= 1
		# count the hops up (1, 2, 3) so the last number shown is the roll itself
		count3d.text = str(steps - left)
		count3d.visible = true
		_bounce(count3d, 1.25)
		var w: int = board.spaces[to].world
		if w != last_world:
			last_world = w
			await _world_banner(w)
		if BoardLogic.is_gate(board, run, to):
			break
		if left > 0:
			await get_tree().create_timer(0.1).timeout
	if count3d.visible:
		await get_tree().create_timer(0.45).timeout
	count3d.visible = false

func _world_banner(w: int) -> void:
	var names := ["The Bedroom!", "The Castle!", "The Fishing Pier!", "The Bog Shack!", "The Haunted Forest!"]
	hud.banner(names[w].trim_suffix("!"), UIStyle.GOLD)
	say(names[w])
	sfx("streak")
	await _story_chapter(w)

func _hop(a: int, b: int, dur: float = 0.34, lift: float = 0.7) -> void:
	var pts := BoardData.edge_points(board, a, b, 14)
	var start := token.global_position
	var end := _stand(board.spaces[b].pos)
	var dir := end - start
	dir.y = 0
	var yaw := token.rotation.y
	if dir.length() > 0.01:
		yaw = atan2(dir.x, dir.z) # models face +Z
	sfx("jump", 0.9 + rnd.randf() * 0.2)
	var t := 0.0
	while t < dur:
		t += get_process_delta_time()
		var u := clampf(t / dur, 0.0, 1.0)
		var idx := u * (pts.size() - 1)
		var i := int(floorf(idx))
		var f := idx - i
		var p: Vector3 = pts[mini(i, pts.size() - 1)].lerp(pts[mini(i + 1, pts.size() - 1)], f)
		token.global_position = _stand(p) + Vector3(0, sin(u * PI) * lift, 0)
		token.scale = Vector3(1, 1, 1) * (1.0 + 0.08 * sin(u * PI))
		token.rotation.y = lerp_angle(token.rotation.y, yaw, minf(1.0, u * 4.0))
		await get_tree().process_frame
	token.global_position = end
	sfx("step", 0.9 + rnd.randf() * 0.25)
	token.scale = Vector3(1.15, 0.82, 1.15)
	var tw := create_tween()
	tw.tween_property(token, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _ask_fork(opts: Array) -> int:
	say("Which way? Tap an arrow!")
	var dirs: Array = []
	for o in opts:
		var sp: Dictionary = board.spaces[o]
		var a := _arrow(sp.pos)
		arrows.append(a)
		# the way that spends the key shows it: a gold arrow and its own button word
		var keyed: bool = sp.lock == "key" and not run.flags.get("key_used_%d" % int(o), false)
		if keyed:
			(a as GeometryInstance3D).material_override = Art.glow_mat(UIStyle.GOLD, 0.9)
		var sp2 := cam.unproject_position(sp.pos + Vector3(0, 1.4, 0))
		dirs.append({"id": o, "label": "Use key!" if keyed else "This way!", "screen": sp2})
	var pick := await hud.ask_fork(dirs)
	for a in arrows:
		a.queue_free()
	arrows.clear()
	sfx("select")
	return pick

func _arrow(p: Vector3) -> Node3D:
	if arrow_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		Art.add_prism(st, Vector3(0, -0.6, 0), 0.0, 0.42, 0.6, 4, UIStyle.GREEN)
		Art.add_prism(st, Vector3(0, 0.0, 0), 0.16, 0.16, 0.55, 8, UIStyle.GREEN.lightened(0.2))
		arrow_mesh = st.commit()
	var n := Art.mesh_instance(arrow_mesh, Art.vmat(0.4, 0.5, 0.0), self)
	n.position = p + Vector3(0, 1.5, 0)
	n.set_meta("base_y", n.position.y)
	return n

# ------------------------------------------------------------------ landing

func _land() -> void:
	var sp: Dictionary = board.spaces[run.pos]
	if BoardLogic.is_gate(board, run, run.pos):
		await _boss(sp)
		return
	var what := BoardLogic.land(board, run)
	match what:
		"fight":
			await _fight(sp)
		"star":
			# a shard space: its Star Shard the first time in this save slot, a star after that
			if ForgeMeter.take(Progress.state, int(run.pos)):
				await _shard_found()
			else:
				await _star_burst(1)
				say("You got a star!")
		"lucky":
			say("Lucky! Roll again!")
			hud.banner("Lucky!", UIStyle.GREEN)
			sfx("success")
			await get_tree().create_timer(1.2).timeout
			hud.show_roll(true, int(run.items.get("golden_die", 0)) > 0)
			# wait for the extra roll, which runs a full move and landing of its own
			busy = false
			extra_roll = true
			await hud.roll_pressed
			await get_tree().process_frame
			while busy:
				await get_tree().process_frame
			extra_roll = false
			busy = true
		"shop":
			await _shop()
		"minigame":
			await _minigame()
		"event":
			await _event(sp)

func _star_burst(n: int, add := true, shown := -1) -> void:
	sfx("coin")
	var th := _token_h()
	for i in (n if shown < 0 else shown):
		var s := Art.mesh_instance(_star_mesh(), Art.glow_mat(UIStyle.GOLD, 1.6), self, token.global_position + Vector3(0, maxf(1.6, th * 0.8), 0))
		var tw := create_tween()
		tw.tween_property(s, "global_position", token.global_position + Vector3(0, maxf(3.4, th + 1.2), 0), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "rotation:y", TAU * 2.0, 0.8)
		tw.tween_property(s, "scale", Vector3.ZERO, 0.25)
		tw.tween_callback(s.queue_free)
		await get_tree().create_timer(0.18).timeout
	if add:
		Progress.add_stars(Progress.state, n)
	_refresh_hud()
	await get_tree().create_timer(0.6).timeout

## A Star Shard found: it rises out of the space, a spark flies from it to the Forge Star
## meter, the meter brightens one step with a soft chime, and the space shows as used.
## Shards are never spent, so nothing is added to the star counter.
func _shard_found() -> void:
	sfx("coin")
	var th := _token_h()
	var top := token.global_position + Vector3(0, maxf(3.4, th + 1.2), 0)
	var s := Art.mesh_instance(_star_mesh(), Art.glow_mat(UIStyle.GOLD, 1.6), self, token.global_position + Vector3(0, maxf(1.6, th * 0.8), 0))
	var tw := create_tween()
	tw.tween_property(s, "global_position", top, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "rotation:y", TAU * 2.0, 0.8)
	tw.tween_property(s, "scale", Vector3.ZERO, 0.25)
	tw.tween_callback(s.queue_free)
	say("You found a Star Shard!")   # Emma, voiced (board/assets/voice)
	_dim_shard(int(run.pos))
	if _renders:
		await get_tree().create_timer(0.5).timeout
	await hud.forge.collect(cam.unproject_position(top), ForgeMeter.fraction(Progress.state),
		func(): sfx("gem", 1.35, -5.0))
	if _renders:
		await get_tree().create_timer(0.4).timeout

## Used shard spaces (this slot already took their shard) show dimmed on the map.
func _dim_shards() -> void:
	for id in ForgeMeter.shard_ids():
		_dim_shard(int(id))

func _dim_shard(id: int) -> void:
	var fx := (world.get_node_or_null("MapFx") as MapFx) if world else null
	if fx:
		fx.set_shard_used(id, ForgeMeter.has(Progress.state, id))

## A world's chapter gate won: the popped boss lets go of that world's leftover Star Shards.
## A few sparks burst from where it stood and fly into the meter, one per missing step, each
## with a chime, filling the world's share (about 1.5 s; calm motion: one soft fill). Nothing
## shows when the dice already filled it.
func _forge_gate(sp: Dictionary, pop_at: Vector3) -> void:
	var steps: Array = ForgeMeter.gate_steps(Progress.state, int(sp.id))
	if not ForgeMeter.win_gate(Progress.state, int(sp.id)) or steps.is_empty():
		return
	var vr := get_viewport().get_visible_rect()
	var from := vr.get_center()
	if not cam.is_position_behind(pop_at):
		var p := cam.unproject_position(pop_at)
		if vr.grow(-40).has_point(p):
			from = p
	await hud.forge.release(from, steps, func(k: int): sfx("gem", 1.15 + 0.12 * k, -5.0))

## The Mountaintop: Pip catches the Hunter's Star Shard and the Forge Star is whole. Today it
## follows chapter 6's card at the last gate ("He hands back the stolen shard"); the
## Mountaintop film can call ForgeMeter.catch_hunter_shard itself (then this does nothing).
func _forge_catch() -> void:
	if not ForgeMeter.catch_hunter_shard(Progress.state):
		return
	_save()
	await hud.forge.collect(get_viewport().get_visible_rect().get_center(), 1.0, func(): sfx("reward", 1.1, -3.0))

# how tall the hero's board token stands (a giant toy's die and stars rise over its head)
func _token_h() -> float:
	return float(token.get_meta("height", 1.9)) if token and token.has_meta("height") else 1.9

func _star_mesh() -> Mesh:
	if star_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		Art.add_star(st, Vector3.ZERO, 0.45, 0.2, 0.16, UIStyle.GOLD)
		star_mesh = st.commit()
	return star_mesh

func _fight(sp: Dictionary) -> void:
	var foe: String = sp.foe
	var f: Node3D = figures.get(sp.id)
	if f and f.has_method("face"):
		f.face(token.global_position)
	await _shot(token.global_position + Vector3(2.8, 3.2, 5.0), (token.global_position + _behind(sp)) * 0.5 + Vector3(0, 0.8, 0), 0.6)
	if sp.giant:
		say("A giant is here!")
	else:
		say(_story_wild(foe))
	Progress.mark_met(Progress.state, foe)
	await get_tree().create_timer(1.6).timeout
	var result := await _battle(sp, false)
	await _after_battle(sp, result)

func _boss(sp: Dictionary) -> void:
	var foe: String = sp.foe
	var f: Node3D = figures.get(sp.id)
	if sp.final:
		# The final foe is always Czernobog (nightwing). The ch6 film itself switches to its
		# "Czernobog is hiding" version when the player is Czernobog, so the board doesn't choose.
		await _story_card("ch6")
		await _forge_catch()
	_play_music("boss")
	var base := _behind(sp)
	# stand back for a tall boss so all of him is in the shot (Czernobog is ~6 tall here)
	var bh := float(f.get_meta("height", 2.0)) if f and f.has_meta("height") else 2.0
	var over := maxf(bh - 2.0, 0.0)
	await _shot(base + Vector3(0, 2.4 + over * 0.5, 7.5 + over * 1.3), base + Vector3(0, maxf(1.5, bh * 0.5), 0), 0.7)
	if f:
		# the boss leaps up and slams down
		var land_at := f.global_position
		var tw := create_tween()
		tw.tween_property(f, "global_position", land_at + Vector3(0, 5.0, 0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(f, "global_position", land_at, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		sfx("whoosh-big")
		await tw.finished
		sfx("boom")
		sfx("thunder", 0.9)
		_shockwave(land_at)
		_shake(0.5)
	say("Boss battle!")
	var little_giant: bool = sp.giant and Roster.MINIONS.has(foe)   # a giant copy of a little toy
	var nm := "A giant" if little_giant else Roster.display_name(foe)
	if not little_giant and TFStory.board_shadow(foe, hero_id):
		nm = TFStory.shadow_name(nm)
	hud.banner(nm + "!", UIStyle.RED, 1.4)
	await get_tree().create_timer(1.5).timeout
	# Czernobog played after the ending meets "one last giant shadow" of himself at the end
	var own_giant: bool = sp.giant and foe == hero_id
	var intro := TFStory.boss_intro(foe, little_giant or own_giant)
	if intro != "":
		say(intro, 3.2)
	elif not little_giant:
		say("%s is here!" % nm)
	else:
		say("A giant is here!")
	Progress.mark_met(Progress.state, foe)
	await get_tree().create_timer(1.6).timeout
	var result := await _battle(sp, true)
	_play_music("board")
	await _after_battle(sp, result)

func _shockwave(at: Vector3) -> void:
	if shock_mesh == null:
		shock_mesh = TorusMesh.new()
		shock_mesh.inner_radius = 0.8
		shock_mesh.outer_radius = 1.0
		shock_mesh.rings = 24
		shock_mesh.ring_segments = 4
		shock_mesh.material = Art.glow_mat(Color(1.0, 0.8, 0.4, 0.7), 2.0)
	var tm := shock_mesh
	var m := Art.mesh_instance(tm, tm.material, self, at + Vector3(0, 0.1, 0), false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3(6, 1, 6), 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "transparency", 1.0, 0.6)
	tw.chain().tween_callback(m.queue_free)

func _shake(amount: float) -> void:
	var tw := create_tween()
	for i in 6:
		tw.tween_property(cam, "h_offset", rnd.randf_range(-amount, amount) * 0.3, 0.04)
		tw.parallel().tween_property(cam, "v_offset", rnd.randf_range(-amount, amount) * 0.3, 0.04)
	tw.tween_property(cam, "h_offset", 0.0, 0.05)
	tw.parallel().tween_property(cam, "v_offset", 0.0, 0.05)

## Called by the fight screen when its battle ends.
func battle_done(result: Dictionary) -> void:
	_battle_finished.emit(result)

func _battle(sp: Dictionary, boss: bool) -> Dictionary:
	var req := {"hero": hero_id, "foe": sp.foe, "giant": sp.giant, "boss": boss, "final": sp.final,
		"world": sp.world, "space": sp.id, "tier": Progress.shown_tier(Progress.state, hero_id)}
	if battle_requested.get_connections().size() > 0:
		battle_requested.emit(req)
		var r: Dictionary = await _battle_finished
		return r
	return await StandInBattle.play(self, req)

func _after_battle(sp: Dictionary, result: Dictionary) -> void:
	_follow()
	# where the foe stood, for the leftover shards a popped boss lets go of (_forge_gate)
	var foe_fig = figures.get(sp.id)
	var pop_at: Vector3 = ((foe_fig as Node3D).global_position if is_instance_valid(foe_fig) else sp.pos) + Vector3(0, 1.5, 0)
	result["boss"] = sp.type == "boss"
	var won: bool = result.get("won", false)
	var out := Progress.award(Progress.state, hero_id, sp.foe, result)
	if won:
		BoardLogic.win_space(board, run)
		var f: Node3D = figures.get(sp.id)
		if f:
			f.process_mode = Node.PROCESS_MODE_INHERIT   # its poof plays even if it was resting
			if f.has_method("poof"):
				f.poof()
			else:
				var tw := create_tween()
				tw.tween_property(f, "scale", Vector3.ZERO, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				tw.tween_callback(f.queue_free)
			figures.erase(sp.id)
		say("You won!" if sp.type != "boss" else "You beat the boss!")
		sfx("cheer")
		var extra := 0
		if int(run.items.get("clover", 0)) > 0:
			run.items.clover = int(run.items.clover) - 1
			extra = 1
		await _star_burst(extra, true, int(out.stars) + extra)   # out.stars were added by Progress.award
		await _forge_gate(sp, pop_at)
		if out.evolved:
			_freeze_board(true)
			await Evolution.play(self, hero_id, int(out.tier_to))
			_freeze_board(false)
			Figures.set_gear(token, int(out.tier_to))
		await _story_won(sp)
		if run.done:
			_play_music("victory")
			await _story_finale()
			say("You won the whole board!")
			await hud.tap_card("You won the whole board!", "Come back to play it again, or try another toy!", UIStyle.GOLD)
		elif sp.type == "boss" and not sp.giant or (sp.type == "boss" and sp.giant and _is_world_end(sp)):
			if _is_world_end(sp):
				say("On to the next world!")
	else:
		say("Good try! Let's keep going!")
	_refresh_hud()
	await _forge_next()

## What's next for this toy, in one short line ("2 more wins to Forge-Up!"): when the
## board opens and after each fight. Nothing once the toy is fully forged.
func _forge_next() -> void:
	var line := Progress.forge_line(int(Progress.toy_rec(Progress.state, hero_id).wins))
	if line == "":
		return
	if _renders:
		await get_tree().create_timer(1.0).timeout   # the line before it finishes first
	say(line, 3.0, false)   # progress chatter: caption only
	if _renders:
		await get_tree().create_timer(2.4).timeout

func _is_world_end(sp: Dictionary) -> bool:
	for n in sp.next:
		if board.spaces[n].world != sp.world:
			return true
	return false

func _shop() -> void:
	# the first visit says how the shop works out loud; later visits just show the welcome
	say(SHOP_HELLO if int(_voiced_n.get(SHOP_HELLO, 0)) == 0 else "Welcome to the star shop!", 3.2)
	sfx("gem")
	var st: Dictionary = Progress.state
	# what can't be bought for a reason other than stars leaves the shelf, rather than sitting
	# greyed out with nothing to say why: a Gate Key while one is in the pocket or no locked
	# gate is left ahead, and a one-time prize (the Sparkle Trail) once it's yours
	var shelf: Array = []
	for it in BoardLogic.SHOP:
		if not BoardLogic.can_buy(run, it, 999999, board):
			continue
		shelf.append(it)
	var pick := await hud.shop(shelf, int(st.stars), func(it): return BoardLogic.can_buy(run, it, int(Progress.state.stars), board),
		func(it): say(BoardLogic.shop_line(it), 3.4))
	if pick == "":
		return
	for it in BoardLogic.SHOP:
		if it.id == pick and Progress.spend(st, int(it.cost)):
			BoardLogic.buy(run, it)
			say("You bought it!")
			sfx("reward")
			if pick == "trail":
				trail.emitting = true
	_refresh_hud()

func _minigame() -> void:
	say("Minigame time!")
	hud.banner("Minigame!", UIStyle.ORANGE)
	await get_tree().create_timer(1.3).timeout
	# learning off: the counting game sits out. Level follows the player's learning
	# pathway (early 1, growing 2, older 3), the same setting the fights use.
	var kinds := ["star_catch", "pop_count", "cup_shuffle"]
	if not bool(Save.setting("learning", true)):
		kinds = ["star_catch", "cup_shuffle"]
	var kind: String = kinds[minigame_turn % kinds.size()]
	minigame_turn += 1
	var mg = Minigames.create(kind, _minigame_level())
	# the minigame covers the board: show a still of it and stop drawing the 3D board
	_freeze_board(true)
	hud.root.add_child(mg)
	mg.say.connect(func(line): say(line))
	mg.sound.connect(func(n: String, pitch: float, vol: float): sfx(n, pitch, vol))
	# the mini game has its own tune; the board's (or the boss's) picks up where it was after
	var before: AudioStream = music.stream
	var before_at: float = music.get_playback_position() if music.playing else 0.0
	_play_music("minigame")
	var stars: int = await mg.finished
	mg.queue_free()
	if before != null and music.stream != before:
		music.stream = before
		music.play(before_at)
	_freeze_board(false)
	await _star_burst(clampi(stars, 1, 3))

func _minigame_level() -> int:
	match Game.pathway():
		"growing":
			return 2
		"older":
			return 3
	return 1

func _event(sp: Dictionary) -> void:
	var ev := BoardLogic.do_event(board, run)
	match ev.kind:
		"train":
			say("All aboard the toy train!")
			world.toot()
			sfx("streak")
			await _ride(ev.to, 1.6, 2.5)
		"wave":
			say("Here comes a big wave!")
			sfx("whoosh-big")
			await _ride(ev.to, 0.9, 1.0)
		"fireflies":
			say("Follow the fireflies!")
			sfx("gem")
			await _ride(ev.to, 1.4, 1.8)
		"drawbridge":
			var lock_pos := _lock_pos("drawbridge")
			await _shot(lock_pos + Vector3(0, 4, 7), lock_pos, 0.7)
			world.set_open("drawbridge", true)
			sfx("thunder", 1.4)
			say("The drawbridge is open!")
			await get_tree().create_timer(1.8).timeout
		"lilies":
			var lp := _lock_pos("lilies")
			await _shot(lp + Vector3(0, 5, 8), lp, 0.7)
			world.set_open("lilies", true)
			sfx("pop")
			say("The lily pads popped up!")
			await get_tree().create_timer(2.2).timeout
	_follow()
	if ev.to >= 0 and ev.to != sp.id:
		await _land()

func _lock_pos(lock: String) -> Vector3:
	for seg in board.segs:
		if seg.lock == lock:
			return board.spaces[seg.ids[0]].pos
	return token.global_position

## Fly the token (train, wave, fireflies) along the path to a space.
func _ride(to: int, height: float, dur: float) -> void:
	if to < 0 or to == run.pos:
		return
	# walk the path ids from here to `to` along first options
	var path: Array = [run.pos]
	var id: int = run.pos
	for i in 40:
		var opts := BoardLogic.options(board, run, id)
		if opts.is_empty():
			break
		id = opts[0]
		path.append(id)
		if id == to:
			break
	var per := dur / maxf(1.0, path.size() - 1)
	for i in path.size() - 1:
		await _hop(path[i], path[i + 1], per, height * 0.4)
		BoardLogic.hop(board, run, path[i + 1])
		var w: int = board.spaces[path[i + 1]].world
		if w != last_world:
			last_world = w
			await _world_banner(w)

# ------------------------------------------------------------------ buttons

func _on_map() -> void:
	sfx("select")
	if cam_mode == "roam":
		_follow()
	elif not busy:
		_start_roam()

func _on_book() -> void:
	if busy or extra_roll:
		return
	busy = true
	hud.show_roll(false)
	sfx("select")
	say("Your collection book!")
	await Book.open(self, hud.root)
	_turn()

func _on_heroes() -> void:
	if busy or extra_roll:
		return
	busy = true
	hud.show_roll(false)
	sfx("select")
	say("Pick your toy!")
	var pick: String = await Book.pick_hero(self, hud.root, hero_id)
	if pick != "" and pick != hero_id:
		_save()
		start_board(pick)
		return
	_turn()

# ------------------------------------------------------------------ story (core/story.gd)
# The campaign story rides on the board: the prologue on the first board, a chapter card
# the first time each world opens, the story's boss lines, a "Home!" card when a Shadow
# Twin's real toy comes home out of the Gloom Zoo, chapter 6 before the last boss and
# the finale. Each card plays once per save slot: the slot's story lives in its board
# progress (TFStory.for_slot); unlocks and Shadow looks are the player's (Save.data["story"]).
# Cards only show when the board renders, and ?nostory turns them off for test drivers.

func _story() -> Dictionary:
	var sv := get_node_or_null("/root/Save")
	if sv == null or not sv.data is Dictionary:
		return {}
	var pg := get_node_or_null("/root/Progress")
	if pg == null or not pg.get("state") is Dictionary:
		return TFStory.open(sv.data)   # starters and older saves' toys come home the first time
	return TFStory.slot_story(sv.data, pg.state)   # each save slot plays its own story

## Toys the Kid can pick in the fight modes (the board's own toys plus Quick Fight's).
func _playable() -> Array:
	var dt := get_node_or_null("/root/Data")
	return dt.playable_ids() if dt and dt.has_method("playable_ids") else Roster.HEROES.keys()

## Toys still locked show "You can play as ... now!" and who's next when they come home.
func _locks_on() -> bool:
	var sv := get_node_or_null("/root/Save")
	return sv != null and sv.data is Dictionary and not TFStory.all_open(sv.data)

func _story_write() -> void:
	var sv := get_node_or_null("/root/Save")
	if sv and sv.has_method("write"):
		sv.write()

func _story_cards_on() -> bool:
	var g := get_node_or_null("/root/Game")
	return _renders and not (g != null and "nostory" in str(g.get("query")))

func _story_card(id: String) -> void:
	var st := _story()
	if st.is_empty() or TFStory.seen(st, id) or TFStory.card(id).is_empty():
		return
	if not _story_cards_on():
		return
	TFStory.mark_seen(st, id)
	_story_write()
	if Arrival.has_film(id):
		# a chapter arrival made as a Style A film (cine/arrival.gd) plays in place of its card
		await _story_film(func(): await Arrival.play(self, id, {"hero": hero_id}), Arrival.layer_name(id))
		return
	voice.stop()
	await StoryCard.play(self, id, hero_id)

func _story_start(sp: Dictionary) -> void:
	var st := _story()
	if st.is_empty():
		return
	TFStory.bring_home(st, [hero_id])   # the toy you play as is the one the Kid was hugging: it stayed safe
	_story_write()
	await _story_prologue()
	await _story_chapter(int(sp.world))

## The opening film (cine/prologue.gd, the v5 film on the locked v5 script) the first time a
## save slot's story starts,
## in place of the old prologue card (played through _story_film).
func _story_prologue() -> void:
	var st := _story()
	if st.is_empty() or TFStory.seen(st, "prologue") or not _story_cards_on():
		return
	TFStory.mark_seen(st, "prologue")
	_story_write()
	await _story_film(func(): await Prologue.play(self, {"hero": hero_id, "v5": true}), "PrologueFilm")

const FILM_START_S := 30.0    # a film's set builds in a few seconds, even on a phone
const FILM_MAX_S := 420.0     # the longest run (the v5 opening) is about 4:06

## Plays a Style A film (`play` awaits Prologue.play or Arrival.play) over the board. Its own
## 3D world plays above the board, so the board's 3D stops drawing meanwhile (one world on
## screen at a time keeps the phone smooth), the board's music pauses (the film has its own),
## and both come back after. `layer_name` is the film's CanvasLayer (Prologue.stage).
func _story_film(play: Callable, layer_name: String) -> void:
	voice.stop()
	var vp := get_viewport()
	var was_off := vp.disable_3d
	if music:
		music.stream_paused = true   # the film plays its own music
	# the film puts up its black cover before its first await, so the board is never seen
	# with its 3D off
	vp.disable_3d = true
	# Watchdog: if the film never starts (its black cover is still up after FILM_START_S) or
	# never ends (FILM_MAX_S), take it down and give the board back, so a kid is never stuck
	# on a black screen with no SKIP (a script error or a device that can't load the set).
	var over := [false]
	var end_film := func():
		if not over[0]:
			over[0] = true
			_film_over.emit()
	var run := func():
		await play.call()
		end_film.call()
	run.call()
	get_tree().create_timer(FILM_START_S).timeout.connect(func():
		var f := get_node_or_null(layer_name)
		if f and f.get_node_or_null("Cover"):
			push_warning("story film: still building after %d s, skipped" % int(FILM_START_S))
			end_film.call())
	get_tree().create_timer(FILM_MAX_S).timeout.connect(func():
		if not over[0]:
			push_warning("story film: ran past %d s, skipped" % int(FILM_MAX_S))
		end_film.call())
	if not over[0]:
		await _film_over
	var film := get_node_or_null(layer_name)
	if film:
		film.queue_free()
	vp.disable_3d = was_off
	if music:
		music.stream_paused = false
		if not music.playing:
			_play_music("board")

func _story_chapter(w: int) -> void:
	if w < 0 or w >= Roster.WORLDS.size():
		return
	var ch := TFStory.chapter_of(str(Roster.WORLDS[w].id))
	if not ch.is_empty():
		await _story_card(str(ch.get("card", "")))

func _story_wild(foe: String) -> String:
	var nm := Roster.display_name(foe)
	return TFStory.line("wild") % (TFStory.shadow_name(nm) if TFStory.is_shadow(foe) else nm)

func _story_name(id: String) -> String:
	if Roster.HEROES.has(id) or Roster.MINIONS.has(id):
		return Roster.display_name(id)
	var d = Data.char_def(id) if Data.has_method("char_def") else {}
	return str(d.get("name", id)) if d is Dictionary else id

## After a board win: count the popped shadow (3 pops earn its Shadow look), bring home
## whoever that win frees (a little toy the first time its kind is popped; a world's
## mid and boss gates free that world's toys; the last boss frees everyone), and play
## their "Home!" moments. Nothing here is random or bought.
func _story_won(sp: Dictionary) -> void:
	var st := _story()
	if st.is_empty():
		return
	var foe := str(sp.foe)
	var skin := TFStory.add_pop(st, foe)
	var had: Dictionary = (st.get("unlock", {}) as Dictionary).duplicate()   # "You can play as" only for a toy new to the player
	var freed: Array = []
	if Roster.MINIONS.has(foe):
		freed = TFStory.bring_home(st, [foe])
	if sp.type == "boss":
		var wid := str(Roster.WORLDS[int(sp.world)].id)
		var gate := "boss" if sp.final or _is_world_end(sp) else "mid"
		freed += TFStory.bring_home(st, TFStory.rescues(wid, gate))
		var wd: Dictionary = Roster.WORLDS[int(sp.world)]
		if not Roster.MINIONS.has(foe) and (foe == wd.boss or foe == wd.mid) and str(TFStory.WHERE.get(foe, "")) == wid:
			# the boss's own real toy (Remy, Rex, Arthur...), when it's kept in this world. Wanda
			# isn't: the Hunter took her to Mount Gloom, so she comes home with the final win.
			freed += TFStory.bring_home(st, [foe])
		if sp.final:
			freed += TFStory.bring_home(st, TFStory.still_caught(st))
	_story_write()
	var cards := _story_cards_on()
	var playable := _playable()
	var nxt := TFStory.next_rescue(st, playable)
	# the last Rescued! card also carries Pip's pointer to who's next in this slot's story
	var last_card := ""
	for id in freed:
		if (sp.final and id != "payne") or id == hero_id or not playable.has(id) or TFStory.home_lines(id).is_empty():
			continue
		last_card = id
	for id in freed:
		if sp.final and id != "payne":
			continue   # the finale brings everyone else home at once
		var nm := _story_name(id)
		if id == hero_id:
			# the toy you're playing is never "rescued" (grown-up "all toys" runs); a few
			# still carry a clue the story needs, played as a plain card (locked as-variants)
			var alt := TFStory.home_as(id)
			if cards and not alt.is_empty():
				voice.stop()
				await StoryCard.play_lines(self, "", str(alt.get("title", "")), Color("#7FE08A"), alt.lines)
			continue
		if TFStory.home_lines(id).is_empty():
			# a little toy: a quick cheer on the board, no card
			hud.banner(TFStory.line("little_home") % nm, UIStyle.GREEN, 1.2)
			say(TFStory.line("little_home") % nm)
			sfx("success")
			if _renders:
				await get_tree().create_timer(1.6).timeout
			continue
		if cards:
			voice.stop()
			var ls: Array = [{"who": id, "text": TFStory.line("home") % nm, "voice": "emma"}]   # the toy's own picture, its cage bursting open; Emma says it (not "The Galactic Hunter is home!" in his own voice)
			ls.append_array(TFStory.home_lines(id, hero_id))
			if _locks_on() and playable.has(id):
				if not had.has(id):
					ls.append({"who": "pip", "text": TFStory.line("can_play") % nm})   # only for a toy new to the player
				if id == last_card and nxt != "":
					ls.append({"who": "pip", "text": TFStory.next_line(nxt, _story_name(nxt))})   # also in a replayed slot
			await StoryCard.play_lines(self, "Rescued!", TFStory.line("home") % nm, Color("#7FE08A"), ls, {"cage": id})
		var next := TFStory.after_home(id)
		if next != "":
			await _story_card(next)
	if sp.type == "boss" and not sp.final and str(Roster.WORLDS[int(sp.world)].id) == "bog-shack" and _is_world_end(sp):
		# her shadow pops but Wanda doesn't come home: her message from Mount Gloom plays
		await _story_card("lore_wanda")
	if skin:
		hud.banner("Shadow look!", UIStyle.PURPLE, 1.4)
		say(TFStory.line("skin") % Roster.display_name(foe), 3.0)
		sfx("reward")
		if _renders:
			await get_tree().create_timer(2.4).timeout

func _story_finale() -> void:
	await _story_card("finale")
	await _story_card("epilogue")
