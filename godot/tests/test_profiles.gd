# Headless test of player profiles (autoload/save.gd) and their screens
# (scenes/profiles/*).
#   godot --headless --path godot -s res://tests/test_profiles.gd
# Each player keeps their own stars and pathway; sound settings follow the
# device; delete needs the exact name and never removes the last player; a
# broken index is rebuilt. The real save files are put back at the end.
extends SceneTree

var passed := 0
var failed := 0
var G: Node
var S: Node
const FILES := ["user://profiles.json", "user://profiles.json.bak", "user://save.json", "user://save.json.bak", "user://save_1.json",
	"user://save_1.json.bak", "user://save_2.json", "user://save_2.json.bak"]


func _initialize() -> void:
	_main.call_deferred()


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)


func frames(n := 3) -> void:
	for i in n:
		await process_frame


func _read(p: String) -> Variant:
	if not FileAccess.file_exists(p):
		return null
	return FileAccess.get_file_as_bytes(p)


func _restore(keep: Dictionary) -> void:
	for p in FILES:
		if keep[p] == null:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		else:
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_buffer(keep[p])


func _reload() -> void:
	S.index = S._load_index()
	S.slot = int(S.index.active)
	S.data = S._load_slot(S.slot)


func _main() -> void:
	G = root.get_node("Game")
	S = root.get_node("Save")
	await frames(2)
	var keep := {}
	for p in FILES:
		keep[p] = _read(p)
	for p in FILES:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_reload()

	ok(S.profile_count() == 1 and S.slot == 0, "a fresh device has player 1")
	ok(G.is_first_session(), "a fresh one-player device gets the guided first fight")
	ok(S.profile(0).name == "Player 1", "player 1 is named Player 1")
	S.set_setting("music", 0.25)
	S.data.progress.stars = 4
	S.write()

	ok(S.create_profile(1, {"name": "  Mia  ", "avatar": "tree", "pathway": "older"}), "player 2 created")
	ok(S.slot == 1, "the new player is playing")
	ok(S.profile(1).name == "Mia", "the name is trimmed")
	ok(S.setting("pathway") == "older", "the new player's pathway is used")
	ok(is_equal_approx(float(S.setting("music")), 0.25), "sound settings follow the device")
	ok(int(S.data.progress.stars) == 0, "the new player starts with no stars")
	ok(not S.create_profile(1, {"name": "X"}), "a taken slot can't be created again")
	ok(not G.is_first_session(), "with two players a new one who never fought is not thrown into the guided fight at launch")
	S.data.progress.stars = 9
	S.write()

	S.switch_to(0)
	ok(S.slot == 0 and int(S.data.progress.stars) == 4, "switching back gives player 1's stars")
	var cards: Array = S.profiles()
	ok(cards.size() == 3 and cards[2].empty, "three slots, the third open")
	ok(int(cards[1].stars) == 9 and not cards[1].active and cards[0].active, "cards show each player's stars and who is playing")

	S.update_profile(1, {"pathway": "growing", "name": "A very long name indeed"})
	ok(S.profile(1).pathway == "growing", "pathway changed on the card")
	ok(S.profile(1).name.length() == S.NAME_MAX, "long names are cut to %d" % S.NAME_MAX)
	ok(S._load_slot(1).settings.pathway == "growing", "pathway written into player 2's own save")
	ok(int(S._load_slot(1).progress.stars) == 9, "changing the pathway never erases progress")
	S.update_profile(1, {"name": "   "})
	ok(S.profile(1).name == "Player 2", "a blank name falls back to Player 2")
	S.update_profile(1, {"name": "Mia"})

	# the index survives a reload, and a broken one is rebuilt
	_reload()
	ok(S.profile_count() == 2 and S.slot == 0, "index reloads with two players")
	var f := FileAccess.open("user://profiles.json", FileAccess.WRITE)
	f.store_string("{not json")
	f = null
	_reload()
	ok(S.profile_count() == 2 and S.profile(0) != null and S.profile(1) != null, "a broken index is rebuilt from the save files")
	S.update_profile(1, {"name": "Mia"})

	# delete
	ok(not S.delete_profile(1, "mia"), "delete needs the exact name")
	S.switch_to(1)
	ok(S.delete_profile(1, "Mia"), "player 2 deleted")
	ok(S.slot == 0 and S.profile_count() == 1, "deleting the player who was playing moves to player 1")
	ok(not FileAccess.file_exists("user://save_1.json"), "player 2's save file is gone")
	ok(not S.delete_profile(0, "Player 1"), "the last player can't be deleted")

	# screens
	S.create_profile(1, {"name": "Mia", "avatar": "tree", "pathway": "early"})
	S.switch_to(0)
	G.goto("title")
	await frames()
	G.current._play()
	await frames()
	ok(G.current_name == "profiles", "with two players, PLAY asks who's playing")
	G.current._pick(1, "Mia")
	await frames()
	ok(G.current_name == "modes" and S.slot == 1, "tapping Mia plays as Mia")
	G.pass_gate("profile_edit", {"slot": 2})   # the grown-up check is tested in test_grownup.gd
	await frames()
	ok(G.current.is_new, "an open slot opens the new player editor")
	G.current.name_edit.text = "Leo"
	G.current._step_avatar(1)
	G.current._set_path("growing", false)
	G.current._save()
	await frames()
	ok(S.profile(2) != null and S.profile(2).name == "Leo" and S.profile(2).pathway == "growing", "the editor adds Leo")
	ok(S.slot == 2 and G.current_name == "modes", "Leo is playing and the menu opens")
	G.pass_gate("profile_edit", {"slot": 1, "back": "settings"})
	await frames()
	G.current.name_edit.text = "Mimi"
	G.current._save()
	await frames()
	ok(S.profile(1).name == "Mimi" and G.current_name == "settings", "editing from settings saves and goes back")
	ok(S.slot == 2, "editing another player doesn't switch who is playing")
	G.goto("settings")
	await frames()
	G.goto("profiles")
	await frames()
	var btns: Array = G.current.find_children("*", "Button", true, false)
	ok(btns.size() >= 4, "who's playing shows three cards and back (%d buttons)" % btns.size())

	_restore(keep)
	_reload()
	if is_instance_valid(G.current):
		G.current.queue_free()
	await frames(4)
	# a save can land on the way out (the safe write leaves profiles.json.bak); put the
	# device back exactly as it was so later tests start clean
	_restore(keep)
	print("test_profiles: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
