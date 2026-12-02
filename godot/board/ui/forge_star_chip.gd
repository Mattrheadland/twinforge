## The Forge Star meter on the board HUD (board_core/forge_meter.gd keeps the value): a
## small glass chip under the star counter with a drawn Forge Star that fills from the
## bottom and glows as it brightens, its name, and a slim bar. Dim grey-gold when dark,
## warm bright gold with a soft glow when whole.
##
## A found Star Shard flies in as a little spark from the burst over the toy, the star
## pulses brighter and a soft chime plays (collect). Calm motion (Settings, reducedMotion)
## skips the flight and the bounce: the star just brightens.
##
## Cheap on the phone: one panel, one label and two small drawn controls that redraw only
## while the value or a pulse is changing.
class_name ForgeStarChip
extends PanelContainer

const DARK := Color("#8C8270")      # grey-gold of an unlit star
const LIT := Color("#FFD23A")       # UIStyle.GOLD
const HOT := Color("#FFF1A8")       # the bright heart of a whole star

var icon: ForgeStarIcon
var bar: ForgeBar
var shown := 0.0          # the value drawn now (tweens toward the real one)
var _tw: Tween

func _init() -> void:
	add_theme_stylebox_override("panel", UIStyle.glass(Color("#1B2440"), 0.35))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	icon = ForgeStarIcon.new()
	icon.custom_minimum_size = Vector2(66, 66)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var name_l := UIStyle.label("Forge Star", 26, Color("#FFE9A0"))
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_l)
	bar = ForgeBar.new()
	bar.custom_minimum_size = Vector2(150, 16)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(bar)

## Calm motion (the game's Settings switch), when the game is running.
static func calm() -> bool:
	var ml := Engine.get_main_loop()
	var sv = (ml as SceneTree).root.get_node_or_null("Save") if ml is SceneTree else null
	return sv != null and sv.has_method("setting") and bool(sv.setting("reducedMotion", false))

## Show a value at once (board start, a toy switch).
func set_value(v: float) -> void:
	if _tw:
		_tw.kill()
	_draw_value(v)

func _draw_value(v: float) -> void:
	shown = clampf(v, 0.0, 1.0)
	icon.value = shown
	bar.value = shown
	icon.queue_redraw()
	bar.queue_redraw()

## A Star Shard found: a spark flies from `from` (a screen point, the burst over the toy) to
## the star, then the star brightens to `to` with a pulse and `chime` plays.
func collect(from: Vector2, to: float, chime: Callable = Callable()) -> void:
	if not calm() and is_inside_tree():
		await _fly(from)
	if chime.is_valid():
		chime.call()
	await brighten(to)

## Brighten (or fill) to `to` with a pulse: the star swells a little and flashes warm.
func brighten(to: float) -> void:
	if _tw:
		_tw.kill()
	var still := calm()
	icon.pivot_offset = icon.size * 0.5
	_tw = create_tween().set_parallel(true)
	_tw.tween_method(_draw_value, shown, clampf(to, 0.0, 1.0), 0.5).set_trans(Tween.TRANS_SINE)
	_tw.tween_method(func(p: float): icon.pulse = p; icon.queue_redraw(), 1.0, 0.0, 0.9 if not still else 0.6)
	if not still:
		_tw.tween_property(icon, "scale", Vector2(1.25, 1.25), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tw.chain().tween_property(icon, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _tw.finished

## The spark's flight: a small glowing sparkle on a gentle arc, about half a second.
func _fly(from: Vector2) -> void:
	var host := get_parent() as Control
	if host == null:
		return
	var sp := Spark.new()
	sp.size = Vector2(60, 60)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(sp)
	var to := icon.get_global_rect().get_center() - host.get_global_rect().position
	var a := from - host.get_global_rect().position
	var mid := a.lerp(to, 0.5) + Vector2(0, -minf(220.0, a.distance_to(to) * 0.35))
	var move := func(t: float) -> void:
		var u := 1.0 - t
		sp.position = u * u * a + 2.0 * u * t * mid + t * t * to - sp.size * 0.5
		sp.scale = Vector2.ONE * lerpf(1.25, 0.7, t)
		sp.pivot_offset = sp.size * 0.5
		sp.rotation = t * TAU * 0.75
	move.call(0.0)
	var tw := sp.create_tween()
	tw.tween_method(move, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	sp.queue_free()

# ------------------------------------------------------------------ drawn parts

## The Forge Star: a soft glow that grows with the value, a dim star, its lit part filled
## from the bottom up, an ink outline. Whole: a bright heart and a glint.
class ForgeStarIcon extends Control:
	var value := 0.0
	var pulse := 0.0
	func _star(c: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 10:
			var a := -PI / 2 + TAU * i / 10.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.47))
		return pts
	func _draw() -> void:
		var c := size * 0.5 + Vector2(0, 2)
		var r := minf(size.x, size.y) * 0.46
		var lit := ForgeStarChip.LIT
		# glow: barely there when dark, a warm halo when whole, a flash on a pulse
		var g := 0.15 + 0.85 * value
		for k in 5:
			var a := (0.025 + 0.055 * g) * (k + 1) / 5.0 + pulse * 0.07
			draw_circle(c, r * (1.55 - k * 0.14) * (0.8 + 0.25 * g + 0.15 * pulse), Color(lit.r, lit.g * 0.92, lit.b * 0.5, a))
		var pts := _star(c, r)
		draw_colored_polygon(pts, ForgeStarChip.DARK.darkened(0.15))
		if value > 0.001:
			var top := c.y + r - 2.0 * r * value - 1.0
			var box := PackedVector2Array([Vector2(c.x - r - 2, top), Vector2(c.x + r + 2, top),
				Vector2(c.x + r + 2, c.y + r + 2), Vector2(c.x - r - 2, c.y + r + 2)])
			var col := lit.lerp(ForgeStarChip.HOT, value * value * 0.6).lerp(Color.WHITE, pulse * 0.35)
			if value >= 0.999:
				draw_colored_polygon(pts, col)
			else:
				for poly in Geometry2D.intersect_polygons(pts, box):
					draw_colored_polygon(poly, col)
		if value >= 0.999:
			draw_colored_polygon(_star(c + Vector2(0, -1), r * 0.5), ForgeStarChip.HOT)
			var gp := c + Vector2(-r * 0.3, -r * 0.38)
			draw_line(gp - Vector2(r * 0.18, 0), gp + Vector2(r * 0.18, 0), Color(1, 1, 1, 0.9), 2.5)
			draw_line(gp - Vector2(0, r * 0.18), gp + Vector2(0, r * 0.18), Color(1, 1, 1, 0.9), 2.5)
		pts.append(pts[0])
		draw_polyline(pts, UIStyle.INK, 3.0, true)

## A slim bar under the name: one step per Star Shard, full when the star is whole.
class ForgeBar extends Control:
	var value := 0.0
	var _bg: StyleBoxFlat
	var _fill: StyleBoxFlat
	func _ready() -> void:
		_bg = StyleBoxFlat.new()
		_bg.set_corner_radius_all(int(custom_minimum_size.y * 0.5))
		_bg.bg_color = Color(0.05, 0.07, 0.18, 0.7)
		_bg.border_color = Color(1, 1, 1, 0.55)
		_bg.set_border_width_all(2)
		_bg.anti_aliasing = true
		_fill = StyleBoxFlat.new()
		_fill.set_corner_radius_all(int(custom_minimum_size.y * 0.5) - 2)
		_fill.anti_aliasing = true
	func _draw() -> void:
		draw_style_box(_bg, Rect2(Vector2.ZERO, size))
		if value > 0.001:
			var w := maxf(size.y - 4, (size.x - 4) * value)
			_fill.bg_color = ForgeStarChip.LIT.lerp(ForgeStarChip.HOT, value * 0.5)
			draw_style_box(_fill, Rect2(Vector2(2, 2), Vector2(w, size.y - 4)))

## The little spark a found shard sends to the meter: a gold sparkle with an ink edge (it
## crosses bright sky and water, so a pale one would vanish) and a white heart.
class Spark extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		for k in 4:
			draw_circle(c, r * (0.95 - k * 0.16), Color(1.0, 0.82, 0.3, 0.10 + k * 0.07))
		var pts := PackedVector2Array()
		for k in 8:
			var rad := r * (0.82 if k % 2 == 0 else 0.3)
			var a := -PI * 0.5 + k * PI / 4.0
			pts.append(c + Vector2(cos(a), sin(a)) * rad)
		draw_colored_polygon(pts, ForgeStarChip.LIT)
		pts.append(pts[0])
		draw_polyline(pts, UIStyle.INK, 2.5, true)
		draw_circle(c, r * 0.18, Color.WHITE)
