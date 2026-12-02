## Style A, "Storybook Cinema" (Matt's pick for all ten cutscenes, Dec 1 2026): the parts of the
## look the arrival films (arrival_set.gd) take from the Prologue (style_a.gd), so they read as
## one film: the moonlit grade, the letterboxed frame with its vignette and hand-held breath, the
## cinema subtitles, and the chapter title card. The values mirror style_a.gd's (left untouched,
## so the opening's own upgrade merges cleanly): if the opening's grade or subtitles change,
## change them here too.
extends RefCounted

## Moonlight instead of lamp-light: a cool key, a deep blue room, warm light only where a story
## light is (the Forge Star, Pip). Works on any ArenaKit arena (sun, fill, env).
static func moonlight(arena) -> void:
	var env: Environment = arena.env
	arena.sun.light_color = Color(0.55, 0.65, 1.0)
	arena.sun.light_energy = 0.75
	if arena.fill:
		arena.fill.light_energy = 0.35
		arena.fill.light_color = Color(0.4, 0.45, 0.9)
	env.ambient_light_color = Color(0.32, 0.34, 0.6)
	env.ambient_light_energy = 0.45
	env.tonemap_exposure = 0.95
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.08
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 0.95

## The frame: 2.35 letterbox, a soft violet vignette, a slow hand-held breath on the camera.
static func frame(p) -> void:
	p.vignette(0.62)
	p.letterbox = 1.0
	p.handheld = 0.035
	p.sub_style = "cinema"

## Cinema subtitles: white, centred in the lower bar, the speaker's name small above.
static func make_sub(root: Control, nm: String, text: String, who: String) -> void:
	# a column pinned to the bottom margin that grows UPWARD, so a long line (3 lines at the
	# game's 1280x720 canvas) never runs off the screen and the name always sits just above it
	var col := VBoxContainer.new()
	col.anchor_left = 0.12; col.anchor_right = 0.88; col.anchor_top = 1.0; col.anchor_bottom = 1.0
	col.offset_top = -14; col.offset_bottom = -14
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", -4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The lower bar is 12.5% of the 1080-tall canvas (about 135). One line and its name fit; a
	# line that wrapped to two pushed the name up into the picture. So a line too long for one
	# row at full size is set a little smaller (40): most then fit on one row, and one that
	# still needs two also gets a smaller name and tighter rows, so the whole block,
	# name included, stays inside the bar. Short lines keep the full size and spacing.
	var txt_size := 46
	var nm_size := 28
	var w: float = (root.size.x if root.size.x > 0.0 else 1920.0) * 0.76
	if _rows(text, w, 46) >= 2:
		txt_size = 40
		if _rows(text, w, 40) >= 2:
			nm_size = 22
			col.add_theme_constant_override("separation", -12)
	if nm != "":
		var n := Glass.label(nm, nm_size, Color("#D6B4FF") if who in ["hunter", "nightwing"] else Glass.GOLD, 8)
		n.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(n)
	var l := Glass.label(text, txt_size, Color(1, 1, 1, 0.96), 10)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if nm_size == 22:
		l.add_theme_constant_override("line_spacing", -10)
	col.add_child(l)
	root.add_child(col)

## rows a subtitle takes at this size and width (same font and word wrap as the label)
static func _rows(text: String, w: float, size: int) -> int:
	var f: Font = Glass.font(true)
	var h := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, w, size, -1,
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
	return maxi(1, roundi(h / f.get_height(size)))

## A chapter title over a music-only establishing shot: "CHAPTER 1" small in gold, the chapter's
## name big below it with a deep violet drop, both easing in, holding, and fading out. The
## words come from the story's own card (data/story.json kicker and title). Drawn on the
## player's title layer (1080-tall canvas, Prologue.fit_2d). Returns the holder.
static func chapter_title(p, kicker: String, title: String, hold := 2.6) -> Control:
	var root: Control = p.title_root()
	for c in root.get_children():
		c.queue_free()
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.modulate.a = 0.0
	root.add_child(holder)
	var col := VBoxContainer.new()
	col.anchor_left = 0.0; col.anchor_right = 1.0; col.anchor_top = 0.24; col.anchor_bottom = 0.24
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(col)
	var k := Glass.label(kicker.to_upper(), 46, Glass.GOLD, 10)
	k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(k)
	var stack := Control.new()
	stack.custom_minimum_size = Vector2(0, 150)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stack)
	var drop := Glass.label(title, 112, Color("#3A1670"), 30)
	drop.set_anchors_preset(Control.PRESET_FULL_RECT)
	drop.offset_top = 10; drop.offset_bottom = 10
	stack.add_child(drop)
	var t := Glass.label(title, 112, Color("#FFF4DA"), 26)
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.add_child(t)
	var tw: Tween = holder.create_tween()
	tw.tween_property(holder, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_property(holder, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(holder.queue_free)
	return holder
