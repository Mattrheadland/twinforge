# Grown-up learning report, opened from settings. Text-heavy on purpose: this is
# the one place in the game written for adults. Counts for today, the week and
# all time; time played today and this week, and the daily limit; Math and Reading levels; tips; a row per question type with an On
# switch (off types stop coming up); recent misses and slow answers; Copy as text.
# Matches src/ui/learning-report.js showReport.
extends Node

const STATUS := {
	"solid": ["Solid", Color("#2E9E44")], "ok": ["Learning", Color("#4E5BD8")],
	"tough": ["Tough", Color("#D7263D")], "slow": ["Slow", Color("#E08A1E")],
	"new": ["Not yet", Color("#6A6F86")],
}
const QUALITY := {"indep": "first try", "hint": "after a hint", "support": "needed help"}
const COLS := [360, 130, 170, 200, 140, 230, 120]   # type, asked, first try, last 10, think, status, on
const PlayTime := preload("res://core/play_time.gd")

var box: VBoxContainer
var scroll: ScrollContainer
var copied: Label
var R := {}
var demo_y := 0
var demo_L = null   # test view only: made-up answers, nothing saved

func setup(args: Dictionary) -> void:
	if args.get("demo", false):
		demo_L = _demo_log()
		demo_y = int(args.get("y", 0))

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	var bd := Backdrop.new()
	bd.glow_col = Color(0.2, 0.25, 0.5)
	back.add_child(bd)
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var title := Glass.label("Learning report", 72, Glass.GOLD, 18)
	title.position = Vector2(0, 26)
	title.size = Vector2(1920, 100)
	ui.add_child(title)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Glass.panel())
	panel.position = Vector2(160, 140)
	panel.size = Vector2(1600, 770)
	ui.add_child(panel)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	scroll.add_child(box)

	var copy := Glass.pill("COPY AS TEXT", Color("#4E5BD8"), Vector2(380, 110), 36)
	copy.position = Vector2(960 - 420, 1080 - 145)
	copy.button_down.connect(_arm_copy)
	copy.pressed.connect(_copy)
	ui.add_child(copy)
	var done := Glass.pill("DONE", Color("#2E9E44"), Vector2(300, 110), 48)
	done.position = Vector2(960 + 40, 1080 - 145)
	done.pressed.connect(func(): Sound.sfx("select"); Game.goto("settings"))
	ui.add_child(done)
	copied = Glass.label("", 28, Color("#A8EE8C"), 6, false)
	copied.position = Vector2(1360, 1080 - 120)
	copied.size = Vector2(500, 60)
	ui.add_child(copied)
	_render()

func build() -> Dictionary:
	var d: Dictionary = Save.data
	var pathway = Save.setting("pathway", "early")
	var sk: Dictionary = d.get("skills", {}) if d.get("skills") is Dictionary else {}
	var played := {}
	for key in ["math", "letters"]:
		var s: Dictionary = (sk.get(key, {}) as Dictionary).duplicate() if sk.get(key) is Dictionary else {}
		s["level"] = TFDifficulty.play_level(s, pathway)
		played[key] = s
	return TFLearningLog.build_report(demo_L if demo_L != null else d.get("learning"), played, _off())

static func _demo_log() -> Dictionary:
	var L: Dictionary = TFLearningLog.default_learning()
	var rng := TFRng.new(11)
	var now := TFLearningLog.now_ms()
	for i in 40:
		var ch: Dictionary = TFChallenges.make_math(1 + i % 3, rng) if i % 2 == 0 else TFChallenges.make_reading(1 + i % 3, rng)
		var q := "indep" if i % 5 != 3 else ("hint" if i % 10 == 3 else "support")
		var wrong: Array = [ch.options[0]] if q != "indep" and ch.get("options") is Array and not (ch.options as Array).is_empty() else []
		TFLearningLog.record_answer(L, ch, q, {"firstMs": 2500 + (i * 977) % 14000, "wrongPicks": wrong}, now - (40 - i) * 3600000)
	return L

func _off() -> Array:
	var off = Save.setting("offKinds", [])
	return off if off is Array else []

func _render() -> void:
	var y := scroll.scroll_vertical
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	R = build()
	_text("Last question %s. \"First try\" means right with no wrong taps. Think is the typical seconds before the first tap." % ago(R.lastPlayed, R.now) if R.lastPlayed != null
		else "No questions answered yet. Play a few battles with Learning on and check back.", 28, Color(1, 1, 1, 0.75))

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 16)
	box.add_child(chips)
	for pair in [["today", R.today], ["last 7 days", R.week], ["all time", R.all], ["second tries", R.reviews]]:
		chips.add_child(_chip(pair[0], pair[1]))

	var times := HBoxContainer.new()
	times.add_theme_constant_override("separation", 16)
	box.add_child(times)
	var play = Save.data.get("play")
	var day := PlayTime.today()
	var limit := Game.daily_limit()
	times.add_child(_time_card(PlayTime.fmt(PlayTime.day_secs(play, day)), "played today"))
	times.add_child(_time_card(PlayTime.fmt(PlayTime.week_secs(play, day)), "played in the last 7 days"))
	times.add_child(_time_card("%d min" % limit if limit > 0 else "Off", "daily play limit (in settings)"))

	var doms := HBoxContainer.new()
	doms.add_theme_constant_override("separation", 16)
	box.add_child(doms)
	for dm in R.domains:
		doms.add_child(_domain(dm))

	if not (R.tips as Array).is_empty():
		_head("Worth a look")
		for t in R.tips:
			_text("•  " + String(t), 28, Color("#FFE7A0"))

	_head("By question type")
	for domain in ["math", "reading"]:
		_table(domain)
	_text("Switch a type off to stop it coming up for now. If that leaves nothing at this level, the normal mix is used.", 24, Color(1, 1, 1, 0.65))

	_head("Recent misses and slow ones")
	if (R.misses as Array).is_empty():
		_text("No misses yet. Every answer so far was right first try and quick.", 28, Color(1, 1, 1, 0.75))
	for m in R.misses:
		var bits: Array = []
		if not (m.get("w", []) as Array).is_empty():
			bits.append("tapped %s before the right one" % ", then ".join(PackedStringArray((m.w as Array).map(func(x): return str(x)))))
		bits.append(QUALITY.get(m.q, ""))
		if m.get("ms") != null:
			bits.append("%s to first tap%s" % [_secs(m.ms), " (slow)" if m.slow else ""])
		_text(("%s  ·  L%s %s:  %s" % [ago(m.t, R.now), TFQRng.jstr(m.lv), m.label, m.d]).replace("→", "to"), 28, Color.WHITE)
		_text("      " + "  ·  ".join(PackedStringArray(bits)), 24, Color(1, 1, 1, 0.6))
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 30)
	box.add_child(pad)
	await get_tree().process_frame
	scroll.scroll_vertical = y if demo_y == 0 else demo_y
	demo_y = 0

func _text(t: String, size: int, col: Color) -> Label:
	var l := Glass.label(t, size, col, 4, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(1520, 0)
	box.add_child(l)
	return l

func _head(t: String) -> void:
	var l := Glass.label(t, 40, Glass.GOLD, 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(1520, 64)
	box.add_child(l)

func _card(sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Glass.panel(Color(1, 1, 1, 0.07), 24, Color(1, 1, 1, 0.18)))
	p.custom_minimum_size = sz
	return p

func _chip(label: String, x: Dictionary) -> Control:
	var p := _card(Vector2(370, 120))
	var v := VBoxContainer.new()
	p.add_child(v)
	var n := Glass.label(TFQRng.jstr(x.n), 48, Color.WHITE, 8)
	v.add_child(n)
	var s := Glass.label(label if x.firstTry == null else "%s · %s first try" % [label, _pct(x.firstTry)], 24, Color(1, 1, 1, 0.7), 4, false)
	v.add_child(s)
	return p

func _time_card(value: String, label: String) -> Control:
	var p := _card(Vector2(490, 120))
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(Glass.label(value, 44, Color.WHITE, 8))
	v.add_child(Glass.label(label, 24, Color(1, 1, 1, 0.7), 4, false))
	return p

func _domain(dm: Dictionary) -> Control:
	var p := _card(Vector2(752, 230))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var head := Glass.label("%s   Level %s   %s" % [dm.name, TFQRng.jstr(dm.level), "Auto" if dm.auto else "Pinned"], 36, Color.WHITE, 8)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(head)
	var lines: Array = []
	if int(dm.askedAtLevel) > 0:
		lines.append("%d asked at this level, %s first try%s" % [int(dm.askedAtLevel), _pct(dm.firstTryAtLevel), (" · %d/3 toward the next level" % int(dm.streak)) if dm.auto else ""])
	else:
		lines.append("Nothing asked at this level yet")
	var last = (dm.history as Array)[0] if not (dm.history as Array).is_empty() else null
	if last != null:
		lines.append("Last change: %s to %s (%s), %s" % [TFQRng.jstr(last.from), TFQRng.jstr(last.to), "by hand" if last.get("why") == "manual" else "auto", ago(last.get("t"), R.now)])
	else:
		lines.append("No level changes yet")
	var kinds_here: Array = []
	for k in TFChallenges.kinds_at("math" if dm.key == "math" else "reading", int(dm.level)):
		var lbl: String = String(TFLearningLog.KIND_LABEL.get(k, k)).replace("→", "to")
		if not kinds_here.has(lbl):
			kinds_here.append(lbl)
	lines.append("Mix at this level: " + ", ".join(PackedStringArray(kinds_here)))
	for t in lines:
		var l := Glass.label(t, 24, Color(1, 1, 1, 0.72), 4, false)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(700, 0)
		v.add_child(l)
	return p

func _table(domain: String) -> void:
	var heads := ["Math" if domain == "math" else "Reading", "Asked", "First try", "Last 10", "Think", "How it's going", "On"]
	var hr := HBoxContainer.new()
	box.add_child(hr)
	for i in heads.size():
		var l := Glass.label(heads[i], 28, Glass.GOLD if i == 0 else Color(1, 1, 1, 0.8), 6)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.custom_minimum_size = Vector2(COLS[i], 50)
		hr.add_child(l)
	for r in R.rows:
		if r.domain != domain:
			continue
		var row := HBoxContainer.new()
		row.modulate.a = 0.5 if r.off or not TFQRng.truthy(r.n) else 1.0
		box.add_child(row)
		var cells := [
			String(r.label).replace("→", "to") + ("" if TFQRng.truthy(r.n) else "  (from L%s)" % TFQRng.jstr(r.from)),
			TFQRng.jstr(r.n) if TFQRng.truthy(r.n) else "–",
			_pct(r.firstTry),
			(_pct(r.recentFirstTry) + ("  %d help" % int(r.recentSupport) if int(r.recentSupport) > 0 else "")) if int(r.recentN) > 0 else "–",
			_secs(r.thinkMs),
		]
		for i in cells.size():
			var l := Glass.label(cells[i], 26, Color.WHITE, 4, false)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.clip_text = true
			l.custom_minimum_size = Vector2(COLS[i], 54)
			row.add_child(l)
		var st: Array = STATUS.get(r.status, STATUS.new)
		var pill := Panel.new()
		pill.add_theme_stylebox_override("panel", Glass.panel(st[1], 22, Color(0, 0, 0, 0)))
		pill.custom_minimum_size = Vector2(COLS[5] - 30, 44)
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pl := Glass.label(st[0], 24, Color.WHITE, 4)
		pl.set_anchors_preset(Control.PRESET_FULL_RECT)
		pill.add_child(pl)
		row.add_child(pill)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(30, 0)
		row.add_child(gap)
		var kind := String(r.kind)
		var c := Glass.switch(not r.off, func(v): _set_on(v, kind), Vector2(COLS[6], 54))
		row.add_child(c)

func _set_on(on: bool, kind: String) -> void:
	var off: Array = _off().duplicate()
	if on:
		off.erase(kind)
	elif not off.has(kind):
		off.append(kind)
	Save.set_setting("offKinds", off)
	Sound.sfx("select")
	_render.call_deferred()

var _copy_cb: JavaScriptObject
var _copy_state := ""   # "", "armed", or the answer: "copied" / "shared" / "no"

# iPhone Safari only copies (or opens the share sheet) from inside the tap itself,
# and the game hears about a tap a frame later. So when the finger goes down, the
# report text is handed to the page and the copy runs in the page's own
# touchend / click handler, which is still inside the tap. Nov 29 QA.
func _arm_copy() -> void:
	if not OS.has_feature("web"):
		return
	_copy_state = "armed"
	_copy_cb = JavaScriptBridge.create_callback(func(a: Array):
		_copy_state = str(a[0]) if a.size() > 0 else "no"
		if is_instance_valid(copied):
			copied.text = {"copied": "Copied", "shared": "Shared"}.get(_copy_state, "Couldn't copy here"))
	var win = JavaScriptBridge.get_interface("window")
	win.tfCopyDone = _copy_cb
	win.tfCopyText = TFLearningLog.report_text(build())
	JavaScriptBridge.eval("""(() => {
		const evs = ['touchend', 'pointerup', 'mouseup', 'click'];
		const run = () => {
			evs.forEach((e) => document.removeEventListener(e, run, true));
			const t = window.tfCopyText, done = (r) => window.tfCopyDone(r);
			const share = () => (navigator.share ? navigator.share({ title: 'TwinForge report', text: t }).then(() => done('shared'), () => done('no')) : done('no'));
			try {
				if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(t).then(() => done('copied'), share);
				else share();
			} catch (e) { share(); }
		};
		evs.forEach((e) => document.addEventListener(e, run, true));
	})()""", true)

func _copy() -> void:
	Sound.sfx("select")
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(TFLearningLog.report_text(build()))
		copied.text = "Copied"
		return
	if _copy_state == "":
		_arm_copy()   # pressed without a finger going down first (keyboard): best try
		JavaScriptBridge.eval("document.dispatchEvent(new Event('click'))", true)
	if _copy_state == "armed":
		copied.text = "Copying..."

static func _pct(p: Variant) -> String:
	return "–" if p == null else "%s%%" % TFQRng.jstr(p)

static func _secs(ms: Variant) -> String:
	return TFLearningLog._secs_s(ms)

## "just now", "5 min ago", "3 hr ago", "yesterday", "4 days ago" (epoch ms).
static func ago(t: Variant, now: Variant = null) -> String:
	if t == null or not TFQRng.truthy(t):
		return "never"
	var n: float = float(now) if now != null else float(TFLearningLog.now_ms())
	var m := roundi((n - float(t)) / 60000.0)
	if m < 1:
		return "just now"
	if m < 60:
		return "%d min ago" % m
	var hr := roundi(m / 60.0)
	if hr < 24:
		return "%d hr ago" % hr
	var d := roundi(hr / 24.0)
	return "yesterday" if d == 1 else "%d days ago" % d
