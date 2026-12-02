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

	# ---- the board's layout as the meter reads it
	var board: Dictionary = BD.build("rex")
	var stars: Array = []
	for sp in board.spaces:
		if sp.type == "star":
			stars.append(int(sp.id))
	var ids: Array = FM.shard_ids()
	ok(ids == stars, "shard_ids are exactly the board's star spaces (%d)" % stars.size())
	var last := -1
	for sp in board.spaces:
		if sp.final:
			last = int(sp.id)
	ok(FM.final_gate() == last, "the Mountaintop gate is the board's final space")
	ok(FM.worlds() == 5 and FM.worlds() == BD.WORLD_DEFS.size(), "five world chunks, one per board world")
	ok(is_equal_approx(FM.WORLD_SHARE * FM.worlds() + FM.HUNTER_SHARE, 1.0), "five shares and the Hunter's piece make the whole bar")
	ok(is_equal_approx(FM.SHARD_STEP * 3.0, FM.WORLD_SHARE), "a shard is a third of its world's share")
	var gates: Array = FM.gate_ids()
	for w in 4:
		var g: Dictionary = board.spaces[int(gates[w])]
		ok(g.type == "boss" and int(g.world) == w and not g.final and board.spaces[int(g.next[0])].world != w,
			"world %d's chapter gate is its end boss" % w)
	var g4: Dictionary = board.spaces[int(gates[4])]
	ok(g4.type == "boss" and int(g4.world) == 4 and not g4.final and str(g4.foe) == "tree",
		"the last world's chapter gate is the Spooky Tree, before the Mountaintop")
	for id in ids:
		ok(FM.world_of(int(id)) == int(board.spaces[int(id)].world), "shard space %d is in its own world" % int(id))

	# per world, its shard spaces
	var in_w := {}
	for id in ids:
		var w: int = FM.world_of(int(id))
		if not in_w.has(w):
			in_w[w] = []
		in_w[w].append(int(id))

	# ---- a new player: dark; a new shard space is one step of its world's share, once
	var s: Dictionary = P.new_state()
	ok(FM.count(s) == 0 and FM.fraction(s) == 0.0, "a new player's Forge Star is dark")
	var first: int = in_w[0][0]
	ok(FM.take(s, first), "first landing on a shard space takes its Star Shard")
	ok(is_equal_approx(FM.fraction(s), FM.SHARD_STEP), "one shard is one step")
	ok(not FM.take(s, first), "landing on it again takes no shard (the board gives a star)")
	ok(is_equal_approx(FM.fraction(s), FM.SHARD_STEP), "a used space doesn't add a step")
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

	# ---- a world's share never overflows
	for id in in_w[0]:
		var fresh: bool = FM.take(s, int(id))
		ok(fresh or int(id) == first, "every new shard space still gives its shard (%d)" % int(id))
	ok((in_w[0] as Array).size() > 3, "the Bedroom has more shard spaces than its share needs")
	ok(is_equal_approx(FM.fraction(s), FM.WORLD_SHARE), "extra shards don't overflow the Bedroom's share")
	ok(FM.count(s) == (in_w[0] as Array).size(), "but every one is marked used")

	# ---- the boss top-up: the popped boss lets go of the world's leftover shards
	var b: Dictionary = P.new_state()
	FM.take(b, in_w[1][0])   # one Castle shard: a third of its share
	var base: float = FM.fraction(b)
	var steps: Array = FM.gate_steps(b, int(gates[1]))
	ok(steps.size() == 2, "two leftover shards fly in at the Castle's boss (one per missing step)")
	ok(is_equal_approx(float(steps[0]), base + FM.SHARD_STEP) and is_equal_approx(float(steps[-1]), FM.WORLD_SHARE), "each lights one step, the last fills the share")
	ok(FM.win_gate(b, int(gates[1])), "winning the Castle's gate counts")
	ok(is_equal_approx(FM.fraction(b), FM.WORLD_SHARE), "the Castle's share is full after its boss")
	ok(is_equal_approx(FM.fraction(b), float(steps[-1])), "the beat ends where the meter is")
	ok(not FM.win_gate(b, int(gates[1])), "winning it again does nothing")
	for id in in_w[1]:
		FM.take(b, int(id))
	ok(is_equal_approx(FM.fraction(b), FM.WORLD_SHARE), "Castle shards found after its boss don't overflow")
	var dark: Dictionary = P.new_state()
	ok(FM.gate_steps(dark, int(gates[0])).size() == 3, "a world with no shards: three leftover shards at its boss")
	FM.win_gate(dark, int(gates[0]))
	ok(is_equal_approx(FM.fraction(dark), FM.WORLD_SHARE), "unlucky dice still fill the world at its boss")
	var full: Dictionary = P.new_state()
	for id in (in_w[2] as Array).slice(0, 3):
		FM.take(full, int(id))
	ok(FM.gate_steps(full, int(gates[2])).is_empty(), "a full world's boss lets go of nothing (no beat)")
	ok(FM.gate_steps(full, last).is_empty() and not FM.win_gate(full, last), "the Mountaintop is no chapter gate")
	ok(FM.gate_steps(full, fight).is_empty() and not FM.win_gate(full, fight), "a fight is no chapter gate")

	# ---- the board alone never fills it; the Hunter's shard makes it whole
	var all_in: Dictionary = P.new_state()
	for id in ids:
		FM.take(all_in, int(id))
	for g in gates:
		FM.win_gate(all_in, int(g))
	ok(is_equal_approx(FM.fraction(all_in), 1.0 - FM.HUNTER_SHARE), "every shard and every boss: the five chunks, not the notch")
	ok(FM.fraction(all_in) < 1.0, "the board alone never fills the Forge Star")
	ok(FM.catch_hunter_shard(all_in), "Pip catches the Hunter's shard")
	ok(FM.fraction(all_in) == 1.0, "the Forge Star is whole")
	ok(not FM.catch_hunter_shard(all_in), "catching it again does nothing")
	ok(FM.gate_steps(all_in, int(gates[0])).is_empty(), "nothing flies in once it's whole")
	var t: Dictionary = P.new_state()
	FM.take(t, ids[1])
	FM.catch_hunter_shard(t)
	ok(FM.fraction(t) == 1.0, "the Mountaintop tops up to full whatever came before")
	var marks: Array = FM.marks()
	ok(marks.size() == 5 and is_equal_approx(float(marks[-1]), 1.0 - FM.HUNTER_SHARE), "the bar's chunk lines: five world shares, the notch after")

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
	ok(FM.count(old_json) == 2 and is_equal_approx(FM.fraction(old_json), 2 * FM.SHARD_STEP), "an old save's meter comes from the shard spaces its board cleared")
	ok(FM.has(old_json, ids[0]) and FM.has(old_json, ids[1]), "those spaces show as used")
	ok(FM.fraction(old_json) < 1.0, "an old save mid-board isn't whole")
	ok(FM.take(old_json, ids[2]) and FM.count(old_json) == 3, "and it keeps counting from there")
	var oldg: Dictionary = P.new_state()
	oldg["board_runs"] = {"rex": {"v": 1, "layout": 2, "hero": "rex", "pos": int(gates[1]) + 1, "cleared": [0, int(gates[0]), int(gates[1]), int(in_w[2][0])], "flags": {}, "items": {}, "done": false}}
	P.ensure_slots(oldg)
	ok(is_equal_approx(FM.fraction(oldg), 2 * FM.WORLD_SHARE + FM.SHARD_STEP), "an old save past two bosses: two full chunks plus its Pier shard")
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
	var gr: Dictionary = JSON.parse_string(JSON.stringify(b))
	ok(is_equal_approx(FM.fraction(gr), FM.WORLD_SHARE) and not FM.win_gate(gr, int(gates[1])), "a won gate survives a save and load")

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
	ok(bg.contains("await _forge_gate(sp, pop_at)") and bg.contains("hud.forge.release("), "a won boss gate plays the leftover-shards beat")
	var MF = load("res://board/map_fx.gd")
	ok(MF.SPRITE_PAL.size() <= 16 and MF.S_USED < MF.SPRITE_PAL.size(), "the used-space glow fits the sprite palette")

	# ---- fork buttons never cover the Forge Star chip (top right)
	var hudn = load("res://board/ui/board_hud.gd").new()
	root.add_child(hudn)
	for _f in 4:
		await process_frame
	var chip_r := Rect2(hudn.forge.position, hudn.forge.size)
	ok(chip_r.size.x > 100 and chip_r.size.y > 60, "the Forge Star chip has its size on screen")
	var corner := Vector2(hudn.root.size.x - 220, 120)
	var moved: Vector2 = hudn._clear_of_forge(corner, Vector2(210, 120))
	ok(not Rect2(moved, Vector2(210, 120)).intersects(chip_r), "a fork button at the top right drops below the chip")
	var left := Vector2(200, 300)
	ok(hudn._clear_of_forge(left, Vector2(210, 120)) == left, "a fork button away from the chip stays put")
	var under := Button.new()
	under.position = moved
	under.size = Vector2(210, 120)
	var second: Vector2 = hudn._clear_of_forge(corner, Vector2(210, 120), [under])
	ok(not Rect2(second, Vector2(210, 120)).intersects(Rect2(under.position, under.size)), "a second top-right fork button steps past the first")
	ok(not Rect2(second, Vector2(210, 120)).intersects(chip_r), "and still clears the chip")
	# reverse order: the pushed button is placed first, then a plain one just under the chip
	var plain := Vector2(corner.x, chip_r.end.y + 4)
	var third: Vector2 = hudn._clear_of_forge(plain, Vector2(210, 120), [under])
	ok(not Rect2(third, Vector2(210, 120)).intersects(Rect2(under.position, under.size)), "a plain button under the chip steps past a button pushed there first")
	under.free()
	hudn.queue_free()

	print("forge meter: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

func _board(s: Dictionary, hero: String) -> void:
	s["hero"] = hero
	s["board_runs"] = {hero: {"v": 1, "layout": 2, "hero": hero, "pos": 4, "cleared": [0], "flags": {}, "items": {}, "done": false}}
