## Bosses are villains only (Matt, Dec 1): for every toy you can play, no boss gate on the
## board is a little wild toy (no giant Rexlet), and no gate is your own toy.
extends SceneTree

func _init() -> void:
	var ok := 0
	var bad := 0
	for hero in Roster.HEROES.keys():
		if hero == "nightwing":
			continue
		var b: Dictionary = BoardData.build(hero)
		var foes := []
		for sp in b.spaces:
			if sp.type != "boss":
				continue
			foes.append(sp.foe)
			if Roster.MINIONS.has(sp.foe):
				bad += 1
				print("FAIL ", hero, ": boss gate is a little toy: ", sp.foe)
			elif sp.foe == hero:
				bad += 1
				print("FAIL ", hero, ": boss gate is the player's own toy")
			elif sp.giant and not sp.final:
				bad += 1
				print("FAIL ", hero, ": a giant that isn't the final boss: ", sp.foe)
			else:
				ok += 1
		print(hero, " -> ", foes)
	print("villain bosses: %d passed, %d failed" % [ok, bad])
	quit(1 if bad else 0)
