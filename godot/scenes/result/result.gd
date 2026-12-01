# After a fight. Win: YOU WIN!, up to 3 stars popping in with rising chimes, the
# toy's Forge-Up bar filling (FORGE-UP! when it reaches the next stage), what's next in
# one short line, then Home or Next. Loss: NAP TIME! with a kind Try again (never a fail
# screen for the youngest: the toy just needs a nap) and the same what's-next line.
extends Node

var r := {}
const CX := 1300.0   # centre of the stars / XP / buttons column (page is 1920 wide)
const STAGE_COLS := [Color.WHITE, Color("#7FE8FF"), Color("#FFD23A"), Color("#FFE27A")]   # board/ui/evolution.gd COLS
var stage: ToyStage

func setup(args: Dictionary) -> void:
	r = args

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	var bd := Backdrop.new()
	var win: bool = r.get("result", "") == "win"
	bd.glow_col = Color(0.85, 0.55, 0.15) if win else Color(0.25, 0.3, 0.6)
	back.add_child(bd)
	stage = ToyStage.mount(self)
	# a toy that just forged up shows its old look until the FORGE-UP! moment
	var f = r.get("forge")
	var before := int(f.tier_from) if f is Dictionary and bool(f.get("evolved", false)) else -1
	stage.show_toy(r.get("hero", "rex"), _kitted(String(r.get("hero", "rex")), before))
	# the toy stands in the left part of the screen and the stars, XP and buttons
	# sit beside it on the right, so the bars never cross the toy
	stage.cam.position = Vector3(1.55, 1.4, 7.4)
	stage.cam.look_at(Vector3(1.55, 0.6, 0), Vector3.UP)
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var head := Glass.label("YOU WIN!" if win else "NAP TIME!", 150, Glass.GOLD if win else Color("#9FB4FF"), 34)
	# over the right-hand column, not the middle: a tall toy's head stood in the title
	head.position = Vector2(CX - 560, 40)
	head.size = Vector2(1120, 190)
	head.pivot_offset = Vector2(560, 95)
	ui.add_child(head)
	head.scale = Vector2.ONE * 0.3
	create_tween().tween_property(head, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.music("victory" if win else "nap")
	if win:
		var stars := int(r.get("stars", 1))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 40)
		row.position = Vector2(CX - 330, 250)
		ui.add_child(row)
		for i in 3:
			var s := TextureRect.new()
			s.texture = _icon("star" if i < stars else "starEmpty")
			s.custom_minimum_size = Vector2(180, 180)
			s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			s.pivot_offset = Vector2(90, 90)
			s.scale = Vector2.ZERO
			row.add_child(s)
			var tw := create_tween()
			tw.tween_interval(0.5 + i * 0.38)
			tw.tween_callback(func(): if i < stars: Sound.sfx("star", i))
			tw.tween_property(s, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_forge_bar(ui, 452.0)
		_whats_next(ui, 530.0, 2.6)
		var run = r.get("run")
		if run is Dictionary and r.get("from", "") == "tournament":
			var msg := "TOURNAMENT WON!" if run.get("done", false) else "Fight %d of %d done!" % [int(run.step), run.path.size()]
			var tl := Glass.label(msg, 46, Glass.GOLD if run.get("done", false) else Color.WHITE, 12)
			tl.position = Vector2(CX - 560, 640)
			tl.size = Vector2(1120, 70)
			ui.add_child(tl)
	else:
		var sub := Glass.label("TRY AGAIN?", 70, Color.WHITE, 16)
		sub.position = Vector2(CX - 560, 240)
		sub.size = Vector2(1120, 100)
		ui.add_child(sub)
		_forge_bar(ui, 360.0)
		_whats_next(ui, 438.0, 1.2)
	_toy_result(ui, win)
	var home := Glass.pill("HOME", Color("#6A6F86"), Vector2(300, 120), 52)
	home.position = Vector2(CX - 340, 1080 - 170)
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("modes" if r.get("from", "menu") in ["tournament", "arcade"] else "title"))
	ui.add_child(home)
	var next := Glass.pill("NEXT" if win else "RETRY", Color("#2E9E44"), Vector2(300, 120), 52)
	next.position = Vector2(CX + 40, 1080 - 170)
	next.pressed.connect(_next.bind(win))
	ui.add_child(next)
	next.grab_focus.call_deferred()

func _next(win: bool) -> void:
	Sound.sfx("select")
	var from: String = r.get("from", "menu")
	if win and from == "tournament":
		Game.goto("ladder")
		return
	if win and from == "arcade":
		Game.goto("arcade", {"hero": r.get("hero", "rex")})
		return
	var o: Dictionary = Game.battle_opts.duplicate()
	o.erase("guided")
	if from != "tournament" and from != "arcade":
		o["from"] = "menu"
	if win:
		o.erase("foe")   # a new foe
		Game.start_battle(o)
	else:
		o["retry"] = true
		Game.start_battle(o)

## The toy's Forge-Up track (board_core/progress.gd: wins with this toy in every mode):
## its stage, a bar of wins toward the next Forge-Up, and the player's Forge Level (the
## player's level, folded into the track). Reaching the next stage shouts FORGE-UP! and
## the toy hops in its new look. Nothing when the fight brought no Forge-Up news.
func _forge_bar(ui: CanvasLayer, y: float) -> void:
	var f = r.get("forge")
	if not (f is Dictionary):
		return
	var tier := int(f.tier_to)
	var wins := int(f.wins)
	var won: bool = r.get("result", "") == "win"
	var evolved := bool(f.get("evolved", false))
	var badge := Panel.new()
	badge.add_theme_stylebox_override("panel", Glass.panel(Color(0.08, 0.06, 0.13, 0.9), 22, STAGE_COLS[tier]))
	badge.position = Vector2(CX - 400, y)
	badge.size = Vector2(180, 64)
	ui.add_child(badge)
	var nm := Glass.label(_stage_name(int(f.tier_from) if evolved else tier), 32, STAGE_COLS[int(f.tier_from) if evolved else tier], 8)
	nm.size = badge.size
	badge.add_child(nm)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", Glass.panel(Color(0.08, 0.06, 0.13, 0.9), 22))
	frame.position = Vector2(CX - 200, y)
	frame.size = Vector2(600, 64)
	ui.add_child(frame)
	var from := 0.0 if evolved else _stage_frac(wins - (1 if won else 0))
	var fill := ColorRect.new()
	fill.color = Color("#5FE3FF")
	fill.position = Vector2(CX - 188, y + 12)
	fill.size = Vector2(576 * from, 40)
	ui.add_child(fill)
	var lvl := Glass.label("FORGE LEVEL %d" % int(f.get("level", 1)), 30, Color.WHITE, 10)
	lvl.position = frame.position
	lvl.size = frame.size
	ui.add_child(lvl)
	var tw := create_tween()
	tw.tween_interval(1.7)
	tw.tween_property(fill, "size:x", 576.0 * _stage_frac(wins), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not evolved:
		return
	var shout := Glass.label("FORGE-UP!", 76, Glass.GOLD, 16)
	shout.position = Vector2(CX - 560, y - 30)
	shout.size = Vector2(1120, 124)
	shout.pivot_offset = shout.size * 0.5
	shout.modulate.a = 0.0
	ui.add_child(shout)
	tw.tween_callback(func():
		nm.text = _stage_name(tier)
		nm.add_theme_color_override("font_color", STAGE_COLS[tier])
		stage.set_look(_kitted(String(r.get("hero", "rex"))))
		stage.hop()
		Sound.sfx("perfect")
		if not Sound.say("Forge-Up!"):
			Sound.say("Evolved!"))
	tw.tween_property(shout, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(shout, "scale", Vector2.ONE * 1.15, 0.3).from(Vector2.ONE * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.2)
	tw.tween_property(shout, "modulate:a", 0.0, 0.3)

static func _stage_name(tier: int) -> String:
	return String(Progress.EVOLUTIONS[tier].title).get_slice(" ", 0).to_upper()

## How far a toy with `wins` is through its stage, 0..1 (full once fully forged).
static func _stage_frac(wins: int) -> float:
	var stages: Array = Progress.EVOLUTIONS
	var t := Progress.tier_for_wins(wins)
	if t >= stages.size() - 1:
		return 1.0
	var lo := int(stages[t].wins)
	return float(wins - lo) / float(int(stages[t + 1].wins) - lo)

## What's next for the kid, one short line each. This is the one place they come from:
## the next Forge-Up first, then the story's next rescue (a board fight never comes here;
## the board's own Home! cards say who's next).
func _next_lines() -> Array:
	var out: Array = []
	var f = r.get("forge")
	if f is Dictionary and String(f.get("line", "")) != "":
		out.append(String(f.line))
	var rescue := _rescue_line()
	if rescue != "" and r.get("from", "") != "board":
		out.append(rescue)
	return out

## TFStory.next_rescue_line(Save.data) ("Next, rescue Young Arthur at the Castle!"), or ""
## when nothing is left or the story doesn't have the call yet. Looked up by name, so
## this file parses with or without it.
static func _rescue_line() -> String:
	var story: Script = TFStory
	for m in story.get_script_method_list():
		if m.name == "next_rescue_line":
			return String(story.call("next_rescue_line", Save.data))
	return ""

## Shows _next_lines from `y` down and speaks them one after another from `at` seconds
## (a Forge-Up's shout gets its moment first).
func _whats_next(ui: CanvasLayer, y: float, at: float) -> void:
	var lines := _next_lines()
	if lines.is_empty():
		return
	var f = r.get("forge")
	if f is Dictionary and bool(f.get("evolved", false)):
		at += 1.6
	var tw := create_tween()
	for i in lines.size():
		var l := Glass.label(String(lines[i]), 40, Color("#FFE7A0"), 10)
		l.position = Vector2(CX - 560, y + i * 52)
		l.size = Vector2(1120, 52)
		ui.add_child(l)
		tw.tween_interval(at if i == 0 else 2.6)
		tw.tween_callback(Sound.say.bind(String(lines[i])))

## The toy in its armor and look. `forge_stage` >= 0 shows that Forge-Up stage instead
## of the one it has now (its look from before this fight's Forge-Up).
func _kitted(id: String, forge_stage := -1) -> Dictionary:
	var toys = Save.data.get("toys", {})
	var rec: Dictionary = toys[id] if toys is Dictionary and toys.get(id) is Dictionary else {}
	if forge_stage >= 0:
		rec = rec.duplicate()
		rec["forge"] = forge_stage
	return TFGear.kit_chars(Data.characters, id, TFGear.normalize_kit(rec.get("kit"), rec), rec).get(id, {})

## The toy's own level (armor and move styles; its look comes from Forge-Up): LEVEL UP!
## and what it just opened (src/ui/gear-ui.js toyResult). Nothing when it gained no XP.
func _toy_result(ui: CanvasLayer, win: bool) -> void:
	var toy = r.get("toy")
	if not (toy is Dictionary):
		return
	var from: Dictionary = toy.get("from", {})
	var to: Dictionary = toy.get("to", {})
	var gained := int(to.get("xp", 0)) - int(from.get("xp", 0))
	if gained <= 0:
		return
	var aw: Dictionary = TFGear.award_toy_xp({"t": {"xp": int(from.get("xp", 0)), "level": int(from.get("level", 1))}}, "t", gained)
	var up: bool = int(aw.to) > int(aw.from)
	var y := 712.0 if win else 560.0
	var p: Dictionary = TFGear.toy_progress(int(to.get("xp", 0)))
	var pct: float = float(p.get("into", 0)) / max(1.0, float(p.get("needed", 0))) if int(p.get("needed", 0)) > 0 else 1.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(CX - 440, y)   # a step right of the column so a long name clears the toy's plinth
	row.size = Vector2(1000, 90)
	ui.add_child(row)
	row.add_child(Glass.label(String(toy.get("name", "")).to_upper(), 40, Color.WHITE, 10))
	var coin := Panel.new()
	coin.add_theme_stylebox_override("panel", Glass.panel(Color("#2E7FD0"), 36, Glass.INK))
	coin.custom_minimum_size = Vector2(72, 72)
	var n := Glass.label(str(int(aw.to)), 36, Color.WHITE, 8)
	n.size = Vector2(72, 72)
	coin.add_child(n)
	row.add_child(coin)
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", Glass.panel(Color(0.08, 0.06, 0.13, 0.9), 14))
	bar.custom_minimum_size = Vector2(220, 30)
	var fill := ColorRect.new()
	fill.color = Color("#8CF29B")
	fill.position = Vector2(6, 6)
	fill.size = Vector2(208 * clampf(pct, 0.0, 1.0), 18)
	bar.add_child(fill)
	row.add_child(bar)
	if up:
		var shout := Glass.label("LEVEL UP!", 40, Color("#8CF29B"), 10)
		row.add_child(shout)
		shout.pivot_offset = Vector2(shout.size.x * 0.5, 30)
		shout.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(2.4)
		tw.tween_property(shout, "modulate:a", 1.0, 0.2)
	var news := []
	for x in aw.unlocked.slice(0, 3):
		news.append(String(x.name).to_upper() + (" ARMOR" if x.kind == "armor" else ""))
	if not news.is_empty():
		var nl := Glass.label("NEW: " + ", ".join(news), 32, Glass.GOLD, 8)
		nl.position = Vector2(CX - 560, y + 92)
		nl.size = Vector2(1120, 50)
		ui.add_child(nl)

static func _icon(name: String) -> Texture2D:
	var p := "res://ui/icons/%s.svg" % name
	return load(p) if ResourceLoader.exists(p) else PlaceholderTexture2D.new()
