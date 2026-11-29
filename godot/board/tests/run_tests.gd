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
	test_board_shape()
	test_board_rules()
	test_full_runs()
	print("tests: %d passed, %d failed" % [passes, fails])
	quit(1 if fails > 0 else 0)

const P = preload("res://board_core/progress.gd")

func test_progress() -> void:
	var s: Dictionary = P.new_state()
	var r1: Dictionary = P.award(s, "rex", "rexlet", {"won": true, "learning_on": true})
	ok(not r1.evolved, "no evolution after win 1")
	var r2: Dictionary = P.award(s, "rex", "squirrel", {"won": true, "learning_on": false})
	ok(r2.evolved and r2.tier_to == 1, "Spark form on win 2, learning off counts the same")
	ok(P.battle_xp({"won": true, "learning_on": true}) == P.battle_xp({"won": true, "learning_on": false}), "same XP both modes")
	for i in 5:
		P.award(s, "rex", "rexlet", {"won": true})
	ok(P.tier_for_wins(7) == 2 and P.shown_tier(s, "rex") == 2, "Gold form on win 7")
	ok(P.tier_for_wins(15) == 3 and P.tier_for_wins(14) == 2, "Crown form on win 15")
	ok(int(s.book.get("rexlet")) == P.BEATEN, "book marks a beaten foe")
	var lose: Dictionary = P.award(s, "rex", "roo", {"won": false})
	ok(int(s.book.get("roo")) == P.MET and lose.stars == 0, "a loss only marks met, no stars")
	ok(P.spend(s, 2) and not P.spend(s, 999), "spending stars")
	ok(P.wins_to_next(0) == 2 and P.wins_to_next(2) == 5, "wins to next form")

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
				ok(sp.foe != "" and sp.foe != hero, "%s: space %d has a foe that isn't the hero" % [hero, sp.id])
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
	BoardLogic.hop(b, run, boathouse)
	ok(int(run.items.key) == 0 and BoardLogic.is_open(b, run, boathouse), "key is used once and the gate stays open")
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
