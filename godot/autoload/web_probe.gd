# Test hook for the web build, on only with ?probe in the address. It lets a test
# browser see which screen is up, the frame rate, and where each tappable thing
# sits on the page, so a playthrough can tap the real buttons with touch.
#   window.tfProbe() -> JSON {scene, fps, w, h, taps: [{t, k, x, y, w, h}]}
# x, y, w, h are in canvas pixels; the page scales them by its device pixel ratio.
extends Node

var _cb: JavaScriptObject

func _ready() -> void:
	_cb = JavaScriptBridge.create_callback(_probe)
	var win = JavaScriptBridge.get_interface("window")
	win.tfProbeRaw = _cb
	JavaScriptBridge.eval("window.tfProbe = function(){ var o = {}; window.tfProbeRaw(o); return o.r; };", true)

func _probe(args: Array) -> void:
	var taps: Array = []
	_walk(get_tree().root, taps)
	var vs := get_viewport().get_visible_rect().size
	var r := {"scene": Game.current_name, "fps": Engine.get_frames_per_second(),
		"w": DisplayServer.window_get_size().x, "h": DisplayServer.window_get_size().y,
		"vw": vs.x, "vh": vs.y, "taps": taps,
		"voice": {"clips": Sound.manifest.get("clips", {}).size(), "base": Sound._site_base}}
	r.voice.merge(Sound.dbg)
	if args.size() > 0 and args[0] is JavaScriptObject:
		args[0].r = JSON.stringify(r)

func _walk(n: Node, out: Array) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	if n is Control:
		var c := n as Control
		var tappable := c is BaseButton or (c.mouse_filter == Control.MOUSE_FILTER_STOP and \
			(c.gui_input.get_connections().size() > 0 or (c.get_script() != null and c.has_method("_gui_input"))))
		if tappable and not (c is BaseButton and (c as BaseButton).disabled):
			var xf := c.get_viewport().get_screen_transform() * c.get_global_transform_with_canvas()
			var p: Vector2 = xf * Vector2.ZERO
			var s: Vector2 = xf.basis_xform(c.size)
			if s.x > 2 and s.y > 2:
				out.append({"t": _text(c), "k": _kind(c), "x": p.x, "y": p.y, "w": s.x, "h": s.y})
	for ch in n.get_children():
		_walk(ch, out)

func _kind(c: Control) -> String:
	var sc = c.get_script()
	if sc != null and sc.get_global_name() != &"":
		return String(sc.get_global_name())
	return c.get_class()

func _text(c: Control) -> String:
	if c is Button and (c as Button).text != "":
		return (c as Button).text
	if "word" in c and str(c.get("word")) != "":
		return str(c.get("word"))
	for l in c.find_children("*", "Label", true, false):
		if (l as Label).text != "":
			return (l as Label).text
	return String(c.name)
