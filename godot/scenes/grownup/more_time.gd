# More play time today, from the rest screen (behind the grown-up check): how
# long they've played, +15 or +30 minutes for today only, and the daily limit
# itself. Adding time goes straight back to play.
extends "res://scenes/settings/settings.gd"

func _ready() -> void:
	var ui := _frame("More play time today")
	var day := PlayTime.today()
	var play = Save.data.get("play")
	var limit := Game.daily_limit()
	var info := "Played today: %s." % PlayTime.fmt(PlayTime.day_secs(play, day))
	if limit > 0:
		info += " Today's limit: %s." % PlayTime.fmt(PlayTime.allowed_secs(play, day, limit))
	var l := Glass.label(info, 36, Color.WHITE, 6, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(1300, 70)
	box.add_child(l)
	var r := _row("Add for today")
	for m in PlayTime.EXTRA:
		var b := Glass.pill("+%d MIN" % m, Color("#2E9E44"), Vector2(260, 80), 32)
		b.pressed.connect(_add.bind(m))
		r.add_child(b)
	_daily_row()
	var done := Glass.pill("DONE", Color("#6A6F86"), Vector2(360, 120), 56)
	done.position = Vector2(960 - 180, 1080 - 150)
	done.pressed.connect(func(): Sound.sfx("select"); Game.goto("modes"))
	ui.add_child(done)

func _add(mins: int) -> void:
	var d := PlayTime.clean(Save.data.get("play"))
	PlayTime.add_extra(d, PlayTime.today(), mins)
	Save.data["play"] = d
	Save.write()
	Sound.sfx("select")
	Game.goto("modes")
