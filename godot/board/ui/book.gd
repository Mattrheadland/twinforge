## The collection book (review item 7) and the toy picker.
## Book: every creature and boss on the board. Unseen = dark silhouette and "?",
## met = full colour, beaten = colour plus a gold check.
class_name Book
extends RefCounted

static func open(host: Node, root: Control) -> void:
	var d := Overlay.dim(root)
	var p := Overlay.centered_panel(root, Vector2(600, 330), Color("#3E7FE0"), 0.5)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var st: Dictionary = Progress.state
	var ids := Roster.all_book_ids()
	var beaten := 0
	for id in ids:
		if int(st.book.get(id, 0)) >= 2:
			beaten += 1
	v.add_child(UIStyle.label("My Collection Book   %d / %d" % [beaten, ids.size()], 46, UIStyle.GOLD))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1150, 470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	var cards: Array = []
	for id in ids:
		var s := int(st.book.get(id, 0))
		var card := _card(id, s)
		grid.add_child(card)
		cards.append([card, id, s])
	var done := [false]
	var b := UIStyle.button("Close", UIStyle.BLUE, Vector2(240, 96), 42)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): done[0] = true)
	v.add_child(b)
	UIStyle.pop_in(p)
	# portraits render one by one so the book opens at once
	for c in cards:
		if done[0]:
			break
		var tex := await Figures.portrait(host, c[1])
		var card: Control = c[0]
		if is_instance_valid(card):
			var tr := card.find_child("Pic", true, false) as TextureRect
			tr.texture = tex
	await Overlay.wait_flag(host, done)
	d.queue_free()
	p.queue_free()

static func _card(id: String, s: int) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIStyle.glass(Color.WHITE if s > 0 else Color(0.2, 0.22, 0.35), 0.28, 20, 2))
	card.custom_minimum_size = Vector2(176, 210)
	var v := VBoxContainer.new()
	card.add_child(v)
	var tr := TextureRect.new()
	tr.name = "Pic"
	tr.custom_minimum_size = Vector2(150, 150)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if s == 0:
		tr.modulate = Color(0.06, 0.07, 0.15, 0.9) # silhouette
	v.add_child(tr)
	v.add_child(UIStyle.label(Roster.display_name(id) if s > 0 else "?", 22))
	if s >= 2:
		var chk := BoardHUD.CheckIcon.new() # drawn: the game font has no check mark symbol
		chk.custom_minimum_size = Vector2(46, 46)
		chk.size_flags_horizontal = Control.SIZE_SHRINK_END # top-right corner of the card
		chk.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		chk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(chk)
	return card

## Pick a toy to play the board with. Returns the id, or "" to keep the current one.
static func pick_hero(host: Node, root: Control, current: String) -> String:
	var d := Overlay.dim(root)
	var p := Overlay.centered_panel(root, Vector2(600, 320), Color("#8E54D8"), 0.5)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UIStyle.label("Pick your toy!", 54, UIStyle.GOLD))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	var pick := [""]
	var done := [false]
	var pics: Array = []
	var sv := host.get_node_or_null("/root/Save")
	for id in Roster.HEROES.keys():
		var open: bool = sv == null or not sv.data is Dictionary or TFStory.can_play(sv.data, id)
		var tier := Progress.shown_tier(Progress.state, id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(270, 200)
		b.focus_mode = Control.FOCUS_NONE
		var tint := UIStyle.GOLD if id == current else (Roster.HEROES[id].get("color", UIStyle.BLUE) as Color)
		if not open:
			tint = Color("#5A3A99")   # still caught: the Gloom Zoo's purple
		b.add_theme_stylebox_override("normal", UIStyle.glass(tint, 0.45, 22, 3))
		b.add_theme_stylebox_override("hover", UIStyle.glass(tint.lightened(0.15), 0.55, 22, 3))
		b.add_theme_stylebox_override("pressed", UIStyle.glass(tint.darkened(0.2), 0.7, 22, 3))
		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.add_child(vb)
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(0, 140)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(tr)
		var rank: String = ["", " · Spark", " · Gold", " · Crown"][tier]
		var lb := UIStyle.label(Roster.display_name(id) + rank if open else "???", 24)
		if not open:
			tr.modulate = Color(0.13, 0.06, 0.24)   # a silhouette, like its cage in the Gloom Zoo
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(lb)
		var hid: String = id
		if open:
			b.pressed.connect(func():
				pick[0] = hid
				done[0] = true)
		else:
			b.pivot_offset = b.custom_minimum_size * 0.5
			b.pressed.connect(func():
				if host.has_method("say"):
					host.call("say", TFStory.line("locked"), 3.0)
				var tw := b.create_tween()
				tw.tween_property(b, "rotation", 0.06, 0.05)
				tw.tween_property(b, "rotation", -0.06, 0.08)
				tw.tween_property(b, "rotation", 0.0, 0.05))
		grid.add_child(b)
		pics.append([tr, id])
	var back := UIStyle.button("Back", UIStyle.BLUE, Vector2(240, 90), 40)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): done[0] = true)
	v.add_child(back)
	UIStyle.pop_in(p)
	for pr in pics:
		if done[0]:
			break
		var tex := await Figures.portrait(host, pr[1])
		if is_instance_valid(pr[0]):
			(pr[0] as TextureRect).texture = tex
	await Overlay.wait_flag(host, done)
	d.queue_free()
	p.queue_free()
	return pick[0]
