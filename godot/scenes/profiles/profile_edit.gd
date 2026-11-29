# Grown-up player editor: name, picture (the toy turns on the plinth; arrows pick
# another), learning pathway, Save / Cancel, and Delete, which needs the name typed
# because it can't be undone. Matches src/ui/profiles-ui.js showProfileEditor.
extends Node

const PATHWAY_NAMES := {"early": "Early (3-5)", "growing": "Growing (5-7)", "older": "Older (8-10)"}

var slot := 0
var is_new := true
var avatar := ""
var pathway := "early"
var name_edit: LineEdit
var stage: ToyStage
var path_btns := {}
var back_to := "profiles"

func setup(args: Dictionary) -> void:
	slot = int(args.get("slot", 0))
	back_to = String(args.get("back", "profiles"))

func _ready() -> void:
	var p = Save.profile(slot)
	is_new = p == null
	var ids: Array = Data.playable_ids()
	avatar = String(p.avatar) if p != null and String(p.avatar) != "" else (ids[slot % ids.size()] if ids.size() > 0 else "rex")
	pathway = String(p.pathway) if p != null else "early"
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	var bd := Backdrop.new()
	bd.glow_col = Color(0.2, 0.25, 0.5)
	back.add_child(bd)
	stage = ToyStage.mount(self)
	stage.cam.position = Vector3(-1.75, 1.55, 6.6)
	stage.cam.look_at(Vector3(-1.75, 1.0, 0), Vector3.UP)
	stage.show_toy(avatar)
	var ui := CanvasLayer.new()
	Glass.center_layer(ui)
	add_child(ui)
	var title := Glass.label("New player %d" % (slot + 1) if is_new else "Player %d: %s" % [slot + 1, p.name], 64, Glass.GOLD, 18)
	title.position = Vector2(0, 26)
	title.size = Vector2(1920, 100)
	ui.add_child(title)

	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", Glass.panel())
	panel.position = Vector2(80, 150)
	panel.size = Vector2(1000, 760)
	ui.add_child(panel)
	_lab(ui, "Name", Vector2(130, 180))
	_note(ui, "A first name or nickname is plenty. It stays on this device.", Vector2(130, 240))
	name_edit = LineEdit.new()
	name_edit.max_length = Save.NAME_MAX
	name_edit.text = String(p.name) if p != null else ""
	name_edit.placeholder_text = "Player %d" % (slot + 1)
	name_edit.position = Vector2(130, 300)
	name_edit.size = Vector2(900, 100)
	name_edit.add_theme_font_override("font", Glass.font(true))
	name_edit.add_theme_font_size_override("font_size", 54)
	name_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	ui.add_child(name_edit)
	_web_typing(name_edit, "Player name")

	_lab(ui, "Learning pathway", Vector2(130, 430))
	_note(ui, "Where questions start and how far they go. Math and reading still move with how they do. Changing it never erases progress.", Vector2(130, 490), 900)
	var x := 130.0
	for v in Save.PATHWAYS:
		var b := Glass.pill(PATHWAY_NAMES[v], Color("#4E5BD8"), Vector2(290, 90), 30)
		b.position = Vector2(x, 590)
		b.pressed.connect(_set_path.bind(v, true))
		ui.add_child(b)
		path_btns[v] = b
		x += 305
	_set_path(pathway, false)

	if not is_new and Save.profile_count() > 1:
		_delete_row(ui, p)

	# picture: arrows either side of the plinth on the right
	_lab(ui, "Picture", Vector2(1180, 170)).size = Vector2(660, 70)
	var l := _arrow("arrowL", Vector2(1190, 470))
	l.pressed.connect(_step_avatar.bind(-1))
	ui.add_child(l)
	var r := _arrow("arrowR", Vector2(1720, 470))
	r.pressed.connect(_step_avatar.bind(1))
	ui.add_child(r)

	var cancel := Glass.pill("CANCEL", Color("#6A6F86"), Vector2(300, 110), 44)
	cancel.position = Vector2(960 - 330, 1080 - 145)
	cancel.pressed.connect(func(): Sound.sfx("tap"); Game.goto(back_to))
	ui.add_child(cancel)
	var save := Glass.pill("ADD PLAYER" if is_new else "SAVE", Color("#2E9E44"), Vector2(340, 110), 44)
	save.position = Vector2(960 + 30, 1080 - 145)
	save.pressed.connect(_save)
	ui.add_child(save)

func _lab(ui: CanvasLayer, t: String, at: Vector2) -> Label:
	var l := Glass.label(t, 44, Color.WHITE, 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.position = at
	l.size = Vector2(900, 60)
	ui.add_child(l)
	return l

func _note(ui: CanvasLayer, t: String, at: Vector2, w := 900.0) -> void:
	var n := Glass.label(t, 26, Color(1, 1, 1, 0.7), 4, false)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.position = at
	n.size = Vector2(w, 90)
	ui.add_child(n)

func _arrow(icon: String, at: Vector2) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = load("res://ui/icons/%s.svg" % icon)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.size = Vector2(130, 130)
	b.position = at
	return b

func _set_path(v: String, speak: bool) -> void:
	pathway = v
	for k in path_btns:
		var b: Button = path_btns[k]
		for st in ["normal", "hover", "focus"]:
			var sb := b.get_theme_stylebox(st).duplicate() as StyleBoxFlat
			sb.bg_color = Glass.GOLD.darkened(0.1) if k == v else Color("#4E5BD8")
			b.add_theme_stylebox_override(st, sb)
	if speak:
		Sound.sfx("select")

func _step_avatar(d: int) -> void:
	var ids: Array = Data.playable_ids()
	if ids.is_empty():
		return
	var i := ids.find(avatar)
	avatar = ids[(i + d + ids.size()) % ids.size()]
	stage.show_toy(avatar)
	Sound.sfx("select")
	Sound.say(String(Data.char_def(avatar).get("name", "")))

func _save() -> void:
	Sound.sfx("ready")
	var opts := {"name": name_edit.text, "avatar": avatar, "pathway": pathway}
	if is_new:
		Save.create_profile(slot, opts)
		Game.goto("modes" if back_to == "profiles" else back_to)
	else:
		Save.update_profile(slot, opts)
		Game.goto(back_to)

func _delete_row(ui: CanvasLayer, p: Dictionary) -> void:
	var open := Glass.pill("DELETE PLAYER...", Color("#A11D2E"), Vector2(400, 80), 30)
	open.position = Vector2(130, 720)
	ui.add_child(open)
	var typed := LineEdit.new()
	typed.max_length = Save.NAME_MAX
	typed.placeholder_text = "Type %s" % p.name
	typed.position = Vector2(130, 720)
	typed.size = Vector2(480, 80)
	typed.add_theme_font_size_override("font_size", 40)
	typed.visible = false
	ui.add_child(typed)
	_web_typing(typed, "To delete this player, type their name: %s" % p.name)
	var go := Glass.pill("DELETE %s" % String(p.name).to_upper(), Color("#D7263D"), Vector2(400, 80), 26)
	go.position = Vector2(630, 720)
	go.disabled = true
	go.visible = false
	ui.add_child(go)
	var warn := Glass.label("Their stars, learning report, toys and runs are erased from this device. Other players are not touched.", 24, Color("#FFB3B3"), 4, false)
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn.position = Vector2(130, 810)
	warn.size = Vector2(900, 80)
	warn.visible = false
	ui.add_child(warn)
	open.pressed.connect(func():
		open.visible = false
		typed.visible = true
		go.visible = true
		warn.visible = true
		if typed.has_meta("ask"):
			(typed.get_meta("ask") as Callable).call_deferred()   # web: the phone's own text box
		else:
			typed.grab_focus())
	typed.text_changed.connect(func(t): go.disabled = t != String(p.name))
	go.pressed.connect(func():
		if Save.delete_profile(slot, typed.text):
			Sound.sfx("blockDrop")
			Game.goto(back_to))

# The web export can't raise the phone keyboard for a LineEdit, so on web a tap on
# the box asks with the browser's own text prompt instead (the phone keyboard comes up there).
# The tap lands on a clear button over the box, and the box itself never takes
# focus: asking from inside the box's focus signal made the box grab focus again
# as soon as the prompt closed, so the prompt came back over and over (and the
# name typed was lost when the page ran out of stack). Nov 29 QA.
func _web_typing(le: LineEdit, title: String) -> void:
	if not OS.has_feature("web"):
		return
	le.focus_mode = Control.FOCUS_NONE
	le.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hit := Button.new()
	hit.name = "TypeHere"
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.set_anchors_preset(Control.PRESET_FULL_RECT)
	le.add_child(hit)
	var asking := [false]
	var ask := func():
		if asking[0] or not is_instance_valid(le) or not le.is_visible_in_tree():
			return
		asking[0] = true
		var r = JavaScriptBridge.eval("prompt(%s, %s)" % [JSON.stringify(title), JSON.stringify(le.text)], true)
		if r != null and is_instance_valid(le):
			le.text = String(r).strip_edges().substr(0, le.max_length)
			le.text_changed.emit(le.text)
		asking[0] = false
	le.set_meta("ask", ask)
	# deferred: the prompt opens after the tap has finished, not in the middle of it
	hit.pressed.connect(func(): ask.call_deferred())
