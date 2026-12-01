# The answer-is-the-attack fight, interactive (src/game/battle-controller.js in
# strike mode, played in the Haunted Forest with the fight sample's look).
# The rules live in core/battle.gd (TFBattle); this scene only stages them:
# camera shots, toy swings, effects, the glass buttons and the question gems.
#
# Smoothness rules for Matt's iPhone (see PORT_PLAN.md): every effect and shader
# is compiled once behind a cover before the first fight of a session, scenery
# is merged, no full-screen copies, 3D drawn at ~1800 px across at most.
extends Node3D

const HERO_X := -2.4
const FOE_X := 2.4
const CALLS := {"fight": "Ready? Fight!", "boss": "Boss battle! You can do it!", "special": "Super move!",
	"hangOn": "Hang on!", "win": "You win!", "lose": "Nice try! Let's go again!"}
# Which character move sound plays at which beat (timings from the sounds
# task's sheet). charge = special charge-up, fire = special release, each = every
# shot that lands, end = last hit, attack = plain strike, roar = intro/victory.
const CUES := {
	"rex": {"charge": "rexRoar", "fire": "rexCannon", "roar": "rexRoar"},
	"tree": {"charge": "hauntedForest"},
	"rockfish": {"charge": "tidalRage", "each": "splashSmall", "end": "splash"},
	"arthur": {"charge": "stoneRumble", "fire": "swordDraw"},
	"witch": {"charge": "potionStorm", "each": "glassPop"},
	"nightwing": {"charge": "midnightStorm"},
	"roo": {"charge": "powerPaws", "each": "pawStamp"},
	"bass": {"charge": "freshBatteries", "attack": "plaqueSwing"},
	"crookhook": {"charge": "squawk", "attack": "hookShing", "each": "cannonShot", "end": "splash"},
	"jackknife": {"charge": "giggle", "fire": "slideWhistle", "each": "pumpkinThonk", "attack": "snikt", "roar": "boneRattle"},
	"wolfgang": {"charge": "huffPuff", "attack": "pawThud", "roar": "howl"},
	"payne": {"charge": "orbitalStrike", "attack": "halberdHum", "guard": "shieldZap", "roar": "servoStep"},
	# minions: their one signature sound on the intro roar and their super move
	"rexlet": {"roar": "babyRoar", "charge": "babyRoar"},
	"sprout": {"roar": "leafSwirl", "charge": "leafSwirl"},
	"minnow": {"roar": "splash", "end": "splash"},
	"squire": {"roar": "toyTrumpet", "charge": "toyTrumpet"},
	"frog": {"roar": "ribbit", "charge": "ribbit"},
	"imp": {"roar": "impJig", "charge": "impJig"},
	"bones": {"roar": "boneRattle", "charge": "boneRattle"},
	"squirrel": {"roar": "nutStash", "charge": "nutStash"},
	"crab": {"roar": "crabClack", "charge": "crabClack"},
}
const HIT_WORDS := ["WHAP!", "BAM!", "POW!", "BONK!"]

static var warmed := false

var opts := {}
var s := {}
var chars := {}
var pathway := "early"
var learning := true
var arena: Arena
var fx: Fx
var cam: Camera3D
var cam_attr: CameraAttributesPractical
var F := {}        # side -> Fighter
var D := {}        # side -> pose drivers (floats the director tweens)
var pack: MinionPack = null   # weaker minions fight 2 or 3 at a time (scenes/battle/minion_pack.gd)
var info := {}     # side -> {height, muzzle(local), id}
var hud: StrikeHud
var qlayer: CanvasLayer
var cview: Control
var sview: Control
var rng: TFQRng
var phase := "intro"
var locked := true
var gone := false
var off_n := 0
var foe_n := 0
var pressed_move := {}
var coached := ""
var xp_start := 0
var toy_start := {}   # the hero toy's xp and level when the fight began, for the result screen
var xp_gained := 0
var shields := {}
var brace_mi: MeshInstance3D
var dizzy_t := 0.0

# camera
var shot_name := "intro"
var shot_side := "hero"
var shot_t := 0.0
var cam_pos := Vector3(0, 6.5, 16.0)
var cam_look := Vector3(0, 1.5, -2.0)
var cam_fov := 46.0
var shake := 0.0
var fov_kick := 0.0
var hitstop := 0.0   # seconds of near-freeze on a hit; timed, so a slower phone frame never stretches it
var slowmo := 1.0
var calm := false
var frame := 0
var t := 0.0
# Phantom Camera (MIT, addons/phantom_camera): one PhantomCamera3D per shot and
# side; the host on the real camera blends between them with each shot's tween,
# and a noise emitter gives the hit shake. ?nopcam falls back to the hand-rolled
# camera below.
const SHOT_TWEEN := {"intro": [0.0, 1], "wide": [0.6, 1], "question": [0.45, 1], "attack": [0.35, 7], "react": [0.22, 7],
	"charge": [0.4, 1], "fire": [0.14, 7], "close": [0.45, 1], "ko": [0.3, 1], "victory": [0.8, 1]}
var use_pcam := true
var pcams := {}
var pcam_n := 0
var active_pcam: Node3D
var prev_pcam: Node3D
var shaker: Node3D
var shake_noise: Resource
var _last_shake := 0.0

# words pinned to the world, laid out on the HUD
var words: Array = []
var word_layer: CanvasLayer
var fps_label: Label
var _fps_acc := 0.0
var _fps_n := 0
var _fps_worst := 0.0
var _pause_layer: CanvasLayer
var snap_dir := OS.get_environment("TF_SNAP")   # dev: save a frame every 0.5 s
var _snap_t := 0.0
var auto := false   # ?auto plays itself (headless tests and the perf run)

func setup(args: Dictionary) -> void:
	opts = args

func is_web() -> bool:
	return OS.has_feature("web") or OS.get_environment("TF_WEB_TEST") != ""

# ---------------------------------------------------------------- build
func _ready() -> void:
	chars = Data.characters
	pathway = Game.pathway()
	learning = bool(Save.setting("learning", true))
	calm = bool(Save.setting("reducedMotion", false))
	rng = TFQRng.new()
	var ids: Array = Data.playable_ids()
	var hero_id: String = opts.get("hero", "rex")
	if not ids.has(hero_id):
		hero_id = "rex"
	var foe_id: String = opts.get("foe", "")
	# on the board a boss gate can be your own toy's Shadow Twin (board_data.gd), so the board
	# may ask for a mirror fight; anywhere else a foe is never the hero
	var mirror_ok := String(opts.get("from", "")) == "board"
	if not (ids.has(foe_id) or Data.minions.has(foe_id)) or (foe_id == hero_id and not mirror_ok):
		foe_id = Game.opponent_for(hero_id)
	# the hero fights in its equipped armor and move styles (core/gear.gd, src/main.js startBattle)
	var toys_rec: Dictionary = Save.data.get("toys", {}) if Save.data.get("toys") is Dictionary else {}
	var rec: Dictionary = toys_rec.get(hero_id, {}) if toys_rec.get(hero_id) is Dictionary else {}
	chars = TFGear.kit_chars(Data.characters, hero_id, TFGear.normalize_kit(rec.get("kit"), rec), rec)
	var start_energy := 0
	if opts.get("retry", false):
		start_energy = TFOutcome.retry_hand(Save.data.get("progress", {}), foe_id)
	s = TFBattle.create_battle({"heroId": hero_id, "foeId": foe_id, "chars": chars, "arenaId": opts.get("arena", "haunted-forest"),
		"boss": opts.get("boss", false), "pathway": pathway, "startEnergy": start_energy, "guided": opts.get("guided", false), "strike": true,
		"pack": Data.minions.has(foe_id), "little": pathway == "early"})
	xp_start = int(Save.data.get("player", {}).get("xp", 0))
	var trec = Save.data.get("toys", {}).get(hero_id) if Save.data.get("toys") is Dictionary else null
	toy_start = {"xp": int(trec.get("xp", 0)), "level": int(TFGear.level_of(trec))} if trec is Dictionary else {"xp": 0, "level": 1}
	var build_us := Time.get_ticks_usec()
	var reused := _take_world(String(s.get("arenaId", "haunted-forest")))
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 200.0
	cam_attr = CameraAttributesPractical.new()
	cam_attr.dof_blur_far_enabled = false
	cam.attributes = cam_attr
	add_child(cam)
	cam.make_current()
	use_pcam = not Game.query.contains("nopcam")
	if use_pcam:
		var host := PhantomCameraHost.new()
		cam.add_child(host)
		shake_noise = PhantomCameraNoise3D.new()
		shake_noise.amplitude = 6.0
		shake_noise.frequency = 1.6
		shake_noise.positional_noise = true
		shaker = PhantomCameraNoiseEmitter3D.new()
		shaker.noise = shake_noise
		shaker.noise_emitter_layer = 1
		shaker.growth_time = 0.0
		shaker.duration = 0.08
		shaker.decay_time = 0.3
		add_child(shaker)
	Sound.load_fighters([hero_id, foe_id])
	_add_fighter("hero", hero_id, HERO_X, 1.0)
	_add_fighter("foe", foe_id, FOE_X, -1.0)
	if Game.query.contains("auto"):
		print("BATTLE_BUILD fight=%d world=%s ms=%.1f nodes=%d" % [_auto_runs + 1, "kept" if reused else "built", (Time.get_ticks_usec() - build_us) / 1000.0,
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	word_layer = CanvasLayer.new()
	word_layer.layer = 4
	add_child(word_layer)
	hud = StrikeHud.new()
	add_child(hud)
	hud.build(chars[hero_id], chars[foe_id], TFBattle.strike_slots(s), pathway)
	hud.action.connect(_on_action)
	hud.pause_pressed.connect(_pause)
	hud.set_hp("hero", s.hero.hp, s.hero.maxHp, true)
	pack = MinionPack.new(self, foe_id, int(s.foe.pack)) if s.foe.has("pack") else null
	_story_look(hero_id, foe_id)
	_foe_hp(s.foe, true)
	hud.set_energy(int(s.hero.energy), int(s.hero.get("specialCost", 3)))
	hud.set_meter(TFBattle.meter_of(s))
	qlayer = CanvasLayer.new()
	qlayer.layer = 6
	add_child(qlayer)
	cview = _make_view("res://ui/challenge_view.gd")
	if cview:
		cview.gem_right.connect(_gem_right)
		cview.gem_wrong.connect(_gem_wrong)
	sview = _make_view("res://ui/skill_input_view.gd")
	auto = Game.query.contains("auto")
	if Game.show_fps or bool(Save.setting("showFps", false)):
		fps_label = Glass.label("", 28, Color(0.6, 1.0, 0.6), 9, false)
		fps_label.position = Vector2(30, 990)
		fps_label.size = Vector2(1100, 60)
		fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hud.add_child(fps_label)
	if is_web():
		_fit_3d_resolution()
		get_tree().root.size_changed.connect(_fit_3d_resolution)
	_sync_status()
	if not warmed and OS.get_environment("TF_NOWARM") == "":
		await _warm_up()
	_make_all_pcams()
	_intro()

func _make_view(path: String) -> Control:
	if not ResourceLoader.exists(path):
		return null
	var sc = load(path)
	if not (sc is GDScript) or not sc.can_instantiate():
		return null
	var v: Control = sc.new()
	qlayer.add_child(v)
	# the view covers the whole screen; its own buttons catch taps, the empty
	# space must let taps fall through to the move buttons underneath
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

func _exit_tree() -> void:
	gone = true
	Engine.time_scale = 1.0
	if get_tree():
		get_tree().paused = false

func _add_fighter(side: String, id: String, x: float, facing: float) -> void:
	var toys: Dictionary = _kept.get("toys", {})
	var f: Fighter = toys.get(id)
	if is_instance_valid(f):
		f.reparent(self, false)
		f.reset()
	else:
		var m: Dictionary = Data.toy_model(id)
		if m.is_empty() and Data.minions.has(id):   # a board minion (scenes/battle/minion_fighter.gd)
			f = MinionFighter.new()
			add_child(f)
			(f as MinionFighter).setup_minion(id)
		else:   # a rigged toy, or one of the code-built four (scenes/battle/proc_fighter.gd)
			f = ProcFighter.make_toy(id)
			add_child(f)
		toys[id] = f
		_kept["toys"] = toys
	if f.has_meta("base_scale"):
		f.remove_meta("base_scale")
	# per-toy size (Czernobog towers, Remy is dog-sized); a boss foe is a size up.
	# _pose multiplies the node scale by base_scale, so anchors and hits follow.
	var size: float = TFLook.size(id)
	if side == "foe" and opts.get("boss", false):
		size = maxf(size, minf(size * 1.3, 2.0))   # a boss is a size up, but never shrinks a giant
	if side == "hero":   # an evolved toy stands a little taller (core/gear.gd EVOLUTIONS look.scale)
		size *= float(chars[id].get("evolution", {}).get("look", {}).get("scale", 1.0))
	if size != 1.0:
		f.set_meta("base_scale", size)
	f.visible = true
	f.base_x = x + signf(x) * maxf(size - 1.0, 0.0) * 0.55   # a big toy stands a step back
	f.facing = facing
	var aabb: AABB = f.mesh.get_aabb() if f.mesh else AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1.9, 1))
	var h: float = max(1.0, aabb.end.y) * size
	var mz: Array = chars[id].get("art", {}).get("anchors", {}).get("muzzle", [])
	var muzzle := Vector3(mz[0], mz[1], mz[2]) / 100.0 if mz.size() == 3 else Vector3(aabb.end.x * 0.6, maxf(1.0, aabb.end.y) * 0.72, 0)
	info[side] = {"id": id, "height": h, "muzzle": muzzle, "front": max(0.4, aabb.end.x) * size}
	if arena.tier != "forward_plus" and f.blob == null:
		f.add_blob(clamp(aabb.size.x * 0.55, 0.7, 1.3) * size, arena.soft_dot(128))
		f.blob.set_meta("size", size)
	elif f.blob and is_instance_valid(f.blob) and f.blob.mesh is PlaneMesh:
		# a toy kept from an earlier fight: its shadow takes this fight's size (boss, evolved)
		var r := clampf(aabb.size.x * 0.55, 0.7, 1.3) * size
		(f.blob.mesh as PlaneMesh).size = Vector2(r * 2.0, r * 1.3)
	F[side] = f
	if side == "hero":   # armor colour ring + evolution gems (ui/gear_look.gd, stage3d.js makeGearLook)
		GearLook.attach(f, chars[id])
	D[side] = {"strike": 0.0, "dash": 0.0, "hop": 0.0, "recoil": 0.0, "roar": 0.0, "guard": 0.0, "charge": 0.0,
		"ko": 0.0, "spin": 0.0, "dizzy": 0.0, "cheer": 0.0, "dash_to": 1.7, "walk": 0.0, "bounce": 0.0, "look": 0.0}

# Campaign story (core/story.gd): on the board every foe is a Shadow Twin (dark gloss,
# purple edge glow) except Czernobog, the real Gloom Lord. Off the board foes look as
# they always did. A hero wears its Shadow look only once it's earned and picked in the
# Gloom Zoo. Toys are kept between fights, so this is set on every fight, both ways.
func _story_look(hero_id: String, foe_id: String) -> void:
	var st: Dictionary = Save.data.get("story") if Save.data.get("story") is Dictionary else {}
	var wear: Dictionary = st.get("wear", {}) if st.get("wear") is Dictionary else {}
	var skins: Dictionary = st.get("skins", {}) if st.get("skins") is Dictionary else {}
	var hero_shadow := bool(wear.get(hero_id, false)) and bool(skins.get(hero_id, false))
	var foe_shadow := String(opts.get("from", "")) == "board" and TFStory.board_shadow(foe_id, hero_id)
	ShadowLook.apply(F.get("hero"), hero_shadow)
	ShadowLook.apply(F.get("foe"), foe_shadow)
	if pack:
		for m in pack.members:
			ShadowLook.apply(m, foe_shadow)

# ---------------------------------------------------------------- kept world
# The forest, its sky and lights, the effect nodes and every toy are built once
# per page load and kept between fights. Building them again for each fight
# threw away and remade hundreds of meshes, textures and materials, which is
# what stalled a phone for seconds (the fight thread's iPhone tests). Between
# fights they wait, hidden, under one node off the root, so their own timers
# and fades finish normally; the next fight takes them back and resets them.
static var _auto_runs := 0
static var _kept := {}   # arena_id, we, arena, fx, toys {id: Fighter}
static var _hold: Node3D
var world_env: WorldEnvironment
var _released := false

func _take_world(arena_id: String) -> bool:
	if _kept.get("arena_id", "") == arena_id and is_instance_valid(_kept.get("arena")) and is_instance_valid(_kept.get("fx")):
		world_env = _kept.we
		add_child(world_env)
		arena = _kept.arena
		fx = _kept.fx
		arena.reparent(self, false)
		fx.reparent(self, false)
		arena.visible = true
		if "occluders" in arena:
			for tag in arena.occluders:
				for prop in arena.occluders[tag]:
					if is_instance_valid(prop):
						prop.visible = true   # the last fight's final shot may have moved one aside
		fx.visible = true
		fx.reset_slots()
		for c in fx.get_children():
			if not c.has_meta("pooled"):
				c.queue_free()   # one-off nodes from the last fight
		return true
	# first fight, or a different arena: build it (an old arena is let go)
	for k in ["we", "arena", "fx"]:
		var old = _kept.get(k)
		if is_instance_valid(old):
			old.queue_free()
	world_env = WorldEnvironment.new()
	add_child(world_env)
	arena = Arenas.make(arena_id)
	add_child(arena)
	arena.build(world_env)
	fx = Fx.new()
	add_child(fx)
	fx.setup(arena)
	_kept["arena_id"] = arena_id
	_kept["we"] = world_env
	_kept["arena"] = arena
	_kept["fx"] = fx
	return false

# The VS screen calls this once its names have slammed in: build the arena,
# its effects and both toys now, into the kept world, so the fight opens on
# them instead of freezing for up to a second at the switch (the CPU probe's
# 0.1-1.4 s frozen frame). Nothing here is shown; _take_world and _add_fighter
# pick it all up as if it were kept from an earlier fight.
static func prebuild(tree: SceneTree, o: Dictionary) -> void:
	var arena_id := String(o.get("arena", "haunted-forest"))
	if not is_instance_valid(_hold):
		_hold = Node3D.new()
		_hold.name = "KeptBattleWorld"
		_hold.visible = false
		tree.root.add_child(_hold)
	elif not _hold.is_inside_tree():
		return   # still being added by a fight's release this frame; build at the switch as before
	if not (_kept.get("arena_id", "") == arena_id and is_instance_valid(_kept.get("arena")) and is_instance_valid(_kept.get("fx"))):
		for k in ["we", "arena", "fx"]:
			var old = _kept.get(k)
			if is_instance_valid(old):
				old.queue_free()
		var we := WorldEnvironment.new()
		var a: Arena = Arenas.make(arena_id)
		_hold.add_child(a)
		a.build(we)
		var fxn := Fx.new()
		_hold.add_child(fxn)
		fxn.setup(a)
		_kept["arena_id"] = arena_id
		_kept["we"] = we
		_kept["arena"] = a
		_kept["fx"] = fxn
	var toys: Dictionary = _kept.get("toys", {})
	for id in [o.get("hero", ""), o.get("foe", "")]:
		id = String(id)
		if id == "" or is_instance_valid(toys.get(id)):
			continue
		var f: Fighter
		if Data.toy_model(id).is_empty() and Data.minions.has(id):
			f = MinionFighter.new()
			_hold.add_child(f)
			(f as MinionFighter).setup_minion(id)
		elif Data.playable_ids().has(id):
			f = ProcFighter.make_toy(id)
			_hold.add_child(f)
		else:
			continue
		f.visible = false
		toys[id] = f
	_kept["toys"] = toys

# Shaders compile the first time something is drawn, not when it's built, so a
# prebuilt arena (or toy) that is new this session still froze the fight's first
# frames as the toys walked in (1.3 s on the test GPU for a second arena; the
# first fight's warm-up cover handles the first one). The VS card calls
# precompile() once its card is still: the kept world is drawn for two frames
# behind the opaque card, from the wide view and close in, then put away again.
# Returns false when there is nothing new to draw.
static var _drawn := {}   # arena and toy ids already drawn once this session
static var _pre_cam: Camera3D
static var _pre_env: WorldEnvironment

static func precompile(tree: SceneTree, o: Dictionary) -> bool:
	var arena_id := String(o.get("arena", "haunted-forest"))
	var ids := [String(o.get("hero", "")), String(o.get("foe", ""))]
	var fresh: bool = not _drawn.has(arena_id) or ids.any(func(i): return i != "" and not _drawn.has(i))
	if not fresh or not Game.warmed or not is_instance_valid(_hold) or not _hold.is_inside_tree() \
			or _kept.get("arena_id", "") != arena_id or not is_instance_valid(_kept.get("arena")):
		return false
	var we = _kept.get("we")
	if is_instance_valid(we) and not we.is_inside_tree():
		_hold.add_child(we)
		_pre_env = we
	var toys: Dictionary = _kept.get("toys", {})
	for i in ids.size():
		var f = toys.get(ids[i])
		if is_instance_valid(f):
			f.visible = true
			f.position = Vector3(HERO_X if i == 0 else FOE_X, 0, 0)
	_pre_cam = Camera3D.new()
	_pre_cam.fov = 40.0
	_hold.add_child(_pre_cam)
	_pre_cam.position = Vector3(0, 1.9, 8.4)
	_pre_cam.look_at(Vector3(0, 1.2, 0), Vector3.UP)
	_pre_cam.make_current()
	_hold.visible = true
	await tree.process_frame
	if is_instance_valid(_pre_cam):
		_pre_cam.position = Vector3(-1.2, 1.4, 3.6)
		_pre_cam.look_at(Vector3(0.6, 1.0, 0), Vector3.UP)
	await tree.process_frame
	await tree.process_frame
	precompile_end()
	_drawn[arena_id] = true
	for i in ids:
		_drawn[i] = true
	return true

# Puts the drawn world back out of sight (also called if the card is left early).
static func precompile_end() -> void:
	if is_instance_valid(_pre_cam):
		_pre_cam.queue_free()
	_pre_cam = null
	if is_instance_valid(_pre_env) and _pre_env.get_parent() == _hold:
		_hold.remove_child(_pre_env)
	_pre_env = null
	if is_instance_valid(_hold):
		_hold.visible = false
		for f in _kept.get("toys", {}).values():
			if is_instance_valid(f) and f.get_parent() == _hold:
				f.visible = false

# Game.goto calls this just before the battle is freed: hand the world and the
# toys back to the holder so they outlive this scene.
func release() -> void:
	if _released:
		return
	_released = true
	gone = true
	set_process(false)
	if not is_instance_valid(_hold):
		_hold = Node3D.new()
		_hold.name = "KeptBattleWorld"
		_hold.visible = false
		get_tree().root.add_child.call_deferred(_hold)   # goto may run mid-frame
	if is_instance_valid(world_env) and world_env.get_parent() == self:
		remove_child(world_env)   # only one environment may be live; the next screen may have its own
	for n in [arena, fx]:
		if is_instance_valid(n) and n.get_parent() == self:
			n.reparent(_hold, false)
	for side in F:
		var f: Fighter = F[side]
		if is_instance_valid(f) and f.get_parent() == self:
			f.reparent(_hold, false)
	if pack:
		pack.release(_hold)

func _fit_3d_resolution() -> void:
	var w := float(DisplayServer.window_get_size().x)
	# Phones draw at most 2 device pixels per CSS pixel (see the web head
	# script), so a phone canvas is ~1700 wide and 3D renders at full size
	# with no upscale. Desktops keep the 0.8 ceiling.
	var top := 1.0 if (OS.has_feature("web_ios") or OS.has_feature("web_android")) else 0.8
	get_viewport().scaling_3d_scale = clamp(1800.0 / max(w, 1.0), 0.5, top)

# ---------------------------------------------------------------- warm-up
# Compile every effect, shader and particle program once, behind a cover, so
# nothing hitches the first time it appears in a fight (the iPhone showed a
# 4.2 s freeze at the sample's knockout and a 0.5 s hitch at the cannon charge).
func _warm_up() -> void:
	if is_web():
		_reserve_memory()
	Sound.register_samples()
	var tracks := [Sound.battle_track(String(s.get("arenaId", "")), bool(s.get("boss", false))), "victory", "nap"]
	Sound.prefetch_music(tracks)
	var cover := CanvasLayer.new()
	cover.layer = 100
	add_child(cover)
	var bg := ColorRect.new()
	bg.color = Color(0.078, 0.067, 0.102)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_child(bg)
	var l := Glass.label("Getting the battle ready...", 64, Color(1.0, 0.82, 0.31), 12)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_child(l)
	cam.position = Vector3(0, 1.9, 8.4)
	cam.look_at(Vector3(0, 1.2, 0), Vector3.UP)
	var temp: Array = []
	var at := Vector3(0, 1.2, 0.5)
	var col := Color(1.0, 0.55, 0.15)
	fx.burst(at, {"amount": 40, "life": 0.6, "speed": 3.0, "size": 0.8, "trail": true, "bounce": true, "energy": 4.0})
	var p := fx.burst(at, {"amount": 40, "life": 0.6, "explode": 0.0, "speed": 0.1, "shape_r": 1.0, "size": 0.6, "trail": true, "trail_life": 0.08, "energy": 4.0, "gravity": Vector3.ZERO})
	p.one_shot = false
	temp.append(p)
	fx.sparks(at, col, 30)
	fx.smoke(at, Color(0.3, 0.22, 0.28), 10, 1.6)
	fx.dust(Vector3(0, 0, 0.5), 10)
	fx.debris(at, 10)
	fx.leaves(at, 10)
	fx.confetti(at)
	fx.stars(at, 10)
	temp.append(fx.orb(at, col, 0.2))
	temp.append(fx.beam(Vector3(-2, 1.2, 0.5), Vector3(2, 1.2, 0.5), col, 0.15))
	temp.append(fx.light(at, col, 4.0, 6.0, false))
	fx.shockwave(at, cam, 3.0, 0.6)
	fx.ground_ring(Vector3(0, 0, 0.5), col, 3.0)
	temp.append(fx.scorch(Vector3(0, 0, 1.0), 1.5))
	temp.append(fx.word("WARM!", at, col, 0.8))
	var g := fx.gem(at + Vector3(1, 0, 0), "3", Color("#5FE3FF"))
	temp.append(g)
	temp += fx.roots(Vector3(0, 0, 0.8), 3)
	temp.append(fx.ghosts(Vector3(0, 0.4, 0), 1.0))
	temp.append(fx.shield(at, 1.2))
	for fs in WORD_SIZES:
		var wl := Glass.label("WHAP! BAM! POW! BONK! ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789 ?'-", fs, col, int(fs * 0.3))
		wl.modulate.a = 0.01
		word_layer.add_child(wl)
		temp.append(wl)
	MoveFx.warm(self)
	AttackKit.warm(self)
	for side in F:
		F[side].flash = 1.0
		F[side].pose(0.016)
	# the menus' toy display (win/nap screen, title) needs shaders of its own the
	# first time it draws after a fight (0.3-0.4 s on the test GPU, every first
	# result screen): draw one here once, under the cover
	var stage := ToyStage.mount(self)
	stage.show_toy(String(opts.get("hero", "rex")))
	var stage_layer: Node = stage.get_parent().get_parent().get_parent()
	for i in 12:
		await get_tree().process_frame
	stage_layer.queue_free()
	for n in temp:
		if is_instance_valid(n) and not (n is GPUParticles3D):
			n.queue_free()
	for c in fx.get_children():
		c.queue_free()
	# particle bursts live in the shared pool (kept between fights); hide the
	# warm-up ones now, the pool takes them back on its own timer
	for c in fx.pool().get_children():
		if c is GPUParticles3D:
			c.one_shot = true
			c.emitting = false
			c.visible = false
	# songs that have arrived decode here, behind the cover (see Sound.ready_music)
	Sound.ready_music(tracks)
	await get_tree().process_frame
	warmed = true
	Game.warmed = true
	var tw := create_tween()
	tw.tween_property(bg, "color:a", 0.0, 0.25)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.2)
	tw.tween_callback(cover.queue_free)

# Grow the page's memory once behind the cover (from the fight thread's iPhone
# fix): web memory only grows, and growing it mid-fight can stall a phone.
static var _reserved := false
func _reserve_memory() -> void:
	if _reserved:
		return
	_reserved = true
	var block := PackedByteArray()
	block.resize(128 * 1048576)
	block.clear()

# ---------------------------------------------------------------- flow
func _intro() -> void:
	phase = "intro"
	set_shot("intro")
	# shot_name starts as "intro", so set_shot returned early and no shot camera was
	# live: the host showed a default camera (tight, not pulled back for a giant).
	shot_t = 0.0
	if use_pcam and active_pcam == null:
		_activate_pcam()
	# both toys walk in from the sides (Fighter.drive turns the travel into steps)
	for sd in ["hero", "foe"]:
		D[sd].walk = 1.0
		drv(sd, "walk", 0.0, 1.45 if sd == "hero" else 1.3, Tween.TRANS_SINE, Tween.EASE_OUT)
	Sound.music(Sound.battle_track(String(s.get("arenaId", "")), bool(s.get("boss", false))))
	await wait(1.6)
	if gone: return
	_roar("hero")
	word(String(chars[info.hero.id].get("name", "")).to_upper() + "!", F.hero.global_position + Vector3(0.4, info.hero.height + 0.2, 0), TFLook.color(info.hero.id), 0.7)
	await wait(0.6)
	_roar("foe")
	await wait(0.7)
	set_shot("wide")
	hud.show_banner("FIGHT!", Glass.GOLD, 0.8)
	Sound.say(CALLS.boss if s.get("boss", false) else CALLS.fight)
	Sound.sfx("ready")
	await wait(1.0)
	_hero_turn()

func _hero_turn() -> void:
	if gone: return
	phase = "choose"
	set_shot("wide")
	_persist_when_still()
	Sound.sfx("turn")
	var probe: Dictionary = s.duplicate(true)
	probe["turn"] = "foe"
	var intent = TFBattle.foe_intent(probe, chars)
	var threat: bool = intent == "slam" or (s.foe.get("windup", false) and (intent == "quick" or intent == "power"))
	var can_special := TFBattle.can_act(s, "special")
	hud.set_energy(int(s.hero.energy), int(s.hero.get("specialCost", 3)))
	hud.set_next_attack(_move_of("power"))
	hud.show_actions(true, {"locked": {"guard": not TFBattle.can_act(s, "guard"), "special": not can_special},
		"suggest_guard": threat, "special_ready": can_special, "break_it": s.foe.get("braced", false) and can_special})
	var tut: Dictionary = Save.data.get("progress", {}).get("tutorial", {})
	var point := ""
	if not tut.get("power", false):
		point = "power"
	elif can_special and not tut.get("special", false):
		point = "special"
	elif threat and not tut.get("guard", false):
		point = "guard"
	hud.point_at(point)
	if s.get("guided", false) and point != "" and point != coached:
		coached = point
		Sound.say(TFFirstSession.COACH.get(point, ""))
	locked = false
	if auto:
		await wait(0.4)
		var pick := "power"
		if can_special: pick = "special"
		elif threat and TFBattle.can_act(s, "guard"): pick = "guard"
		_on_action(pick)

func _on_action(slot: String) -> void:
	if phase != "choose" or locked:
		return
	if not TFBattle.can_act(s, slot):
		Sound.sfx("tryAgain")
		hud.nudge(slot)
		return
	locked = true
	_bolt_fired = false
	Sound.sfx("select")
	var prog: Dictionary = Save.data.get("progress", {})
	if not prog.has("tutorial") or not (prog.tutorial is Dictionary):
		prog["tutorial"] = {}
	prog.tutorial[slot] = true
	hud.point_at("")
	hud.show_actions(false)
	pressed_move = _move_of("power") if slot == "power" else {}
	var quality := "none"
	var domain = TFBattle.learning_for(slot)
	if auto and domain != null:
		await wait(0.3)
		quality = "indep" if randf() < 0.75 else "support"
		_fire_bolt(_screen_to_world(Vector2(960, 540)), Color(_move_of(slot).get("color", "#FFC914")), quality == "indep")
	elif learning and domain != null and cview:
		phase = "challenge"
		set_shot("question")
		quality = await _ask(String(domain), slot)
	elif domain != null and sview:
		phase = "challenge"
		set_shot("question")
		var input: String = TFSkillInput.off_input_for(pathway, {"timing": Save.setting("offTiming", true) != false,
			"little": s.get("little", false)})
		quality = await sview.run(input, {"kind": "special" if slot == "special" else "attack", "move": _move_of(slot), "pathway": pathway})
		var xp := TFProgression.xp_for_answer(TFSkillInput.xp_quality_for(quality))
		_award(xp)
	if gone: return
	phase = "hero"
	var before := s
	var r: Dictionary = TFBattle.hero_act(before, slot, quality, chars)
	s = r.state
	await _play_hero(slot, quality, r.events)
	if gone: return
	_sync_status()
	if s.get("result") != null:
		_end()
		return
	await wait(0.25)
	_foe_turn()

func _ask(domain: String, slot: String) -> String:
	var skill_key := "math" if domain == "math" else "letters"
	if not (Save.data.get("skills") is Dictionary):
		Save.data["skills"] = {}
	var skills: Dictionary = Save.data.get("skills", {})
	var lvl := TFDifficulty.play_level(skills.get(skill_key, {}), pathway)
	# tidy a saved learning record before use: a broken one used to crash the picker
	var L: Dictionary = TFLearningLog.normalize_learning(Save.data.get("learning"))
	Save.data["learning"] = L
	var off = Save.setting("offKinds", [])
	var ch: Dictionary = TFQuestionPicker.pick_question("math" if domain == "math" else "reading", lvl, rng,
		{"off": off if off is Array else [], "mem": L.get("mem"), "pathway": pathway})
	if ch.is_empty():
		# a maker that couldn't build a valid question returns {}: that showed a card
		# with no gems and the turn never came back. Ask an easy one instead.
		ch = TFQuestionPicker.pick_question("math" if domain == "math" else "reading", 1, rng, {"pathway": pathway})
		ch["eased"] = true
	_bolt_pending = false
	var quality: String = await cview.run(ch, {"kind": "special" if slot == "special" else "attack", "move": _move_of(slot), "pathway": pathway})
	if gone: return quality
	if not ch.get("eased", false):
		skills[skill_key] = TFDifficulty.record_result(skills.get(skill_key, {}), quality, TFDifficulty.band_for(pathway))
	TFLearningLog.record_answer(L, ch, quality, cview.get("last_stats") if cview.get("last_stats") is Dictionary else {})
	TFLearningLog.note_level(L, skill_key, lvl, TFDifficulty.play_level(skills.get(skill_key, {}), pathway), "auto")
	_award(TFProgression.xp_for_answer(quality))
	return quality

func _award(xp: int) -> void:
	if xp <= 0:
		return
	xp_gained += xp
	Save.data["player"] = TFProgression.award_xp(Save.data.get("player", {}), xp).player
	Save.data["toys"] = TFGear.award_toy_xp(Save.data.get("toys", {}), info.hero.id, xp).toys

func _foe_turn() -> void:
	if gone: return
	phase = "foe"
	Save.data["battle"] = null
	Save.mark_dirty()   # written on the hero's turn (a still screen), not mid-attack
	Sound.sfx("foeTurn")
	await wait(0.55)
	if gone: return
	var r: Dictionary = TFBattle.foe_act(s, chars)
	s = r.state
	var ev: Array = r.events
	var act: Dictionary = _find(ev, "action")
	var dmg: Dictionary = _find(ev, "damage", "hero")
	var foe_def: Dictionary = chars[info.foe.id]
	var a := String(act.get("action", ""))
	if a == "dizzy":
		set_shot("close", "foe")
		word("DIZZY!", _head("foe"), Color("#FFC914"), 0.8)
		Sound.sfx("ooh")
		await wait(1.0)
		D.foe.dizzy = 0.0
	elif a == "charge":
		await _foe_charge(TFBattle.move_for(foe_def, "special"))
	else:
		var apply := func(): if not dmg.is_empty(): hud.set_hp("hero", dmg.hp, dmg.maxHp)
		if pack:
			pack.hype()
		if a == "slam" or act.get("charged", false):
			await _special("foe", "hero", TFBattle.move_for(foe_def, "special"), dmg, apply)
		else:
			await _attack("foe", "hero", _foe_move(a), dmg, apply)
		var refl: Dictionary = {}
		for e in ev:
			if e.get("type") == "damage" and e.get("kind") == "reflect":
				refl = e
		if not refl.is_empty():
			_impact("foe", Color(0.6, 0.85, 1.0), 0.6, {})
			_foe_hp(refl)
	if gone: return
	for e in ev:
		match e.get("type"):
			"pack_ko":
				if pack:
					await pack.fall(e)
					pack.set_hp(s)
			"brace":
				if e.get("on", false):
					_brace(true)
				else:
					_brace(false)
			"meter":
				hud.set_meter({"meter": e.meter, "max": e.max, "windup": false})
			"secondwind":
				word("HANG ON!", _head("hero"), Glass.GOLD, 0.8)
				Sound.sfx("powerUp")
				Sound.say(CALLS.hangOn)
				await wait(0.35)
			"energy":
				if int(e.get("gained", 0)) > 0:
					await _energy_gain(e)
			"shield":
				if not e.get("on", true):
					_shield_off("hero")
	_sync_status()
	if s.get("result") != null:
		_end()
		return
	await wait(0.2)
	_hero_turn()

func _end() -> void:
	if phase == "end": return
	phase = "end"
	hud.show_actions(false)
	var win: bool = s.result == "win"
	var settled: Dictionary = TFOutcome.settle_battle(Save.data, s)
	var prog: Dictionary = Save.data.get("progress", {})
	for k in settled.progress:
		prog[k] = settled.progress[k]
	Save.data["progress"] = prog
	var before_player: Dictionary = Save.data.get("player", {}).duplicate()
	Save.data["player"] = settled.player
	var stars := int(settled.stars)
	if win:
		var wx := TFProgression.xp_for_win(stars)
		xp_gained += wx
		Save.data["toys"] = TFGear.award_toy_xp(Save.data.get("toys", {}), info.hero.id, wx).toys
	Save.data["battle"] = null
	Save.write()
	if auto:
		print("BATTLE_END %s turns=%d stars=%d xp=%d t=%.1fs" % [s.result, int(s.stats.get("turns", 0)), stars, xp_gained, t])
	var loser := "foe" if win else "hero"
	var winner := "hero" if win else "foe"
	# a little-kid fight ends with the foe getting tired: nobody falls unless the hero won
	var tired: bool = s.get("tired", false)
	Sound.say((TFFirstSession.COACH.win if s.get("guided", false) else CALLS.win) if win else CALLS.lose)
	if win:
		Sound.sfx("cheer")
	elif not tired:
		Sound.sfx("ooh")
	if tired:
		await _tired(win)
	else:
		await _ko(loser)
	if gone: return
	if win or not tired:
		set_shot("victory", winner)
		_victory(winner)
	else:
		set_shot("wide")
	await wait(2.4)
	if gone: return
	# test hook: ?auto&again plays three fights back to back, then quits
	if auto and Game.query.contains("again"):
		_auto_runs += 1
		if _auto_runs < 3:
			Game.start_battle(opts.merged({"vs": false}, true))
		else:
			get_tree().quit()
		return
	var p0 := TFProgression.xp_progress(xp_start)
	var p1 := TFProgression.xp_progress(int(Save.data.get("player", {}).get("xp", 0)))
	Game.finish_battle({"result": s.result, "hero": info.hero.id, "foe": info.foe.id, "stars": stars, "xp": xp_gained,
		"turns": int(s.stats.get("turns", 0)), "tired": tired,
		"player": {"from": float(p0.into) / max(1.0, float(p0.needed)) if p0.level == p1.level else 0.0,
			"to": float(p1.into) / max(1.0, float(p1.needed)), "level": p1.level},
		"toy": _toy_result()})

# The hero toy's own level before and after, for the result screen (src/ui/gear-ui.js toyResult).
func _toy_result() -> Dictionary:
	var trec = Save.data.get("toys", {}).get(info.hero.id) if Save.data.get("toys") is Dictionary else null
	var to := {"xp": int(trec.get("xp", 0)), "level": int(TFGear.level_of(trec))} if trec is Dictionary else {"xp": 0, "level": 1}
	return {"id": info.hero.id, "name": String(chars[info.hero.id].get("name", info.hero.id)), "from": toy_start.duplicate(), "to": to}

# The hero's turn waits on a tap, so the save goes there, once the camera has settled
# on the wide shot. A tap before then just leaves it for the next still moment.
func _persist_when_still() -> void:
	Save.data["battle"] = null
	Save.mark_dirty()
	await wait(0.9)
	if gone or phase != "choose" or not Save.dirty:
		return
	_persist()

func _persist() -> void:
	# nothing restores a fight part-way, so a fight is never kept in the save: one left
	# there by a quit or a closed tab stopped the guided first fight from being offered.
	# The write still keeps what the fight has learned so far (skills, learning log).
	Save.data["battle"] = null
	Save.write()

# ---------------------------------------------------------------- moves
# The move a slot plays. The Attack button climbs through the toy's three named
# attacks with the first-try streak; with questions off it steps through them.
func _move_of(slot: String, landed := false) -> Dictionary:
	var def: Dictionary = chars[info.hero.id]
	if slot == "power":
		var set := TFStrike.strike_set(def)
		if set.size() > 0:
			if not learning:
				var n := off_n - (1 if landed else 0)
				return set[posmod(n, set.size())]
			return set[min(TFStrike.strike_step(s.hero.get("combo", 0), landed), set.size() - 1)]
	var m = TFBattle.move_for(def, slot)
	return m if m is Dictionary else {"slot": slot, "name": slot, "color": "#FFC914", "icon": "fist"}

func _foe_move(action: String) -> Dictionary:
	var def: Dictionary = chars[info.foe.id]
	if action == "power":
		var set := TFStrike.strike_set(def)
		var i := foe_n
		foe_n += 1
		if set.size() > 0:
			return set[i % set.size()]
	var m = TFBattle.move_for(def, action)
	return m if m is Dictionary else {"slot": action, "name": action, "color": "#FF7A1A", "anim": "lunge"}

func _play_hero(slot: String, quality: String, ev: Array) -> void:
	if not learning and slot == "power":
		off_n += 1
	var move: Dictionary = pressed_move if not pressed_move.is_empty() else _move_of(slot, true)
	pressed_move = {}
	var dmg: Dictionary = _find(ev, "damage", "foe")
	var shatter := not _find(ev, "shatter").is_empty()
	# the gem lands in the toy first (learning off: the button's own crystal flies)
	if slot == "power" or slot == "special":
		if not _bolt_fired:
			_fire_bolt(_screen_to_world(hud.button_center(slot)), Color(move.get("color", "#FFC914")), quality == "indep" or slot == "special")
		while _bolt_pending:
			await get_tree().process_frame
	var col := Color(_bolt_color) if _bolt_color != "" else Color(move.get("color", "#FFC914"))
	_bolt_color = ""
	var apply := func():
		if dmg.is_empty(): return
		_foe_hp(dmg)
		if shatter:
			word("SHATTERED!", _head("foe"), Color("#FFE36A"), 1.0)
			shake = max(shake, 0.9)
			D.foe.dizzy = 1.0
			_brace(false)
		elif dmg.get("armored", false):
			word("Braced: half!", _head("foe"), Color(0.75, 0.78, 0.9), 0.7)
		elif int(dmg.get("combo", 0)) >= 2:
			word("COMBO x%d!" % int(dmg.combo), _head("foe"), Color("#FFE36A"), 0.85)
		hud.set_combo(int(s.hero.get("combo", 0)), true)
	if slot == "quick" or slot == "power":
		await _attack("hero", "foe", move, dmg, apply, col, quality)
		var heal: Dictionary = _find(ev, "heal")
		if slot == "power" and not heal.is_empty():
			hud.set_hp("hero", heal.hp, heal.maxHp)
			if int(heal.amount) > 0:
				_heal_glow("hero", "HEAL!")
	elif slot == "guard":
		await _guard_up("hero", move)
	elif slot == "special":
		hud.set_energy(int(s.hero.energy), int(s.hero.get("specialCost", 3)))
		Sound.say(CALLS.special)
		Sound.sfx("whooshBig")
		await _special("hero", "foe", move, dmg, apply, col)
		var dz: Dictionary = _find(ev, "dizzy")
		if not dz.is_empty():
			D.foe.dizzy = 1.0
			if dz.get("cancelledCharge", false):
				word("FIZZLE!", _head("foe"), Color("#F46036"), 0.8)
		if not _find(ev, "shield").is_empty() and _find(ev, "shield").get("on", false):
			await _guard_up("hero", {"name": "Shielded", "guard": "block", "color": move.get("color", "#6FC3FF")})
		var heal2: Dictionary = _find(ev, "heal")
		if not heal2.is_empty():
			hud.set_hp("hero", heal2.hp, heal2.maxHp)
			if int(heal2.amount) > 0:
				_heal_glow("hero", String(move.get("healWord", "HEAL!")))
	for e in ev:
		match e.get("type"):
			"pack_ko":
				if pack:
					await pack.fall(e)
					pack.set_hp(s)
			"ko":
				await wait(0.2)
				return
			"energy":
				if int(e.get("gained", 0)) > 0:
					if e.get("reason") == "bonus":
						word("BONUS!", _head("hero"), Glass.GOLD, 0.7)
					await _energy_gain(e)
			"meter":
				hud.set_meter({"meter": e.meter, "max": e.max, "windup": false})
				Sound.sfx("blockDrop" if int(e.get("delta", 0)) > 0 else "pop")
				await wait(0.3)
			"windup":
				hud.set_meter(TFBattle.meter_of(s))
				await _foe_windup()

# ---------------------------------------------------------------- staging
## The foe's health bar; a pack shows its front member's share (MinionPack).
func _foe_hp(e: Dictionary, instant := false) -> void:
	if pack:
		pack.set_hp(s, instant)
	else:
		hud.set_hp("foe", e.hp, e.maxHp, instant)

func _find(ev: Array, type: String, target := "") -> Dictionary:
	for e in ev:
		if e.get("type") == type and (target == "" or e.get("target") == target):
			return e
	return {}

func _other(side: String) -> String:
	return "foe" if side == "hero" else "hero"

func _center(side: String) -> Vector3:
	return F[side].global_position + Vector3(0, info[side].height * 0.5, 0)

func _head(side: String) -> Vector3:
	return F[side].global_position + Vector3(0, info[side].height + 0.25, 0)

func _muzzle(side: String) -> Vector3:
	return F[side].world_point(info[side].muzzle)

# Tween one pose driver. Returns the tween so callers can await it.
func drv(side: String, key: String, to: float, dur: float, trans := Tween.TRANS_SINE, ease := Tween.EASE_IN_OUT) -> Tween:
	var tw := create_tween()
	tw.tween_method(func(v): D[side][key] = v, float(D[side][key]), to, max(0.01, dur)).set_trans(trans).set_ease(ease)
	return tw

# A swing: wind back, strike through with overshoot, hold, recover.
func swing(side: String, key: String, wind: float, wind_t: float, strike_t: float, hold_t: float, rec_t: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(v): D[side][key] = v, float(D[side][key]), -wind, wind_t).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(v): D[side][key] = v, -wind, 1.0, strike_t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold_t)
	tw.tween_method(func(v): D[side][key] = v, 1.0, 0.0, rec_t).set_trans(Tween.TRANS_SINE)

# Run f after sec unless the fight has closed (a plain tree timer outlives the scene).
func later(sec: float, f: Callable) -> void:
	get_tree().create_timer(sec, false).timeout.connect(func(): if not gone and f.is_valid(): f.call())

func wait(sec: float) -> void:
	await get_tree().create_timer(sec, false).timeout

func cue(side: String, beat: String) -> bool:
	var k = CUES.get(info[side].id, {}).get(beat)
	if k == null:
		return false
	Sound.move(k)
	return true

func _roar(side: String) -> void:
	swing(side, "roar", 0.4, 0.25, 0.18, 0.45, 0.45)
	if not cue(side, "roar"):
		Sound.sfx("whoosh")

# Plain attacks: lunge (dash in and strike), shot (fire one or more bolts),
# ground (leap and stomp a quake along the floor). Special anims fall back to
# the nearest of the three with their own colour and word.
func _attack(att: String, def: String, move: Dictionary, dmg: Dictionary, apply: Callable, col := Color(-1, 0, 0), quality := "none") -> void:
	if col.r < 0.0:
		col = Color(move.get("color", "#FF7A1A"))
	# every toy's moves have their own motion and hit now (scenes/battle/attack_kit.gd)
	var recipe := AttackKit.recipe(String(info[att].id), move)
	if not recipe.is_empty():
		await AttackKit.run(self, att, def, move, recipe, dmg, apply, 1.4 if quality == "indep" else (0.7 if move.get("slot") == "quick" else 1.0))
		return
	var anim := String(move.get("anim", "lunge"))
	if anim in ["parrot", "pumpkinToss", "river", "dancers"]:
		anim = "shot"
	elif anim in ["howl", "gravity"]:
		anim = "ground"
	var name := String(move.get("name", ""))
	var power := 1.4 if quality == "indep" else (0.7 if move.get("slot") == "quick" else 1.0)
	set_shot("attack", att)
	if name != "" and String(move.get("word", "")).to_upper().trim_suffix("!") != name.to_upper():
		word(name.to_upper() + "!", _head(att), col, 0.8, 1.0)
	if anim == "shot":
		var n := int(move.get("shots", 1))
		swing(att, "strike", 0.3, 0.25, 0.12, 0.2 + 0.14 * n, 0.4)
		await wait(0.3)
		Sound.sfx("whoosh")
		for i in n:
			var last := i == n - 1
			var from := _muzzle(att)
			var to := _center(def) + Vector3(0, randf_range(-0.2, 0.25), 0.1)
			var orb := fx.orb(from, col, 0.12 if not last else 0.18)
			var lob := bool(move.get("lob", false))
			var tw := create_tween()
			tw.tween_method(func(u):
				if not is_instance_valid(orb): return
				var p := from.lerp(to, u)
				if lob: p.y += sin(u * PI) * 1.4
				orb.global_position = p, 0.0, 1.0, 0.32 if not lob else 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			if last:
				await tw.finished
				orb.queue_free()
				set_shot("react", def)
				_impact(def, col, power, dmg, move)
				apply.call()
			else:
				tw.tween_callback(func():
					if is_instance_valid(orb): orb.queue_free()
					fx.sparks(to, col, 30)
					if not cue(att, "each"): Sound.sfx("softHit"))
				await wait(0.14)
		await wait(0.6)
	elif anim == "ground":
		swing(att, "strike", 0.45, 0.3, 0.16, 0.3, 0.5)
		drv(att, "hop", 0.7, 0.3, Tween.TRANS_QUAD, Tween.EASE_OUT)
		Sound.sfx("jump")
		await wait(0.3)
		await drv(att, "hop", 0.0, 0.16, Tween.TRANS_QUAD, Tween.EASE_IN).finished
		Sound.sfx("land")
		shake = max(shake, 0.35)
		var g0 := Vector3(F[att].global_position.x, 0.02, 0.0)
		fx.ground_ring(g0, col, 3.0)
		fx.dust(g0, 30)
		# the quake runs along the floor to the target
		var g1 := Vector3(F[def].global_position.x, 0.02, 0.0)
		for k in 4:
			var p := g0.lerp(g1, (k + 1) / 4.0)
			later(0.06 * k, func(): fx.dust(p, 14); fx.debris(p + Vector3(0, 0.1, 0), 6))
		await wait(0.26)
		set_shot("react", def)
		fx.ground_ring(g1, col, 4.0)
		_impact(def, col, power * 1.1, dmg, move)
		apply.call()
		await wait(0.7)
	else:
		# lunge: crouch, dash in, strike, hold, slide back
		var gap: float = abs(F[def].base_x - F[att].base_x) - info[att].front - info[def].front * 0.6
		D[att].dash_to = max(0.3, gap)
		swing(att, "strike", 0.5, 0.3, 0.2, 0.3, 0.55)
		await wait(0.22)
		if not cue(att, "attack"):
			Sound.sfx("whoosh")
		await drv(att, "dash", 1.0, 0.24, Tween.TRANS_QUAD, Tween.EASE_IN).finished
		if move.get("sig", "") == "spiral" or move.get("icon", "") == "tail":
			drv(att, "spin", 1.0, 0.35, Tween.TRANS_QUAD, Tween.EASE_OUT)
		set_shot("react", def)
		_impact(def, col, power, dmg, move)
		apply.call()
		await wait(0.35)
		drv(att, "dash", 0.0, 0.5, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
		D[att].spin = 0.0
		await wait(0.55)

# A hit landing on `side`: sparks, light, a word, a shake and a hitstop sized to
# the hit, plus the move's signature effect.
func _impact(side: String, col: Color, power: float, dmg: Dictionary, move := {}) -> void:
	var at := _center(side) + Vector3(-0.25 * F[side].facing, 0, 0.2)
	var blocked: bool = dmg.get("blocked", false)
	var big: bool = dmg.get("big", false) or power >= 1.4
	if blocked:
		fx.sparks(at, Color(0.7, 0.85, 1.0), 50)
		word("BLOCKED!", _head(side), Color(0.6, 0.85, 1.0), 0.85)
		Sound.sfx("block")
		F[side].hit(0.3)
		shake = max(shake, 0.15)
		hitstop = 2.0 / 60.0
		return
	if move.has("afx"):
		_impact_own(side, at, col, power, big, move)
		return
	fx.sparks(at, col, int(60 + 50 * power))
	fx.stars(at, int(10 + 10 * power))
	var fl := fx.light(at, col, 8.0 + 8.0 * power, 7.0, false)
	create_tween().tween_property(fl, "light_energy", 0.0, 0.45)
	later(0.5, fl.queue_free)
	if big:
		fx.shockwave(at, cam, 3.5 + power, 0.5)
		fx.smoke(at, Color(0.3, 0.22, 0.28), 14, 1.8)
		Sound.sfx("bigHit")
	else:
		Sound.sfx("hit")
	MoveFx.play(self, side, at, col, power, move)
	var sig := String(move.get("sig", ""))
	match sig:
		"quake":
			fx.ground_ring(Vector3(F[side].global_position.x, 0.02, 0), col, 4.5)
			fx.debris(at, 18)
		"nova":
			fx.shockwave(at, cam, 5.0, 0.6)
			fx.burst(at, {"amount": 60, "life": 0.7, "speed": 5.0, "size": 0.9, "trail": true, "energy": 5.0, "cols": [Color(1, 1, 1, 1), col, Color(col, 0)]})
		"rain":
			for k in 5:
				var p := at + Vector3(randf_range(-0.8, 0.8), 2.4, randf_range(-0.3, 0.3))
				later(0.05 * k, func(): fx.sparks(p.lerp(at, 0.7), col, 20))
		"spikes":
			var rs := fx.roots(Vector3(F[side].global_position.x, 0, 0), 4)
			later(1.2, func(): for r in rs: if is_instance_valid(r): r.queue_free())
		"slash":
			fx.burst(at, {"amount": 50, "life": 0.35, "speed": 7.0, "size": 0.6, "trail": true, "trail_life": 0.12, "energy": 5.0, "gravity": Vector3.ZERO, "cols": [Color(1, 1, 1, 1), col, Color(col, 0)]})
		"spiral":
			fx.leaves(at, 20)
	var w: String = move.get("word", "") if move.get("word", "") != "" else HIT_WORDS[randi() % HIT_WORDS.size()]
	word(w, at + Vector3(0, 0.9, 0.3), Color("#FFC914") if not big else Color(1.0, 0.8, 0.15), 0.9 + 0.25 * power)
	F[side].flash = 1.0
	F[side].hit(power)
	shake = max(shake, 0.25 * power)
	fov_kick = -3.0 * power
	hitstop = floorf(2.0 + 2.0 * power) / 60.0

# A hit from a move with its own effects (attack_kit / attack_specials): the
# move's own splash, sparks, notes or slash instead of the shared sparks and stars.
func _impact_own(side: String, at: Vector3, col: Color, power: float, big: bool, move: Dictionary) -> void:
	var s_k := 0.85 + 0.25 * power
	for kind in move.afx:
		AttackFx.hit(self, String(kind), at, col, s_k, F[side].global_position)
	var fl := fx.light(at, col.lightened(0.2), 6.0 + 6.0 * power, 6.0, false)
	create_tween().tween_property(fl, "light_energy", 0.0, 0.4)
	later(0.45, fl.queue_free)
	if move.get("super", false):
		fx.ground_ring(Vector3(F[side].global_position.x, 0.02, 0), col, 4.5)
	Sound.sfx("bigHit" if big else "hit")
	var w: String = move.get("word", "") if move.get("word", "") != "" else HIT_WORDS[randi() % HIT_WORDS.size()]
	word(w, at + Vector3(0, 0.9, 0.3), Color("#FFC914") if not big else Color(1.0, 0.8, 0.15), 0.9 + 0.25 * power)
	F[side].flash = 1.0
	F[side].hit(power)
	shake = max(shake, 0.25 * power)
	fov_kick = -3.0 * power
	hitstop = floorf(2.0 + 2.0 * power) / 60.0

func _special(att: String, def: String, move: Dictionary, dmg: Dictionary, apply: Callable, col := Color(-1, 0, 0)) -> void:
	if col.r < 0.0:
		col = Color(move.get("color", "#FF7A1A"))
	if AttackKit.has_special(String(info[att].id)):
		await AttackSpecials.play(self, att, def, move, dmg, apply, Color(move.get("color", "#FF7A1A")))
		return
	set_shot("charge", att)
	word(String(move.get("name", "SUPER MOVE")).to_upper() + "!", _head(att), col, 0.9, 1.3)
	var m := _muzzle(att)
	var orb := fx.orb(m, col, 0.05)
	var ol := fx.light(m, col, 0.0, 7.0, false)
	var p := fx.burst(m, {"amount": 90, "life": 0.6, "explode": 0.0, "speed": 0.1, "shape_r": 1.3, "size": 0.7, "trail": true, "trail_life": 0.08, "energy": 5.0, "gravity": Vector3.ZERO,
		"cols": [Color(col, 0), col.lightened(0.2), Color(1, 1, 0.9, 1)], "offs": [0.0, 0.3, 1.0]})
	p.one_shot = false
	(p.process_material as ParticleProcessMaterial).radial_velocity_min = -3.5
	(p.process_material as ParticleProcessMaterial).radial_velocity_max = -2.5
	if not cue(att, "charge"):
		Sound.sfx("charge")
	drv(att, "charge", 1.0, 0.9)
	var grow := create_tween().set_parallel(true)
	grow.tween_method(func(v):
		if is_instance_valid(orb):
			orb.scale = Vector3.ONE * (1.0 + v * 6.0)
			orb.global_position = _muzzle(att)
		if is_instance_valid(ol):
			ol.light_energy = v * 8.0
			ol.global_position = _muzzle(att), 0.0, 1.0, 0.9)
	await wait(0.95)
	p.emitting = false   # the pool takes it back
	set_shot("fire", att)
	drv(att, "charge", 0.0, 0.1)
	swing(att, "recoil", 0.0, 0.01, 0.1, 0.25, 0.8)
	var beam := fx.beam(_muzzle(att), _center(def), col, 0.2)
	cue(att, "fire")
	Sound.sfx("boom")
	await wait(0.08)
	set_shot("react", def)
	var hits := int(max(1, int(move.get("hits", 1))))
	_impact(def, col, 2.0, dmg, move)
	fx.ground_ring(Vector3(F[def].global_position.x, 0.02, 0), col, 5.0)
	fx.debris(_center(def), 24)
	if not dmg.get("blocked", false):
		var sc := fx.scorch(Vector3(F[def].global_position.x - 0.5 * F[def].facing, 0, 0), 2.2)
		later(4.0, func(): if is_instance_valid(sc): sc.queue_free())
	apply.call()
	for k in hits - 1:
		await wait(0.18)
		fx.sparks(_center(def), col, 50)
		F[def].flash = 0.8
		if not cue(att, "each"):
			Sound.sfx("hit")
	cue(att, "end")
	await wait(0.4)
	var fade := create_tween().set_parallel(true)
	fade.tween_method(func(v): if is_instance_valid(beam): beam.material_override.set_shader_parameter("alpha", v), 1.0, 0.0, 0.35)
	fade.tween_property(beam, "scale", Vector3(0.1, 1, 0.1), 0.35)
	fade.tween_property(orb, "scale", Vector3.ONE * 0.01, 0.35)
	fade.tween_property(ol, "light_energy", 0.0, 0.4)
	await fade.finished
	for n in [beam, orb, ol]:
		if is_instance_valid(n): n.queue_free()
	await wait(0.4)

func _guard_up(side: String, move: Dictionary) -> void:
	var col := Color(move.get("color", "#6FC3FF"))
	set_shot("close", side)
	word(String(move.get("name", "GUARD")).to_upper() + "!", _head(side), col, 0.8)
	drv(side, "guard", 1.0, 0.25, Tween.TRANS_BACK, Tween.EASE_OUT)
	if not cue(side, "guard"):
		Sound.sfx("block")
	_shield_off(side)
	var sh := fx.shield(_center(side), info[side].height * 0.75 + 0.4)
	sh.material_override = sh.material_override.duplicate()
	sh.scale = Vector3.ONE * 0.6
	create_tween().tween_property(sh, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_method(func(v): if is_instance_valid(sh): sh.material_override.set_shader_parameter("alpha", v), 0.0, 0.6, 0.3)
	shields[side] = sh
	await wait(0.8)

func _shield_off(side: String) -> void:
	D[side].guard = 0.0
	var sh = shields.get(side)
	shields.erase(side)
	if sh and is_instance_valid(sh):
		var tw := create_tween()
		tw.tween_method(func(v): if is_instance_valid(sh): sh.material_override.set_shader_parameter("alpha", v), 0.6, 0.0, 0.3)
		tw.tween_callback(sh.queue_free)

func _foe_charge(move) -> void:
	var col := Color((move if move is Dictionary else {}).get("color", "#F46036"))
	set_shot("close", "foe")
	word("!", _head("foe"), Color("#F46036"), 1.2)
	Sound.sfx("warn")
	drv("foe", "charge", 1.0, 0.6)
	var p := fx.burst(_center("foe"), {"amount": 60, "life": 0.8, "explode": 0.0, "speed": 0.1, "shape_r": 1.2, "size": 0.6, "trail": true, "energy": 4.0, "gravity": Vector3(0, 2, 0),
		"cols": [Color(col, 0), col, Color(1, 1, 0.9, 0)]})
	p.one_shot = false
	await wait(1.0)
	p.emitting = false
	drv("foe", "charge", 0.35, 0.3)

func _foe_windup() -> void:
	set_shot("close", "foe")
	word("POWERING UP!", _head("foe"), Color("#F46036"), 0.8)
	Sound.sfx("charge")
	drv("foe", "charge", 0.5, 0.4)
	fx.ground_ring(Vector3(F.foe.global_position.x, 0.02, 0), Color("#F46036"), 3.0)
	await wait(0.9)

func _brace(on: bool) -> void:
	if on:
		if brace_mi and is_instance_valid(brace_mi): return
		brace_mi = fx.shield(_center("foe"), info.foe.height * 0.75 + 0.4)
		brace_mi.material_override = brace_mi.material_override.duplicate()
		brace_mi.material_override.set_shader_parameter("alpha", 0.45)
		word("Braced!", _head("foe"), Color(0.75, 0.78, 0.9), 0.8)
		Sound.sfx("blockDrop")
	elif brace_mi and is_instance_valid(brace_mi):
		var b := brace_mi
		brace_mi = null
		fx.sparks(b.global_position, Color(0.8, 0.85, 1.0), 80)
		b.queue_free()

func _heal_glow(side: String, text: String) -> void:
	word(text, _head(side), Color(0.5, 1.0, 0.55), 0.8)
	fx.burst(_center(side), {"amount": 40, "life": 1.0, "speed": 1.2, "size": 0.7, "energy": 3.0, "gravity": Vector3(0, 2, 0), "cols": [Color(0.6, 1, 0.6, 1), Color(0.3, 1, 0.5, 1), Color(0.3, 1, 0.5, 0)]})
	Sound.sfx("powerUp")

func _energy_gain(e: Dictionary) -> void:
	var cost := int(s.hero.get("specialCost", 3))
	var start := int(e.energy) - int(e.gained)
	var target := hud.button_center("special")
	for i in int(e.gained):
		var from := cam.unproject_position(_center("hero"))
		var dot := Glass.gem_dot(Color("#FFE36A"), 80.0)
		dot.position = from - Vector2(40, 40)
		hud.add_child(dot)
		var tw := create_tween()
		tw.tween_property(dot, "position", target - Vector2(40, 40) + Vector2(0, -60), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(dot.queue_free)
		await wait(0.12)
	await wait(0.3)
	hud.set_energy(int(e.energy), cost)
	Sound.sfx("pop")
	if int(e.energy) >= cost and start < cost:
		Sound.sfx("ready")

func _ko(side: String) -> void:
	set_shot("ko", side)
	slowmo = 0.45 if not calm else 1.0
	Sound.sfx("fall")
	drv(side, "ko", 1.0, 0.9, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.5)
	slowmo = 1.0
	await wait(0.45)
	# it lands with a bounce and settles
	var bt := create_tween()
	bt.tween_method(func(v): D[side].bounce = v, 0.0, -0.16, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bt.tween_method(func(v): D[side].bounce = v, -0.16, 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	bt.tween_method(func(v): D[side].bounce = v, 0.0, -0.05, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bt.tween_method(func(v): D[side].bounce = v, -0.05, 0.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if F[side].has_method("hit"):
		F[side].hit(0.6)
	shake = max(shake, 0.4)
	fx.dust(Vector3(F[side].global_position.x, 0.02, 0), 40)
	Sound.sfx("land")
	await wait(0.6)

# A little-kid fight's end: the foe gets tired (the dizzy stars), and only goes down if the
# hero won. No fall sound and no foe dance on a "let's try again".
func _tired(win: bool) -> void:
	set_shot("close", "foe")
	word("TIRED!", _head("foe"), Color("#FFC914"), 0.8)
	D.foe.dizzy = 1.0
	await wait(1.0)
	D.foe.dizzy = 0.0
	if win and not gone:
		await _ko("foe")

func _victory(side: String) -> void:
	drv(side, "look", 1.0, 0.4)   # the winner turns to the camera
	var tw := create_tween().set_loops(3)
	tw.tween_method(func(v): D[side].cheer = v, 0.0, 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v): D[side].cheer = v, 1.0, 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_roar(side)
	if side == "hero":
		fx.confetti(_center(side) + Vector3(0, 1.5, 0))
		fx.stars(_center(side), 40)

# ---------------------------------------------------------------- gems
var _bolt_pending := false
var _bolt_fired := false   # a bolt already flew for this action (the right gem's), so the button's doesn't
var _bolt_color := ""

func _screen_to_world(p: Vector2) -> Vector3:
	return cam.project_position(p, 3.0)

func _gem_right(center: Vector2, quality: String, col: Color) -> void:
	_fire_bolt(_screen_to_world(center), col, quality == "indep")

func _gem_wrong(center: Vector2, col: Color) -> void:
	var at := _screen_to_world(center)
	fx.burst(at, {"amount": 30, "life": 0.7, "speed": 2.5, "size": 0.6, "trail": false, "energy": 3.0, "cols": [Color(1, 1, 1, 1), col, Color(col, 0)]})

# The right gem flies into the hero as a crystal bolt; the hero then attacks with it.
func _fire_bolt(from: Vector3, col: Color, big: bool) -> void:
	_bolt_pending = true
	_bolt_fired = true
	_bolt_color = col.to_html()
	Sound.sfx("select")
	# the power the answer earns flies to the hero as a spinning crystal
	var orb := AttackFx.node(fx, fx.gem_mesh(), AttackFx.plastic(col, 0.12, 0.25, 0.9), from, 1.0)
	orb.scale = Vector3.ONE * (0.32 if not big else 0.45)
	var to := _center("hero")
	var tw := create_tween()
	tw.tween_method(func(u):
		if is_instance_valid(orb):
			var p := from.lerp(to, u)
			p.y += sin(u * PI) * 0.6
			orb.global_position = p
			orb.rotation = Vector3(0.4, u * 14.0, 0.2)
			if int(u * 9.0) != int((u - 0.06) * 9.0):
				fx.burst(p, {"amount": 3, "life": 0.35, "speed": 0.3, "size": 0.6, "quad": 0.35, "star": true, "energy": 3.0, "gravity": Vector3.ZERO,
					"cols": [Color(1, 1, 1, 1), col, Color(col, 0)]}), 0.0, 1.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if is_instance_valid(orb): orb.queue_free()
		fx.stars(to, 24 if big else 12)
		F.hero.flash = 0.8
		var fl := fx.light(to, col, 6.0, 5.0, false)
		create_tween().tween_property(fl, "light_energy", 0.0, 0.38)
		later(0.4, fl.queue_free)
		Sound.sfx("powerUp" if big else "pop")
		_bolt_pending = false)

# ---------------------------------------------------------------- status
func _sync_status() -> void:
	hud.set_status("hero", {"shield": bool(s.hero.get("guard") != null or s.hero.get("shield", false))})
	hud.set_status("foe", {"charged": s.foe.get("charged", false), "dizzy": s.foe.get("dizzy", false), "braced": s.foe.get("braced", false)})
	hud.set_combo(int(s.hero.get("combo", 0)))
	hud.set_meter(TFBattle.meter_of(s))
	D.foe.dizzy = 1.0 if s.foe.get("dizzy", false) else 0.0
	if not (s.foe.get("charged", false) or s.foe.get("windup", false)):
		drv("foe", "charge", 0.0, 0.3)

# ---------------------------------------------------------------- per frame
func _process(delta: float) -> void:
	frame += 1
	if auto:
		var real_ms := delta / maxf(0.01, Engine.time_scale) * 1000.0
		if real_ms > 700.0 and frame > 3:
			print("SLOW_FRAME ms=%d fight=%d shot=%s phase=%s" % [int(real_ms), _auto_runs + 1, shot_name, phase])
	if hitstop > 0.0:
		hitstop -= delta / maxf(0.01, Engine.time_scale)
		Engine.time_scale = 0.05 if not calm else 1.0
	else:
		Engine.time_scale = slowmo
	t += delta
	shot_t += delta
	for side in F:
		_pose(side, delta)
	if pack:
		pack.pose(delta)
	_camera(delta)
	_layout_words()
	arena.flicker(t)
	if D.foe.dizzy > 0.0:
		dizzy_t += delta
		if fmod(dizzy_t, 0.45) < delta:
			fx.stars(_head("foe") - Vector3(0, 0.15, 0), 4)
	if fps_label:
		_fps(delta)
	if snap_dir != "" and t - _snap_t >= 0.5:
		_snap_t = t
		var img := get_viewport().get_texture().get_image()
		img.resize(960, 540)
		img.save_jpg("%s/f%04d_%s.jpg" % [snap_dir, int(t * 10.0), shot_name], 0.8)

func _pose(side: String, dt: float) -> void:
	# the drivers become a pose in Fighter.drive, styled per toy (scenes/battle/motion.gd)
	F[side].drive(D[side], dt)

# ---------------------------------------------------------------- camera
# A shot is a named framing that may track the toys. A new shot eases in fast
# (short whip), and each shot drifts slowly so the scene never feels frozen.
# The question shot stays steady and wide so answering is never slowed.
func set_shot(name: String, side := "hero") -> void:
	if name == shot_name and side == shot_side:
		return
	shot_name = name
	shot_side = side
	shot_t = 0.0
	_clear_view()
	if use_pcam:
		_activate_pcam()

## Foreground props (arena.occluders) that would cover a toy during this shot are
## hidden for the shot, like a film crew moving a plant out of a close-up, and
## come back for the next shot that doesn't need it. It is decided once, when the
## shot starts, from the camera's path through the shot and the toys' spots,
## including where a toy that's about to lunge will get to, so nothing pops away
## mid-shot. Wide shots look over the props, so they keep the full set.
func _clear_view() -> void:
	if arena == null or not ("occluders" in arena) or arena.occluders.is_empty() or F.size() < 2:
		return
	var keep_t := shot_t
	var cams := []
	for st in [0.0, 1.25, 2.5]:
		shot_t = st
		cams.append(_shot()[0])
	shot_t = keep_t
	var pts := []
	for side in ["hero", "foe"]:
		var f: Fighter = F[side]
		if f == null or not is_instance_valid(f) or not f.visible:
			continue
		var h: float = info[side].height
		var w: float = info[side].front * 0.6
		var at: Array = [f.global_position]
		# the toy on the move in this shot gets to its foe: an attacker lunges, and on a
		# hit or a counter the other toy is already up close
		var mover: bool = (side == shot_side) if shot_name in ["attack", "fire", "charge", "close"] else (side != shot_side)
		if mover and shot_name in ["attack", "react", "fire", "charge", "close"]:
			var o: Vector3 = F[_other(side)].global_position
			var gap: float = maxf(absf(o.x - f.global_position.x) - info[side].front - info[_other(side)].front, 0.0)
			var dir := signf(o.x - f.global_position.x)
			at.append(f.global_position + Vector3(dir * gap * 0.5, 0, 0))
			at.append(f.global_position + Vector3(dir * gap, 0, 0))
		for p: Vector3 in at:
			for k in [Vector3(0, h * 0.04, 0), Vector3(0, h * 0.15, 0), Vector3(0, h * 0.5, 0), Vector3(0, h * 0.85, 0), Vector3(-w, h * 0.5, 0), Vector3(w, h * 0.5, 0)]:
				pts.append(p + k)
	for tag in arena.occluders:
		var parts: Array = arena.occluders[tag]
		var hide := false
		for prop in parts:
			if not is_instance_valid(prop):
				continue
			for bb: AABB in _prop_boxes(prop):
				for c: Vector3 in cams:
					for p: Vector3 in pts:
						if bb.intersects_segment(c, p):
							hide = true
							break
					if hide: break
				if hide: break
			if hide: break
		for prop in parts:
			if is_instance_valid(prop):
				prop.visible = not hide

## World boxes of a prop's meshes, pulled in a little so a toy that only grazes
## the prop's edge doesn't send it away.
func _prop_boxes(prop: Node3D) -> Array:
	var out := []
	var stack: Array = [prop]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is VisualInstance3D and not (n is GPUParticles3D):
			var bb: AABB = (n as VisualInstance3D).global_transform * (n as VisualInstance3D).get_aabb()
			if bb.size != Vector3.ZERO:
				# 6% in from every side, per axis: a flat prop (the dig marks) must not
				# turn inside out, which made every camera cut log an error
				bb = bb.abs()
				out.append(AABB(bb.position + bb.size * 0.06, bb.size * 0.88))
	return out

func _activate_pcam() -> void:
	var key := shot_name + ":" + shot_side
	var pc: Node3D = pcams.get(key)
	if pc == null:
		pc = _make_pcam(shot_name, key)
	var sv := _shot()
	pc.global_position = sv[0]
	if (sv[1] - sv[0]).length() > 0.01:
		pc.look_at(sv[1], Vector3.UP)
	pc.camera_3d_resource.fov = sv[2]
	prev_pcam = active_pcam
	active_pcam = pc
	pcam_n += 1
	pc.priority = pcam_n

func _make_pcam(name: String, key: String) -> Node3D:
	var pc := PhantomCamera3D.new()
	var tr := PhantomCameraTween.new()
	var spec: Array = SHOT_TWEEN.get(name, [0.4, 1])
	tr.duration = 0.0 if calm and spec[0] < 0.3 else spec[0]
	tr.transition = spec[1]
	tr.ease = 1 if spec[1] == 7 else 2
	pc.tween_resource = tr
	var cr := Camera3DResource.new()
	cr.near = 0.05
	cr.far = 200.0
	cr.fov = 40.0
	pc.camera_3d_resource = cr
	pc.attributes = cam_attr
	pc.noise_emitter_layer = 1
	pc.tween_on_load = false
	pc.inactive_update_mode = 1   # NEVER: shots are placed by hand, idle ones need no updates
	add_child(pc)
	# start every shot camera at the wide shot, not at the floor origin: the host can
	# show a camera for a frame or two before its shot has placed it
	pc.global_position = Vector3(0, 1.9, 8.4)
	pc.look_at(Vector3(0, 1.2, 0), Vector3.UP)
	pcams[key] = pc
	return pc

# Every shot's camera is made before the fight starts (after the warm-up, which
# poses the real camera itself), so none is built in the middle of a hit.
func _make_all_pcams() -> void:
	if not use_pcam:
		return
	for name in SHOT_TWEEN:
		for side in ["hero", "foe"]:
			var key: String = name + ":" + side
			if not pcams.has(key):
				_make_pcam(name, key)

func _orbit(center: Vector3, r: float, h: float, a_deg: float) -> Vector3:
	var a := deg_to_rad(a_deg)
	return center + Vector3(sin(a) * r, h, cos(a) * r)

func _shot() -> Array:
	var u := ease_io(shot_t / 2.5)
	var A: Fighter = F[shot_side]
	var B: Fighter = F[_other(shot_side)]
	var fa: float = A.facing
	var ah: float = info[shot_side].height
	var bh: float = info[_other(shot_side)].height
	var kr: float = clamp(ah / 1.9, 0.75, 1.8)     # close shots stand back for a giant, lean in for a small toy
	var big: float = maxf(maxf(ah, bh) - 1.9, 0.0)  # how far the tallest toy is over standard height
	match shot_name:
		"intro":
			var k := ease_io(shot_t / 2.6)
			# ends where the wide shot starts, pulled back for a giant (big) so he walks in whole
			return [Vector3(0, 6.5, 16.0).lerp(Vector3(-0.6, 2.2 + big * 0.25, 9.4 + big * 0.8), k), Vector3(0, 1.5, -2.0).lerp(Vector3(0, 1.2 + big * 0.3, 0), k), lerp(46.0, 40.0, k)]
		"wide":
			return [Vector3(sin(t * 0.2) * 0.3, 1.95 + big * 0.25, 8.6 - u * 0.3 + big * 0.8), Vector3(0, 1.2 + big * 0.3, 0), 40.0]
		"question":
			return [Vector3(0, 2.3 + big * 0.25, 9.4 + big * 0.8), Vector3(0, 1.45 + big * 0.3, 0), 40.0]
		"attack":
			var tb: float = maxf(bh - 1.9, 0.0)   # a giant target: stand further back so all of him stays in frame
			var ab: float = maxf(ah - 1.9, 0.0)   # a giant attacker: pull out past his shoulder so he isn't cut off
			return [Vector3(A.global_position.x - fa * (1.8 + tb * 0.6 + ab * 1.2), 1.0 + ah * 0.55 + tb * 0.25 + ab * 0.3, 3.6 - u * 0.4 + big * 0.9 + tb * 1.6 + ab * 2.4), B.global_position + Vector3(0, bh * 0.5, 0), 40.0 + tb * 3.0 + ab * 4.0]
		"react":
			# the toy that got hit leads the frame, but slide toward the other toy and stand back
			# far enough that both stay in shot on a wide phone screen (no hero cut at the edge)
			var c := A.global_position
			var bx: float = B.global_position.x
			var mid: float = lerpf(c.x, bx, 0.3)
			var half: float = absf(c.x - bx) * 0.7 + 1.3
			var asp: float = maxf(1.0, get_viewport().get_visible_rect().size.aspect())
			var dz: float = maxf(6.4 - u * 0.4 + big * 1.2, half / (tan(deg_to_rad(20.0)) * asp))
			return [Vector3(mid - fa * 0.9 + sin(t * 0.5) * 0.1, 1.5 + big * 0.4, dz), Vector3(mid, ah * 0.5, 0), 40.0]
		"charge":
			return [_orbit(A.global_position + Vector3(0, ah * 0.65, 0), lerp(4.2, 3.4, u) * kr, 0.4, fa * lerp(55.0, 20.0, u)), A.global_position + Vector3(fa * 0.6, ah * 0.75, 0), 38.0]
		"fire":
			return [A.global_position + Vector3(-fa * 2.0 * kr, ah * 1.15, 1.6 * kr + big * 0.8), B.global_position + Vector3(0, bh * 0.6, 0), 37.0]
		"close":
			return [_orbit(A.global_position + Vector3(0, ah * 0.6, 0), 4.0 * kr, 0.35, fa * lerp(45.0, 30.0, u)), A.global_position + Vector3(0, ah * 0.7, 0), 38.0]
		"ko":
			var c2 := A.global_position
			return [Vector3(c2.x - fa * 1.0, 1.4 + big * 0.3, 6.4 + big * 1.0), Vector3(c2.x, 0.8 * kr, 0), 40.0]
		"victory":
			var v := ease_io(shot_t / 4.0)
			return [_orbit(A.global_position + Vector3(0, 1.0 * kr, 0), lerp(4.6, 3.8, v) * kr, 0.45, fa * lerp(12.0, 60.0, v)), A.global_position + Vector3(fa * 0.3, ah * 0.75, 0), lerp(38.0, 34.0, v)]
	return [Vector3(0, 1.9, 8.4), Vector3(0, 1.2, 0), 40.0]

func _camera(dt: float) -> void:
	if use_pcam and active_pcam:
		var sv0 := _shot()
		var p: Node3D = active_pcam
		p.global_position = sv0[0]
		if (sv0[1] - sv0[0]).length() > 0.01:
			p.look_at(sv0[1], Vector3.UP)
		var fov_now: float = sv0[2] + (0.0 if calm else fov_kick)
		if absf(p.camera_3d_resource.fov - fov_now) > 0.01:
			p.camera_3d_resource.fov = fov_now
		fov_kick = move_toward(fov_kick, 0.0, dt * 30.0)
		if shake > _last_shake + 0.05:
			# a new hit: shake sized to it
			shake_noise.amplitude = 7.0 * shake * (0.3 if calm else 1.0)
			shaker.emit()
		shake = move_toward(shake, 0.0, dt * 3.0)
		_last_shake = shake
		return
	var sv := _shot()
	var k := 1.0 - exp(-dt * (5.0 if shot_name != "intro" else 20.0))
	cam_pos = cam_pos.lerp(sv[0], k)
	cam_look = cam_look.lerp(sv[1], k)
	cam_fov = lerp(cam_fov, float(sv[2]), k)
	var amt := shake * (0.3 if calm else 1.0)
	var f := float(frame)
	var sh := Vector3(sin(f * 1.7) + sin(f * 3.1) * 0.5, cos(f * 2.3) + sin(f * 4.7) * 0.4, 0) * amt * 0.08
	cam.position = cam_pos + sh
	cam.look_at(cam_look + sh * 0.5, Vector3.UP)
	cam.fov = cam_fov + (0.0 if calm else fov_kick)
	shake = move_toward(shake, 0.0, dt * 1.5)
	fov_kick = move_toward(fov_kick, 0.0, dt * 30.0)

func ease_io(x: float) -> float:
	x = clamp(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

# ---------------------------------------------------------------- words
# Pop-up words draw at one of three fixed font sizes and are scaled to the size
# the hit asks for, so a phone never has to draw a new size of the font in the
# middle of a hit (the fight thread's audit). The warm-up draws all three.
const WORD_SIZES := [64, 96, 136]

static func word_font_size(px: float) -> int:
	for fs in WORD_SIZES:
		if px <= fs:
			return fs
	return WORD_SIZES[-1]

func word(text: String, at: Vector3, col: Color, size := 1.0, life := 1.1) -> void:
	var px: float = clamp(95.0 * size, 56.0, 136.0)
	# words wear a dark ink outline, so a dark toy colour (Galactic Hunter's navy)
	# would vanish: lift it until it reads on any sky, keeping its hue
	if col.v < 0.6:
		col = Color.from_hsv(col.h, col.s * 0.75, 0.92, col.a)
	var fs := word_font_size(px)
	var k := px / float(fs)
	var l := Glass.label(text, fs, col, int(fs * 0.3))
	word_layer.add_child(l)
	l.size = l.get_minimum_size()
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2.ONE * 0.1 * k
	l.visible = false
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * 1.22 * k, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE * k, 0.1)
	tw.tween_interval(max(0.0, life - 0.22))
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)
	words.append({"l": l, "at": at, "t0": t, "life": life, "placed": false, "k": k})

func _layout_words() -> void:
	var vis := get_viewport().get_visible_rect()
	var area := Rect2(vis.position + Vector2(28, 230), vis.size - Vector2(56, 230 + 330))
	var taken: Array = []
	var keep: Array = []
	for w in words:
		if not is_instance_valid(w.l):
			continue
		keep.append(w)
		var l: Label = w.l
		var rise: float = clamp((t - w.t0) / max(0.1, w.life), 0.0, 1.0) * 0.5
		var anchor: Vector3 = w.at + Vector3(0, rise, 0)
		var sz: Vector2 = l.size * float(w.get("k", 1.0))
		var c: Vector2 = area.get_center() if cam.is_position_behind(anchor) else cam.unproject_position(anchor)
		var r := Rect2(c - sz * 0.5, sz)
		r.position = r.position.clamp(area.position, area.end - sz)
		for k in 4:
			var hit := false
			for o in taken:
				if (o as Rect2).intersects(r):
					r.position.y = (o as Rect2).position.y - sz.y - 6.0
					r.position = r.position.clamp(area.position, area.end - sz)
					if (o as Rect2).intersects(r):   # no room above (top of the play area): go below it
						r.position.y = (o as Rect2).end.y + 6.0
						r.position = r.position.clamp(area.position, area.end - sz)
					hit = true
			if not hit:
				break
		taken.append(r)
		l.position = r.get_center() - l.size * 0.5   # scaled about its centre
		l.visible = true
		w.placed = true
	words = keep

# ---------------------------------------------------------------- fps, pause
func _fps(dt: float) -> void:
	_fps_acc += dt / max(0.01, Engine.time_scale)
	_fps_n += 1
	_fps_worst = max(_fps_worst, dt / max(0.01, Engine.time_scale) * 1000.0)
	if _fps_acc >= 0.5:
		fps_label.text = "%d fps  worst %d ms  draws %d" % [int(_fps_n / _fps_acc), int(_fps_worst), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
		_fps_acc = 0.0
		_fps_n = 0
		_fps_worst = 0.0

func _pause() -> void:
	if phase == "end" or _pause_layer:
		return
	get_tree().paused = true
	Engine.time_scale = 1.0
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 50
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	Glass.center_layer(_pause_layer)
	add_child(_pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.1, 0.7)
	dim.position = Vector2(-1500, -1000)
	dim.size = Vector2(4920, 3080)
	_pause_layer.add_child(dim)
	var head := Glass.label("PAUSED", 120, Glass.GOLD, 28)
	head.position = Vector2(0, 260)
	head.size = Vector2(1920, 160)
	_pause_layer.add_child(head)
	var go := Glass.pill("PLAY", Color("#2E9E44"), Vector2(360, 130), 64)
	go.position = Vector2(960 - 400, 560)
	go.pressed.connect(func():
		get_tree().paused = false
		_pause_layer.queue_free()
		_pause_layer = null)
	_pause_layer.add_child(go)
	var home := Glass.pill("HOME", Color("#6A6F86"), Vector2(360, 130), 64)
	home.position = Vector2(960 + 40, 560)
	home.pressed.connect(func():
		get_tree().paused = false
		# same place the result screen's HOME goes: back to the modes for a
		# tournament or quick fight, the title otherwise
		Game.goto("modes" if String(Game.battle_opts.get("from", "menu")) in ["tournament", "arcade"] else "title"))
	_pause_layer.add_child(home)
