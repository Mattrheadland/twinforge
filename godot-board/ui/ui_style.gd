## The board's glassy UI look (matches the "glassy buttons" Matt approved in the fight).
## Frosted panels, bright rims, chunky rounded type. Every control here is built in code.
class_name UIStyle
extends RefCounted

const INK := Color("#1B2440")
const WHITE := Color("#FFFFFF")
const GOLD := Color("#FFD23A")
const RED := Color("#E8473A")
const BLUE := Color("#3E7FE0")
const GREEN := Color("#3DBA5A")
const PURPLE := Color("#8E54D8")
const ORANGE := Color("#F39A1E")

static var _font: Font

## Rounded heavy font (system fallback list; looks the same family on iPhone and PC).
static func font() -> Font:
	if _font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Nunito", "Arial Rounded MT Bold", "SF Pro Rounded", "Avenir Next", "Helvetica Neue", "Arial"])
		f.font_weight = 800
		_font = f
	return _font

## Frosted glass box. tint sets the glass colour; alpha keeps it see-through.
static func glass(tint: Color = Color(1, 1, 1), alpha: float = 0.22, radius: int = 28, border: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tint.r, tint.g, tint.b, alpha)
	sb.border_color = Color(1, 1, 1, 0.75)
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.05, 0.08, 0.2, 0.35)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 5)
	sb.set_content_margin_all(14)
	sb.anti_aliasing = true
	return sb

## A big glassy button. Pressed state squashes darker; hover brightens.
static func button(text: String, tint: Color = BLUE, size: Vector2 = Vector2(220, 110), font_size: int = 44) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", font_size)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, WHITE)
	b.add_theme_color_override("font_outline_color", INK.darkened(0.2))
	b.add_theme_constant_override("outline_size", maxi(4, font_size / 7))
	var normal := glass(tint, 0.62)
	var hover := glass(tint.lightened(0.15), 0.7)
	var pressed := glass(tint.darkened(0.2), 0.8)
	pressed.shadow_size = 3
	pressed.shadow_offset = Vector2(0, 1)
	var disabled := glass(Color(0.6, 0.62, 0.7), 0.45)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pivot_offset = size * 0.5
	b.button_down.connect(func(): b.scale = Vector2(0.94, 0.94))
	b.button_up.connect(func(): b.scale = Vector2.ONE)
	return b

static func panel(tint: Color = Color(1, 1, 1), alpha: float = 0.22) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", glass(tint, alpha))
	return p

static func label(text: String, font_size: int = 40, color: Color = WHITE, outline: int = -1) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline if outline >= 0 else maxi(4, font_size / 6))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

## Pop a control in with a springy scale.
static func pop_in(c: Control, delay: float = 0.0) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.2, 0.2)
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.2)
