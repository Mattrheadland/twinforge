# Sound: effects (bundled), music and Emma's recorded voice (fetched when needed).
# Same sound map as src/audio/recorded.js and the same voice rules as
# src/audio/voice.js + voice-key.js + speech.js: a line is played from recorded
# clips (whole phrase, else the fewest recorded pieces); if any phrase has no
# clip, the line is not spoken (the game shows the words), so a line never mixes
# voices. Voice and music files are not packed into the web build: they are
# fetched from the site's own voice/ and music/ folders (already deployed), so
# the first load stays small. A native build reads them from TF_AUDIO_DIR.
extends Node

signal line_finished

const SAMPLES := {
	"tap": [{"file": "press", "gain": 0.8}], "select": [{"file": "select", "gain": 0.6}],
	"whoosh": [{"file": "whoosh", "gain": 0.52, "jitter": 0.08}], "whooshBig": [{"file": "whoosh-big", "gain": 0.62, "jitter": 0.04}],
	"hit": [{"files": ["hit-1", "hit-2", "hit-3"], "gain": 0.84, "jitter": 0.04}],
	"bigHit": [{"file": "impact", "gain": 1.0, "jitter": 0.03}, {"file": "whoosh", "gain": 0.3, "rate": 0.8}],
	"softHit": [{"files": ["hit-1", "hit-2", "hit-3"], "gain": 0.5, "rate": 1.12, "jitter": 0.04}],
	"boom": [{"file": "boom", "gain": 1.0}, {"file": "impact", "gain": 0.45, "rate": 0.85}],
	"land": [{"file": "land", "gain": 0.73, "jitter": 0.04}], "powerUp": [{"file": "level-up", "gain": 0.65}],
	"star": [{"file": "gem", "gain": 0.37, "byArg": 0.12}], "coin": [{"file": "coin", "gain": 0.34}],
	"correct": [{"file": "success", "gain": 0.73}], "supportCorrect": [{"file": "reward", "gain": 0.53}],
	"tryAgain": [{"file": "retry", "gain": 0.28}], "ready": [{"file": "start", "gain": 0.86}],
	"warn": [{"file": "warning", "gain": 0.56}], "count": [{"file": "step", "gain": 1.0, "byArg": 0.059}],
	"perfect": [{"file": "streak", "gain": 0.66}], "charge": [{"file": "charge", "gain": 0.45}],
	"jump": [{"file": "jump", "gain": 0.55, "jitter": 0.05}], "fall": [{"file": "fall", "gain": 0.6}],
	"block": [{"file": "block", "gain": 1.0, "jitter": 0.03}], "blockDrop": [{"file": "block", "gain": 0.7, "rate": 0.8}], "pop": [{"file": "pop", "gain": 0.49, "jitter": 0.08}],
	"turn": [{"file": "turn", "gain": 0.42}], "foeTurn": [{"file": "foe-turn", "gain": 0.41}],
	"thunder": [{"file": "thunder", "gain": 0.68}], "cheer": [{"file": "cheer", "gain": 0.75}], "ooh": [{"file": "ooh", "gain": 0.6}],
}
const MUSIC_LOOPS := {"victory": false, "nap": false}
const MUSIC_BUS := 0.55

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _music_track := ""
var _music_cache := {}
var _duck := 1.0
const MANIFEST_PATH := "res://data/emma_manifest.json"   # copy of the site's voice/emma/manifest.json
var manifest := {}
# The story's own character voices (Pip, the Galactic Hunter, Czernobog), each a small list
# of clips shipped with the game (data/voice_<name>.json) and served from voice/<name>/c/.
# A line they have no clip for is read by Emma, as before.
const CHAR_VOICES := ["pip", "hunter", "czernobog"]
var voices := {}      # name -> {"clips": {key: hash}}
var _clips := {}      # key -> AudioStream (LRU, newest last)
var _pending := {}    # key -> Array[Callable]
var _voice_player: AudioStreamPlayer
var _line_gen := 0
var talking := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_music.finished.connect(func(): if MUSIC_LOOPS.get(_music_track, true): _music.play())
	_voice_player = AudioStreamPlayer.new()
	add_child(_voice_player)
	if OS.has_feature("web"):
		_start_site_probe()
	for k in SAMPLES:
		for layer in SAMPLES[k]:
			for f in layer.get("files", [layer.get("file", "")]):
				if f != "" and not _streams.has(f):
					var s = load("res://audio/sfx/%s.mp3" % f)
					if s:
						_streams[f] = s
	# The list of Emma's clips ships inside the game, so the very first line can speak.
	# (It used to be downloaded at start; when that download was slow or timed out
	# during a heavy loading moment, every spoken line stayed silent all session.)
	for vn in CHAR_VOICES:
		var path := "res://data/voice_%s.json" % vn
		if FileAccess.file_exists(path):
			var vm = JSON.parse_string(FileAccess.get_file_as_string(path))
			if vm is Dictionary and vm.get("clips") is Dictionary and not (vm.clips as Dictionary).is_empty():
				voices[vn] = vm
	var m = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if m is Dictionary and m.has("clips"):
		manifest = m
	else:
		_fetch_bytes("voice/emma/manifest.json", func(bytes: PackedByteArray):
			var mm = JSON.parse_string(bytes.get_string_from_utf8()) if bytes.size() > 0 else null
			if mm is Dictionary and mm.has("clips"):
				manifest = mm)

func _process(delta: float) -> void:
	var target := 0.32 if talking else 1.0
	_duck = move_toward(_duck, target, delta * 3.0)
	_music.volume_db = linear_to_db(max(0.0001, float(Save.setting("music", 0.6)) * MUSIC_BUS * _duck))

# ---- effects ----
func sfx(id: String, arg := 0.0) -> void:
	var vol := float(Save.setting("sfx", 0.9))
	if vol <= 0.0 or not SAMPLES.has(id):
		return
	for layer in SAMPLES[id]:
		var files: Array = layer.get("files", [layer.get("file", "")])
		var s = _streams.get(files[randi() % files.size()])
		if s == null:
			continue
		var p := _free_player()
		p.stream = s
		var rate: float = layer.get("rate", 1.0) * (1.0 + layer.get("byArg", 0.0) * arg)
		var j: float = layer.get("jitter", 0.0)
		rate *= 1.0 + randf_range(-j, j)
		p.pitch_scale = max(0.1, rate)
		p.volume_db = linear_to_db(max(0.0001, vol * layer.get("gain", 1.0)))
		p.play()

# ---- character sounds ----
# data/move_sounds.json (own work, from the special-move sounds task): every
# character's own sounds (cues: cry, win, attack, hurt, charge, ...). Only the
# two fighters in the current battle are loaded; the rest stay on disk. No two
# characters share a sound file (tests/test_char_sounds.gd).
var move_table := {}
var _move_streams := {}

func _load_move_table() -> void:
	if move_table.is_empty():
		var f := FileAccess.open("res://data/move_sounds.json", FileAccess.READ)
		if f:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				move_table = d

## The sound key a character plays at a beat ("" when it has none). "select" (the
## toy pick) falls back to the character's "cry".
func cue_key(id: String, beat: String) -> String:
	_load_move_table()
	var cues: Dictionary = move_table.get("cues", {}).get(id, {})
	var k = cues.get(beat, cues.get("cry", "") if beat == "select" else "")
	return String(k) if k != null else ""

## Every file a sound key plays.
func sound_files(key: String) -> Array:
	_load_move_table()
	var out := []
	for layer in move_table.get("sounds", {}).get(key, []):
		for file in layer.get("files", [layer.get("file", "")]):
			if file != "" and not out.has(file):
				out.append(file)
	return out

## Play a character's own sound for a beat outside a fight (the toy pick's cry):
## loads its files on demand. False when the character has no sound there. The last
## toy's cry stops first, so fast taps through the toys never pile cries up.
var _cry_players: Array = []
func char_sound(id: String, beat: String) -> bool:
	stop_cry()
	var k := cue_key(id, beat)
	if k == "":
		return false
	for file in sound_files(k):
		if not _move_streams.has(file):
			var st = load("res://audio/moves/%s.mp3" % file)
			if st:
				_move_streams[file] = st
	for p in move(k):
		_cry_players.append([p, p.stream])   # the stream too: a pooled player may move on to another sound
	return true

## The cry's players that are still playing that cry.
func _cry_live() -> Array:
	var out := []
	for pair in _cry_players:
		var p = pair[0]
		if is_instance_valid(p) and p.playing and p.stream == pair[1]:
			out.append(p)
	return out

## Stop the toy pick's cry (another toy was picked, or the screen is leaving).
func stop_cry() -> void:
	for p in _cry_live():
		p.stop()
	_cry_players = []

## Turn the cry down under a spoken name, so the name is heard over a big roar.
func duck_cry(db := -12.0, secs := 0.2) -> void:
	for p in _cry_live():
		p.create_tween().tween_property(p, "volume_db", p.volume_db + db, secs)

## True while the toy pick's cry is still sounding.
func cry_playing() -> bool:
	return not _cry_live().is_empty()

func load_fighters(ids: Array) -> void:
	_load_move_table()
	var want := {}
	for id in ids:
		var keys: Array = move_table.get("fighters", {}).get(id, []).duplicate()
		keys.append_array(move_table.get("cues", {}).get(id, {}).values())
		for key in keys:
			for file in sound_files(String(key)):
				want[file] = true
	for file in _move_streams.keys():
		if not want.has(file):
			_move_streams.erase(file)
	for file in want:
		if not _move_streams.has(file):
			var st = load("res://audio/moves/%s.mp3" % file)
			if st:
				_move_streams[file] = st
	if Game.warmed:
		register_samples()   # a later fight's new toys; the first fight registers in its warm-up

## Play a character move sound by its name in move_sounds.json (e.g. "rexCannon").
func move(key: String) -> Array:
	var vol := float(Save.setting("sfx", 0.9))
	var layers: Array = move_table.get("sounds", {}).get(key, [])
	var started := []
	if vol <= 0.0:
		return started
	for layer in layers:
		var files: Array = layer.get("files", [layer.get("file", "")])
		var st = _move_streams.get(files[randi() % files.size()])
		if st == null:
			continue
		var p := _free_player()
		p.stream = st
		var j: float = layer.get("jitter", 0.0)
		p.pitch_scale = max(0.1, float(layer.get("rate", 1.0)) * (1.0 + randf_range(-j, j)))
		p.volume_db = linear_to_db(max(0.0001, vol * float(layer.get("gain", 1.0))))
		p.play()
		started.append(p)
	return started

# On the web every effect plays as a browser "sample", and the browser decodes
# the whole MP3 the first time one plays, which can stall a phone mid-hit.
# Register them up front (behind the battle's warm-up cover) so the decode is
# already done (the fight thread's audit).
func register_samples() -> void:
	if not OS.has_feature("web"):
		return
	for st in _streams.values() + _move_streams.values():
		if st and not AudioServer.is_stream_registered_as_sample(st):
			AudioServer.register_stream_as_sample(st)

func _free_player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing:
			return p
	return _pool[0]

# ---- music ----
func music(track: String) -> void:
	if track == _music_track and _music.playing:
		return
	_music_track = track
	_get_track(track, func(st: AudioStream):
		if st and _music_track == track:
			_start_music(st))

func _start_music(st: AudioStream) -> void:
	_music.stream = st
	_music.play()

var _music_pending := {}   # track -> Array[Callable] waiting for its download

# Download a track once; cb gets the stream (null when it's missing).
func _get_track(track: String, cb: Callable) -> void:
	if _music_cache.has(track):
		cb.call(_music_cache[track])
		return
	if _music_pending.has(track):
		_music_pending[track].append(cb)
		return
	_music_pending[track] = [cb]
	_fetch_bytes("music/%s.mp3" % track, func(bytes: PackedByteArray):
		var st: AudioStream = null
		if bytes.size() >= 128:   # a missing track stays quiet rather than break playback
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			st = mp3
			_music_cache[track] = st
		for c in _music_pending.get(track, []):
			c.call(st)
		_music_pending.erase(track))

# Getting music ready ahead (web). There every sound plays as a browser "sample",
# and the first play of one decodes the WHOLE file on the main thread (Godot's
# AudioDriverWeb::register_sample). For a 12-27 s music track that stalled the
# screen right as the music began: the title opening, the toys walking in, the
# victory jingle. prefetch_music() downloads tracks early; ready_music() decodes the
# ones that have arrived at a moment the caller picks (the VS card once it's
# still, a loading cover). A track that arrives later decodes when it plays, as
# before. (Godot keeps a decoded sound in the browser for the whole session, as it
# did before: this changes when a song is decoded; the only extra one is the
# loss jingle, made ready alongside the win one.)

func prefetch_music(tracks: Array) -> void:
	for t in tracks:
		_get_track(String(t), func(_st): pass)

func has_track(track: String) -> bool:
	return _music_cache.has(track)

func ready_music(tracks: Array) -> void:
	if not OS.has_feature("web"):
		return
	for t in tracks:
		var st = _music_cache.get(String(t))
		if st and not AudioServer.is_stream_registered_as_sample(st):
			AudioServer.register_stream_as_sample(st)

func stop_music() -> void:
	_music_track = ""
	_music.stop()

func battle_track(arena: String, boss: bool) -> String:
	if boss:
		return "boss"
	if arena in ["castle", "fishing-pier", "bog-shack", "haunted-forest", "skull-cove", "pumpkin-patch", "grandmas-woods", "star-bridge"]:
		return "battle-" + arena
	return "battle"

# ---- voice ----
# Speak a line. Returns false when it can't be played from recorded clips.
var dbg := {"says": 0, "silent": 0, "last": "", "why": ""}   # read by the ?probe test hook

## voice: a story character's own voice ("pip", "hunter", "czernobog"); a line it has no
## recording for falls back to Emma.
func say(text: String, slow := false, voice := "") -> bool:
	dbg.says += 1
	dbg.last = text
	if not Save.setting("readAloud", true) and not text.is_empty():
		pass  # readAloud covers questions; callers decide. Fixed lines always play.
	stop_voice()
	if voice != "" and voices.has(voice):
		var vclips: Dictionary = voices[voice].clips
		var vkeys := []
		for ph in phrases(text):
			var plan = plan_phrase(ph, vclips)
			if plan == null or plan.is_empty():
				vkeys = []
				break
			for k in plan:
				vkeys.append(voice + ":" + k)
			vkeys.append("|gap")
		if not vkeys.is_empty():
			vkeys.pop_back()
			_line_gen += 1
			_play_keys(vkeys, _line_gen, slow)
			return true
	if manifest.is_empty():
		dbg.silent += 1
		dbg.why = "no manifest"
		return false
	var plans := []
	for ph in phrases(text):
		var plan = plan_phrase(ph)
		if plan == null or plan.is_empty():
			dbg.silent += 1
			dbg.why = "no clip: " + ph
			return false
		plans.append(plan)
	_line_gen += 1
	var my := _line_gen
	var keys := []
	for p in plans:
		keys.append_array(p)
		keys.append("|gap")
	keys.pop_back()
	_play_keys(keys, my, slow)
	return true

func stop_voice() -> void:
	_line_gen += 1
	_voice_player.stop()
	talking = false

func _play_keys(keys: Array, my: int, slow: bool) -> void:
	# fetch every clip first, then play back to back
	var need := keys.filter(func(k): return k != "|gap" and not _clips.has(k))
	var left := [need.size()]
	var go := func():
		if my != _line_gen:
			return
		for k in keys:
			if k != "|gap" and _clips.get(k) == null:
				dbg.silent += 1
				dbg.why = "clip failed: " + k
				line_finished.emit()
				return   # a line with a word missing sounds broken: the words stay on screen instead
		talking = true
		for k in keys:
			if my != _line_gen:
				return
			if k == "|gap":
				await get_tree().create_timer(0.42 if slow else 0.26).timeout
				continue
			var st = _clips.get(k)
			if st == null:
				continue
			_voice_player.stream = st
			_voice_player.pitch_scale = 0.93 if slow else 1.0
			_voice_player.volume_db = linear_to_db(max(0.0001, float(Save.setting("voice", 1.0))))
			_voice_player.play()
			await _voice_player.finished
			await get_tree().create_timer(0.07 if slow else 0.025).timeout
		if my == _line_gen:
			talking = false
			line_finished.emit()
	if need.is_empty():
		go.call()
		return
	# Wait for every piece. Playing whatever had arrived after 2.5 s left words out on a
	# slow phone connection, which made the line sound broken. Past 8 s the moment has
	# gone, so stay quiet (the words are on screen).
	var timer := get_tree().create_timer(8.0)
	var fired := [false]
	timer.timeout.connect(func():
		if not fired[0]:
			fired[0] = true
			dbg.silent += 1
			dbg.why = "clips late"
			if my == _line_gen:
				line_finished.emit())
	for k in need:
		_clip(k, func(_st):
			left[0] -= 1
			if left[0] <= 0 and not fired[0]:
				fired[0] = true
				go.call())

func warm_lines(lines: Array) -> void:
	for line in lines:
		for ph in phrases(line):
			var plan = plan_phrase(ph)
			if plan:
				for k in plan:
					_clip(k, func(_s): pass)

func _clip(key: String, cb: Callable) -> void:
	if _clips.has(key):
		cb.call(_clips[key])
		return
	if _pending.has(key):
		_pending[key].append(cb)
		return
	var folder := "emma"
	var h = null
	var cut := key.find(":")
	if cut > 0 and voices.has(key.substr(0, cut)):
		folder = key.substr(0, cut)
		h = voices[folder].clips.get(key.substr(cut + 1))
	else:
		h = manifest.get("clips", {}).get(key)
	if h == null:
		cb.call(null)
		return
	_pending[key] = [cb]
	_fetch_bytes("voice/%s/c/%s.mp3" % [folder, h], func(bytes: PackedByteArray):
		var st: AudioStream = null
		if bytes.size() > 0:
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			st = mp3
			# kept for the session: on the web Godot keeps every played clip decoded in the
			# browser even after the clip is dropped here, so dropping one only meant the
			# next time it was said it downloaded and decoded again, holding a second copy
			_clips[key] = st
		for c in _pending.get(key, []):
			c.call(st)
		_pending.erase(key))

# ---- fetching ----
func _fetch_bytes(rel: String, cb: Callable, tries := 3) -> void:
	if not OS.has_feature("web"):
		var dir := OS.get_environment("TF_AUDIO_DIR")
		var f := FileAccess.open(dir.path_join(rel), FileAccess.READ) if dir != "" else null
		cb.call(f.get_buffer(f.get_length()) if f else PackedByteArray())
		return
	if not _site_known():
		var t0 := Time.get_ticks_msec()
		while not _site_known() and Time.get_ticks_msec() - t0 < 6000:
			await get_tree().process_frame
	var req := HTTPRequest.new()
	add_child(req)
	# No timeout: Godot counts it in game time, so one long loading frame (the board
	# or a fight starting on a phone) used to cancel downloads that had already arrived.
	req.timeout = 0.0
	req.request_completed.connect(func(result, code, _h, body):
		req.queue_free()
		dbg[rel.get_file()] = "%d/%d/%d" % [result, code, body.size()]
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			cb.call(body)
		elif tries > 1 and code != 404:
			await get_tree().create_timer(1.0).timeout
			_fetch_bytes(rel, cb, tries - 1)
		else:
			cb.call(PackedByteArray()))
	if req.request(_site_url(rel)) != OK:
		req.queue_free()
		cb.call(PackedByteArray())

# Music and voice live at the site root (the live game's folder), and the page
# may sit one or two folders below it (/twinforge/port/ or /twinforge/port/v2/).
# Find the root once by asking which level up has the voice manifest; assuming
# one level up left the versioned /port/v1/ preview with no music or voice.
var _site_base := ""

var _site_guess := ""
var _site_fail_ms := 0

# The check runs in the background (it used to be a blocking request on the main
# thread, which froze the screen for a network round trip on the first sound, the
# title song, and again every 30 s while offline). Sounds asked for meanwhile wait
# for its answer (see _fetch_bytes).
func _start_site_probe() -> void:
	JavaScriptBridge.eval("""(() => {
		window.__tfBase = '';
		const segs = location.pathname.split('/').filter(Boolean);
		if (segs.length && segs[segs.length - 1].includes('.')) segs.pop();
		const v = segs.length && /^v\\d+$/.test(segs[segs.length - 1]);
		(async () => {
			for (const up of (v ? ['../../', '../', './'] : ['./', '../', '../../'])) {
				try {
					const r = await fetch(new URL(up + 'voice/emma/manifest.json', location.href), {method: 'HEAD'});
					if (r.status === 200) { window.__tfBase = new URL(up, location.href).href; return; }
				} catch (e) {}
			}
			window.__tfBase = '!' + new URL(v ? '../../' : '../', location.href).href;
		})();
	})()""", true)

# True once a sound's address can be made without waiting on the folder check.
func _site_known() -> bool:
	if _site_base != "":
		return true
	var found := str(JavaScriptBridge.eval("window.__tfBase || ''", true))
	if found != "" and not found.begins_with("!"):
		_site_base = found   # the check answered: its folder wins over any guess
		return true
	if _site_guess != "" and Time.get_ticks_msec() - _site_fail_ms < 30000:
		return true
	if found == "":
		return false
	if found.begins_with("!"):
		# no signal: use the likely folder now and check again in 30 s, so a sound
		# later in the session tries again instead of staying broken
		_site_guess = found.substr(1)
		_site_fail_ms = Time.get_ticks_msec()
		_start_site_probe()
		return true
	_site_base = found
	return true

func _site_url(rel: String) -> String:
	if _site_base == "" and not _site_known():
		if _site_guess == "":
			# the folder check hasn't answered yet (a slow first load): use the folder it
			# falls back to, so the sound still has a full address. A bare relative path
			# fails at once ("Invalid URL scheme") and that sound stayed silent all session.
			_site_guess = str(JavaScriptBridge.eval("""(() => {
				const segs = location.pathname.split('/').filter(Boolean);
				if (segs.length && segs[segs.length - 1].includes('.')) segs.pop();
				const v = segs.length && /^v\\d+$/.test(segs[segs.length - 1]);
				return new URL(v ? '../../' : '../', location.href).href;
			})()""", true))
			_site_fail_ms = Time.get_ticks_msec()
		return _site_guess + rel
	return (_site_base if _site_base != "" else _site_guess) + rel

# ---- voice keys (port of src/audio/voice-key.js + speech.js speakable/phrases) ----
static var _tok_re: RegEx
static func tokens(phrase: String) -> Array:
	if _tok_re == null:
		_tok_re = RegEx.create_from_string("([A-Za-z0-9][A-Za-z0-9'’-]*)([^A-Za-z0-9'’]*)")
	var out := []
	for m in _tok_re.search_all(phrase):
		var p := m.get_string(2).replace(" ", "").replace("\t", "").replace("\n", "")
		var end := "?" if "?" in p else "!" if "!" in p else "." if "." in p else "," if (p.contains(",") or p.contains(":") or p.contains(";")) else ""
		out.append({"raw": m.get_string(1), "w": m.get_string(1).to_lower().replace("’", "'"), "end": end})
	return out

static func _end_of(e: String) -> String:
	return "" if e == "," else e

static func _words(toks: Array) -> String:
	return " ".join(toks.map(func(t): return t.w))

func plan_phrase(phrase: String, clips_in = null):
	var t := tokens(phrase)
	if t.is_empty():
		return []
	var clips: Dictionary = clips_in if clips_in is Dictionary else manifest.get("clips", {})
	var whole := _words(t) + "|" + (_end_of(t[-1].end) if _end_of(t[-1].end) != "" else ".")
	if clips.has(whole):
		return [whole]
	var n := t.size()
	var best := []
	best.resize(n + 1)
	best[0] = []
	for i in n:
		if best[i] == null:
			continue
		for j in range(min(n, i + 6), i, -1):
			var seg := t.slice(i, j)
			var k := _words(seg) + "|" + _end_of(seg[-1].end)
			var plain := _words(seg) + "|"
			var hit = k if clips.has(k) else (plain if clips.has(plain) else null)
			if hit != null and (best[j] == null or best[j].size() > best[i].size() + 1):
				best[j] = best[i] + [hit]
	return best[n]

const ONES := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
	"thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
const TENS := ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
static func number_word(n: int) -> String:
	if n < 0:
		return "minus " + number_word(-n)
	if n < 20:
		return ONES[n]
	if n < 100:
		return TENS[n / 10] + ("-" + ONES[n % 10] if n % 10 else "")
	if n < 1000:
		return ONES[n / 100] + " hundred" + (" and " + number_word(n % 100) if n % 100 else "")
	return str(n)

static func _sub(s: String, pat: String, fn: Callable) -> String:
	var re := RegEx.create_from_string(pat)
	var out := ""
	var last := 0
	for m in re.search_all(s):
		out += s.substr(last, m.get_start() - last) + fn.call(m)
		last = m.get_end()
	return out + s.substr(last)

static func speakable(text: String) -> String:
	var s := text
	for q in ["“", "”", "\"", "«", "»"]:
		s = s.replace(q, "")
	s = _sub(s, "(?i)\\b([a-z]*)_([a-z]*)\\b", func(m):
		var parts := []
		if m.get_string(1) != "": parts.append(", ".join(m.get_string(1).split("")))
		parts.append("blank")
		if m.get_string(2) != "": parts.append(", ".join(m.get_string(2).split("")))
		return ", ".join(parts))
	s = _sub(s, "=\\s*\\?", func(_m): return " equals what?")
	s = _sub(s, "\\s*\\+\\s*", func(_m): return " plus ")
	s = _sub(s, "(\\d)\\s*[−–-]\\s*(\\d)", func(m): return m.get_string(1) + " minus " + m.get_string(2))
	s = _sub(s, "(\\d)\\s*[×x]\\s*(\\d)", func(m): return m.get_string(1) + " times " + m.get_string(2))
	s = _sub(s, "\\s*=\\s*", func(_m): return " equals ")
	s = _sub(s, "\\b\\d{1,3}\\b", func(m): return number_word(int(m.get_string())))
	return _sub(s, "\\s+", func(_m): return " ").strip_edges()

static func phrases(text: String) -> Array:
	var s := speakable(text)
	var out := []
	var re := RegEx.create_from_string("(?<=[.?!:])\\s+(?=\\S)")
	var last := 0
	for m in re.search_all(s):
		out.append(s.substr(last, m.get_start() - last))
		last = m.get_end()
	out.append(s.substr(last))
	var az := RegEx.create_from_string("(?i)[a-z0-9]")
	return out.map(func(p): return p.strip_edges()).filter(func(p): return az.search(p) != null)

# Settings sliders call this; music and effects already read their level live.
func apply_volumes() -> void:
	_voice_player.volume_db = linear_to_db(max(0.0001, float(Save.setting("voice", 1.0))))
