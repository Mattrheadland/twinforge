class_name TFOutcome
extends RefCounted
## Port of src/logic/outcome.js: what a finished battle does to the save, and how to retry it.
## A win adds stars and XP. A loss only counts the battle: it never takes stars, XP, levels,
## campaign spaces or run progress away. A retry is a fresh battle against the same foe.


## data: {progress, player} (save.data.progress / save.data.player).
## Returns {progress, player, stars} as new dictionaries.
static func settle_battle(data: Dictionary, state: Dictionary) -> Dictionary:
	var progress: Dictionary = TFUtil.dict_or_empty(data.get("progress"))
	var player = data.get("player")
	var p := progress.duplicate(true)
	p["battles"] = TFUtil.jor(progress.get("battles"), 0) + 1
	var stars := 0
	var pl = player
	if TFBattle._is(state.get("result"), "win"):
		stars = TFBattle.stars_for(state)
		p["wins"] = TFUtil.jor(p.get("wins"), 0) + 1
		p["stars"] = TFUtil.jor(p.get("stars"), 0) + stars
		pl = TFProgression.award_xp(player, TFProgression.xp_for_win(stars)).player
		p.erase("lossStreak")
	else:
		var prev = progress.get("lossStreak")
		var same: bool = TFUtil.truthy(prev) and prev is Dictionary and TFUtil.eq(prev.get("foeId"), state.get("foeId"))
		p["lossStreak"] = {"foeId": state.get("foeId"), "n": prev.n + 1 if same else 1}
	return {"progress": p, "player": pl, "stars": stars}


## The `stop` that restarts the same fight: same foe, arena, giant size, and where it came from.
static func retry_stop(state: Dictionary) -> Dictionary:
	var out := {}
	# JS leaves undefined fields out of the stop; so do we
	for k in ["foeId", "arenaId"]:
		if state.has(k):
			out[k] = state[k]
	out.merge({
		"boss": TFUtil.truthy(state.get("boss")),
		"scale": TFUtil.jor(state.get("foeScale"), null),
		"kind": TFUtil.jor(state.get("from"), null),
	})
	if state.has("at"):
		out["at"] = state.at
	out["mode"] = TFUtil.jor(state.get("runMode"), null)
	return out


## Starting energy a retry against this foe gets (0 or RULES.retryHand.energy, never more).
static func retry_hand(progress: Variant, foe_id: Variant) -> int:
	var ls = progress.get("lossStreak") if progress is Dictionary else null
	if ls is Dictionary and TFUtil.eq(ls.get("foeId"), foe_id) and TFUtil.is_num(ls.get("n")) and ls.n >= TFBattle.RULES.retryHand.after:
		return TFBattle.RULES.retryHand.energy
	return 0


## A fresh battle for a retry (what startBattle builds from retry_stop).
static func retry_battle(state: Dictionary, chars: Dictionary, progress: Variant = null) -> Dictionary:
	var st := retry_stop(state)
	var opts := {"chars": chars, "boss": st.boss, "startEnergy": retry_hand(progress, st.get("foeId"))}
	for pair in [["heroId", state], ["foeId", st], ["arenaId", st], ["pathway", state]]:
		if pair[1].has(pair[0]):
			opts[pair[0]] = pair[1][pair[0]]
	return TFBattle.create_battle(opts)
