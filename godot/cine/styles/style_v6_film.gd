## The opening film on the V6 short cut (script writer, Dec 7 2026; cine/data/prologue_v6.json).
## Matt, Dec 6: "we need to shorten the cut scenes. They're way too long. We need them to be
## high-quality short and impactful." 37 shots become 23, built to 2:00 or under.
##
## Every picture is v5's (style_v5_film.gd, which keeps all its staging, story logic and probes):
## each V6 shot is one or more v5 shots (the writer's "was" column), re-timed here. A v5 shot used
## as part of a V6 shot is a segment: its own setup, camera and acting, with the V6 shot's number
## (so its line, subtitle, voice and grown-up skips go by the new script), and only the segment the
## line belongs to speaks. The trims are dead air and repeats, never detail: lines start as the
## camera lands, holds are short, cuts replace the slow dips, and the acting inside a shot is moved
## up (ev_set / ev_scale / cut) so nothing it needs is lost.
##
## Grown-up runs (prologue_v6.json as_variants): Czernobog skips 1 and 2, the Hunter 3 and 4 (and
## the ship landing in 7: no ship comes, the handle frosts purple), Wanda 16. Remy's shot 15 net
## misses him (v5's remy_on_pillow).
extends "res://cine/styles/style_v5_film.gd"

const V6_VOICE := "res://cine/voice/v6/p%02d.mp3"
const V6_SPOKEN := [1, 2, 3, 4, 5, 6, 8, 9, 11, 15, 16, 18, 19, 20, 21, 22]
const CUT := {"kind": "cut"}
const QUICK := {"kind": "dip", "dur": 0.35}

## the V6 shot each v5 shot's preview state stands for (jump_state: TF_CINE_FROM=n by V6 number)
const V6_FROM := {1: 2, 2: 3, 3: 11, 4: 13, 5: 5, 6: 7, 7: 14, 8: 16, 9: 17, 10: 18, 11: 20,
	12: 24, 13: 25, 14: 27, 15: 28, 16: 29, 17: 31, 18: 32, 19: 33, 20: 34, 21: 35, 22: 36, 23: 37}

func style_light() -> void:
	super()
	var vf := {}
	for n in V6_SPOKEN:
		vf[n] = V6_VOICE % n
	p.voice_files = vf

func jump_state(n: int) -> void:
	super(int(V6_FROM.get(n, n)))

## One segment: v5 shot `old` as part of V6 shot `n`, with overrides:
##   line (false: no words here), line_at, hold, len, min_len, settle, in, music, tap_after
##   cam_move / cam_delay / cam_ease   the camera move's length / start / easing
##   ev_scale k             every timed event at k times its time (ev_line_scale for line events)
##   ev_set [[old, new]]    one event moved (matched by its time)
##   ev_line_set            the same for events timed from the line
##   ev_before t            events at t or later dropped
##   cut [a, b]             events in [a, b) dropped and the rest moved up by b - a
##   pre / post             a Callable run before / after the shot's own setup
func _seg(S5: Dictionary, old: int, n: int, o := {}) -> Dictionary:
	var d: Dictionary = (S5[old] as Dictionary).duplicate()
	d["n"] = n
	d["tag"] = "v5 %d" % old
	d["ev"] = _retime(d.get("ev", []), o, "ev_scale", "ev_set")
	d["ev_line"] = _retime(d.get("ev_line", []), o, "ev_line_scale", "ev_line_set")
	if o.has("cam_move") or o.has("cam_delay") or o.has("cam_ease"):
		var c: Dictionary = (d.get("cam", {}) as Dictionary).duplicate()
		if o.has("cam_move"):
			c["move"] = float(o.cam_move)
		if o.has("cam_delay"):
			c["delay"] = float(o.cam_delay)
		if o.has("cam_ease"):
			c["ease"] = str(o.cam_ease)
		d["cam"] = c
	for k in ["line", "line_at", "hold", "len", "min_len", "settle", "in", "music", "tap_after"]:
		if o.has(k):
			d[k] = o[k]
	if o.get("min_len", -1.0) == 0.0:
		d.erase("min_len")
	if o.has("pre") or o.has("post"):
		var own = d.get("setup", null)
		var pre = o.get("pre", null)
		var post = o.get("post", null)
		d["setup"] = func():
			if pre:
				(pre as Callable).call()
			if own:
				(own as Callable).call()
			if post:
				(post as Callable).call()
	return d

func _retime(evs: Array, o: Dictionary, scale_key: String, set_key: String) -> Array:
	var out := []
	var k := float(o.get(scale_key, 1.0))
	var sets: Array = o.get(set_key, [])
	var before := float(o.get("ev_before", INF)) if scale_key == "ev_scale" else INF
	var cut: Array = o.get("cut", []) if scale_key == "ev_scale" else []
	for e in evs:
		var t := float(e[0])
		if t >= before:
			continue
		var nt := t * k
		if not cut.is_empty():
			if t >= float(cut[0]) and t < float(cut[1]):
				continue
			nt = t - (float(cut[1]) - float(cut[0])) if t >= float(cut[1]) else t
		for s in sets:
			if absf(float(s[0]) - t) < 0.001:
				nt = float(s[1])
		var e2: Array = (e as Array).duplicate()
		e2[0] = nt
		out.append(e2)
	return out

func shots(pl) -> Array:
	var all: Array = super(pl)
	var S5 := {}
	for s in all:
		S5[int(s.n)] = s
	var S: Array = []
	var add := func(old: int, n: int, o := {}):
		if S5.has(old):
			S.append(_seg(S5, old, n, o))

	# 1. Fade up on the Gloom, one slow push up Mount Gloom to the throne (was 1 and 2).
	#    CZERNOBOG: "A star... where toys still play."
	add.call(2, 1, {"in": {"kind": "dip", "dur": 0.6, "open": 1.6},
		"pre": func():
			p.music_stop(0.05)
			p.music(Gloom.MUSIC, 1.5, 0.95),
		"line_at": 1.1, "hold": 0.7, "ev_set": [[0.6, 0.2], [1.6, 0.6], [4.6, 2.7]]})
	# 2. Close on his hand: he seals the jar, his eyes flare (was 3).
	#    CZERNOBOG: "Its light keeps me out. For now."
	add.call(3, 2, {"in": QUICK, "line_at": 1.6, "hold": 0.5,
		"ev_line_set": [[2.3, 1.5], [2.8, 1.8], [4.7, 2.9]]})
	# 3. Deep space: the ship drifts out of the nebula, then the cockpit (was 11 and 12).
	#    CZERNOBOG (over the radio, clear): "Hunter. Open the door, and bring me that star."
	add.call(11, 3, {"in": CUT, "line": false, "len": 1.6, "ev_before": 1.6})
	add.call(12, 3, {"in": QUICK, "line_at": 0.5, "hold": 0.3, "ev_set": [[0.7, 0.3], [1.0, 0.5]]})
	# 4. Close on his visor, the toy box's gold glow in it (was 13).
	#    HUNTER: "Yes, Czernobog. And then I get my ride home."
	add.call(13, 4, {"in": CUT, "line_at": 0.4, "hold": 0.2})
	# 5. Black, the music box, one drift through the bedroom and up over the toy box (was 4-6).
	#    NARRATOR: "Far away, when the lights go out, the toy box wakes up."
	add.call(5, 5, {"in": {"kind": "dip", "dur": 0.5, "open": 1.0},
		"music": {"track": MUSICBOX, "fade": 1.5, "vol": 0.9}, "line_at": 0.5, "hold": 0.2})
	add.call(6, 5, {"line": false, "len": 2.0, "ev_set": [[0.15, 0.0], [1.3, 0.5], [2.8, 0.9]]})
	# 6. The TwinForge: Wanda forges a new toy and it hops off to play (was 7 and 8).
	#    WANDA: "There you are, dearie. Off you go and play!"
	add.call(7, 6, {"in": CUT, "ev_scale": 0.7, "line_at": 1.7, "hold": 0.2, "min_len": 0.0})
	# 7. Over the toys' shoulders to the little door: through it the ship lands, the bridge lights
	#    flicker, every toy freezes, the handle frosts (was 10, 14 and 15). Not on a Hunter run.
	if hero != "payne":
		add.call(14, 7, {"in": CUT, "cut": [0.0, 3.7], "len": 3.2,
			"post": func(): p.music_stop(0.4)})
	add.call(15, 7, {"in": CUT, "len": 2.4, "cam_move": 2.4,
		"ev_set": [[0.9, 0.2], [2.3, 0.5], [3.0, 0.8], [3.5, 1.2], [6.3, 2.2]],
		"post": func(): p.music_stop(0.3)})
	# 8. Low as the door bursts open; the Hunter steps through, the toys scatter (was 16).
	#    WANDA (from the forge): "Hey! Who let you in?"
	add.call(16, 8, {"in": CUT, "cam_delay": 0.2, "cam_move": 2.0, "line_at": 2.1, "hold": 0.3,
		"ev_set": [[0.55, 0.35], [1.3, 0.9], [3.0, 2.2], [3.4, 2.0], [3.5, 2.1], [4.0, 2.6]],
		"ev_before": 5.0})
	# 9. Medium on the Hunter: he holds up the jar (was 16 and 17).
	#    HUNTER: "Sorry, little toys. Orders are orders."
	add.call(17, 9, {"in": CUT, "line_at": 0.4, "hold": 0.2})
	# 10. The jar pops, the air rips, push into the rip (was 18 and 19).
	add.call(18, 10, {"in": CUT, "len": 1.8})
	add.call(19, 10, {"in": CUT, "len": 2.0, "cam_move": 1.9, "cam_ease": "inout", "ev_set": [[2.2, 0.5], [3.9, 1.2]]})
	# 11. The storm, the eyes, the hand; his eyes on the Forge Star (was 20 to 23).
	#     CZERNOBOG: "Mine."
	add.call(20, 11, {"in": CUT, "line": false, "len": 1.5,
		"ev_set": [[0.1, 0.0], [0.6, 0.2], [1.2, 0.5], [2.0, 0.8], [2.6, 1.1], [3.1, 1.35]]})
	add.call(22, 11, {"in": CUT, "line": false, "len": 1.8, "ev_set": [[1.4, 0.9]],
		"pre": func(): p.music_stop(0.1)})
	add.call(23, 11, {"in": CUT, "line_at": 0.4, "hold": 0.5, "ev_set": [[0.5, 0.1], [1.2, 0.4]]})
	# 12. The toys' shadows peel off the felt and fly up into the rip (was 24).
	add.call(24, 12, {"in": CUT, "ev_scale": 0.7, "cam_delay": 0.5, "len": 2.9})
	# 13. Remy leaps in front of the Forge Star; the flick, the flash, the BOOM (was 25 and 26).
	add.call(25, 13, {"in": CUT, "len": 1.8, "ev_set": [[1.9, 1.5], [2.6, 1.7]]})
	add.call(26, 13, {"in": CUT, "len": 2.7, "cam_delay": 1.4, "ev_set": [[3.1, 2.6]]})
	# 14. One fast tumble through the doors; the blast flips the safe toys onto the pillow (was 27).
	var s27: Dictionary = S5.get(27, {})
	if not s27.is_empty():
		add.call(27, 14, {"in": CUT, "cut": [1.6, 4.6], "len": float(s27.get("len", 11.0)) - 3.0 - 1.3})
	# 15. Medium on the Hunter: his net, the shard, round to the TwinForge (was 28).
	#     HUNTER: "One shard. A net full of toys. And the forge-keeper."
	add.call(28, 15, {"in": CUT, "line_at": 0.9, "hold": 0.2})
	# 16. The TwinForge: the ladle WHUMP, the second net, dragged out (was 29 and 30).
	#     WANDA: "Let go of me, you big tin can!"
	add.call(29, 16, {"in": CUT, "line": false, "len": 3.2, "ev_scale": 0.85})
	add.call(30, 16, {"in": CUT, "line_at": 0.3, "hold": 0.3, "ev_scale": 0.5, "min_len": 4.0, "ev_before": 8.0})
	# 17. The hand pulls back, the rip zips shut, the door slams, the bridge lights go out (was 31).
	add.call(31, 17, {"in": CUT, "ev_scale": 0.4, "len": 3.0, "cam_move": 3.0})
	# 18. Slow pan to the kid's pillow; the kid hugs them in (was 32).
	#     NARRATOR: "But a few toys landed safe on the kid's pillow. One of them was you."
	add.call(32, 18, {"in": {"kind": "dip", "dur": 0.6, "open": 0.8}, "cam_move": 4.0,
		"line_at": 1.1, "hold": 0.4, "ev_set": [[3.1, 1.9], [4.25, 2.9], [5.3, 3.9]]})
	# 19-22. Pip (was 33 to 36).
	add.call(33, 19, {"in": QUICK, "line_at": 0.7, "hold": 0.3, "ev_scale": 0.5, "cam_move": 1.4})
	add.call(34, 20, {"in": CUT, "line_at": 0.6, "hold": 0.2, "ev_scale": 0.45, "cam_delay": 0.0, "cam_move": 2.4})
	add.call(35, 21, {"in": CUT, "line_at": 0.5, "hold": 0.3, "ev_scale": 0.45, "cam_move": 2.0,
		"ev_line_set": [[3.6, 1.5], [4.4, 1.7], [9.4, 4.5], [10.5, 5.0]]})
	add.call(36, 22, {"in": CUT, "line_at": 0.9, "hold": 0.4, "ev_scale": 0.6, "cam_move": 1.4})
	# 23. Title (was 37).
	add.call(37, 23, {"in": QUICK, "pre": func(): p._hide_sub(0.2), "len": 3.8, "cam_move": 3.8, "ev_set": [[0.6, 0.3], [6.0, 2.3]]})
	return S
