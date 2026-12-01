## The cutscene preview screen: Game.goto("cine", {"style": "a"}), or open the game with
## ?cine=a (b, c). Builds the style's set behind a cover, plays the prologue preview,
## then offers WATCH AGAIN, the other two styles and DONE. Nothing here is used by the
## rest of the game; it is a preview for picking a look.
extends Node

const STYLES := {
	"a": "res://cine/styles/style_a.gd",
	"b": "res://cine/styles/style_b.gd",
	"c": "res://cine/styles/style_c.gd",
}
const PLAYER := preload("res://cine/cine_player.gd")

var style_id := "a"
var player: Node3D
var _cover: CanvasLayer
var _end: CanvasLayer

func setup(args: Dictionary) -> void:
	style_id = str(args.get("style", "a")).to_lower()
	if not STYLES.has(style_id):
		style_id = "a"

func _ready() -> void:
	_cover = CanvasLayer.new()
	_cover.layer = 95
	add_child(_cover)
	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.add_child(bg)
	var l := Glass.label("", 44, Color(1, 1, 1, 0.5), 8)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.add_child(l)
	await get_tree().process_frame
	player = PLAYER.new()
	add_child(player)
	player.load_scene("prologue")
	var st = load(STYLES[style_id]).new()
	player.style = st
	await st.build(player)
	var list: Array = st.shots(player)
	# render helpers (not used in play): TF_CINE_FROM=n starts at shot n with the story
	# state that shot expects; TF_CINE_TO=m stops after shot m; TF_CINE_SCALE draws the
	# 3D at a lower resolution (the movie is scaled down to 720p anyway)
	var from := int(OS.get_environment("TF_CINE_FROM"))
	var to := int(OS.get_environment("TF_CINE_TO"))
	if OS.get_environment("TF_CINE_SCALE") != "":
		get_viewport().scaling_3d_scale = float(OS.get_environment("TF_CINE_SCALE"))
	if from > 1 or to > 0:
		var keep := []
		for s in list:
			var n := int(s.get("n", 0))
			if (from <= 1 or n >= from) and (to <= 0 or n <= to):
				keep.append(s)
		list = keep
		if from > 1 and st.has_method("jump_state"):
			st.jump_state(from)
		if not list.is_empty() and from > 1:
			list[0] = list[0].duplicate()
			list[0]["in"] = {"kind": "dip", "dur": 0.2, "open": 0.5}
	# let every shader and texture of the set draw once under the cover
	for i in 4:
		await get_tree().process_frame
	_cover.queue_free()
	player.finished.connect(_on_done)
	if OS.get_environment("TF_CINE_LOG") != "":
		print("cine start frame %d" % Engine.get_frames_drawn())
	player.play(list)

func _on_done(_skipped: bool) -> void:
	if OS.get_environment("TF_CINE_QUIT") != "":
		get_tree().quit()
		return
	_end = CanvasLayer.new()
	_end.layer = 60
	add_child(_end)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 34)
	box.anchor_left = 0.5; box.anchor_right = 0.5; box.anchor_top = 0.5; box.anchor_bottom = 0.5
	box.offset_left = -560; box.offset_right = 560; box.offset_top = -330; box.offset_bottom = 330
	_end.add_child(box)
	var names := {"a": "A  STORYBOOK CINEMA", "b": "B  PARTY POP", "c": "C  TOY-BOX DIORAMA"}
	var t := Glass.label("PREVIEW " + str(names[style_id]), 64, Glass.GOLD, 14)
	box.add_child(t)
	var again := Glass.pill("WATCH AGAIN", Color("#3CB25A"), Vector2(560, 120), 50)
	again.pressed.connect(func(): Sound.sfx("tap"); Game.goto("cine", {"style": style_id}))
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(again)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	for k in ["a", "b", "c"]:
		var b := Glass.pill(k.to_upper(), Color("#4F86E8") if k != style_id else Color("#8A5AE8"), Vector2(170, 110), 54)
		b.pressed.connect(func(): Sound.sfx("tap"); Game.goto("cine", {"style": k}))
		row.add_child(b)
	var done := Glass.pill("DONE", Color("#6A6F86"), Vector2(320, 104), 44)
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	done.pressed.connect(func(): Sound.sfx("tap"); Game.goto("title"))
	box.add_child(done)
	box.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(dim, "color:a", 0.7, 0.5)
	tw.parallel().tween_property(box, "modulate:a", 1.0, 0.5)
