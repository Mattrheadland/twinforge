# Quick grown-up setup, offered once per player after their first win (Game.goto
# sends it through the grown-up check on the way out of the result screen). Three
# choices from grown-up settings: age group, learning on or off, and a daily
# play time. DONE carries on to where the child was going.
extends "res://scenes/settings/settings.gd"

var then: Array = ["title", {}]

func setup(args: Dictionary) -> void:
	if args.get("then") is Array and (args.then as Array).size() == 2:
		then = args.then

func _ready() -> void:
	var ui := _frame("Quick grown-up setup")
	_choice("Learning level", "pathway", Save.PATHWAYS, PATHWAY_NAMES)
	_toggle("Learning questions", "learning", true, "Off: a fair battle with a cheer or timing tap instead of questions")
	_daily_row()
	var n := Glass.label("You can change these, and more, any time in grown-up settings: the gear on the title screen.",
		28, Color(1, 1, 1, 0.65), 4, false)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(1300, 0)
	box.add_child(n)
	var done := Glass.pill("DONE", Color("#2E9E44"), Vector2(360, 120), 56)
	done.position = Vector2(960 - 180, 1080 - 150)
	done.pressed.connect(func():
		Sound.sfx("select")
		Game.goto(String(then[0]), then[1] if then[1] is Dictionary else {}))
	ui.add_child(done)
