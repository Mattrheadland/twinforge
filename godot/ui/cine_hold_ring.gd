## The ring that fills beside SKIP while it's held (a held SKIP skips the whole cutscene or
## story card; a tap only moves on one line). Used by cine/cine_player.gd and ui/story_card.gd.
class_name CineHoldRing
extends Control

var fill := 0.0:
	set(v):
		fill = v
		queue_redraw()
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 8.0
	draw_circle(c, r + 6.0, Color(0, 0, 0, 0.35))
	draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 9.0, true)
	if fill > 0.0:
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * fill, 48, Color(1.0, 0.78, 0.25), 9.0, true)
	# a little double chevron (skip all)
	var w := r * 0.42
	for k in 2:
		var x0 := c.x - w + k * w * 0.9
		draw_colored_polygon(PackedVector2Array([Vector2(x0, c.y - w * 0.8), Vector2(x0 + w, c.y), Vector2(x0, c.y + w * 0.8)]), Color(1, 1, 1, 0.9))
