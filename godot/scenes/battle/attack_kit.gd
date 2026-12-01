# Every toy's attacks, each with its own body motion and its own hit (Matt,
# Nov 30: "The animation and motions should all be unique for the attack").
#
# A recipe says, per move: how the body moves (a keyframed motion: bite, tail
# whip, stomp, pounce, belly flop, throw, cast, howl...), how the move reaches
# the foe (melee contact, a thrown prop, a wave along the floor, lightning,
# sound rings, something dropping from the sky, a gravity lift), and what the
# hit looks like (scenes/battle/attack_fx.gd). Super moves are whole little
# scenes of their own, one per toy, instead of the old shared charge-ball and
# beam.
#
# Motions ride the fighter's pose-offset layer (Fighter.drive, D[side].px), so
# the joint springs still give every swing its weight and settle. battle.gd
# calls run() / special() and keeps the rules, health bars, words and camera.
class_name AttackKit

# ---------------------------------------------------------------- recipes
# motion: see motion(). reach: melee | throw | sky | ground | wave | beam |
# cone | breath | lift | tongue | swarm | parrot | corkscrew. fx: hit kinds
# (AttackFx.hit). prop/path/n: what flies, how, how many.
const MOVES := {
	"rex": {
		"Tail Whip": {"motion": "tail_whip", "reach": "melee", "fx": ["whap"]},
		"Chomp": {"motion": "bite", "reach": "melee", "fx": ["chomp"]},
		"Stomp Quake": {"motion": "stomp", "reach": "ground", "fx": ["quake"]},
		"Dino Dash": {"motion": "ram", "reach": "melee", "fx": ["ram"]},
	},
	"tree": {
		"Branch Swat": {"motion": "sweep", "reach": "melee", "fx": ["wood"], "heavy": true},
		"Root Grab": {"motion": "plunge", "reach": "ground", "fx": ["roots"], "lift": 0.45},
		"Thorn Volley": {"motion": "throw3", "reach": "throw", "prop": "thorn", "path": "line", "n": 3, "fx": ["thorns"], "speed": 14.0},
		"Lantern Glare": {"motion": "lantern", "reach": "cone", "fx": ["glare"]},
	},
	"rockfish": {
		"Gauntlet Punch": {"motion": "punch", "reach": "melee", "fx": ["pow", "clang"]},
		"Twin Cannon Blast": {"motion": "twin", "reach": "throw", "prop": "water", "path": "line", "n": 2, "fx": ["splash"], "speed": 13.0},
		"Riptide Hook": {"motion": "hook", "reach": "melee", "fx": ["sweep", "splash"]},
		"Depth Charge": {"motion": "lob", "reach": "throw", "prop": "barrel", "path": "lob", "fx": ["boom", "splash"], "spin": Vector3(0, 0, 9)},
	},
	"arthur": {
		"Sword Swipe": {"motion": "chop", "reach": "melee", "fx": ["slash"]},
		"Knight's Charge": {"motion": "lance", "reach": "melee", "fx": ["ram"]},
		"Shield Bash": {"motion": "bash", "reach": "melee", "fx": ["clang"]},
		"Starfall Strike": {"motion": "leap_strike", "reach": "melee", "fx": ["stars", "slash"]},
	},
	"witch": {
		"Spark Zap": {"motion": "zap", "reach": "beam", "fx": ["zap"]},
		"Cauldron Splash": {"motion": "lob", "reach": "throw", "prop": "potion", "path": "lob", "fx": ["goo"], "spin": Vector3(0, 0, 12)},
		"Broom Swoop": {"motion": "swoop", "reach": "melee", "fx": ["wind", "pow"]},
		"Hex Swirl": {"motion": "twirl_cast", "reach": "corkscrew", "fx": ["hex"]},
	},
	"nightwing": {
		"Shadow Claw": {"motion": "claw", "reach": "melee", "fx": ["claw", "shadow"]},
		"Flame Dance": {"motion": "dance", "reach": "swarm", "prop": "ember", "n": 3, "fx": ["fire"]},
		"Shadow Dive": {"motion": "dive", "reach": "melee", "fx": ["shadow", "ram"]},
		"Ember Rain": {"motion": "summon", "reach": "sky", "prop": "ember", "n": 4, "fx": ["fire"]},
	},
	"roo": {
		"Zoomies": {"motion": "zoomies", "reach": "melee", "fx": ["bonk"]},
		"Big Bark": {"motion": "bark", "reach": "wave", "n": 2, "fx": ["bark"]},
		"Pounce": {"motion": "pounce", "reach": "melee", "fx": ["paws"]},
		"Tail Spin": {"motion": "spin", "reach": "melee", "fx": ["whap", "stars"]},
	},
	"bass": {
		"Tail Flop": {"motion": "tail_slap", "reach": "melee", "fx": ["whap", "bubbles"], "small": true},
		"Walk-By Serenade": {"motion": "sing", "reach": "swarm", "prop": "note", "n": 4, "fx": ["notes"]},
		"Flip Flop Splash": {"motion": "flop", "reach": "melee", "fx": ["splash"]},
		"Bass Drop": {"motion": "drop", "reach": "ground", "fx": ["notes", "quake"], "wave_col": "#FFC914"},
	},
	"crookhook": {
		"Hook Swipe": {"motion": "claw", "reach": "melee", "fx": ["slash", "clang"]},
		"Squawks Attack": {"motion": "point", "reach": "parrot", "fx": ["feathers"]},
		"Anchor Drop": {"motion": "summon", "reach": "sky", "prop": "anchor", "n": 1, "fx": ["anchor"], "drop_h": 7.0, "scale": 3.2, "spin": Vector3(0, 2.5, 0)},
		"Cutlass Twirl": {"motion": "spin", "reach": "melee", "fx": ["x_slash"]},
	},
	"jackknife": {
		"Rattle Kick": {"motion": "kick", "reach": "melee", "fx": ["bone", "pow"]},
		"Pumpkin Toss": {"motion": "throw", "reach": "throw", "prop": "pumpkin", "path": "lob", "fx": ["pumpkin"], "spin": Vector3(4, 0, 10)},
		"Scarecrow Spin": {"motion": "spin", "reach": "melee", "fx": ["whap", "leaves"]},
		"Jack-o'-Blast": {"motion": "roar", "reach": "breath", "fx": ["fire", "pumpkin"]},
	},
	"wolfgang": {
		"Paw Swat": {"motion": "claw", "reach": "melee", "fx": ["claw"]},
		"Howl": {"motion": "howl", "reach": "wave", "n": 3, "fx": ["howl"]},
		"Moon Pounce": {"motion": "moon_pounce", "reach": "melee", "fx": ["x_slash", "stars"]},
		"Thunder Paws": {"motion": "stomp2", "reach": "ground", "fx": ["quake", "zap"], "wave_col": "#7FD8FF"},
	},
	"payne": {
		"Halberd Sweep": {"motion": "sweep", "reach": "melee", "fx": ["sweep", "plasma"]},
		"Gravity Grip": {"motion": "grip", "reach": "lift", "fx": ["gravity", "quake"]},
		"Plasma Volley": {"motion": "volley", "reach": "throw", "prop": "bolt", "path": "line", "n": 3, "fx": ["plasma"], "speed": 18.0},
		"Meteor Call": {"motion": "summon", "reach": "sky", "prop": "rock", "n": 1, "fx": ["meteor"], "trail": "fire", "scale": 2.4},
	},
	# board minions: smaller toys, same idea
	"rexlet": {
		"Nibble": {"motion": "nibble", "reach": "melee", "fx": ["chomp"], "small": true},
		"Pebble Pop": {"motion": "spit", "reach": "throw", "prop": "pebble", "path": "lob", "fx": ["bonk"]},
		"Little Stomp": {"motion": "stomp", "reach": "ground", "fx": ["quake"], "small": true},
		"Head Bonk": {"motion": "ram", "reach": "melee", "fx": ["bonk"]},
	},
	"sprout": {
		"Twig Poke": {"motion": "punch", "reach": "melee", "fx": ["wood"], "small": true},
		"Root Trip": {"motion": "plunge", "reach": "ground", "fx": ["roots"], "lift": 0.3},
		"Seed Spit": {"motion": "spit2", "reach": "throw", "prop": "seed", "path": "line", "n": 2, "fx": ["leaves", "pow"], "speed": 12.0},
		"Leaf Whirl": {"motion": "spin", "reach": "melee", "fx": ["leaves", "whap"]},
	},
	"minnow": {
		"Fin Slap": {"motion": "tail_slap", "reach": "melee", "fx": ["whap", "bubbles"], "small": true},
		"Bubble Shot": {"motion": "spit", "reach": "throw", "prop": "bubble", "path": "lob", "fx": ["bubbles", "splash"], "speed": 5.0, "scale": 3.4},
		"Splash Hop": {"motion": "pounce", "reach": "melee", "fx": ["splash"]},
		"Bubble Ring": {"motion": "twirl_cast", "reach": "swarm", "prop": "bubble", "n": 5, "fx": ["bubbles"], "ring": true},
	},
	"squire": {
		"Wooden Sword": {"motion": "chop", "reach": "melee", "fx": ["wood"], "small": true},
		"Wind-Up Charge": {"motion": "windup", "reach": "melee", "fx": ["ram"]},
		"Pot-Lid Bash": {"motion": "bash", "reach": "melee", "fx": ["clang"]},
		"Spring Bounce": {"motion": "bounce", "reach": "melee", "fx": ["spring"]},
	},
	"frog": {
		"Tongue Flick": {"motion": "tongue", "reach": "tongue", "fx": ["pow"]},
		"Mud Blob": {"motion": "lob", "reach": "throw", "prop": "mud", "path": "lob", "fx": ["mud"], "spin": Vector3(3, 2, 8)},
		"Lily Leap": {"motion": "leap", "reach": "melee", "fx": ["splash"]},
		"Firefly Swarm": {"motion": "point", "reach": "swarm", "prop": "firefly", "n": 5, "fx": ["fireflies"]},
	},
	"imp": {
		"Scratch": {"motion": "claw", "reach": "melee", "fx": ["claw"], "small": true},
		"Shadow Ball": {"motion": "throw", "reach": "throw", "prop": "shadow", "path": "line", "fx": ["shadow"], "speed": 9.0, "trail": "shadow"},
		"Sneaky Swipe": {"motion": "sneak", "reach": "melee", "fx": ["claw", "shadow"]},
		"Gloom Rain": {"motion": "summon", "reach": "sky", "prop": "drip", "n": 4, "fx": ["gloom"], "scale": 1.6},
	},
	"bones": {
		"Bone Bonk": {"motion": "slam", "reach": "melee", "fx": ["bone", "bonk"]},
		"Rattle Roll": {"motion": "roll", "reach": "melee", "fx": ["bone"]},
		"Bone Boomerang": {"motion": "throw", "reach": "throw", "prop": "bone", "path": "boomerang", "fx": ["bone"], "spin": Vector3(0, 0, 22)},
		"Grave Rumble": {"motion": "stomp2", "reach": "ground", "fx": ["quake", "bone"], "wave_col": "#B9A9D9"},
	},
	"squirrel": {
		"Tail Flick": {"motion": "tail_whip", "reach": "melee", "fx": ["whap"], "small": true},
		"Acorn Toss": {"motion": "throw", "reach": "throw", "prop": "acorn", "path": "lob", "fx": ["acorn"], "spin": Vector3(5, 3, 9)},
		"Nut Barrage": {"motion": "throw3", "reach": "throw", "prop": "acorn", "path": "line", "n": 3, "fx": ["acorn"], "speed": 12.0, "spin": Vector3(6, 6, 6)},
		"Cheek Puff Pounce": {"motion": "puff_pounce", "reach": "melee", "fx": ["bonk"]},
	},
	"crab": {
		"Pinch": {"motion": "pinch", "reach": "melee", "fx": ["pow"], "small": true},
		"Bubble Burst": {"motion": "spit2", "reach": "throw", "prop": "bubble", "path": "line", "n": 2, "fx": ["bubbles"], "speed": 8.0},
		"Side Scuttle": {"motion": "scuttle", "reach": "melee", "fx": ["claw"]},
		"Sand Burrow": {"motion": "burrow", "reach": "melee", "fx": ["sand"]},
	},
}

static func recipe(toy: String, move: Dictionary) -> Dictionary:
	return MOVES.get(toy, {}).get(String(move.get("name", "")), {})

static func has_special(toy: String) -> bool:
	return SPECIALS.has(toy)

# ---------------------------------------------------------------- context
static func _ctx(b: Node, att: String, def: String) -> Dictionary:
	var gap: float = absf(b.F[def].base_x - b.F[att].base_x) - b.info[att].front - b.info[def].front * 0.6
	return {"gap": maxf(0.3, gap), "h": float(b.info[att].height)}

static func _ease(tw: Tweener, ez: String) -> void:
	var pt := tw as MethodTweener
	match ez:
		"in": pt.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		"out": pt.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		"snap": pt.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"exp": pt.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		"lin": pt.set_trans(Tween.TRANS_LINEAR)
		_: pt.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Play a keyframed body motion on side: each key is [seconds, {channel: value}, ease].
## A key lists the whole pose at that moment (unlisted channels are 0); the
## motion ends back at rest. Returns its length.
static func pose(b: Node, side: String, keys: Array) -> float:
	var tw: Tween = b.create_tween()
	var cur: Dictionary = (b.D[side].get("px", {}) as Dictionary).duplicate()
	var total := 0.0
	for k in keys:
		var dur: float = maxf(0.01, float(k[0]))
		var to: Dictionary = k[1]
		var ez: String = k[2] if k.size() > 2 else ""
		var from := cur
		var chans := {}
		for ch in from:
			chans[ch] = true
		for ch in to:
			chans[ch] = true
		var cl: Array = chans.keys()
		var step := tw.tween_method(func(u: float):
			var p := {}
			for ch in cl:
				p[ch] = lerpf(float(from.get(ch, 0.0)), float(to.get(ch, 0.0)), u)
			b.D[side]["px"] = p, 0.0, 1.0, dur)
		_ease(step, ez)
		cur = to
		total += dur
	tw.tween_callback(func(): b.D[side]["px"] = {})
	return total

# ---------------------------------------------------------------- motions
## A move's body motion: {keys, hits (seconds into the motion where the move
## connects or lets go), total}.
static func motion(name: String, c: Dictionary) -> Dictionary:
	var g: float = c.gap
	var k: Array
	var hits: Array
	match name:
		"bite":   # rear back mouth wide, lunge, snap shut, thrash
			k = [[0.22, {"lean": -0.3, "head": 0.45, "jaw": 1.0, "squash": -0.1, "fwd": -0.15}],
				[0.15, {"lean": 0.7, "head": -0.2, "jaw": 1.0, "fwd": g}, "in"],
				[0.06, {"lean": 0.85, "head": -0.35, "jaw": -0.2, "fwd": g + 0.05, "squash": -0.05}, "in"],
				[0.1, {"lean": 0.7, "head": -0.25, "jaw": -0.2, "fwd": g, "yaw": 0.3}],
				[0.1, {"lean": 0.7, "head": -0.25, "jaw": -0.2, "fwd": g, "yaw": -0.3}],
				[0.1, {"lean": 0.6, "head": -0.2, "jaw": 0.0, "fwd": g, "yaw": 0.15}],
				[0.45, {}]]
			hits = [0.43]
		"nibble":   # three quick little bites
			k = [[0.14, {"lean": -0.15, "head": 0.3, "jaw": 0.8, "fwd": g * 0.6}],
				[0.08, {"lean": 0.5, "head": -0.2, "jaw": 0.0, "fwd": g}, "in"],
				[0.08, {"lean": 0.3, "head": 0.2, "jaw": 0.8, "fwd": g * 0.9}],
				[0.08, {"lean": 0.55, "head": -0.2, "jaw": 0.0, "fwd": g}, "in"],
				[0.08, {"lean": 0.3, "head": 0.2, "jaw": 0.8, "fwd": g * 0.9}],
				[0.08, {"lean": 0.6, "head": -0.25, "jaw": 0.0, "fwd": g}, "in"],
				[0.35, {}]]
			hits = [0.54]
		"tail_whip":   # turn away, spin the tail through, come round
			k = [[0.2, {"yaw": -0.5, "twist": -0.9, "fwd": g * 0.5, "squash": -0.06}],
				[0.14, {"yaw": PI, "twist": 0.6, "tail": -1.3, "fwd": g * 0.75, "lean": 0.2}, "in"],
				[0.16, {"yaw": TAU, "tail": -0.4, "fwd": g * 0.6}, "out"],
				[0.4, {"yaw": TAU}]]
			hits = [0.34]
		"stomp":   # rock left, right, then a big jump and slam
			k = [[0.16, {"hop": 0.22, "roll": 0.18, "arm_f": 0.5, "lean": -0.1}, "out"],
				[0.1, {"hop": 0.0, "roll": 0.18, "squash": -0.12}, "in"],
				[0.16, {"hop": 0.26, "roll": -0.18, "arm_b": 0.5, "lean": -0.1}, "out"],
				[0.1, {"hop": 0.0, "roll": -0.18, "squash": -0.12}, "in"],
				[0.3, {"hop": 1.0, "lean": -0.3, "arm_f": 1.4, "arm_b": 1.4, "squash": 0.15, "jaw": 0.6, "head": 0.3}, "out"],
				[0.14, {"hop": 0.0, "lean": 0.5, "squash": -0.32, "arm_f": -0.2, "jaw": 0.8}, "in"],
				[0.3, {"lean": 0.4, "squash": -0.15}],
				[0.4, {}]]
			hits = [0.96]
		"stomp2":   # two heavy forepaw stomps (wolf, skeleton)
			k = [[0.2, {"hop": 0.45, "lean": -0.35, "arm_f": 2.0, "arm_b": 1.6, "squash": 0.1}, "out"],
				[0.1, {"hop": 0.0, "lean": 0.45, "arm_f": -0.3, "arm_b": -0.2, "squash": -0.25}, "in"],
				[0.18, {"hop": 0.55, "lean": -0.4, "arm_f": 2.2, "arm_b": 2.0, "squash": 0.12}, "out"],
				[0.1, {"hop": 0.0, "lean": 0.55, "arm_f": -0.4, "arm_b": -0.4, "squash": -0.3}, "in"],
				[0.3, {"lean": 0.4, "squash": -0.12}],
				[0.35, {}]]
			hits = [0.3, 0.58]
		"ram":   # head down, scrape the ground twice, charge, bounce off
			k = [[0.14, {"lean": 0.6, "head": -0.4, "squash": -0.15, "fwd": -0.25}],
				[0.1, {"lean": 0.6, "head": -0.4, "fwd": -0.38, "hop": 0.1}],
				[0.1, {"lean": 0.6, "head": -0.4, "fwd": -0.3}],
				[0.1, {"lean": 0.6, "head": -0.4, "fwd": -0.42, "hop": 0.1}],
				[0.18, {"lean": 0.95, "head": -0.5, "fwd": g + 0.1, "squash": 0.08}, "in"],
				[0.14, {"lean": -0.2, "head": 0.2, "fwd": g - 0.6, "hop": 0.5, "pitch": 0.35}, "out"],
				[0.14, {"fwd": g - 0.9, "hop": 0.0}, "in"],
				[0.4, {}]]
			hits = [0.62]
		"punch":   # wind the arm back, a straight punch, hold it
			k = [[0.2, {"twist": -1.0, "arm_f": -0.8, "lean": -0.15, "squash": -0.08, "fwd": g * 0.4}],
				[0.1, {"twist": 1.2, "arm_f": 1.8, "arm_b": -0.3, "lean": 0.45, "fwd": g}, "in"],
				[0.2, {"twist": 1.0, "arm_f": 1.6, "lean": 0.4, "fwd": g}],
				[0.4, {}]]
			hits = [0.3]
		"hook":   # a spinning uppercut hook
			k = [[0.22, {"twist": -1.2, "arm_f": -0.6, "squash": -0.2, "lean": 0.3, "fwd": g * 0.7}],
				[0.12, {"twist": 0.8, "yaw": 0.9, "arm_f": 2.6, "hop": 0.45, "squash": 0.15, "lean": -0.2, "fwd": g}, "out"],
				[0.16, {"yaw": 1.2, "arm_f": 2.4, "hop": 0.5, "fwd": g}],
				[0.22, {"yaw": 0.4, "hop": 0.0, "squash": -0.15, "fwd": g * 0.6}, "in"],
				[0.3, {}]]
			hits = [0.34]
		"chop":   # sword overhead, chop straight down
			k = [[0.24, {"arm_f": 2.6, "arm_b": 1.0, "twist": -0.5, "lean": -0.25, "squash": 0.08, "fwd": g * 0.6}],
				[0.1, {"arm_f": -0.3, "arm_b": 0.0, "twist": 0.8, "lean": 0.6, "fwd": g, "squash": -0.1}, "in"],
				[0.2, {"arm_f": -0.2, "twist": 0.7, "lean": 0.55, "fwd": g}],
				[0.4, {}]]
			hits = [0.34]
		"sweep":   # a big flat swing right across
			k = [[0.26, {"twist": -1.3, "arm_out": 1.0, "arm_f": 1.0, "lean": -0.1, "fwd": g * 0.7}],
				[0.13, {"twist": 1.4, "yaw": 0.5, "arm_out": 1.0, "arm_f": 1.1, "lean": 0.3, "fwd": g}, "in"],
				[0.18, {"twist": 1.2, "yaw": 0.6, "arm_out": 0.6, "fwd": g}],
				[0.45, {}]]
			hits = [0.39]
		"lance":   # lowered blade, gallop in
			k = [[0.2, {"lean": 0.4, "arm_f": 1.4, "squash": -0.12, "fwd": -0.35}],
				[0.3, {"lean": 0.55, "arm_f": 1.5, "fwd": g + 0.15}, "in"],
				[0.15, {"lean": 0.4, "arm_f": 1.3, "fwd": g + 0.05}],
				[0.45, {}]]
			hits = [0.5]
		"bash":   # shield arm forward, shoulder into them with a hop
			k = [[0.2, {"twist": -0.9, "arm_b": 1.5, "lean": -0.1, "fwd": g * 0.3}],
				[0.12, {"twist": 0.5, "arm_b": 1.7, "lean": 0.5, "fwd": g, "hop": 0.15}, "in"],
				[0.12, {"twist": 0.4, "arm_b": 1.5, "lean": 0.4, "fwd": g + 0.15, "hop": 0.0}],
				[0.4, {}]]
			hits = [0.32]
		"leap_strike":   # jump high, sword up, crash down with a star
			k = [[0.18, {"squash": -0.25, "arm_f": 0.6, "fwd": g * 0.2}],
				[0.26, {"hop": 1.7, "arm_f": 2.8, "lean": -0.3, "squash": 0.15, "fwd": g * 0.7}, "out"],
				[0.14, {"hop": 0.0, "arm_f": -0.3, "lean": 0.7, "squash": -0.3, "fwd": g}, "in"],
				[0.25, {"lean": 0.5, "arm_f": -0.2, "fwd": g, "squash": -0.1}],
				[0.4, {}]]
			hits = [0.58]
		"spin":   # wind up, a double spin into them
			k = [[0.18, {"twist": -0.8, "arm_out": 1.0, "squash": -0.1, "fwd": g * 0.2}],
				[0.42, {"yaw": TAU * 2.0, "arm_out": 1.2, "fwd": g, "hop": 0.15}, "lin"],
				[0.25, {"yaw": TAU * 2.0, "arm_out": 0.4, "fwd": g * 0.4}],
				[0.3, {"yaw": TAU * 2.0}]]
			hits = [0.45]
		"pounce":   # crouch, leap in an arc, land on them
			k = [[0.25, {"squash": -0.28, "lean": 0.4, "head": -0.1, "fwd": -0.15}],
				[0.2, {"hop": 1.3, "lean": 0.1, "pitch": -0.25, "squash": 0.18, "arm_f": 1.2, "fwd": g * 0.55}, "out"],
				[0.16, {"hop": 0.0, "lean": 0.6, "pitch": -0.1, "squash": -0.3, "arm_f": 0.6, "fwd": g}, "in"],
				[0.2, {"lean": 0.4, "fwd": g, "squash": -0.1}],
				[0.4, {}]]
			hits = [0.61]
		"leap":   # a frog's long, high leap
			k = [[0.22, {"squash": -0.35, "lean": 0.3}],
				[0.26, {"hop": 2.0, "pitch": -0.35, "squash": 0.25, "fwd": g * 0.6}, "out"],
				[0.18, {"hop": 0.0, "pitch": 0.0, "squash": -0.35, "fwd": g}, "in"],
				[0.2, {"squash": -0.1, "fwd": g}],
				[0.4, {}]]
			hits = [0.66]
		"moon_pounce":   # a wolf's big moonlit leap, claws out
			k = [[0.28, {"squash": -0.3, "lean": 0.5, "head": 0.3, "fwd": -0.25}],
				[0.26, {"hop": 2.0, "lean": -0.2, "pitch": 0.3, "arm_f": 2.4, "arm_b": 2.2, "squash": 0.2, "fwd": g * 0.5}, "out"],
				[0.15, {"hop": 0.0, "lean": 0.8, "pitch": -0.3, "arm_f": -0.4, "arm_b": -0.3, "squash": -0.3, "fwd": g}, "in"],
				[0.25, {"lean": 0.5, "fwd": g, "squash": -0.1}],
				[0.4, {}]]
			hits = [0.69]
		"flop":   # jump up and belly-flop flat onto them
			k = [[0.2, {"squash": -0.25}],
				[0.22, {"hop": 1.4, "pitch": -0.6, "fwd": g * 0.5, "squash": 0.1}, "out"],
				[0.18, {"hop": 0.0, "pitch": -1.45, "fwd": g}, "in"],
				[0.25, {"pitch": -1.45, "fwd": g, "squash": -0.2}],
				[0.3, {"hop": 0.5, "pitch": -0.4, "fwd": g * 0.4}, "out"],
				[0.25, {}, "in"]]
			hits = [0.6]
		"tail_slap":   # turn side-on and slap twice with the tail
			k = [[0.2, {"yaw": 1.3, "tail": 0.8, "fwd": g * 0.75, "lean": -0.1}],
				[0.1, {"yaw": 1.5, "tail": -1.4, "fwd": g}, "in"],
				[0.12, {"yaw": 1.4, "tail": 0.9, "fwd": g}],
				[0.1, {"yaw": 1.5, "tail": -1.1, "fwd": g}, "in"],
				[0.4, {}]]
			hits = [0.3]
		"drop":   # leap up high and drop down hard where it stands (bass drop)
			k = [[0.2, {"squash": -0.3}],
				[0.3, {"hop": 1.6, "squash": 0.2, "pitch": 0.2}, "out"],
				[0.12, {"hop": 0.0, "squash": -0.4, "pitch": 0.0}, "in"],
				[0.3, {"squash": -0.15}],
				[0.35, {}]]
			hits = [0.62]
		"throw":   # wind back, throw overarm
			k = [[0.24, {"twist": -1.0, "arm_f": -1.3, "lean": -0.25, "squash": -0.06}],
				[0.1, {"twist": 0.9, "arm_f": 2.2, "lean": 0.35, "squash": 0.05}, "in"],
				[0.25, {"twist": 0.6, "arm_f": 1.2, "lean": 0.2}],
				[0.3, {}]]
			hits = [0.3]
		"throw3":   # three throws in a row, alternating arms
			k = [[0.18, {"twist": -0.9, "arm_f": -1.0, "lean": -0.2}],
				[0.08, {"twist": 0.8, "arm_f": 2.0, "lean": 0.3}, "in"],
				[0.1, {"twist": -0.6, "arm_b": -0.8, "arm_f": 0.6, "lean": -0.1}],
				[0.08, {"twist": 0.6, "arm_b": 2.0, "lean": 0.3}, "in"],
				[0.1, {"twist": -0.8, "arm_f": -0.9, "lean": -0.15}],
				[0.08, {"twist": 0.9, "arm_f": 2.2, "lean": 0.35}, "in"],
				[0.35, {}]]
			hits = [0.24, 0.42, 0.6]
		"lob":   # both arms overhead, heave it in a high arc
			k = [[0.3, {"arm_f": 2.6, "arm_b": 2.6, "lean": -0.35, "squash": 0.1}],
				[0.14, {"arm_f": 1.0, "arm_b": 1.0, "lean": 0.45, "squash": -0.12}, "in"],
				[0.3, {"arm_f": 0.8, "arm_b": 0.8, "lean": 0.3}],
				[0.3, {}]]
			hits = [0.4]
		"twin":   # two cannon shots, a kick back on each
			k = [[0.2, {"arm_f": 1.5, "arm_b": 1.5, "lean": 0.1, "squash": -0.06}],
				[0.06, {"arm_f": 1.9, "arm_b": 1.4, "lean": -0.2, "fwd": -0.18}, "out"],
				[0.14, {"arm_f": 1.5, "arm_b": 1.5, "lean": 0.1}],
				[0.06, {"arm_f": 1.4, "arm_b": 1.9, "lean": -0.22, "fwd": -0.25}, "out"],
				[0.35, {}]]
			hits = [0.24, 0.44]
		"volley":   # three shots, each with a little recoil
			k = [[0.2, {"arm_f": 1.6, "lean": 0.1, "twist": 0.3}],
				[0.05, {"arm_f": 1.9, "lean": -0.12, "fwd": -0.1}, "out"],
				[0.11, {"arm_f": 1.6, "lean": 0.1}],
				[0.05, {"arm_f": 1.9, "lean": -0.12, "fwd": -0.14}, "out"],
				[0.11, {"arm_f": 1.6, "lean": 0.1}],
				[0.05, {"arm_f": 2.0, "lean": -0.15, "fwd": -0.2}, "out"],
				[0.35, {}]]
			hits = [0.22, 0.38, 0.54]
		"zap":   # flick the wand up and point it
			k = [[0.18, {"arm_f": 2.4, "lean": -0.15, "hop": 0.08}],
				[0.07, {"arm_f": 1.5, "lean": 0.3, "twist": 0.5}, "in"],
				[0.35, {"arm_f": 1.5, "lean": 0.25, "twist": 0.4}],
				[0.3, {}]]
			hits = [0.25]
		"twirl_cast":   # a twirl, then both arms out
			k = [[0.36, {"yaw": TAU, "arm_out": 1.0, "arm_f": 1.0, "hop": 0.15}, "lin"],
				[0.1, {"yaw": TAU, "arm_f": 1.8, "arm_b": 1.4, "lean": 0.3}, "in"],
				[0.3, {"yaw": TAU, "arm_f": 1.6, "arm_b": 1.2, "lean": 0.2}],
				[0.3, {"yaw": TAU}]]
			hits = [0.46]
		"point":   # point at the foe
			k = [[0.2, {"arm_f": 1.9, "lean": 0.2, "head": 0.15, "twist": 0.5}],
				[0.5, {"arm_f": 1.8, "lean": 0.15, "twist": 0.4}],
				[0.3, {}]]
			hits = [0.2]
		"summon":   # arms up to the sky, then bring them down
			k = [[0.3, {"arm_f": 2.8, "arm_b": 2.8, "arm_out": 0.6, "lean": -0.3, "head": 0.5, "squash": 0.12}],
				[0.3, {"arm_f": 2.9, "arm_b": 2.9, "arm_out": 0.7, "lean": -0.35, "head": 0.55, "squash": 0.14}],
				[0.14, {"arm_f": 0.8, "arm_b": 0.8, "lean": 0.4, "head": -0.1, "squash": -0.1}, "in"],
				[0.35, {}]]
			hits = [0.35]
		"lantern":   # lift the lantern and lean into the glare
			k = [[0.3, {"arm_f": 2.2, "lean": -0.2, "head": 0.2}],
				[0.1, {"arm_f": 1.7, "lean": 0.3, "twist": 0.4}, "in"],
				[0.5, {"arm_f": 1.7, "lean": 0.3, "twist": 0.4}],
				[0.35, {}]]
			hits = [0.4]
		"plunge":   # arms driven down into the ground
			k = [[0.25, {"arm_f": 2.0, "arm_b": 2.0, "lean": -0.25, "squash": 0.1}],
				[0.12, {"arm_f": -0.8, "arm_b": -0.8, "lean": 0.55, "squash": -0.2}, "in"],
				[0.5, {"arm_f": -0.7, "arm_b": -0.7, "lean": 0.5, "squash": -0.15}],
				[0.4, {}]]
			hits = [0.37]
		"grip":   # reach out, lift them with both hands, slam them down
			k = [[0.25, {"arm_f": 1.7, "arm_b": 1.7, "lean": 0.15, "squash": 0.05}],
				[0.55, {"arm_f": 2.6, "arm_b": 2.6, "lean": -0.25, "head": 0.3}],
				[0.13, {"arm_f": 0.3, "arm_b": 0.3, "lean": 0.55, "squash": -0.15}, "in"],
				[0.35, {}]]
			hits = [0.25, 0.93]
		"roar":   # rear back and roar (or blast) at them
			k = [[0.22, {"lean": 0.2, "head": -0.15, "squash": -0.1}],
				[0.12, {"lean": -0.35, "head": 0.55, "jaw": 1.0, "arm_out": 0.9, "squash": 0.12}, "out"],
				[0.45, {"lean": -0.3, "head": 0.5, "jaw": 0.95, "arm_out": 0.8, "squash": 0.1}],
				[0.35, {}]]
			hits = [0.34]
		"bark":   # two sharp barks, jumping forward on each
			k = [[0.14, {"lean": 0.2, "head": -0.1, "squash": -0.12}],
				[0.08, {"lean": -0.2, "head": 0.35, "jaw": 1.0, "hop": 0.25, "fwd": 0.15}, "out"],
				[0.14, {"lean": 0.2, "head": -0.1, "squash": -0.12, "hop": 0.0, "fwd": 0.1}, "in"],
				[0.08, {"lean": -0.25, "head": 0.4, "jaw": 1.0, "hop": 0.3, "fwd": 0.3}, "out"],
				[0.2, {"jaw": 0.4, "hop": 0.0, "fwd": 0.25}, "in"],
				[0.35, {}]]
			hits = [0.22, 0.44]
		"howl":   # crouch, then point the nose at the moon and howl
			k = [[0.3, {"lean": 0.25, "head": -0.2, "squash": -0.12}],
				[0.2, {"lean": -0.55, "head": 0.95, "jaw": 0.9, "arm_out": 0.5, "squash": 0.15, "hop": 0.1}, "out"],
				[0.7, {"lean": -0.5, "head": 0.9, "jaw": 0.85, "arm_out": 0.4, "squash": 0.13}],
				[0.4, {}]]
			hits = [0.5]
		"claw":   # claws up high, rake down across them
			k = [[0.2, {"arm_f": 2.4, "twist": -0.6, "lean": -0.2, "fwd": g * 0.6}],
				[0.09, {"arm_f": -0.4, "twist": 1.0, "lean": 0.55, "fwd": g}, "in"],
				[0.2, {"arm_f": -0.3, "twist": 0.8, "lean": 0.5, "fwd": g}],
				[0.4, {}]]
			hits = [0.29]
		"pinch":   # claw opens, snaps shut twice
			k = [[0.16, {"arm_f": 1.6, "arm_out": 0.8, "lean": 0.1, "fwd": g * 0.7}],
				[0.07, {"arm_f": 1.2, "arm_out": -0.2, "lean": 0.45, "fwd": g}, "in"],
				[0.1, {"arm_f": 1.6, "arm_out": 0.8, "lean": 0.3, "fwd": g}],
				[0.07, {"arm_f": 1.2, "arm_out": -0.2, "lean": 0.5, "fwd": g}, "in"],
				[0.35, {}]]
			hits = [0.23]
		"kick":   # lean back, kick out
			k = [[0.18, {"lean": -0.45, "squash": -0.08, "fwd": g * 0.3, "arm_out": 0.6}],
				[0.1, {"lean": -0.55, "fwd": g, "hop": 0.15, "arm_out": 0.8}, "in"],
				[0.15, {"lean": -0.45, "fwd": g, "hop": 0.0}],
				[0.35, {}]]
			hits = [0.28]
		"roll":   # curl up and roll in
			k = [[0.16, {"squash": -0.2, "lean": 0.5}],
				[0.36, {"pitch": -TAU, "hop": 0.5, "squash": -0.25, "fwd": g}, "lin"],
				[0.14, {"pitch": -TAU, "fwd": g * 0.8}],
				[0.35, {"pitch": -TAU}]]
			hits = [0.5]
		"dive":   # up and back, then swoop down onto them
			k = [[0.25, {"hop": 1.5, "fwd": -0.3, "lean": -0.3, "squash": 0.1, "arm_f": 1.5, "arm_b": 1.5}, "out"],
				[0.16, {"hop": 0.2, "fwd": g, "lean": 0.8, "pitch": -0.5, "arm_f": 2.0}, "in"],
				[0.12, {"hop": 0.0, "pitch": 0.0, "lean": 0.4, "fwd": g, "squash": -0.25}],
				[0.4, {}]]
			hits = [0.41]
		"swoop":   # a low fast swoop along the floor (broom)
			k = [[0.22, {"hop": 0.9, "fwd": -0.3, "lean": 0.2, "pitch": 0.2}, "out"],
				[0.18, {"hop": 0.35, "fwd": g + 0.3, "lean": 0.5, "pitch": -0.35}, "in"],
				[0.18, {"hop": 0.6, "fwd": g * 0.6, "lean": 0.1, "pitch": 0.1}, "out"],
				[0.35, {}, "in"]]
			hits = [0.38]
		"sneak":   # shrink low, zip past, swipe from behind
			k = [[0.18, {"squash": -0.35, "lean": 0.5}],
				[0.14, {"squash": -0.3, "lean": 0.6, "fwd": g + 0.9}, "in"],
				[0.12, {"squash": 0.0, "yaw": PI, "fwd": g + 0.9, "arm_f": 2.2}],
				[0.08, {"yaw": PI, "fwd": g + 0.8, "arm_f": -0.4, "lean": 0.5}, "in"],
				[0.25, {"yaw": TAU, "fwd": g * 0.5}],
				[0.3, {"yaw": TAU}]]
			hits = [0.52]
		"dance":   # sway and stamp to a beat, flinging flames
			k = [[0.18, {"hop": 0.18, "roll": 0.2, "yaw": 0.4, "arm_out": 0.9, "arm_f": 1.4}, "out"],
				[0.18, {"hop": 0.0, "roll": -0.2, "yaw": -0.4, "arm_out": 0.9, "arm_b": 1.4}, "in"],
				[0.18, {"hop": 0.2, "roll": 0.2, "yaw": 0.4, "arm_out": 1.0, "arm_f": 1.6}, "out"],
				[0.18, {"hop": 0.0, "roll": 0.0, "yaw": 0.0, "arm_f": 1.8, "arm_b": 1.8, "lean": 0.3}, "in"],
				[0.35, {}]]
			hits = [0.18, 0.36, 0.54]
		"sing":   # sway side to side singing, head turned out
			k = [[0.2, {"roll": 0.15, "yaw": 0.35, "jaw": 0.7, "look": 0.4, "hop": 0.08}],
				[0.2, {"roll": -0.15, "yaw": -0.1, "jaw": 0.2, "look": 0.4}],
				[0.2, {"roll": 0.15, "yaw": 0.35, "jaw": 0.8, "look": 0.4, "hop": 0.08}],
				[0.2, {"roll": -0.15, "yaw": -0.1, "jaw": 0.3, "look": 0.4}],
				[0.3, {}]]
			hits = [0.1, 0.3, 0.5, 0.7]
		"zoomies":   # zig-zag dash about, then crash into them
			k = [[0.12, {"fwd": g * 0.4, "hop": 0.15, "yaw": 0.4, "lean": 0.3}, "out"],
				[0.12, {"fwd": g * 0.05, "hop": 0.0, "yaw": -0.4, "lean": 0.3}],
				[0.12, {"fwd": g * 0.7, "hop": 0.18, "yaw": 0.4, "lean": 0.3}, "out"],
				[0.12, {"fwd": g * 0.3, "hop": 0.0, "yaw": -0.4, "lean": 0.3}],
				[0.1, {"fwd": g, "lean": 0.6, "yaw": 0.0}, "in"],
				[0.4, {}]]
			hits = [0.58]
		"scuttle":   # side-on scuttle in, then a pincer swipe
			k = [[0.09, {"yaw": 1.5, "fwd": g * 0.25, "roll": 0.15, "hop": 0.08}],
				[0.09, {"yaw": 1.5, "fwd": g * 0.5, "roll": -0.15, "hop": 0.0}],
				[0.09, {"yaw": 1.5, "fwd": g * 0.75, "roll": 0.15, "hop": 0.08}],
				[0.1, {"yaw": 0.6, "fwd": g, "roll": 0.0, "lean": 0.4, "arm_f": 1.8}, "in"],
				[0.4, {}]]
			hits = [0.37]
		"burrow":   # dig down, travel under the floor, pop up under them
			k = [[0.2, {"squash": -0.3, "lean": 0.6}],
				[0.15, {"hop": -1.4, "lean": 0.6}, "in"],
				[0.3, {"hop": -1.4, "fwd": g, "lean": 0.6}],
				[0.12, {"hop": 0.7, "fwd": g, "lean": -0.2, "squash": 0.2, "arm_f": 2.0}, "out"],
				[0.2, {"hop": 0.0, "fwd": g, "squash": -0.15}, "in"],
				[0.4, {}]]
			hits = [0.77]
		"tongue":   # puff up, then the tongue shoots out
			k = [[0.18, {"lean": -0.15, "head": 0.2, "squash": -0.1}],
				[0.08, {"lean": 0.3, "head": -0.1, "jaw": 0.8}, "in"],
				[0.35, {"lean": 0.3, "jaw": 0.8}],
				[0.3, {}]]
			hits = [0.26]
		"spit":   # a quick spit / pop
			k = [[0.16, {"lean": -0.2, "head": 0.25, "squash": 0.1}],
				[0.06, {"lean": 0.3, "head": -0.15, "jaw": 0.7}, "in"],
				[0.3, {"lean": 0.2}],
				[0.3, {}]]
			hits = [0.22]
		"spit2":
			k = [[0.14, {"lean": -0.2, "head": 0.25, "squash": 0.1}],
				[0.06, {"lean": 0.3, "head": -0.15, "jaw": 0.7}, "in"],
				[0.12, {"lean": -0.15, "head": 0.2, "squash": 0.08}],
				[0.06, {"lean": 0.35, "head": -0.15, "jaw": 0.7}, "in"],
				[0.3, {}]]
			hits = [0.2, 0.38]
		"slam":   # club overhead, bonk straight down
			k = [[0.25, {"arm_f": 2.8, "lean": -0.3, "hop": 0.15, "fwd": g * 0.6}],
				[0.1, {"arm_f": 0.2, "lean": 0.7, "hop": 0.0, "fwd": g}, "in"],
				[0.2, {"arm_f": 0.3, "lean": 0.6, "fwd": g}],
				[0.4, {}]]
			hits = [0.35]
		"bounce":   # boing, boing, BOING onto them
			k = [[0.12, {"squash": -0.3}],
				[0.22, {"hop": 0.8, "squash": 0.25, "fwd": g * 0.3}, "out"],
				[0.16, {"hop": 0.0, "squash": -0.3, "fwd": g * 0.45}, "in"],
				[0.24, {"hop": 1.3, "squash": 0.25, "fwd": g * 0.75}, "out"],
				[0.16, {"hop": 0.0, "squash": -0.35, "fwd": g, "lean": 0.3}, "in"],
				[0.4, {}]]
			hits = [0.9]
		"windup":   # crank the key, then rattle forward
			k = [[0.12, {"twist": -0.9, "squash": -0.1}],
				[0.1, {"twist": 0.5}],
				[0.12, {"twist": -1.0, "squash": -0.12}],
				[0.1, {"twist": 0.5}],
				[0.26, {"lean": 0.55, "arm_f": 1.5, "fwd": g + 0.1}, "in"],
				[0.15, {"lean": 0.4, "arm_f": 1.3, "fwd": g}],
				[0.4, {}]]
			hits = [0.7]
		"puff_pounce":   # cheeks puff up, then a pounce
			k = [[0.25, {"squash": 0.22, "arm_out": 0.8, "head": 0.2}],
				[0.15, {"squash": -0.3, "lean": 0.4}],
				[0.2, {"hop": 1.1, "squash": 0.2, "fwd": g * 0.55, "pitch": -0.2}, "out"],
				[0.14, {"hop": 0.0, "squash": -0.3, "fwd": g, "lean": 0.5}, "in"],
				[0.4, {}]]
			hits = [0.74]
		_:
			return motion("punch", c)
	var total := 0.0
	for kk in k:
		total += float(kk[0])
	return {"keys": k, "hits": hits, "total": total}

# ---------------------------------------------------------------- a move
## Play one of the toy's attacks from its recipe. Mirrors battle._attack:
## the hit goes through battle._impact (light, word, shake, hit-stop) with the
## move's own effect, and apply runs once, on the last hit.
static func run(b: Node, att: String, def: String, move: Dictionary, r: Dictionary, dmg: Dictionary, apply: Callable, power: float) -> void:
	var col := Color(move.get("color", "#FF7A1A"))
	var c := _ctx(b, att, def)
	var mo := motion(String(r.get("motion", "punch")), c)
	var mv := move.duplicate()
	mv["afx"] = r.get("fx", ["pow"])
	mv["sig"] = ""
	if String(mv.get("word", "")) == "":
		mv["word"] = HIT_WORDS.get(String(move.get("name", "")), "")
	if r.get("small", false):
		power *= 0.85
	b.set_shot("attack", att)
	var name := String(move.get("name", ""))
	if name != "" and not r.get("quiet", false) and String(move.get("word", "")).to_upper().trim_suffix("!") != name.to_upper():
		b.word(name.to_upper() + "!", b._head(att), col, 0.8, 1.0)
	pose(b, att, mo.keys)
	var hits: Array = mo.hits
	var reach := String(r.get("reach", "melee"))
	var n := int(r.get("n", hits.size()))
	if reach in ["swarm", "sky"] or (reach in ["throw", "wave"] and hits.size() == 1 and n > 1):
		hits = [hits[0]]
	var t := 0.0
	var whoosh := false
	for i in hits.size():
		var at_t: float = hits[i]
		if not whoosh and at_t > 0.12:
			await b.wait(maxf(0.0, at_t - 0.12 - t))
			t = maxf(t, at_t - 0.12)
			if not b.cue(att, "attack"):
				Sound.sfx("whoosh")
			whoosh = true
		await b.wait(maxf(0.0, at_t - t))
		t = at_t
		var last := i == hits.size() - 1
		var spent: float = await _deliver(b, att, def, r, col, power, mv, dmg, apply, last, i, hits.size())
		t += spent
	await b.wait(clampf(float(mo.total) - t, 0.25, 0.8))

## Land the hit: full impact (with damage) on the last one, a lighter touch on the rest.
static func _land(b: Node, def: String, col: Color, power: float, mv: Dictionary, dmg: Dictionary, apply: Callable, last: bool, s := 1.0) -> void:
	if last:
		b.set_shot("react", def)
		b._impact(def, col, power, dmg, mv)
		apply.call()
	else:
		var at: Vector3 = b._center(def) + Vector3(-0.25 * b.F[def].facing, 0, 0.2)
		for kind in mv.afx:
			AttackFx.hit(b, kind, at, col, 0.7 * s, b.F[def].global_position)
		b.F[def].flash = 0.7
		b.F[def].hit(0.4)
		b.shake = maxf(b.shake, 0.12)
		if not b.cue(b._other(def), "each"):
			Sound.sfx("softHit")

## How the move gets there. Returns the extra seconds it took (a flight, a wave).
static func _deliver(b: Node, att: String, def: String, r: Dictionary, col: Color, power: float, mv: Dictionary, dmg: Dictionary, apply: Callable, last: bool, i: int, of: int) -> float:
	var fx: Fx = b.fx
	var target: Vector3 = b._center(def) + Vector3(0, randf_range(-0.15, 0.2), 0.1)
	var foot_a: Vector3 = b.F[att].global_position
	var foot_d: Vector3 = b.F[def].global_position
	match String(r.get("reach", "melee")):
		"throw":
			var kind := String(r.get("prop", "pebble"))
			var from: Vector3 = b._muzzle(att)
			var dist := from.distance_to(target)
			var path := String(r.get("path", "line"))
			var dur := dist / float(r.get("speed", 10.0)) if path == "line" else (0.55 if path == "lob" else 0.5)
			var p := AttackFx.prop(fx, kind, col)
			p.scale = Vector3.ONE * float(r.get("scale", 1.4))
			var arrive := _fly(b, p, from, target, dur, path, r.get("spin", Vector3(0, 0, -6.0)), String(r.get("trail", _trail_of(kind))))
			if last:
				await arrive
				p.queue_free()
				_land(b, def, col, power, mv, dmg, apply, true)
				if path == "boomerang":
					_boomerang_home(b, kind, col, target, b._muzzle(att), r)
				return dur
			arrive.connect(func():
				if is_instance_valid(p): p.queue_free()
				_land(b, def, col, power, mv, dmg, apply, false), CONNECT_ONE_SHOT)
			return 0.0
		"sky":
			var kind := String(r.get("prop", "rock"))
			var n := int(r.get("n", 1))
			var dur := 0.42
			for k in n:
				# spread across and along the floor so the drops read as a shower
				# from any camera, not one column
				var off := Vector3(randf_range(-0.35, 0.35), 0, (k - (n - 1) * 0.5) * 0.45) if n > 1 else Vector3.ZERO
				var to := Vector3(foot_d.x, target.y * 0.6, foot_d.z) + off
				var from := to + Vector3(-b.F[def].facing * -1.2, float(r.get("drop_h", 6.0)), off.z * 1.6)
				var p := AttackFx.prop(fx, kind, col)
				p.scale = Vector3.ONE * float(r.get("scale", 1.5))
				var is_last := k == n - 1
				var arrive := _fly(b, p, from, to, dur, "line", r.get("spin", Vector3(3, 2, 5)), String(r.get("trail", _trail_of(kind))), 0.12 * k)
				arrive.connect(func():
					if is_instance_valid(p): p.queue_free()
					if not is_last:
						_land(b, def, col, power, mv, dmg, apply, false), CONNECT_ONE_SHOT)
			await b.wait(dur + 0.12 * (n - 1))
			_land(b, def, col, power, mv, dmg, apply, last)
			return dur + 0.12 * (n - 1)
		"ground":   # a crack runs along the floor to them
			var wc := Color(r.get("wave_col", col.to_html()))
			var g0 := Vector3(foot_a.x + b.F[att].facing * 0.5, 0.03, 0.0)
			var g1 := Vector3(foot_d.x, 0.03, 0.0)
			var steps := 5
			fx.crack_dust(g0.lerp(g1, 1.0 / steps), g1, 10 * steps, 4 * steps, 0.05 * steps)
			for k in steps:
				var p := g0.lerp(g1, float(k + 1) / steps)
				b.later(0.05 * k, func(): fx.ground_ring(p, wc, 1.4, 0.4))
			if i == 0:
				fx.ground_ring(g0, wc, 3.0)
				b.shake = maxf(b.shake, 0.35)
				Sound.sfx("land")
			await b.wait(0.05 * steps + 0.02)
			var lift := float(r.get("lift", 0.0))
			if lift > 0.0 and last:
				b.drv(def, "hop", lift, 0.18, Tween.TRANS_QUAD, Tween.EASE_OUT)
				b.later(0.3, func(): b.drv(def, "hop", 0.0, 0.18, Tween.TRANS_QUAD, Tween.EASE_IN))
			_land(b, def, col, power * (1.1 if last else 1.0), mv, dmg, apply, last)
			return 0.05 * steps + 0.02
		"wave":   # sound rings roll across to them
			var from: Vector3 = b._head(att) - Vector3(0, 0.35, 0)
			var n := int(r.get("n", 1))
			for k in n:
				_roll_ring(b, from, target, col, 0.32, 0.1 * k)
			await b.wait(0.32)
			_land(b, def, col, power, mv, dmg, apply, last)
			return 0.32
		"beam":   # lightning from the hand
			var from: Vector3 = b._muzzle(att)
			for k in 2:
				AttackFx.zap_line(b, from, target, col, 0.3, k, 0.12 - k * 0.04)
			fx.burst(from, {"amount": 14, "life": 0.3, "speed": 3.0, "size": 0.5, "trail": true, "trail_life": 0.05, "energy": 5.0, "gravity": Vector3.ZERO,
				"cols": [Color(1, 1, 1, 1), col, Color(col, 0)]})
			Sound.sfx("powerUp")
			_land(b, def, col, power, mv, dmg, apply, last)
			return 0.0
		"cone":   # a cone of lantern light swept over them
			var from: Vector3 = b._muzzle(att)
			var cone := AttackFx.node(fx, AttackFx._cyl(0.06, 1.0, 1.0, 16), AttackFx.glow(col.lightened(0.2), 0.45), from, 0.7)
			var d := target - from
			cone.basis = Basis(Quaternion(Vector3.UP, -d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1))
			cone.global_position = from + d * 0.5
			AttackFx._fade_out(cone, 0.4, 0.25)
			await b.wait(0.12)
			_land(b, def, col, power, mv, dmg, apply, last)
			return 0.12
		"breath":   # a gout of fire from the mouth or face
			var from: Vector3 = b._muzzle(att)
			var dir := (target - from).normalized()
			for k in 3:
				b.later(0.05 * k, func():
					fx.burst(from, {"amount": 26, "life": 0.4, "speed": 9.0, "dir": dir, "spread": 9.0, "size": 1.6, "quad": 0.6, "energy": 3.0, "gravity": Vector3(0, 1.5, 0), "damp": 1.0,
						"cols": [Color(1, 0.95, 0.6, 1), Color(1, 0.45, 0.08, 1), Color(0.4, 0.05, 0, 0)], "offs": [0.0, 0.35, 1.0]}))
			await b.wait(0.22)
			_land(b, def, col, power, mv, dmg, apply, last)
			return 0.22
		"lift":   # first hit: they float up in a purple grip; second: slammed down
			if i == 0:
				b.drv(def, "hop", 1.1, 0.5, Tween.TRANS_SINE, Tween.EASE_OUT)
				AttackFx.hit(b, "gravity", target, col, 1.0, foot_d)
				for k in 3:
					b.later(0.15 * k, func(): AttackFx._ring(b, b._center(def), col, 1.6, 0.35))
				Sound.sfx("charge")
				return 0.0
			await b.drv(def, "hop", 0.0, 0.12, Tween.TRANS_QUAD, Tween.EASE_IN).finished
			_land(b, def, col, power * 1.2, mv, dmg, apply, last)
			return 0.12
		"tongue":   # a sticky pink tongue shoots out and snaps back
			var from: Vector3 = b._muzzle(att)
			var tg := AttackFx.node(fx, AttackFx._cyl(0.06, 0.06, 1.0, 8), AttackFx.plastic(Color("#FF6FA5"), 0.25), from, 0.6)
			var tip := AttackFx.node(fx, AttackFx._sphere(0.12), AttackFx.plastic(Color("#FF4F8F"), 0.25), from, 0.6)
			var tw := tg.create_tween()
			tw.tween_method(func(u: float):
				if not is_instance_valid(tg): return
				var e := from.lerp(target, u)
				var d := e - from
				if d.length() > 0.01:
					tg.basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1))
				tg.global_position = from + d * 0.5
				tip.global_position = e, 0.0, 1.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.08)
			tw.tween_method(func(u: float):
				if not is_instance_valid(tg): return
				var e := target.lerp(from, u)
				var d := e - from
				tg.basis = Basis(Quaternion(Vector3.UP, d.normalized() if d.length() > 0.01 else Vector3.UP)) * Basis.from_scale(Vector3(1, maxf(0.01, d.length()), 1))
				tg.global_position = from + d * 0.5
				tip.global_position = e, 0.0, 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await b.wait(0.1)
			_land(b, def, col, power, mv, dmg, apply, last)
			return 0.1
		"swarm":   # several little things (flames, notes, fireflies, bubbles) wiggle across
			var kind := String(r.get("prop", "firefly"))
			var n := int(r.get("n", 3))
			var from: Vector3 = b._muzzle(att)
			var dur := 0.6
			for k in n:
				var p := AttackFx.prop(fx, kind, col)
				p.scale = Vector3.ONE * float(r.get("scale", 1.3))
				_flap(p, 10)
				if b.F[att].facing < 0.0:
					p.rotation.y = PI
				var start := from
				if r.get("ring", false):
					var a := TAU * k / n
					start = from + Vector3(0, cos(a), sin(a)) * 0.4
				var arrive := _fly(b, p, start, target + Vector3(0, randf_range(-0.3, 0.3), randf_range(-0.2, 0.2)), dur, "ring" if r.get("ring", false) else "zig", r.get("spin", Vector3(0, 4, 0)), _trail_of(kind), 0.09 * k)
				var is_last := k == n - 1
				arrive.connect(func():
					if is_instance_valid(p): p.queue_free()
					if not is_last:
						_land(b, def, col, power, mv, dmg, apply, false), CONNECT_ONE_SHOT)
			var total := dur + 0.09 * (n - 1)
			await b.wait(total)
			_land(b, def, col, power, mv, dmg, apply, last)
			return total
		"parrot":   # the parrot flies out, pecks twice, flies home
			var from: Vector3 = b._muzzle(att) + Vector3(0, 0.3, 0)
			var p := AttackFx.prop(fx, "parrot", col)
			p.scale = Vector3.ONE * 1.8
			if b.F[att].facing < 0.0:
				p.rotation.y = PI
			var perch: Vector3 = b._head(def) + Vector3(b.F[def].facing * 0.3, 0.1, 0.2)
			var wings := []
			for ch in p.get_children():
				if ch.has_meta("wing"):
					wings.append(ch)
			var flap := p.create_tween().set_loops(12)
			flap.tween_method(func(v: float):
				for w in wings:
					if is_instance_valid(w): w.rotation.x = v * float(w.get_meta("wing")), -0.9, 0.9, 0.06)
			flap.tween_method(func(v: float):
				for w in wings:
					if is_instance_valid(w): w.rotation.x = v * float(w.get_meta("wing")), 0.9, -0.9, 0.06)
			if not b.cue(att, "charge"):
				Sound.move("squawk")
			await _fly(b, p, from, perch, 0.4, "arc", Vector3.ZERO, "feather")
			for k in 2:
				var pk := p.create_tween()
				pk.tween_property(p, "global_position", perch + Vector3(0, -0.25, 0), 0.06)
				pk.tween_property(p, "global_position", perch, 0.08)
				await b.wait(0.1)
				_land(b, def, col, power, mv, dmg, apply, last and k == 1)
				await b.wait(0.06)
			var home := _fly(b, p, perch, from + Vector3(-b.F[att].facing * 1.5, 2.5, 0), 0.5, "arc", Vector3.ZERO, "")
			home.connect(func():
				if is_instance_valid(flap): flap.kill()
				if is_instance_valid(p): p.queue_free(), CONNECT_ONE_SHOT)
			return 0.72
		"corkscrew":   # two sparkles spiral around each other on the way across
			var from: Vector3 = b._muzzle(att)
			var dur := 0.45
			for k in 2:
				var p := AttackFx.prop(fx, "star", col)
				p.scale = Vector3.ONE * 0.9
				var ph := PI * k
				var tw := p.create_tween()
				tw.tween_method(func(u: float):
					if not is_instance_valid(p): return
					var base := from.lerp(target, u)
					var a := ph + u * TAU * 2.5
					p.global_position = base + Vector3(0, cos(a), sin(a)) * 0.35 * (1.0 - u * 0.5)
					p.rotation.z = u * 20.0
					if fmod(u * 12.0, 1.0) < 0.12:
						fx.burst(p.global_position, {"amount": 4, "life": 0.35, "speed": 0.4, "size": 0.6, "quad": 0.35, "star": true, "energy": 3.0, "gravity": Vector3.ZERO,
							"cols": [Color(1, 1, 1, 1), col, Color(col, 0)]}), 0.0, 1.0, dur)
				tw.tween_callback(p.queue_free)
			await b.wait(dur)
			_land(b, def, col, power, mv, dmg, apply, last)
			return dur
		_:   # melee: the motion itself carries them in
			_land(b, def, col, power, mv, dmg, apply, last)
			return 0.0
	return 0.0

static func _trail_of(kind: String) -> String:
	match kind:
		"cannonball", "barrel": return "smoke"
		"ember", "rock": return "fire"
		"bubble", "water", "drip": return "drops"
		"bolt", "star", "firefly", "potion", "note", "anchor": return "sparkle"
		"shadow", "bat": return "shadow"
		"parrot": return "feather"
	return ""

## Fly a prop from a to b. Returns a signal that fires on arrival.
static func _fly(b: Node, p: Node3D, a: Vector3, to: Vector3, dur: float, path: String, spin, trail: String, delay := 0.0) -> Signal:
	var fx: Fx = b.fx
	p.global_position = a
	var rot0 := p.rotation
	var face_dir := (to - a).normalized()
	if path == "line" and String(trail) == "sparkle" and p.get_child_count() > 0:
		# darts point the way they fly
		p.basis = Basis(Quaternion(Vector3.RIGHT, face_dir)).scaled(p.scale)
		rot0 = p.rotation
	var state := {"e": null}
	var topts := _trail_opts(trail) if trail != "" else {}
	var tw := p.create_tween()
	if delay > 0.0:
		p.visible = false
		tw.tween_interval(delay)
		tw.tween_callback(func(): p.visible = true)
	var sp: Vector3 = spin if spin is Vector3 else Vector3.ZERO
	var zside := randf_range(0.6, 1.0) * (1.0 if randf() < 0.5 else -1.0)
	tw.tween_method(func(u: float):
		if not is_instance_valid(p): return
		var pos := a.lerp(to, u)
		match path:
			"lob": pos.y += sin(u * PI) * 1.6
			"arc": pos.y += sin(u * PI) * 0.8
			"zig": pos += Vector3(0, sin(u * PI * 5.0) * 0.35, cos(u * PI * 4.0) * 0.3 * zside) * (1.0 - u)
			"boomerang": pos.z += sin(u * PI) * 1.4; pos.y += sin(u * PI) * 0.4
			"ring": pos = a.lerp(to, u)
		p.global_position = pos
		if sp != Vector3.ZERO:
			p.rotation = rot0 + sp * u * dur
		if trail != "":
			if state.e == null:
				state.e = fx.trail(pos, topts)
				p.tree_exiting.connect(func(): fx.end_trail(state.e, topts), CONNECT_ONE_SHOT)
			(state.e as GPUParticles3D).position = pos   # the pool sits at the origin
			if u >= 1.0:
				fx.end_trail(state.e, topts), 0.0, 1.0, dur).set_trans(Tween.TRANS_LINEAR)
	return tw.finished

## One emitter per flight: the old per-puff burst, its amount stretched to
## the same particle rate (10 puffs every half second), emitting steadily.
static func _trail_opts(kind: String) -> Dictionary:
	var o := _puff_opts(kind)
	if o.is_empty():
		return o
	o["amount"] = maxi(4, int(round(float(o.amount) * 20.0 * float(o.life))))
	o["explode"] = 0.0
	o["loop"] = true
	return o

static func _puff_opts(kind: String) -> Dictionary:
	match kind:
		"smoke": return {"amount": 3, "life": 0.6, "speed": 0.4, "size": 1.2, "quad": 0.5, "add": false, "energy": 1.0, "gravity": Vector3(0, 0.6, 0),
			"cols": [Color(0.5, 0.5, 0.5, 0.0), Color(0.45, 0.45, 0.5, 0.6), Color(0.4, 0.4, 0.45, 0.0)], "offs": [0.0, 0.2, 1.0]}
		"fire": return {"amount": 5, "life": 0.4, "speed": 0.6, "size": 1.3, "quad": 0.5, "energy": 3.0, "gravity": Vector3(0, 1.5, 0),
			"cols": [Color(1, 0.9, 0.5, 1), Color(1, 0.4, 0.05, 1), Color(0.3, 0.05, 0, 0)]}
		"drops": return {"amount": 3, "life": 0.5, "speed": 1.0, "size": 0.6, "quad": 0.25, "energy": 2.0, "gravity": Vector3(0, -6, 0),
			"cols": [Color(0.9, 1, 1, 1), Color(0.5, 0.85, 1, 1), Color(0.3, 0.6, 1, 0)]}
		"sparkle": return {"amount": 3, "life": 0.35, "speed": 0.3, "size": 0.6, "quad": 0.35, "star": true, "energy": 3.0, "gravity": Vector3.ZERO,
			"cols": [Color(1, 1, 1, 1), Color(1, 0.9, 0.5, 1), Color(1, 0.8, 0.3, 0)]}
		"shadow": return {"amount": 3, "life": 0.6, "speed": 0.3, "size": 1.3, "quad": 0.55, "add": false, "energy": 1.0, "gravity": Vector3(0, 0.3, 0),
			"cols": [Color(0.15, 0.05, 0.25, 0.0), Color(0.15, 0.05, 0.25, 0.7), Color(0.1, 0.0, 0.2, 0.0)], "offs": [0.0, 0.2, 1.0]}
		"feather": return {"amount": 1, "life": 0.8, "speed": 0.5, "size": 0.8, "quad": 0.18, "add": false, "energy": 1.0, "gravity": Vector3(0, -1.0, 0),
			"cols": [Color(0.2, 0.7, 0.3, 1), Color(0.2, 0.65, 0.3, 1), Color(0.2, 0.6, 0.3, 0)]}
	return {}

static func _boomerang_home(b: Node, kind: String, col: Color, from: Vector3, to: Vector3, r: Dictionary) -> void:
	var p := AttackFx.prop(b.fx, kind, col)
	p.scale = Vector3.ONE * float(r.get("scale", 1.4))
	var back := _fly(b, p, from, to, 0.45, "boomerang", r.get("spin", Vector3(0, 0, 20)), "")
	back.connect(func(): if is_instance_valid(p): p.queue_free(), CONNECT_ONE_SHOT)

## A sound ring that rolls from a to b, growing as it goes.
static func _roll_ring(b: Node, a: Vector3, to: Vector3, col: Color, dur: float, delay: float) -> void:
	# head just past the end with a long tail: the whole ring shows, brightest
	# at its leading edge (head 3 / tail 2 left every pixel past the tail, so
	# these rings never drew at all)
	var m := MoveFx._swoosh_mat(b.fx, col.lightened(0.2), 4.0, 3.0)
	m.set_shader_parameter("head", 1.05)
	# a full ring that faces the way it travels, so it reads as an expanding
	# circle from behind and as a tall oval from the side (the old half-arc
	# lay in the travel plane and vanished edge-on from the behind shot)
	var ring := MoveFx._node(b.fx, MoveFx._arc(1.0, 0.0, TAU, 0.13, 32), m, a, dur + delay + 0.2)
	var d := (to - a).normalized()
	ring.basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.BACK)
	ring.scale = Vector3.ONE * 0.2
	ring.visible = delay <= 0.0
	var tw := ring.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
		tw.tween_callback(func(): ring.visible = true)
	tw.tween_method(func(u: float):
		if is_instance_valid(ring):
			ring.global_position = a.lerp(to, u)
			ring.scale = Vector3.ONE * lerpf(0.25, 1.2, u), 0.0, 1.0, dur)
	tw.tween_method(func(v: float): m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.15)

# ---------------------------------------------------------------- warm-up
static func warm(b: Node) -> void:
	AttackFx.warm(b)
	var at := Vector3(0, 1.2, 0.5)
	_roll_ring(b, at, at + Vector3(1, 0, 0), Color(1, 0.6, 0.2), 0.2, 0.0)
	var cone := AttackFx.node(b.fx, AttackFx._cyl(0.06, 1.0, 1.0, 16), AttackFx.glow(Color(1, 0.9, 0.6), 0.9), at, 0.2)
	cone.scale = Vector3.ONE * 0.5
	AttackFx.node(b.fx, AttackFx._cyl(0.06, 0.06, 1.0, 8), AttackFx.plastic(Color("#FF6FA5"), 0.25), at, 0.2)
	for k in ["smoke", "fire", "drops", "sparkle", "shadow", "feather"]:
		var o := _trail_opts(k)
		var e: GPUParticles3D = b.fx.trail(at, o)
		b.fx.end_trail(e, o)
	b.fx.crack_dust(at, at + Vector3(3, 0, 0))   # floor cracks' box emitters
	AttackSpecials.warm(b)

## Landing words for the moves that came without one, so each hit says its
## own thing instead of a random WHAP/BAM. Plain letters only (font).
const HIT_WORDS := {"Stomp Quake": "RUMBLE!", "Dino Dash": "CRASH!", "Thorn Volley": "THUNK!",
	"Lantern Glare": "FWOOSH!", "Riptide Hook": "YOINK!", "Depth Charge": "KA-BLOOSH!", "Shield Bash": "CLONK!",
	"Starfall Strike": "TWINKLE!", "Broom Swoop": "SWOOSH!", "Hex Swirl": "HEX!", "Shadow Dive": "WHAM!",
	"Ember Rain": "FZZT!", "Pounce": "GOTCHA!", "Tail Spin": "WHIRR!", "Flip Flop Splash": "SPLISH!",
	"Bass Drop": "DOOF!", "Anchor Drop": "KER-THUNK!", "Cutlass Twirl": "SHWING!", "Scarecrow Spin": "WHIRL!",
	"Jack-o'-Blast": "BLAST!", "Moon Pounce": "LUNAR!", "Thunder Paws": "KRAK!", "Plasma Volley": "PEW PEW!",
	"Meteor Call": "KRASH!", "Little Stomp": "STOMP!", "Head Bonk": "BONK!", "Seed Spit": "PTOO!",
	"Leaf Whirl": "RUSTLE!", "Splash Hop": "SPLISH!", "Bubble Ring": "BLOOP!", "Pot-Lid Bash": "CLANG!",
	"Spring Bounce": "BOING!", "Lily Leap": "HOP!", "Firefly Swarm": "BZZZ!", "Sneaky Swipe": "SWIPE!",
	"Gloom Rain": "DRIP!", "Bone Boomerang": "CLACK!", "Grave Rumble": "RUMBLE!", "Nut Barrage": "PLINK!",
	"Cheek Puff Pounce": "PUFF!", "Side Scuttle": "SKITTER!", "Sand Burrow": "SHHFF!"}

const SPECIALS := ["rex", "tree", "rockfish", "arthur", "witch", "nightwing", "roo", "bass", "crookhook", "jackknife", "wolfgang", "payne",
	"rexlet", "sprout", "minnow", "squire", "frog", "imp", "bones", "squirrel", "crab"]

## Flap any wings a prop has (children tagged "wing"): parrot, bats.
static func _flap(p: Node3D, loops: int) -> void:
	var wings := []
	for ch in p.get_children():
		if ch.has_meta("wing"):
			wings.append(ch)
	if wings.is_empty():
		return
	var flap := p.create_tween().set_loops(loops)
	flap.tween_method(func(v: float):
		for w in wings:
			if is_instance_valid(w): w.rotation.x = v * float(w.get_meta("wing")), -0.9, 0.9, 0.05)
	flap.tween_method(func(v: float):
		for w in wings:
			if is_instance_valid(w): w.rotation.x = v * float(w.get_meta("wing")), 0.9, -0.9, 0.05)
