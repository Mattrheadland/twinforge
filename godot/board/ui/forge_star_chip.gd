## The Forge Star meter on the board HUD (board_core/forge_meter.gd keeps the value): a glass
## chip under the star counter with a big drawn Forge Star that fills from the bottom and
## glows as it brightens, its name, and a bar in chunks: one per world (faint lines between
## them), then the Hunter's piece as a little star notch at the end. Dim grey-gold when dark,
## warm deep gold with a soft glow when whole.
##
## Moments (calm motion, Settings reducedMotion, skips every flight and bounce: the star
## just brightens with a soft pulse):
##   collect   a found Star Shard: one spark from the burst over the toy flies to the star.
##   release   a world's boss popped: it lets go of that world's leftover shards, a few
##             sparks that burst out of where it stood and fly in one after another, each
##             filling a step with a chime (about 1.5 s in all).
##   reaching 1.0 (the Mountaintop catch) lights the notch with its own bright moment.
##
## Cheap on the phone: one panel, one label and two drawn controls that redraw only while
## the value or a pulse is changing; sparks are small drawn controls that free themselves.
class_name ForgeStarChip
extends PanelContainer

const DARK := Color("#8C8270")      # grey-gold of an unlit star
const LIT := Color("#FFD23A")       # UIStyle.GOLD, a part-lit star
const DEEP := Color("#F5A300")      # warm deep gold of a whole star
const HEART := Color("#FFD84A")     # the gold heart of a whole star

const BAR_END := 0.90               # the bar holds the worlds' shares; the notch the rest

var icon: ForgeStarIcon
var bar: ForgeBar
var shown := 0.0          # the value drawn now (tweens toward the real one)
var _tw: Tween

func _init() -> void:
	add_theme_stylebox_override("panel", UIStyle.glass(Color("#1B2440"), 0.38))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	icon = ForgeStarIcon.new()
	icon.custom_minimum_size = Vector2(128, 128)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var name_l := UIStyle.label("Forge Star", 46, Color("#FFE58A"))
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_l)
	bar = ForgeBar.new()
	bar.custom_minimum_size = Vector2(350, 66)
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
		await _fly(from, 0.55)
	if chime.is_valid():
		chime.call()
	await brighten(to)

## A boss popped and let go of its world's leftover shards: one spark per missing step bursts
## out of `from` and flies in, each lighting its step (`steps`: the value after each one, the
## last is the world's full share) with `chime` (called with the spark's number, from 0).
## About 1.5 s for three; calm motion fills in one soft pulse.
func release(from: Vector2, steps: Array, chime: Callable = Callable()) -> void:
	if steps.is_empty():
		return
	if calm() or not is_inside_tree():
		if chime.is_valid():
			chime.call(0)
		await brighten(float(steps[-1]))
		return
	var left := [steps.size()]
	for i in steps.size():
		var to: float = steps[i]
		var k := i
		var go := func() -> void:
			await get_tree().create_timer(0.16 * k).timeout
			await _fly(from, 0.6, k)
			if chime.is_valid():
				chime.call(k)
			_pop_to(to)
			left[0] -= 1
		go.call()
	while left[0] > 0:
		await get_tree().process_frame
	if _tw and _tw.is_running():
		await _tw.finished

## A quick step up with a small pulse (one spark of a release landing).
func _pop_to(to: float) -> void:
	if _tw:
		_tw.kill()
	icon.pivot_offset = icon.size * 0.5
	_tw = create_tween().set_parallel(true)
	_tw.tween_method(_draw_value, shown, clampf(to, 0.0, 1.0), 0.18)
	_tw.tween_method(func(p: float): icon.pulse = p; icon.queue_redraw(), 0.8, 0.0, 0.4)
	_tw.tween_property(icon, "scale", Vector2(1.12, 1.12), 0.08)
	_tw.chain().tween_property(icon, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Brighten (or fill) to `to` with a pulse: the star swells a little and flashes warm. When it
## reaches 1.0 the Hunter's notch lights with its own flash.
func brighten(to: float) -> void:
	if _tw:
		_tw.kill()
	var still := calm()
	var whole := to >= 0.999 and shown < 0.999
	icon.pivot_offset = icon.size * 0.5
	_tw = create_tween().set_parallel(true)
	_tw.tween_method(_draw_value, shown, clampf(to, 0.0, 1.0), 0.5).set_trans(Tween.TRANS_SINE)
	_tw.tween_method(func(p: float): icon.pulse = p; icon.queue_redraw(), 1.0, 0.0, 0.9 if not still else 0.6)
	if not still:
		_tw.tween_property(icon, "scale", Vector2(1.25, 1.25), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tw.chain().tween_property(icon, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _tw.finished
	if whole:
		await _notch_moment(still)

## The Hunter's notch lights: it flashes white-gold, rings out and pops (calm: a soft glow).
func _notch_moment(still: bool) -> void:
	var tw := create_tween()
	tw.tween_method(func(p: float): bar.notch_pulse = p; bar.queue_redraw(), 1.0, 0.0, 1.2 if not still else 0.6)
	await tw.finished

## A spark's flight on a gentle arc. `k` > 0 spreads the sparks of a release: each bursts out
## a little to one side first.
func _fly(from: Vector2, dur: float, k := -1) -> void:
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
	if k >= 0:
		var side: float = [-1.0, 1.0, 0.0, -0.6, 0.6][k % 5]
		mid = a + Vector2(side * 260.0, -180.0 - 50.0 * (k % 3))
	var move := func(t: float) -> void:
		var u := 1.0 - t
		sp.position = u * u * a + 2.0 * u * t * mid + t * t * to - sp.size * 0.5
		sp.scale = Vector2.ONE * lerpf(1.25, 0.7, t)
		sp.pivot_offset = sp.size * 0.5
		sp.rotation = t * TAU * 0.75
	move.call(0.0)
	var tw := sp.create_tween()
	tw.tween_method(move, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	sp.queue_free()

# ------------------------------------------------------------------ drawn parts

static func star_pts(c: Vector2, r: float, inner := 0.47) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + TAU * i / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * inner))
	return pts

## The Forge Star: a soft glow that grows with the value, a dim star, its lit part filled
## from the bottom up, an ink outline. Whole: deep gold with a gold heart and a glint.
class ForgeStarIcon extends Control:
	var value := 0.0
	var pulse := 0.0
	func _draw() -> void:
		var c := size * 0.5 + Vector2(0, 3)
		var r := minf(size.x, size.y) * 0.46
		var whole := value >= 0.999
		var glow := ForgeStarChip.DEEP if whole else ForgeStarChip.LIT
		# glow: barely there when dark, a warm halo when whole, a flash on a pulse
		var g := 0.15 + 0.85 * value
		for k in 5:
			var a := (0.025 + 0.06 * g) * (k + 1) / 5.0 + pulse * 0.07
			draw_circle(c, r * (1.5 - k * 0.13) * (0.8 + 0.25 * g + 0.15 * pulse), Color(glow.r, glow.g * 0.9, glow.b * 0.4, a))
		var pts := ForgeStarChip.star_pts(c, r)
		draw_colored_polygon(pts, ForgeStarChip.DARK.darkened(0.15))
		if value > 0.001:
			var col := ForgeStarChip.LIT.lerp(ForgeStarChip.DEEP, value * value).lerp(Color("#FFF0B0"), pulse * 0.3)
			if whole:
				draw_colored_polygon(pts, col)
			else:
				var top := c.y + r - 2.0 * r * value - 1.0
				var box := PackedVector2Array([Vector2(c.x - r - 2, top), Vector2(c.x + r + 2, top),
					Vector2(c.x + r + 2, c.y + r + 2), Vector2(c.x - r - 2, c.y + r + 2)])
				for poly in Geometry2D.intersect_polygons(pts, box):
					draw_colored_polygon(poly, col)
		if whole:
			draw_colored_polygon(ForgeStarChip.star_pts(c + Vector2(0, -1), r * 0.5), ForgeStarChip.HEART)
			var gp := c + Vector2(-r * 0.3, -r * 0.4)
			draw_line(gp - Vector2(r * 0.17, 0), gp + Vector2(r * 0.17, 0), Color(1, 1, 1, 0.95), 4.0)
			draw_line(gp - Vector2(0, r * 0.17), gp + Vector2(0, r * 0.17), Color(1, 1, 1, 0.95), 4.0)
		pts.append(pts[0])
		draw_polyline(pts, UIStyle.INK, 4.5, true)

## The bar: the five worlds' shares as one rounded track with faint lines between the
## chunks, then a gap and the Hunter's piece, a little star notch: dim until the Mountaintop.
class ForgeBar extends Control:
	var value := 0.0
	var notch_pulse := 0.0
	var _bg: StyleBoxFlat
	var _fill: StyleBoxFlat
	func _ready() -> void:
		_bg = StyleBoxFlat.new()
		_bg.bg_color = Color(0.05, 0.07, 0.18, 0.72)
		_bg.border_color = Color(1, 1, 1, 0.6)
		_bg.set_border_width_all(3)
		_bg.anti_aliasing = true
		_fill = StyleBoxFlat.new()
		_fill.anti_aliasing = true
	func _draw() -> void:
		var nd := size.y                       # the notch star's size
		var track := Rect2(Vector2(0, size.y * 0.29), Vector2(size.x - nd - 8, size.y * 0.42))
		_bg.set_corner_radius_all(int(track.size.y * 0.5))
		draw_style_box(_bg, track)
		var inner := track.grow(-4)
		var lit := clampf(value / ForgeStarChip.BAR_END, 0.0, 1.0)
		if lit > 0.001:
			_fill.set_corner_radius_all(int(inner.size.y * 0.5))
			_fill.bg_color = ForgeStarChip.LIT.lerp(ForgeStarChip.DEEP, lit * 0.8)
			draw_style_box(_fill, Rect2(inner.position, Vector2(maxf(inner.size.y, inner.size.x * lit), inner.size.y)))
		# faint lines where one world's chunk ends and the next begins
		for m in ForgeMeter.marks().slice(0, -1):
			var x := inner.position.x + inner.size.x * float(m) / ForgeStarChip.BAR_END
			draw_line(Vector2(x, inner.position.y + 1), Vector2(x, inner.end.y - 1), Color(1, 1, 1, 0.38), 2.0)
		# the Hunter's piece: a star notch at the end
		var c := Vector2(size.x - nd * 0.5, size.y * 0.5)
		var r := nd * 0.5 - 2
		var on := value >= 0.999
		if notch_pulse > 0.0:
			for k in 4:
				draw_circle(c, r * (1.0 + notch_pulse * (0.5 + k * 0.25)), Color(1.0, 0.85, 0.35, 0.16 * notch_pulse))
		var pts := ForgeStarChip.star_pts(c, r * (1.0 + 0.25 * notch_pulse), 0.5)
		var col := ForgeStarChip.DEEP.lerp(Color("#FFF4C8"), notch_pulse * 0.6) if on else Color(0.05, 0.07, 0.18, 0.72)
		draw_colored_polygon(pts, col)
		if on:
			draw_colored_polygon(ForgeStarChip.star_pts(c, r * 0.45, 0.5), ForgeStarChip.HEART)
		pts.append(pts[0])
		draw_polyline(pts, UIStyle.INK if on else Color(1, 1, 1, 0.65), 3.5, true)

## The little spark a shard sends to the meter: a gold sparkle with an ink edge (it crosses
## bright sky and water, so a pale one would vanish) and a white heart.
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
