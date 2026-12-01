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
		crown.position = Vector2(960, 975)
		crown.size = Vector2(960, 100)
		cl.add_child(crown)
	Sound.say("%s versus %s!" % [Data.char_def(hero).get("name", ""), Data.char_def(foe).get("name", "")])
	# the fight's song and the two end jingles: download now, decode behind the
	# still card below (on a phone a song's first play otherwise stalls the walk-in)
	var tracks := [Sound.battle_track(String(opts.get("arena", "haunted-forest")), bool(opts.get("boss", false))), "victory", "nap"]
	Sound.prefetch_music(tracks)
	# once the names have landed and the card is still, build the fight behind
	# it (arena, effects, both toys) so the switch into the fight doesn't freeze
	var t0 := Time.get_ticks_msec()
	await get_tree().create_timer(0.6).timeout
	if OS.get_environment("TF_NOPREBUILD") == "":
		var B = load("res://scenes/battle/battle.gd")
		B.prebuild(get_tree(), opts)
	Sound.ready_music(tracks)
	if OS.get_environment("TF_NOPREBUILD") == "":
		var B = load("res://scenes/battle/battle.gd")
		await B.precompile(get_tree(), opts)
	var left_ms := 1350 - (Time.get_ticks_msec() - t0)
	if left_ms > 0:
		await get_tree().create_timer(left_ms / 1000.0).timeout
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
	# campaign story: on the board the foe is a Shadow Twin (core/story.gd), except Czernobog.
	# Off the board (practice fights) the foe gets no tag at all: "Spark Twin" was never
	# explained in the game, so it's gone (Matt left it to us, Dec 1)
	var board_foe := not is_left and String(opts.get("from", "")) == "board"
	var shadow := board_foe and TFStory.board_shadow(id, String(opts.get("hero", "")))
	if shadow:
		col = col.lerp(Color("#3A1C66"), 0.7)
	# the panel runs past the page edge so wide phones show no bars at the sides
	var panel := ColorRect.new()
	panel.color = col.darkened(0.35)
	panel.size = Vector2(960 + 1500, 3080)
	panel.position = Vector2(-1500 if is_left else 0, -1000)
	c.add_child(panel)
	var glow := ColorRect.new()   # a soft spotlight behind the toy
	glow.color = col.lightened(0.15)
	glow.color.a = 0.35
	glow.size = Vector2(760, 760)
	glow.position = Vector2(100, -10)
	glow.material = _spot_mat()
	c.add_child(glow)
	var tex := _portrait(id)
	if tex:
		# feet on one line above the name; a minion stands smaller than a full toy
		var h := 440.0 if Data.char_def(id).get("minion", false) else 600.0
		var sz := Vector2(h * tex.get_width() / float(tex.get_height()), h)
		if sz.x > 820.0:
			sz *= 820.0 / sz.x
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		pic.size = sz
		pic.position = Vector2(480.0 - sz.x * 0.5, 650.0 - sz.y)
		pic.flip_h = not is_left   # both toys face the middle
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if shadow:
			pic.modulate = Color(0.46, 0.32, 0.7)
		c.add_child(pic)
	var stripe := ColorRect.new()
	stripe.color = col
	stripe.size = Vector2(960 + 1500, 26)
	stripe.position = Vector2(-1500 if is_left else 0, 880)
	c.add_child(stripe)
	var name := Glass.label(String(Data.char_def(id).get("name", id)).to_upper(), 92, Color.WHITE, 22)
	name.size = Vector2(900, 230)
	name.position = Vector2(30, 640)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	c.add_child(name)
	var tag := "YOU" if is_left else ("SHADOW TWIN" if shadow else ("GLOOM LORD" if board_foe else ""))
	if tag != "":
		var who := Glass.label(tag, 54, Color("#D6B4FF") if shadow else Glass.GOLD, 14)
		who.size = Vector2(900, 80)
		who.position = Vector2(30, 912)
		c.add_child(who)
	return c

func _portrait(id: String) -> Texture2D:
	var path := "res://ui/vs/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null

static var _spot: ShaderMaterial
func _spot_mat() -> ShaderMaterial:
	if _spot == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() { float d = distance(UV, vec2(0.5)) * 2.0; COLOR.a *= smoothstep(1.0, 0.0, d); }"
		_spot = ShaderMaterial.new()
		_spot.shader = sh
	return _spot
