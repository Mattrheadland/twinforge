# VS splash: both toys' names slam in from the sides with a big VS between,
# 1.35 s, then a short fade into the fight (a crown on a giant foe).
extends Node

var opts := {}

func setup(args: Dictionary) -> void:
	opts = args

func _ready() -> void:
	var cl := CanvasLayer.new()
	Glass.center_layer(cl)
	add_child(cl)
	var bg := ColorRect.new()
	bg.color = Color(0.078, 0.067, 0.102)
	bg.position = Vector2(-1500, -1000)
	bg.size = Vector2(4920, 3080)  # covers any screen shape around the centred page
	cl.add_child(bg)
	var hero: String = opts.get("hero", "rex")
	var foe: String = opts.get("foe", "tree")
	var left := _side(hero, true)
	var right := _side(foe, false)
	cl.add_child(left)
	cl.add_child(right)
	var vs := Glass.label("VS", 220, Glass.GOLD, 40)
	vs.size = Vector2(400, 300)
	vs.position = Vector2(960 - 200, 540 - 150)
	vs.pivot_offset = vs.size * 0.5
	vs.scale = Vector2.ONE * 3.0
	vs.modulate.a = 0.0
	cl.add_child(vs)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(left, "position:x", 0.0, 0.32).from(-960.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(right, "position:x", 960.0, 0.32).from(1920.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(vs, "scale", Vector2.ONE, 0.25).set_delay(0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(vs, "modulate:a", 1.0, 0.15).set_delay(0.28)
	get_tree().create_timer(0.3).timeout.connect(func(): Sound.sfx("bigHit"))
	if opts.get("boss", false):
		var crown := Glass.label("GIANT!", 70, Color("#FFE36A"), 16)
		crown.position = Vector2(960, 250)
		crown.size = Vector2(960, 100)
		cl.add_child(crown)
	Sound.say("%s versus %s!" % [Data.char_def(hero).get("name", ""), Data.char_def(foe).get("name", "")])
	await get_tree().create_timer(1.35).timeout
	var fade := create_tween()
	fade.tween_property(bg, "color:a", 1.0, 0.0)
	fade.parallel().tween_property(left, "modulate:a", 0.0, 0.35)
	fade.parallel().tween_property(right, "modulate:a", 0.0, 0.35)
	fade.parallel().tween_property(vs, "modulate:a", 0.0, 0.35)
	await fade.finished
	Game.goto("battle", opts)

func _side(id: String, is_left: bool) -> Control:
	var c := Control.new()
	c.size = Vector2(960, 1080)
	var col := TFLook.color(id)
	var panel := ColorRect.new()
	panel.color = col.darkened(0.35)
	panel.size = c.size
	c.add_child(panel)
	var stripe := ColorRect.new()
	stripe.color = col
	stripe.size = Vector2(960, 26)
	stripe.position = Vector2(0, 700)
	c.add_child(stripe)
	var name := Glass.label(String(Data.char_def(id).get("name", id)).to_upper(), 92, Color.WHITE, 22)
	name.size = Vector2(900, 160)
	name.position = Vector2(30, 520)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(name)
	var who := Glass.label("YOU" if is_left else "FOE", 54, Glass.GOLD, 14)
	who.size = Vector2(900, 80)
	who.position = Vector2(30, 420)
	c.add_child(who)
	return c
