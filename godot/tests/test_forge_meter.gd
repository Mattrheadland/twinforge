# Headless test: the Forge Star meter (board_core/forge_meter.gd, Dec 2 2026).
#   script -q -c "timeout 200 godot --headless -s res://tests/test_forge_meter.gd" /dev/null
# Star Shards come only from the board's shard spaces, once per save slot, and are never
# spent; the meter is every shard space plus the Hunter's shard, so the board alone never
# fills it; catching the Hunter's shard (the Mountaintop) makes it whole. The meter belongs
# to the save slot: new and erased slots are dark, older saves load and get a value from
# their own boards. Also checks the board's words and the new Emma clip.
extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	_main.call_deferred()

func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)

func _main() -> void:
	var P = load("res://board_core/progress.gd")
	var FM = load("res://board_core/forge_meter.gd")
	var BL = load("res://board/board_logic.gd")
	var BD = load("res://board/board_data.gd")

	# ---- the shard spaces are the board's star spaces, and the meter is one bigger
	var board: Dictionary = BD.build("rex")
	var stars: Array = []
	for sp in board.spaces:
		if sp.type == "star":
			stars.append(int(sp.id))
	var ids: Array = FM.shard_ids()
	ok(ids == stars, "shard_ids are exactly the board's star spaces (%d)" % stars.size())
	ok(FM.size() == stars.size() + 1, "meter size = shard spaces + 1 (%d)" % FM.size())
	var last := -1
	for sp in board.spaces:
		if sp.final:
			last = int(sp.id)
	ok(FM._final_gate() == last, "the Mountaintop gate is the board's final space")

	# ---- a new player: dark; a shard space adds one step, once
	var s: Dictionary = P.new_state()
	ok(FM.count(s) == 0 and FM.fraction(s) == 0.0, "a new player's Forge Star is dark")
	var first: int = ids[0]
	ok(FM.take(s, first), "first landing on a shard space takes its Star Shard")
	ok(FM.count(s) == 1 and is_equal_approx(FM.fraction(s), 1.0 / FM.size()), "one shard is one step")
	ok(not FM.take(s, first), "landing on it again takes no shard (the board gives a star)")
	ok(FM.count(s) == 1, "a used space doesn't add a step")
	ok(FM.has(s, first), "the space shows as used")
	ok(not FM.take(s, 0), "the start space is no shard space")
	var fight := -1
	for sp in board.spaces:
		if sp.type == "fight":
			fight = int(sp.id)
			break
	ok(not FM.take(s, fight), "a fight space gives no shard")

	# ---- stars and shards are separate: stars won and spent never move the meter
	var before: float = FM.fraction(s)
	P.add_stars(s, 5)
	P.award(s, "rex", "rexlet", {"won": true, "boss": true})
	ok(FM.fraction(s) == before, "winning stars doesn't change the meter")
	ok(P.spend(s, 3), "spend 3 stars in the shop")
	ok(FM.fraction(s) == before and FM.count(s) == 1, "spending stars doesn't dim the Forge Star")
	ok(int(s.stars) == 4, "the star counter is the stars you hold (5 + 2 boss - 3)")

	# ---- the board alone never fills it; the Hunter's shard makes it whole
	for id in ids:
		FM.take(s, int(id))
	ok(FM.count(s) == ids.size(), "every shard space taken")
	ok(FM.fraction(s) < 1.0, "the board alone never fills the Forge Star")
	ok(FM.left(s) == 1, "one shard left: the Hunter's")
	ok(FM.catch_hunter_shard(s), "Pip catches the Hunter's shard")
	ok(FM.fraction(s) == 1.0 and FM.count(s) == FM.size(), "the Forge Star is whole")
	ok(not FM.catch_hunter_shard(s), "catching it again does nothing")
	ok(FM.left(s) == 0, "nothing left")
	var t: Dictionary = P.new_state()
	FM.take(t, ids[1])
	FM.catch_hunter_shard(t)
	ok(FM.fraction(t) == 1.0, "the Mountaintop tops up to full however many shards were found")
	var u: Dictionary = P.new_state()
	FM.take(u, ids[2])
	ok(FM.fraction(u) < float(FM.size() - 1) / FM.size() + 0.0001, "before the Mountaintop it stays under full")

	# ---- per save slot
	var a: Dictionary = P.new_state()
	_board(a, "rex")
	P.ensure_slots(a)
	FM.take(a, ids[0])
	FM.take(a, ids[1])
	ok(FM.count(a) == 2, "slot 1 holds two shards")
	P.use_slot(a, 1)
	ok(FM.count(a) == 0 and FM.fraction(a) == 0.0, "a new game in slot 2 starts dark")
	_board(a, "tree")
	FM.take(a, ids[5])
	ok(FM.count(a) == 1 and FM.has(a, ids[5]) and not FM.has(a, ids[0]), "slot 2 keeps its own shards")
	P.use_slot(a, 0)
	ok(FM.count(a) == 2 and FM.has(a, ids[0]) and not FM.has(a, ids[5]), "back in slot 1: its own meter")
	ok(int(FM.rec_of(a, 1).got.size()) == 1, "slot 2's meter kept while slot 1 plays")
	FM.catch_hunter_shard(a)
	P.use_slot(a, 1)
	ok(FM.fraction(a) < 1.0, "slot 1's whole star doesn't light slot 2")

	# ---- erased slot and stale records
	P.clear_slot(a, 0)
	ok(FM.fraction_of(FM.rec_of(a, 0)) == 0.0, "an erased slot is dark")
	P.clear_slot(a, 1)
	ok(FM.count(a) == 0, "erasing the slot in play makes it dark")
	(a.slots[2] as Dictionary)["forge"] = {"got": {str(ids[3]): true}, "hunter": true}   # left on an empty slot
	P.use_slot(a, 2)
	ok(FM.count(a) == 0, "a new game in a slot never inherits an old meter")

	# ---- an older save without the field
	var old: Dictionary = P.new_state()
	old["hero"] = "rex"
	old["stars"] = 6
	old["board_runs"] = {"rex": {"v": 1, "layout": 2, "hero": "rex", "pos": 9, "cleared": [0, float(ids[0]), float(ids[1]), 2], "flags": {}, "items": {}, "done": false}}
	var old_json: Dictionary = JSON.parse_string(JSON.stringify(old))
	ok(not old_json.has("slots"), "the old save has no slots and no meter")
	P.ensure_slots(old_json)
	ok(FM.count(old_json) == 2, "an old save's meter comes from the shard spaces its board cleared")
	ok(FM.has(old_json, ids[0]) and FM.has(old_json, ids[1]), "those spaces show as used")
	ok(FM.fraction(old_json) < 1.0, "an old save mid-board isn't whole")
	ok(FM.take(old_json, ids[2]) and FM.count(old_json) == 3, "and it keeps counting from there")
	var won: Dictionary = P.new_state()
	won["board_runs"] = {"rex": {"v": 1, "layout": 2, "hero": "rex", "pos": last, "cleared": [0], "flags": {}, "items": {}, "done": true}}
	P.ensure_slots(won)
	ok(FM.fraction(won) == 1.0, "an old save that won the board is whole")
	var at_top: Dictionary = P.new_state()
	at_top["board_runs"] = {"rex": {"v": 1, "layout": 2, "hero": "rex", "pos": last, "cleared": [0], "flags": {}, "items": {}, "done": false}}
	P.ensure_slots(at_top)
	ok(FM.fraction(at_top) == 1.0, "an old save standing at the Mountaintop has the Hunter's shard")
	var seen6: Dictionary = P.new_state()
	_board(seen6, "rex")
	P.ensure_slots(seen6)
	(seen6.slots[0] as Dictionary)["story"] = {"seen": {"ch6": true}, "home": {}}
	ok(FM.fraction(seen6) == 1.0, "an old slot whose story played chapter 6 has the Hunter's shard")
	# a run from the first, smaller board (layout 1): its star spaces move to today's ids
	var small: Dictionary = P.new_state()
	var old_star := -1
	var oid := 0
	for wd in BD.WORLD_DEFS:
		for sd in wd.segs:
			var was: String = sd.get("was", sd.codes)
			for k in was.length():
				if was[k] == "s" and old_star < 0:
					old_star = oid
				oid += 1
	small["board_runs"] = {"rex": {"v": 1, "hero": "rex", "pos": 1, "cleared": [0, old_star], "flags": {}, "items": {}, "done": false}}
	P.ensure_slots(small)
	ok(FM.count(small) == 1 and FM.has(small, int(BD.old_ids()[old_star])), "an old small-board run's shard space maps to today's board")
	ok(int(small.board_runs.rex.get("layout", 1)) == 1, "reading the meter doesn't change the run itself")
	var none: Dictionary = P.new_state()
	ok(FM.count(none) == 0, "a player with no board at all is dark")
	var round: Dictionary = JSON.parse_string(JSON.stringify(old_json))
	ok(FM.count(round) == 3 and FM.has(round, ids[2]), "the meter survives a save and load (JSON)")

	# ---- words and voice
	var bg := FileAccess.get_file_as_string("res://board/board_game.gd")
	var i0 := bg.find('"star":\n\t\t\t# a shard space')
	var i1 := bg.find('"lucky":', i0)
	var branch := bg.substr(i0, i1 - i0) if i0 >= 0 and i1 > i0 else ""
	ok(branch.contains("ForgeMeter.take") and branch.find("ForgeMeter.take") < branch.find('"You got a star!"'),
		"the star space gives a shard first; 'You got a star!' only on a used space")
	ok(bg.contains('say("You found a Star Shard!")'), "landing on a shard space says 'You found a Star Shard!'")
	ok(not bg.contains("You got a Star Shard"), "no 'You got a Star Shard!'")
	var quiet: Array = load("res://board/board_game.gd").QUIET
	ok(not quiet.has("You found a Star Shard!"), "Emma voices the shard line")
	var lines = JSON.parse_string(FileAccess.get_file_as_string("res://board/assets/voice/lines.json"))
	var key := str(lines.get("You found a Star Shard!", "")) if lines is Dictionary else ""
	ok(key == "you_found_a_star_shard", "the shard line has its own clip key")
	ok(key != str(lines.get("You got a star!", "")), "the shard line never plays the old star clip")
	ok(ResourceLoader.exists("res://board/assets/voice/%s.mp3" % key), "the shard clip is in the board's voice folder")
	var chip := FileAccess.get_file_as_string("res://board/ui/forge_star_chip.gd")
	ok(chip.contains('"Forge Star"'), "the meter is labelled Forge Star")
	var hud := FileAccess.get_file_as_string("res://board/ui/board_hud.gd")
	ok(hud.contains("Spend your stars on helpers"), "the shop still spends stars (shards are never spent)")
	ok(not hud.to_lower().contains("spend your star shards") and not hud.to_lower().contains("shards on"), "nothing says shards can be spent")
	ok(bg.contains("await _forge_catch()"), "the Mountaintop beat tops the meter up")
	var MF = load("res://board/map_fx.gd")
	ok(MF.SPRITE_PAL.size() <= 16 and MF.S_USED < MF.SPRITE_PAL.size(), "the used-space glow fits the sprite palette")

	print("forge meter: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

func _board(s: Dictionary, hero: String) -> void:
	s["hero"] = hero
	s["board_runs"] = {hero: {"v": 1, "layout": 2, "hero": hero, "pos": 4, "cleared": [0], "flags": {}, "items": {}, "done": false}}
