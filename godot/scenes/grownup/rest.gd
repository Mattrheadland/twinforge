# The day's play time (set by a grown-up) is used up: a calm "rest your toys"
# screen in the night-time bedroom, instead of a new fight. No countdown, no
# streak, nothing lost; HOME goes back to the title, and a grown-up can add time
# behind the grown-up check. Game.goto shows it for any fight screen until then.
extends Node

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Backdrop.new())
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var head := Glass.label("Great playing!", 110, Glass.GOLD, 26)
	head.position = Vector2(0, 50)
	head.size = Vector2(1920, 150)
	ui.add_child(head)
	var sub := Glass.label("Time to rest your toys.", 64, Color.WHITE, 16)
	sub.position = Vector2(0, 190)
	sub.size = Vector2(1920, 100)
	ui.add_child(sub)
	var tex := Tile.toy_tex_full(_toy())
	if tex != null:
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var h := 520.0
		var w: float = h * tex.get_width() / maxf(1.0, tex.get_height())
		r.size = Vector2(w, h)
		r.position = Vector2(960 - w * 0.5, 880 - h)
		r.pivot_offset = Vector2(w * 0.5, h)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(r)
		# slow, sleepy breathing
		var tw := r.create_tween().set_loops()
		tw.tween_property(r, "scale", Vector2(1.0, 1.03), 1.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(r, "scale", Vector2.ONE, 1.8).set_trans(Tween.TRANS_SINE)
		for i in 3:
			_zee(ui, Vector2(960 + w * 0.3 + i * 40, 880 - h - 10), 40 + i * 14, 1.1 * i)
	var home := Glass.pill("HOME", Color("#6A6F86"), Vector2(360, 120), 52)
	home.position = Vector2(960 - 180, 1080 - 160)
	home.pressed.connect(func(): Sound.sfx("tap"); Game.goto("title"))
	ui.add_child(home)
	home.grab_focus.call_deferred()
	var grown := Glass.pill("GROWN-UPS", Color("#3B5C8C"), Vector2(300, 90), 30)
	grown.position = Vector2(1920 - 340, 1080 - 140)
	grown.focus_mode = Control.FOCUS_NONE
	grown.pressed.connect(func(): Sound.sfx("tap"); Game.goto("more_time"))
	ui.add_child(grown)
	Sound.stop_music()
	Sound.say("Great playing! Time to rest your toys.")

# The toy from the last fight, else the last one picked, else the first toy.
func _toy() -> String:
	for id in [Game.last_result.get("hero"), Save.data.get("lastToy")]:
		if id is String and Data.char_def(id).size() > 0:
			return id
	var ids: Array = Data.playable_ids()
	return String(ids[0]) if ids.size() > 0 else "rex"

# A "z" that drifts up and fades, over and over.
func _zee(ui: CanvasLayer, at: Vector2, size: int, delay: float) -> void:
	var z := Glass.label("z", size, Color(1, 1, 1, 0.85), 8)
	z.size = Vector2(80, 80)
	z.position = at
	z.modulate.a = 0.0
	ui.add_child(z)
	var tw := z.create_tween().set_loops()
	tw.tween_interval(delay)
	tw.tween_property(z, "modulate:a", 1.0, 0.6)
	tw.parallel().tween_property(z, "position:y", at.y - 90, 2.4)
	tw.tween_property(z, "modulate:a", 0.0, 0.8)
	tw.tween_callback(func(): z.position.y = at.y)
	tw.tween_interval(maxf(0.0, 2.2 - delay))
