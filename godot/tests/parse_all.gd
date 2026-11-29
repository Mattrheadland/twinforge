# Loads every script so parse errors show up in one headless run.
# Usage: godot --headless --path godot -s res://tests/parse_all.gd [-- dir1 dir2]
extends SceneTree

func _initialize() -> void:
	await process_frame
	var dirs := ["res://autoload", "res://ui", "res://scenes", "res://core"]
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		dirs = []
		for a in args: dirs.append("res://" + a)
	var bad := 0
	var n := 0
	for d in dirs:
		for f in _list(d):
			n += 1
			var s = load(f)
			if s == null or (s is GDScript and not s.can_instantiate()):
				print("FAIL ", f)
				bad += 1
	print("parsed %d scripts, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)

func _list(d: String) -> Array:
	var out := []
	var da := DirAccess.open(d)
	if da == null:
		return out
	for f in da.get_files():
		if f.ends_with(".gd"):
			out.append(d + "/" + f)
	for sub in da.get_directories():
		out += _list(d + "/" + sub)
	return out
