## A small stand-in battle used only when no fight screen is plugged in (the board
## preview on its own). Three taps for a creature, five for a boss; always a fair win
## so the board's rewards and evolution can be tried end to end.
class_name StandInBattle
extends RefCounted

static func play(game: Node, req: Dictionary) -> Dictionary:
	var hud: BoardHUD = game.hud
	var root := hud.root
	var d := Overlay.dim(root, 0.5)
	var p := Overlay.centered_panel(root, Vector2(420, 260), UIStyle.RED, 0.45)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var foe: String = req.foe
	var nm := ("Giant " if req.giant else "") + Roster.display_name(foe)
	v.add_child(UIStyle.label(nm, 52, UIStyle.GOLD))
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(0, 220)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.pivot_offset = Vector2(420, 110)
	v.add_child(pic)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(600, 34)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	var hits := 5 if req.boss else 3
	bar.max_value = hits
	bar.value = hits
	var fill := StyleBoxFlat.new()
	fill.bg_color = UIStyle.RED
	fill.set_corner_radius_all(14)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.35)
	back.set_corner_radius_all(14)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	v.add_child(bar)
	var b := UIStyle.button("Attack!", UIStyle.ORANGE, Vector2(320, 120), 50)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	UIStyle.pop_in(p)
	game.say("Battle time!")
	var left := [hits]
	b.pressed.connect(func():
		left[0] -= 1
		bar.value = left[0]
		game.sfx("boom" if left[0] == 0 else "land", 0.9 + randf() * 0.3)
		pic.scale = Vector2(0.86, 1.1)
		var tw := pic.create_tween()
		tw.tween_property(pic, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	var tex := await Figures.portrait(game, foe)
	if is_instance_valid(pic):
		pic.texture = tex
	while left[0] > 0:
		await game.get_tree().process_frame
	b.disabled = true
	await game.get_tree().create_timer(0.4).timeout
	d.queue_free()
	p.queue_free()
	return {"won": true, "exchanges": hits}
