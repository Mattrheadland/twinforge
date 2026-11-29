class_name TFFirstSession
extends RefCounted
## Port of src/logic/first-session.js: the very first session's guided battle.
## The guided battle can't be lost: the foe has less health, hits softly, never charges
## its meter, and "gets tired" rather than knocking the hero out (hero health stops at 1).

const FIRST_BATTLE := {"heroId": "rex", "foeId": "tree", "arenaId": "bedroom"}

## Guided-battle rules, read by core/battle.gd when a battle has `guided: true`.
const GUIDED := {"foeHp": 0.5, "foePower": 0.5, "heroFloor": 1}

## Spoken coaching for the guided battle, by what the helper hand points at.
const COACH := {
	"power": "Tap the glowing button to attack!",
	"quick": "Tap the glowing button to attack!",
	"special": "Your power is full! Tap the star for a super move!",
	"guard": "Watch out! Tap the shield to block!",
	"win": "You did it! You won your first battle!",
}


## A first session: never fought, no fight saved, and the only player on the device.
static func is_first_session(data: Variant, player_count: Variant = 1) -> bool:
	if not TFUtil.truthy(data) or not (data is Dictionary):
		return false
	if TFUtil.truthy(data.get("battle")) or TFUtil.to_num(player_count) > 1:
		return false
	var p: Dictionary = TFUtil.dict_or_empty(TFUtil.jor(data.get("progress"), {}))
	return TFUtil.to_i32(p.get("battles")) == 0 and TFUtil.to_i32(p.get("wins")) == 0
