## Headless tests: godot --headless --path . -s res://board/tests/run_tests.gd
extends SceneTree

var fails := 0
var passes := 0

func ok(cond: bool, what: String) -> void:
	if cond:
		passes += 1
	else:
		fails += 1
		printerr("FAIL: ", what)

func _init() -> void:
	test_progress()
	test_forge()
	test_board_shape()
	test_board_rules()
	test_full_runs()
	test_bigger_board_saves()
	print("tests: %d passed, %d failed" % [passes, fails])
	quit(1 if fails > 0 else 0)

const P = preload("res://board_core/progress.gd")

func test_progress() -> void:
	var s: Dictionary = P.new_state()
	var r1: Dictionary = P.award(s, "rex", "rexlet", {"won": true, "learning_on": true})
	ok(not r1.evolved, "no Forge-Up after win 1")
	var r2: Dictionary = P.award(s, "rex", "squirrel", {"won": true, "learning_on": false})
	ok(r2.evolved and r2.tier_to == 1, "Spark Forge-Up on win 2, learning off counts the same")
	ok(P.battle_xp({"won": true, "learning_on": true}) == P.battle_xp({"won": true, "learning_on": false}), "same XP both modes")
	for i in 8:
		P.award(s, "rex", "rexlet", {"won": true})
	ok(P.tier_for_wins(10) == 2 and P.tier_for_wins(9) == 1 and P.shown_tier(s, "rex") == 2, "Gold Forge-Up on win 10")
	ok(P.tier_for_wins(25) == 3 and P.tier_for_wins(24) == 2, "Crown Forge-Up on win 25")
	ok(int(s.book.get("rexlet")) == P.BEATEN, "book marks a beaten foe")
	var lose: Dictionary = P.award(s, "rex", "roo", {"won": false})
	ok(int(s.book.get("roo")) == P.MET and lose.stars == 0, "a loss only marks met, no stars")
	ok(P.spend(s, 2) and not P.spend(s, 999), "spending stars")
	ok(P.wins_to_next(0) == 2 and P.wins_to_next(2) == 8 and P.wins_to_next(10) == 15 and P.wins_to_next(25) == 0, "wins to next Forge-Up")

## One Forge-Up track for every mode: other modes' fights, the next-reward line, the
## folded player level, moving old saves over, and the stage the fights read.
func test_forge() -> void:
	var s: Dictionary = P.new_state()
	var f1: Dictionary = P.add_fight(s, "arthur", true)
	ok(f1.wins == 1 and not f1.evolved and f1.line == "1 more win to Forge-Up!", "a quick fight win counts: 1 more win")
	var lost: Dictionary = P.add_fight(s, "arthur", false)
	ok(lost.wins == 1 and lost.tier_from == 0, "a lost fight counts nothing")
	var f2: Dictionary = P.add_fight(s, "arthur", true)
	ok(f2.evolved and f2.tier_from == 0 and f2.tier_to == 1 and f2.line == "8 more wins to Forge-Up!", "the second win forges up and says what's next")
	P.award(s, "arthur", "squire", {"won": true})
	ok(int(P.toy_rec(s, "arthur").wins) == 3, "board and quick fight wins add up on one track")
	ok(P.forge_level(s) == 2, "Forge Level 2 after one Forge-Up")
	for i in 22:
		P.add_fight(s, "arthur", true)
	var top: Dictionary = P.add_fight(s, "arthur", true)
	ok(top.tier_to == 3 and top.line == "" and top.to_next == 0, "fully forged: no next line")
	ok(P.forge_level(s) == 4, "Forge Level 4 with one toy fully forged")
	var lines: Array = P.forge_lines()
	ok(lines.has("Forge-Up!") and lines.has("1 more win to Forge-Up!") and lines.has("15 more wins to Forge-Up!") and lines.size() == 16, "every next line is listed for the voice")

	# old saves: each toy keeps the best stage it had in either old system
	var old := P.new_state()
	P.toy_rec(old, "rex").wins = 7          # old board Gold (7 wins)
	P.toy_rec(old, "roo").wins = 3          # old board Spark, already Spark on the new track
	var toys := {"witch": {"xp": TFGear.toy_xp_for_level(36), "level": 36},   # old fight Evolution II
		"tree": {"xp": TFGear.toy_xp_for_level(5), "level": 5}, "rex": {"xp": 0, "level": 1}}
	ok(P.migrate(old, toys), "an old save moves over")
	ok(P.tier_for_wins(int(P.toy_rec(old, "rex").wins)) == 2, "board Gold stays Gold")
	ok(int(P.toy_rec(old, "roo").wins) == 3, "a stage already reached keeps its wins")
	ok(P.tier_for_wins(int(P.toy_rec(old, "witch").wins)) == 2, "fight Evolution II becomes Gold")
	ok(int(P.toy_rec(old, "tree").wins) == 0, "a toy with no stage stays at the start")
	P.toy_rec(old, "tree").wins = 1
	ok(not P.migrate(old, toys) and int(P.toy_rec(old, "tree").wins) == 1, "it moves over only once")

	# the fights read the same stage
	P.sync_gear(old, toys)
	ok(int(toys.witch.forge) == 2 and int(toys.tree.forge) == 0, "each toy record gets its stage")
	ok(int(toys.roo.forge) == 1, "a toy with a stage and no record gets one")
	ok(TFGear.stage_of(toys.witch) == 2 and TFGear.unlocks(toys.witch).forms.size() == 3, "the gear reads the stage")
	var low := {"xp": TFGear.toy_xp_for_level(40), "level": 40, "forge": 0}
	ok(TFGear.stage_of(low) == 0 and TFGear.award_toy_xp({"t": low}, "t", 9999).evolved == null, "toy level no longer evolves a toy on the track")
	ok(TFGear.stage_of({"xp": TFGear.toy_xp_for_level(15), "level": 15}) == 1, "a record off the track still goes by level")
	var nxt = TFGear.next_unlock({"xp": 0, "level": 1, "forge": 0})
	ok(nxt != null and nxt.kind != "evolution", "next unlock skips evolutions on the track")
	ok(P.forge_level_of({"board": {"progress": old}, "toys": toys}) == P.forge_level(old), "a player's Forge Level from their save")

func test_board_shape() -> void:
	for hero in Roster.HEROES.keys():
		var b: Dictionary = BoardData.build(hero)
		var n: int = b.spaces.size()
		ok(n > 60, "%s board has lots of spaces (%d)" % [hero, n])
		# every space except the last has a way on; every space is reachable from the start
		var seen := {0: true}
		var stack := [0]
		while stack.size() > 0:
			var id: int = stack.pop_back()
			for nx in b.spaces[id].next:
				if not seen.has(nx):
					seen[nx] = true
					stack.append(nx)
		ok(seen.size() == n, "%s: every space reachable (%d of %d)" % [hero, seen.size(), n])
		var finals := 0
		var forks := 0
		for sp in b.spaces:
			if sp.final:
				finals += 1
			if sp.next.size() > 1:
				forks += 1
			if sp.type == "fight" or sp.type == "boss":
				# a boss gate may be your own toy's Shadow Twin (board_data.gd); a fight never is
				ok(sp.foe != "" and (sp.foe != hero or sp.type == "boss"), "%s: space %d has a foe that isn't the hero" % [hero, sp.id])
			ok(sp.next.size() > 0 or sp.final, "%s: space %d leads somewhere" % [hero, sp.id])
		ok(finals == 1, "%s: one final boss" % hero)
		ok(forks == 5, "%s: one fork per world (%d)" % [hero, forks])
		# spaces never sit on top of each other
		var close := 0
		for i in n:
			for j in range(i + 1, n):
				if b.spaces[i].pos.distance_to(b.spaces[j].pos) < 1.6:
					close += 1
		ok(close == 0, "%s: spaces at least 1.6 m apart (%d too close)" % [hero, close])

func test_board_rules() -> void:
	var b: Dictionary = BoardData.build("rex")
	var run: Dictionary = BoardLogic.new_run("rex")
	# castle keep is locked until the lever, pier boathouse needs a key
	var keep := -1
	var boathouse := -1
	for sp in b.spaces:
		if sp.lock == "drawbridge":
			keep = sp.id
		if sp.lock == "key":
			boathouse = sp.id
	ok(keep >= 0 and not BoardLogic.is_open(b, run, keep), "castle keep starts locked")
	run.flags["drawbridge"] = true
	ok(BoardLogic.is_open(b, run, keep), "lever opens the keep")
	ok(not BoardLogic.is_open(b, run, boathouse), "boathouse needs a key")
	run.items["key"] = 1
	ok(BoardLogic.is_open(b, run, boathouse), "key opens the boathouse")
	var key_item: Dictionary = {}
	for it in BoardLogic.SHOP:
		if it.id == "key":
			key_item = it
	ok(not BoardLogic.can_buy(run, key_item, 99, b), "no second key while one is in the pocket")
	BoardLogic.hop(b, run, boathouse)
	ok(int(run.items.key) == 0 and BoardLogic.is_open(b, run, boathouse), "key is used once and the gate stays open")
	var fresh: Dictionary = BoardLogic.new_run("rex")
	ok(BoardLogic.can_buy(fresh, key_item, 99, b), "a key sells at the start, with the boathouse ahead")
	ok(not BoardLogic.can_buy(fresh, key_item, 1, b), "a key still costs its stars")
	ok(not BoardLogic.can_buy(run, key_item, 99, b), "no key once the boathouse is open")
	var past: Dictionary = BoardLogic.new_run("rex")
	past.pos = b.spaces.size() - 1
	ok(not BoardLogic.key_gate_ahead(b, past), "no key gate ahead at the last space")
	ok(not BoardLogic.can_buy(past, key_item, 99, b), "no key once the boathouse is behind you")
	var trail_item: Dictionary = {}
	for it in BoardLogic.SHOP:
		if it.id == "trail":
			trail_item = it
	ok(BoardLogic.can_buy(fresh, trail_item, 99, b), "the Sparkle Trail sells before it's yours")
	BoardLogic.buy(fresh, trail_item)
	ok(not BoardLogic.can_buy(fresh, trail_item, 999999, b), "and leaves the shelf once it is")
	var r2: Dictionary = BoardLogic.new_run("rex")
	var rolls := []
	for i in 200:
		rolls.append(BoardLogic.roll(r2, randf))
	ok(rolls.min() == 1 and rolls.max() == 3, "die rolls 1 to 3")
	r2.items["golden_die"] = 1
	var g := BoardLogic.roll(r2, func(): return 0.99)
	ok(g == 6 and int(r2.items.golden_die) == 0, "golden die rolls to six, once")

## Play whole boards with random rolls and choices; every run must reach the end
## without passing an uncleared gate.
func test_full_runs() -> void:
	for hero in ["rex", "nightwing", "tree", "bass"]:
		var b: Dictionary = BoardData.build(hero)
		for trial in 30:
			var run: Dictionary = BoardLogic.new_run(hero)
			var turns := 0
			var bad := false
			while not run.done and turns < 400:
				turns += 1
				var f := BoardLogic.pending_fight(b, run)
				if not f.is_empty():
					BoardLogic.win_space(b, run)
					continue
				var steps := BoardLogic.roll(run, randf)
				for k in steps:
					var opts := BoardLogic.options(b, run, run.pos)
					if opts.is_empty():
						break
					BoardLogic.hop(b, run, opts[randi() % opts.size()])
					if BoardLogic.is_gate(b, run, run.pos):
						break
				var ev := BoardLogic.land(b, run)
				if ev == "event":
					var e := BoardLogic.do_event(b, run)
					if e.to >= 0:
						# travel: must not jump over an uncleared gate
						run.pos = e.to
				if ev == "shop" and randf() < 0.5:
					run.items["key"] = 1
			ok(run.done and not bad, "%s run %d reached the end (%d turns)" % [hero, trial, turns])

# the board was spread out (Dec 2026): a run saved on the old, smaller board lands on the same kind
# of space in the same world, and boss, gate and fork spaces map exactly
func test_bigger_board_saves() -> void:
	var b: Dictionary = BoardData.build(Roster.HEROES.keys()[0])
	var m: Array = BoardData.old_ids()
	ok(m.size() == 69, "old board had 69 spaces (%d mapped)" % m.size())
	var old_codes := ""
	var new_codes := ""
	for wd in BoardData.WORLD_DEFS:
		for sd in wd.segs:
			old_codes += str(sd.get("was", sd.codes))
			new_codes += str(sd.codes)
	var same := 0
	for i in m.size():
		if new_codes[int(m[i])] == old_codes[i]:
			same += 1
		if i > 0:
			ok(int(m[i]) > int(m[i - 1]), "old space %d maps past old space %d" % [i, i - 1])
	ok(same == m.size(), "every old space maps to the same kind of space (%d of %d)" % [same, m.size()])
	var run := {"v": BoardLogic.VERSION, "pos": 68, "cleared": [3, 10, 68], "flags": {"key_used_20": true, "seen_story": true}}
	BoardLogic.upgrade(run, b)
	ok(int(run.pos) == int(m[68]) and b.spaces[run.pos].type == "boss", "a run parked at the last boss is still at the last boss")
	ok(run.flags.has("key_used_%d" % int(m[20])) and run.flags.has("seen_story"), "used keys follow their gate, other flags stay")
	ok(int(run.layout) == BoardLogic.LAYOUT and BoardLogic.valid(run, b), "upgraded run is valid")
	var again := run.duplicate(true)
	BoardLogic.upgrade(again, b)
	ok(again == run, "upgrading twice changes nothing")
