extends SceneTree
## Cinema subtitles stay inside the lower letterbox bar (12.5% of a 1080-tall canvas),
## speaker name included, for short, long and very long lines.
const LOOK := preload("res://cine/styles/style_a_look.gd")
var passed := 0
var failed := 0

func ok(c: bool, m: String) -> void:
	if c: passed += 1
	else:
		failed += 1
		print("FAIL: ", m)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var lines := [
		"Mine.",
		"So we need every Star Shard. Even the one the hunter took.",
		"She's past the Star Bridge. It only lights up when the Forge Star is whole.",
		"In the Gloom, nobody plays. Not ever. He wants every world just like it, dark and quiet, forever and ever.",
	]
	for wide in [1920.0, 2340.0]:
		for t in lines:
			var root := Control.new()
			root.size = Vector2(wide, 1080)
			get_root().add_child(root)
			LOOK.make_sub(root, "PIP", t, "pip")
			for i in 3:
				await process_frame
			var col: Control = root.get_child(0)
			var r := col.get_rect()
			var bar_top := 1080.0 - 1080.0 * 0.125
			ok(r.position.y >= bar_top - 0.5, "w %d '%s...' block top %.0f inside bar (top %.0f)" % [wide, t.substr(0, 24), r.position.y, bar_top])
			ok(r.end.y <= 1080.0, "w %d '%s...' block bottom %.0f on screen" % [wide, t.substr(0, 24), r.end.y])
			var lbl: Label = col.get_child(col.get_child_count() - 1)
			ok(lbl.text == t, "subtitle text is word for word")
			print("w %d rows-size %d top %.0f bottom %.0f  %s" % [wide, lbl.get_theme_font_size("font_size"), r.position.y, r.end.y, t.substr(0, 30)])
			root.queue_free()
	print("sub fit: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
