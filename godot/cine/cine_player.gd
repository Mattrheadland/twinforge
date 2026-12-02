## Cutscene player (previews). Runs a list of shots: each shot has a camera move, a
## setup that puts every toy where the shot needs it, timed events (acting, sounds,
## effects), an optional spoken line with a subtitle, a music cue and a transition in.
##
## Pacing follows the locked scripts (Matt, Dec 1: "not rushed"): the camera move ends,
## the picture settles (settle_s), the line plays, then the picture holds (hold_after_s).
## A line never starts mid camera move; a tap moves on only once the line has finished.
## SKIP (Matt, Dec 2): a tap moves on one box at a time, like pressing A through a chat in an
## old handheld game: a line that's playing ends (or jumps to its next subtitle box), a line
## that hasn't started starts now, a shot with no words goes on to the next shot. Holding SKIP
## for a second (a ring fills beside it) skips the whole scene.
## Subtitles: every spoken line shows its words from the scene data; a long line shows them a
## box at a time (cine/data/sub_pages.json, timed to the pauses in its recording). Per-shot timings come from cine/data/<scene>.json (the locked
## script's pace block); a shot may ask for more.
##
## Voices: a line's audio comes from `voice_files[n]` (a res:// path or a site path the
## Sound autoload can fetch). With no file the subtitle shows and a soft placeholder
## murmur plays for the line's estimated length (Pip, the Hunter, Czernobog until their
## voices are picked). Swap a voice by changing the table; nothing else moves.
extends Node3D

signal finished(skipped: bool)

const Actor := preload("res://cine/cine_actor.gd")
const Props := preload("res://cine/cine_props.gd")
const VIGNETTE := preload("res://cine/shaders/vignette.gdshader")
const TILT := preload("res://cine/shaders/tiltshift.gdshader")
const IRIS := preload("res://cine/shaders/iris.gdshader")

const W := 1920.0
const H := 1080.0
const NAMES := {"pip": "PIP", "hunter": "THE HUNTER", "nightwing": "CZERNOBOG", "witch": "WICKED WANDA", "narrator": ""}
## The own-voice clips (Pip, the Hunter) are mastered louder than Emma's (about -18 vs -22.7
## LUFS), so they sit down to match her in the film.
const VOICE_TRIM_DB := {"pip": -4.5, "hunter": -4.5, "nightwing": -4.5}
const SPEAKER_ACTOR := {"hunter": "payne", "pip": "pip", "nightwing": "nightwing", "witch": "witch"}

var cam: Camera3D
var world: Node3D
var ui: CanvasLayer
var actors := {}
var lines := {}          # shot n -> {"who", "text", "pace"}
var scene_data := {}    # the whole locked scene (cine/data/<id>.json)
var voice_files := {}    # shot n -> audio path; missing = placeholder murmur
var placeholder := {}    # shot n -> true when the line played as a placeholder
var sub_pages := {}      # clip path -> {"text", "pages": [{"text", "at"}]} (cine/data/sub_pages.json)
var _pages: Array = []   # the playing line's subtitle boxes
var _page := 0
var _page_t0 := 0.0      # when the playing line started (for a line with no recording)
var _skip_shot := false  # a SKIP tap ends this shot
var _skip_tap_at := -10.0
var _hold_t := -1.0      # how long SKIP has been held (-1: not held)
var _hold_ring: Control
var _skip_hint: Label
const HOLD_S := 1.0      # hold SKIP this long to skip the whole scene
const TAP_GAP_S := 0.3   # a double tap counts once
var style            # the style script instance (cine/styles/*.gd)

# camera state
var cam_pos := Vector3(0, 2, 8)
var cam_look := Vector3.ZERO
var cam_fov := 40.0
var cam_roll := 0.0
var handheld := 0.0      # gentle hand-held drift (style)
var fov_add := 0.0       # a short FOV punch on top of the shot (style)
var _shake := 0.0
var _shake_t := 0.0

# UI pieces
var _bars: Array[ColorRect] = []
var letterbox := 0.0:
	set(v):
		letterbox = v
		_layout_bars()
var _fade: ColorRect
var _flash: ColorRect
var _iris: ColorRect
var _sub_root: Control
var _sub_tw: Tween   # the one subtitle fade; killed before each new show or hide so a late hide never blanks a new line
var _sub_name: Label
var _sub_text: Label
var _sub_panel: Control
var _skip: Button
var _tap: Control
var _hint: Control
var _title_root: Control
var _vignette: ColorRect
var tilt: ColorRect

# runner
var shots: Array = []
var _i := -1
var _t := 0.0
var _shot: Dictionary = {}
var _line_at := INF
var _line_len := 0.0
var _line_on := false
var _line_done := true
var _end_at := 0.0
var _fired := {}
var _skipped := false
var _advance := false
var _running := false
var _cam_from := {}
var _cam_to := {}
var _cam := {}
var _cam_t0 := 0.0

# audio
var _vo: AudioStreamPlayer
var _music: Array[AudioStreamPlayer] = []
var _music_i := 0
var _music_gain := [0.0, 0.0]
var _music_target := [0.0, 0.0]
var _music_rate := [1.0, 1.0]
var _sfx_pool: Array[AudioStreamPlayer] = []
var _blip_left := 0.0
var _blip_next := 0.0
var _blip_pitch := 1.0

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	world = Node3D.new()
	world.name = "world"
	add_child(world)
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.05
	cam.far = 400.0
	add_child(cam)
	cam.make_current()
	_vo = AudioStreamPlayer.new()
	add_child(_vo)
	for i in 2:
		var m := AudioStreamPlayer.new()
		add_child(m)
		_music.append(m)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)
	_build_ui()

## Load the locked script's lines and pacing for a scene.
func load_scene(scene_id: String) -> void:
	var f := FileAccess.open("res://cine/data/%s.json" % scene_id, FileAccess.READ)
	if f == null:
		push_error("cine: no scene data " + scene_id)
		return
	var d = JSON.parse_string(f.get_as_text())
	scene_data = d if d is Dictionary else {}
	if sub_pages.is_empty() and FileAccess.file_exists("res://cine/data/sub_pages.json"):
		var sp = JSON.parse_string(FileAccess.get_file_as_string("res://cine/data/sub_pages.json"))
		sub_pages = sp if sp is Dictionary else {}
	for s in d.get("shots", []):
		var l = s.get("line")
		lines[int(s.n)] = {"who": str(l.who) if l else "", "text": str(l.text) if l else "", "pace": s.get("pace", {})}

# ================================================================== actors

func add_actor(key: String, toy_id: String, sz: float, blob_tex: Texture2D = null) -> Node3D:
	var a := Actor.make(toy_id, sz, blob_tex)
	a.name = key
	world.add_child(a)
	actors[key] = a
	return a

func actor(key: String) -> Node3D:
	return actors.get(key)

# ================================================================== running

func play(list: Array) -> void:
	shots = list
	_running = true
	Sound.stop_music()
	Sound.stop_voice()
	await _run()

func _run() -> void:
	for idx in shots.size():
		if _skipped:
			break
		_i = idx
		var s: Dictionary = shots[idx]
		var tr: Dictionary = s.get("in", {"kind": "cut"})
		await _close(tr)
		if _skipped:
			break
		_begin(s)
		_open(tr)
		await _play_shot()
	_running = false
	_hide_sub(0.2)
	_vo.stop()
	_blip_left = 0.0
	if _skipped:
		music_stop(0.5)
		var tw: Tween = create_tween()
		tw.tween_property(_fade, "color:a", 1.0, 0.45)
		await tw.finished
	finished.emit(_skipped)

func _begin(s: Dictionary) -> void:
	_shot = s
	_t = 0.0
	_fired = {}
	_advance = false
	_skip_shot = false
	_line_on = false
	_line_done = true
	_pages = []
	_page = 0
	if s.has("setup"):
		(s.setup as Callable).call()
	var c: Dictionary = s.get("cam", {})
	if not c.has("from") and c.has("to"):
		# no start given: the move starts where the camera is now (a glide between shots)
		c = c.duplicate()
		c["from"] = {"pos": cam_pos, "look": cam_look, "fov": cam_fov, "roll": cam_roll}
	_set_cam(c)
	_apply_cam(0.0)
	if s.has("music"):
		var mc: Dictionary = s.music
		if mc.has("stop"):
			music_stop(float(mc.stop))
		else:
			music(str(mc.track), float(mc.get("fade", 1.0)), float(mc.get("vol", 1.0)), float(mc.get("at", 0.0)))
	# timing: move, settle, line, hold
	var n := int(s.get("n", 0))
	var L: Dictionary = lines.get(n, {})
	var pace: Dictionary = L.get("pace", {})
	var move := float(c.get("move", 0.0))
	var settle := float(s.get("settle", pace.get("settle_s", 0.6)))
	var hold := float(s.get("hold", pace.get("hold_after_s", 1.0)))
	var text := str(L.get("text", "")) if s.get("line", true) else ""
	if text != "":
		_line_at = float(s.get("line_at", move + settle))
		_line_len = _voice_len(n, float(pace.get("speak_est_s", 3.0)))
		_end_at = _line_at + _line_len + hold
		_line_done = false
	else:
		_line_at = INF
		_line_len = 0.0
		_end_at = float(s.get("len", move + settle + hold))
	_end_at = maxf(_end_at, float(s.get("min_len", 0.0)))
	if OS.get_environment("TF_CINE_LOG") != "":
		print("cine shot %s at %.2fs: line %.2f+%.2f end %.2f" % [s.get("n", "?"), Time.get_ticks_msec() / 1000.0, _line_at, _line_len, _end_at])
		if OS.get_environment("TF_CINE_LOG") == "2":
			for k in actors:
				var a: Node3D = actors[k]
				print("   %s vis %s at %s glob %s h %.2f" % [k, a.is_visible_in_tree(), a.at, a.global_position, a.height()])

func _play_shot() -> void:
	while not _skipped:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		_t += dt
		_apply_cam(dt)
		_events()
		if not _line_on and _t >= _line_at:
			_start_line()
		if _line_on and not _line_done and _page + 1 < _pages.size():
			var pos := (_vo.get_playback_position() if _vo.playing else _t - _page_t0)
			if pos >= float(_pages[_page + 1].get("at", INF)):
				_page += 1
				show_sub(str(L_who()), str(_pages[_page].text))
		if _line_on and not _line_done and _t >= _line_at + _line_len and not _vo.playing:
			_line_done = true
			_hide_sub(float(_shot.get("sub_out", 0.9)))
		if _skip_shot:
			_skip_shot = false
			_fire_all()
			break
		_hint.visible = _line_done and _t > 0.8 and _t < _end_at - 0.3 and bool(_shot.get("tap_hint", false))
		if _t >= _end_at and _line_done:
			break
		if _advance:
			_advance = false
			if _line_done and _t > float(_shot.get("tap_after", 0.6)):
				_fire_all()
				break

func _events() -> void:
	var evs: Array = _shot.get("ev", [])
	for k in evs.size():
		var e: Array = evs[k]
		if not _fired.has(k) and _t >= float(e[0]):
			_fired[k] = true
			(e[1] as Callable).call()
	if _line_on:
		var lev: Array = _shot.get("ev_line", [])
		for k in lev.size():
			var key := "l%d" % k
			var e: Array = lev[k]
			if not _fired.has(key) and _t >= _line_at + float(e[0]):
				_fired[key] = true
				(e[1] as Callable).call()

## Tapped on: fire what this shot still owes (so the next shot starts from the same story).
func _fire_all() -> void:
	var evs: Array = _shot.get("ev", [])
	for k in evs.size():
		if not _fired.has(k) and bool(_shot.get("fire_on_tap", true)):
			_fired[k] = true
			if evs[k].size() > 2 and evs[k][2] == "fx":
				continue   # pure effects don't need replaying
			(evs[k][1] as Callable).call()
	if _line_on:
		var lev: Array = _shot.get("ev_line", [])
		for k in lev.size():
			var key := "l%d" % k
			if not _fired.has(key) and bool(_shot.get("fire_on_tap", true)):
				_fired[key] = true
				if lev[k].size() > 2 and lev[k][2] == "fx":
					continue
				(lev[k][1] as Callable).call()

func skip() -> void:
	if _skipped:
		return
	_skipped = true
	_vo.stop()
	_blip_left = 0.0

## A tap on SKIP: move on one box. Returns what it did ("page", "start", "end", "" when it
## was ignored), for the tests.
func skip_line() -> String:
	if _skipped or not _running or _shot.is_empty():
		return ""
	var now := Time.get_ticks_msec() / 1000.0
	if now - _skip_tap_at < TAP_GAP_S:
		return ""   # a double tap counts once
	_skip_tap_at = now
	if _line_on and not _line_done:
		if _page + 1 < _pages.size():
			# the next subtitle box of this line: the voice jumps to it
			_page += 1
			var at := float(_pages[_page].get("at", 0.0))
			if _vo.playing:
				_vo.seek(at)
			else:
				_blip_left = maxf(0.0, _line_len - at)
			_page_t0 = _t - at
			_line_len = maxf(_t - _line_at, 0.0) + maxf(0.0, _clip_len() - at)
			_end_at = _line_at + _line_len + float(_shot.get("hold", L_pace().get("hold_after_s", 1.0)))
			show_sub(L_who(), str(_pages[_page].text))
			return "page"
		_vo.stop()
		_blip_left = 0.0
		_line_done = true
		_hide_sub(0.0)
		_skip_shot = true
		return "end"
	if not _line_on and _line_at < INF:
		# the line hasn't started: start it now (the picture keeps moving under it)
		var hold := _end_at - _line_at - _line_len
		_line_at = _t
		_end_at = _line_at + _line_len + hold
		_start_line()
		return "start"
	_skip_shot = true
	return "end"

func L_who() -> String:
	return str(lines.get(int(_shot.get("n", 0)), {}).get("who", "narrator"))

func L_pace() -> Dictionary:
	return lines.get(int(_shot.get("n", 0)), {}).get("pace", {})

func _clip_len() -> float:
	return _vo.stream.get_length() if _vo.playing and _vo.stream else _line_len

func _on_tap(e: InputEvent) -> void:
	var tap: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)
	if tap:
		_advance = true
		_tap.accept_event()

# ================================================================== camera

## A camera key: {"pos": Vector3, "look": Vector3 or actor key, "fov": float, "roll": float,
## "lift": Vector3 (added to an actor's position)}. A shot's cam: {"from", "to", "move",
## "ease" ("inout" | "out" | "in" | "linear" | "back"), "via" (a third key: a curved path),
## "drift" (Vector3 per second after the move, a slow breathing push)}.
func _key_look(k: Dictionary) -> Vector3:
	var lk = k.get("look", Vector3.ZERO)
	if lk is String:
		var a := actor(lk)
		if a:
			return a.global_position + Vector3(0, a.height() * float(k.get("look_h", 0.6)), 0) + k.get("lift", Vector3.ZERO)
		return Vector3.ZERO
	if lk is Node3D:
		return (lk as Node3D).global_position + k.get("lift", Vector3.ZERO)
	if lk is Callable:   # a moving target (the ship in flight, a head)
		return (lk as Callable).call()
	return lk

func _key_pos(k: Dictionary) -> Vector3:
	var p = k.get("pos", Vector3(0, 2, 8))
	if p is Callable:
		return (p as Callable).call()
	return p

func _ease(k: float, kind: String) -> float:
	k = clampf(k, 0.0, 1.0)
	match kind:
		"linear":
			return k
		"out":
			return 1.0 - pow(1.0 - k, 3.0)
		"in":
			return k * k * k
		"expo":
			return 1.0 - pow(2.0, -10.0 * k) if k < 1.0 else 1.0
		"back":
			var c1 := 1.4
			var c3 := c1 + 1.0
			return 1.0 + c3 * pow(k - 1.0, 3.0) + c1 * pow(k - 1.0, 2.0)
	# smootherstep: a film-like ease in and out
	return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)

func _set_cam(c: Dictionary) -> void:
	_cam = c
	_cam_from = c.get("from", {})
	_cam_to = c.get("to", _cam_from)
	_cam_t0 = _t

## A new camera set-up inside a shot (the "three quick shots" under one line), through a
## quick dip ("dip"), a star iris ("iris") or none ("glide": the new move starts from here).
func recam(c: Dictionary, kind := "dip", dur := 0.5) -> void:
	if kind == "glide":
		var from := {"pos": cam_pos, "look": cam_look, "fov": cam_fov, "roll": cam_roll}
		var c2 := c.duplicate()
		c2["from"] = from
		_set_cam(c2)
		return
	await _close({"kind": kind, "dur": dur})
	_set_cam(c)
	_apply_cam(0.0)
	_open({"kind": kind, "dur": dur})

func _apply_cam(dt: float) -> void:
	var c: Dictionary = _cam
	if _cam_from.is_empty():
		return
	var move := float(c.get("move", 0.0))
	var ct := _t - _cam_t0 - float(c.get("delay", 0.0))
	var k := 1.0 if move <= 0.0 else _ease(ct / move, str(c.get("ease", "inout")))
	var p0 := _key_pos(_cam_from)
	var p1 := _key_pos(_cam_to)
	var l0 := _key_look(_cam_from)
	var l1 := _key_look(_cam_to)
	if c.has("via"):
		var v: Dictionary = c.via
		var pv := _key_pos(v)
		var lv := _key_look(v) if v.has("look") else l0.lerp(l1, 0.5)
		cam_pos = p0.lerp(pv, k).lerp(pv.lerp(p1, k), k)
		cam_look = l0.lerp(lv, k).lerp(lv.lerp(l1, k), k)
	else:
		cam_pos = p0.lerp(p1, k)
		cam_look = l0.lerp(l1, k)
	cam_fov = lerpf(float(_cam_from.get("fov", 40.0)), float(_cam_to.get("fov", _cam_from.get("fov", 40.0))), k)
	cam_roll = lerpf(float(_cam_from.get("roll", 0.0)), float(_cam_to.get("roll", _cam_from.get("roll", 0.0))), k)
	var after := maxf(0.0, ct - move)
	if c.has("drift"):
		var dr: Vector3 = c.drift
		var dir := (cam_look - cam_pos).normalized()
		cam_pos += dir * dr.z * after + Vector3(0, dr.y * after, 0) + dir.cross(Vector3.UP).normalized() * dr.x * after
	_place_cam(dt)

func _place_cam(dt: float) -> void:
	_shake_t += dt
	_shake = move_toward(_shake, 0.0, dt * 1.6)
	var hh := Vector3(sin(_shake_t * 0.53) * 0.6 + sin(_shake_t * 1.31) * 0.3, sin(_shake_t * 0.71) * 0.5 + sin(_shake_t * 1.7) * 0.2, 0.0) * handheld
	var sh := Vector3(sin(_shake_t * 47.0), cos(_shake_t * 39.0), sin(_shake_t * 31.0)) * _shake * 0.12
	cam.global_position = cam_pos + hh + sh
	if cam.global_position.distance_to(cam_look) > 0.001:
		cam.look_at(cam_look + hh * 0.5, Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, cam_roll + sh.z * 0.15)
	cam.fov = cam_fov + fov_add

func shake(amount := 1.0) -> void:
	_shake = maxf(_shake, amount)

# ================================================================== lines

func _voice_len(n: int, est: float) -> float:
	var path: String = voice_files.get(n, "")
	if path != "" and ResourceLoader.exists(path):
		var st: AudioStream = load(path)
		if st:
			return st.get_length()
	return est

func _start_line() -> void:
	_line_on = true
	var n := int(_shot.get("n", 0))
	var L: Dictionary = lines.get(n, {})
	var who := str(L.get("who", "narrator"))
	var text := str(L.get("text", ""))
	var path: String = voice_files.get(n, "")
	if path != "" and ResourceLoader.exists(path):
		_vo.stream = load(path)
		_vo.volume_db = linear_to_db(maxf(0.0001, float(Save.setting("voice", 1.0)))) + float(VOICE_TRIM_DB.get(who, 0.0))
		_vo.play()
		placeholder.erase(n)
	else:
		# placeholder until this character's voice is picked: a soft murmur of syllables
		placeholder[n] = true
		_blip_left = _line_len
		_blip_next = 0.0
		_blip_pitch = {"hunter": 0.62, "pip": 1.55, "nightwing": 0.45}.get(who, 1.0)
	var ak: String = SPEAKER_ACTOR.get(who, "")
	if ak != "" and actor(ak) and actor(ak).has_method("say"):
		actor(ak).say(_line_len)
	# a long line shows a box at a time, when its recording is the one the boxes were timed to
	_pages = [{"text": text, "at": 0.0}]
	_page = 0
	_page_t0 = _t
	var sp = sub_pages.get(path, {})
	if sp is Dictionary and str(sp.get("text", "")) == text and sp.get("pages", []) is Array and not sp.pages.is_empty():
		_pages = sp.pages
	show_sub(who, str(_pages[0].text))

func _process(dt: float) -> void:
	_hold_tick(dt)
	# music levels (crossfade + duck under a line)
	var talking := _vo.playing or _blip_left > 0.0
	var base := float(Save.setting("music", 0.6)) * 0.55
	for i in 2:
		_music_gain[i] = move_toward(_music_gain[i], _music_target[i], dt * _music_rate[i])
		var g: float = _music_gain[i] * base * (0.5 if talking else 1.0)
		_music[i].volume_db = linear_to_db(maxf(0.0001, g))
		if _music_gain[i] <= 0.0001 and _music_target[i] <= 0.0 and _music[i].playing:
			_music[i].stop()
	if _blip_left > 0.0:
		_blip_left -= dt
		_blip_next -= dt
		if _blip_next <= 0.0 and _blip_left > 0.15:
			_blip_next = randf_range(0.085, 0.14)
			if randf() < 0.12:
				_blip_next += 0.18   # a little breath between words
			sfx_file("select", _blip_pitch * randf_range(0.9, 1.15), 0.16)

# ================================================================== music + sound

## Start a music track, crossfading from whatever is playing. `track` is a game track
## name (fetched by the Sound autoload, like every other screen) or a res:// path.
func music(track: String, fade := 1.0, vol := 1.0, from := 0.0) -> void:
	var old := _music_i
	_music_i = 1 - _music_i
	var me := _music_i
	_music_target[old] = 0.0
	_music_rate[old] = 1.0 / maxf(0.05, fade)
	var start := func(st: AudioStream):
		if st == null:
			return
		var p := _music[me]
		if st is AudioStreamMP3:
			(st as AudioStreamMP3).loop = true
		p.stream = st
		p.pitch_scale = 1.0   # a warped track (music_warp) plays true again
		p.play(from)
		_music_gain[me] = 0.0
		_music_target[me] = vol
		_music_rate[me] = vol / maxf(0.05, fade)
	if track.begins_with("res://"):
		start.call(load(track))
	else:
		Sound._get_track(track, start)

func music_stop(fade := 1.0) -> void:
	for i in 2:
		_music_target[i] = 0.0
		_music_rate[i] = maxf(_music_gain[i], 0.01) / maxf(0.05, fade)

## The music winds down like a music box running out: the pitch sags as it fades, then stops.
func music_warp(dur := 2.2, to_pitch := 0.4) -> void:
	for m in _music:
		if m.playing:
			var tw: Tween = create_tween()
			tw.tween_property(m, "pitch_scale", to_pitch, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	music_stop(dur)

func music_level(vol: float, fade := 0.5) -> void:
	_music_target[_music_i] = vol
	_music_rate[_music_i] = absf(vol - _music_gain[_music_i]) / maxf(0.05, fade) + 0.01

func sfx(id: String, arg := 0.0) -> void:
	Sound.sfx(id, arg)

## One of the game's own effect files at a chosen pitch and level (or a res:// path).
func sfx_file(file: String, pitch := 1.0, gain := 1.0) -> void:
	var st: AudioStream = null
	if file.begins_with("res://"):
		st = load(file)
	else:
		st = Sound._streams.get(file)
	if st == null:
		return
	var vol := float(Save.setting("sfx", 0.9))
	if vol <= 0.0:
		return
	var p: AudioStreamPlayer = _sfx_pool[0]
	for q in _sfx_pool:
		if not q.playing:
			p = q
			break
	p.stream = st
	p.pitch_scale = maxf(0.1, pitch)
	p.volume_db = linear_to_db(maxf(0.0001, vol * gain))
	p.play()

# ================================================================== UI

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 30
	add_child(ui)
	tilt = ColorRect.new()
	tilt.set_anchors_preset(Control.PRESET_FULL_RECT)
	tilt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tm := ShaderMaterial.new()
	tm.shader = TILT
	tm.set_shader_parameter("center", 0.55)
	tm.set_shader_parameter("band", 0.16)
	tm.set_shader_parameter("strength", 1.0)
	tm.set_shader_parameter("max_px", 7.0)
	tilt.material = tm
	tilt.visible = false
	ui.add_child(tilt)
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = VIGNETTE
	_vignette.material = vm
	ui.add_child(_vignette)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color(0.0, 0.0, 0.0)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(b)
		_bars.append(b)
	_title_root = Control.new()
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_title_root)
	_sub_root = Control.new()
	_sub_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sub_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_root.modulate.a = 0.0
	ui.add_child(_sub_root)
	_tap = Control.new()
	_tap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tap.mouse_filter = Control.MOUSE_FILTER_STOP
	_tap.gui_input.connect(_on_tap)
	ui.add_child(_tap)
	_hint = Hint.new()
	_hint.size = Vector2(60, 60)
	_hint.anchor_left = 1.0; _hint.anchor_right = 1.0; _hint.anchor_top = 1.0; _hint.anchor_bottom = 1.0
	_hint.offset_left = -110; _hint.offset_right = -50; _hint.offset_top = -250; _hint.offset_bottom = -190
	_hint.visible = false
	ui.add_child(_hint)
	_skip = Glass.pill("SKIP", Color("#6A6F86"), Vector2(220, 92), 40)
	_skip.anchor_left = 1.0; _skip.anchor_right = 1.0; _skip.anchor_top = 0.0; _skip.anchor_bottom = 0.0
	_skip.offset_left = -220 - 48; _skip.offset_right = -48; _skip.offset_top = 40; _skip.offset_bottom = 40 + 92
	_skip.modulate.a = 0.82
	_skip.button_down.connect(func(): _hold_t = 0.0)
	_skip.button_up.connect(_on_skip_up)
	ui.add_child(_skip)
	_hold_ring = CineHoldRing.new()
	_hold_ring.anchor_left = 1.0; _hold_ring.anchor_right = 1.0
	_hold_ring.offset_left = -220 - 48 - 104; _hold_ring.offset_right = -220 - 48 - 16
	_hold_ring.offset_top = 42; _hold_ring.offset_bottom = 42 + 88
	_hold_ring.visible = false
	ui.add_child(_hold_ring)
	_skip_hint = Glass.label("Hold to skip all", 26, Color(1, 1, 1, 0.85), 6)
	_skip_hint.anchor_left = 1.0; _skip_hint.anchor_right = 1.0
	_skip_hint.offset_left = -420; _skip_hint.offset_right = -48
	_skip_hint.offset_top = 40 + 92 + 6; _skip_hint.offset_bottom = 40 + 92 + 46
	_skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_hint.modulate.a = 0.0
	ui.add_child(_skip_hint)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_flash)
	_iris = ColorRect.new()
	_iris.set_anchors_preset(Control.PRESET_FULL_RECT)
	_iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var im := ShaderMaterial.new()
	im.shader = IRIS
	im.set_shader_parameter("open", 1.0)
	_iris.material = im
	_iris.visible = false
	ui.add_child(_iris)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0, 0, 0, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_fade)
	# words sit above the fades (the opening line is spoken over black)
	ui.move_child(_title_root, ui.get_child_count() - 1)
	ui.move_child(_sub_root, ui.get_child_count() - 1)
	ui.move_child(_skip, ui.get_child_count() - 1)
	ui.move_child(_hold_ring, ui.get_child_count() - 1)
	ui.move_child(_skip_hint, ui.get_child_count() - 1)
	get_viewport().size_changed.connect(_layout_bars)
	_layout_bars()

## The tilt-shift miniature blur (style C): a sharp band at `center` (0 top .. 1 bottom).
func tilt_to(center: float, band := 0.16, strength := 1.0, dur := 0.0) -> void:
	tilt.visible = strength > 0.0 or dur > 0.0
	var m := tilt.material as ShaderMaterial
	if dur <= 0.0:
		m.set_shader_parameter("center", center)
		m.set_shader_parameter("band", band)
		m.set_shader_parameter("strength", strength)
		return
	var c0: float = m.get_shader_parameter("center")
	var b0: float = m.get_shader_parameter("band")
	var s0: float = m.get_shader_parameter("strength")
	var tw: Tween = create_tween()
	tw.tween_method(func(k: float):
		m.set_shader_parameter("center", lerpf(c0, center, k))
		m.set_shader_parameter("band", lerpf(b0, band, k))
		m.set_shader_parameter("strength", lerpf(s0, strength, k)), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func vignette(amount: float, tint := Color(0.05, 0.02, 0.12)) -> void:
	var m := _vignette.material as ShaderMaterial
	m.set_shader_parameter("amount", amount)
	m.set_shader_parameter("tint", tint)

func _layout_bars() -> void:
	if _bars.size() < 2:
		return
	var vs := get_viewport().get_visible_rect().size
	# letterbox: a 2.35 picture on a 16:9 screen is about 12% top and bottom
	var h := vs.y * 0.125 * letterbox
	_bars[0].position = Vector2(0, 0)
	_bars[0].size = Vector2(vs.x, h)
	_bars[1].position = Vector2(0, vs.y - h)
	_bars[1].size = Vector2(vs.x, h)

func bars_to(v: float, dur := 1.2) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(self, "letterbox", v, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Subtitles. The style draws them (cinema / bubble / storybook); the player only
## shows, swaps and hides.
var sub_style := "cinema"

func show_sub(who: String, text: String) -> void:
	for c in _sub_root.get_children():
		c.queue_free()
	var nm: String = NAMES.get(who, who.to_upper())
	if who == "hunter" and style and "hero" in style and str(style.hero) == "payne":
		nm = "SHADOW HUNTER"   # on the Hunter's own run, every Hunter on screen is his Shadow copy
	if style and style.has_method("make_sub"):
		style.make_sub(self, _sub_root, nm, text, who)
	else:
		_default_sub(nm, text)
	if _sub_tw:
		_sub_tw.kill()
	_sub_tw = create_tween()
	_sub_tw.tween_property(_sub_root, "modulate:a", 1.0, 0.3)

func _default_sub(nm: String, text: String) -> void:
	var vs := Vector2(W, H)
	var l := Glass.label(text, 46, Color.WHITE, 12)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.anchor_left = 0.1; l.anchor_right = 0.9; l.anchor_top = 1.0; l.anchor_bottom = 1.0
	l.offset_top = -190; l.offset_bottom = -60
	_sub_root.add_child(l)

func _hide_sub(delay := 0.6) -> void:
	if _sub_tw:
		_sub_tw.kill()
	_sub_tw = create_tween()
	_sub_tw.tween_interval(delay)
	_sub_tw.tween_property(_sub_root, "modulate:a", 0.0, 0.35)

func title_root() -> Control:
	return _title_root

# ================================================================== transitions

## kinds: "cut" (only the Boom), "dip" (through black), "white" (the Boom flash),
## "iris" (a star-shaped iris, the party style), "glide" (no cut: the camera keeps moving).
func _close(tr: Dictionary) -> void:
	var kind := str(tr.get("kind", "cut"))
	var d := float(tr.get("dur", 0.6)) * 0.5
	match kind:
		"dip":
			var tw: Tween = create_tween()
			tw.tween_property(_fade, "color:a", 1.0, d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			await tw.finished
		"iris":
			_iris.visible = true
			var im := _iris.material as ShaderMaterial
			im.set_shader_parameter("center", Vector2(tr.get("cx", 0.5), tr.get("cy", 0.5)))
			var tw: Tween = create_tween()
			tw.tween_method(func(v): im.set_shader_parameter("open", v), 1.0, 0.0, d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await tw.finished
		"white":
			_flash.color.a = 1.0

func _open(tr: Dictionary) -> void:
	var kind := str(tr.get("kind", "cut"))
	var d := float(tr.get("dur", 0.6)) * 0.5
	match kind:
		"dip", "cut", "glide":
			if _fade.color.a > 0.0:
				var tw: Tween = create_tween()
				tw.tween_property(_fade, "color:a", 0.0, maxf(d, float(tr.get("open", d)))).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		"iris":
			var im := _iris.material as ShaderMaterial
			var tw: Tween = create_tween()
			tw.tween_method(func(v): im.set_shader_parameter("open", v), 0.0, 1.0, d * 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func(): _iris.visible = false)
		"white":
			var tw: Tween = create_tween()
			tw.tween_interval(float(tr.get("hold", 0.25)))
			tw.tween_property(_flash, "color:a", 0.0, float(tr.get("open", 1.2))).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

func flash(peak := 1.0, dur := 0.5, col := Color.WHITE) -> void:
	_flash.color = Color(col.r, col.g, col.b, peak)
	var tw: Tween = create_tween()
	tw.tween_property(_flash, "color:a", 0.0, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

func fade_to(a: float, dur: float) -> Tween:
	var tw: Tween = create_tween()
	tw.tween_property(_fade, "color:a", a, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw

func set_skip_visible(v: bool) -> void:
	_skip.visible = v
	if not v:
		_hold_t = -1.0
		_hold_ring.visible = false

## SKIP let go before the hold filled: a tap (one box on)
func _on_skip_up() -> void:
	if _hold_t < 0.0:
		return   # the hold already skipped the scene, or it was cancelled
	_hold_t = -1.0
	_hold_ring.visible = false
	if _skipped:
		return
	Sound.sfx("tap")
	if skip_line() != "":
		_skip_hint.modulate.a = 1.0
		var tw: Tween = create_tween()
		tw.tween_interval(2.2)
		tw.tween_property(_skip_hint, "modulate:a", 0.0, 0.5)

func _hold_tick(dt: float) -> void:
	if _hold_t < 0.0:
		return
	_hold_t += dt
	_hold_ring.visible = _hold_t > 0.18 and not _skipped
	(_hold_ring as CineHoldRing).fill = clampf((_hold_t - 0.18) / (HOLD_S - 0.18), 0.0, 1.0)
	if _hold_t >= HOLD_S:
		_hold_t = -1.0
		_hold_ring.visible = false
		Sound.sfx("whoosh")
		skip()


## the little "tap to go on" chevron
class Hint extends Control:
	var _t := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()
	func _draw() -> void:
		var dx := sin(_t * 5.0) * 5.0
		var s := size
		var pts := PackedVector2Array([Vector2(s.x * 0.2 + dx, s.y * 0.15), Vector2(s.x * 0.85 + dx, s.y * 0.5), Vector2(s.x * 0.2 + dx, s.y * 0.85)])
		draw_colored_polygon(pts, Color(1.0, 0.78, 0.25, 0.9))
