## Bosses are villains only (Matt, Dec 1): for every toy you can play, every boss gate is
## its own world's boss or mid boss (a Shadow Twin, or Czernobog), never a little wild toy
## (no giant Rexlet), never a stand-in from another world, and never the same boss twice in
## one run. Playing a world's own boss means meeting your own Shadow Twin there.
extends SceneTree

func _init() -> void:
	var ok := 0
	var bad := 0
	for hero in Roster.HEROES.keys():
		var b: Dictionary = BoardData.build(hero)
		var foes := []
		for sp in b.spaces:
			if sp.type != "boss":
				continue
			var wd: Dictionary = Roster.WORLDS[int(sp.world)]
			var fails := []
			if Roster.MINIONS.has(sp.foe):
				fails.append("boss gate is a little toy: " + sp.foe)
			if sp.foe != wd.boss and sp.foe != wd.mid:
				fails.append("%s isn't %s's own boss" % [sp.foe, wd.id])
			if foes.has(sp.foe):
				fails.append("meets %s twice" % sp.foe)
			if sp.giant and not sp.final:
				fails.append("a giant that isn't the final boss: " + sp.foe)
			if sp.foe == hero and not TFStory.board_shadow(sp.foe, hero):
				fails.append("own toy not drawn as a Shadow Twin")
			if not TFStory.board_shadow(sp.foe, hero) and sp.foe != "nightwing":
				fails.append("a boss that isn't a villain: " + sp.foe)
			foes.append(sp.foe)
			if fails.is_empty():
				ok += 1
			else:
				bad += 1
				print("FAIL ", hero, ": ", ", ".join(fails))
		print(hero, " -> ", foes)
	print("villain bosses: %d passed, %d failed" % [ok, bad])
	quit(1 if bad else 0)
