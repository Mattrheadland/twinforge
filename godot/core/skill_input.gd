class_name TFSkillInput
extends RefCounted
## Port of src/logic/skill-input.js: learning-off skill inputs (design fix 1).
##   ring   a ring pulses on a slow beat; tap when it lands. Spot on = 'indep',
##          close = 'hint', off the beat or no tap = 'support'.
##   cheer  one big star to tap, any time: always 'cheer'; never moves the meter.
##   match  little-kid fights (ages 3-5; Godot-only, Dec 1): MATCH.targets big buttons, one
##          glowing. Tapping it first is 'indep', after one miss 'hint', and after two only
##          it is left ('support'): judged exactly like an answer, so random taps do no better
##          than random answers and learning on and off stay fair to each other.

const RING := {"beat": 1600, "perfect": 140, "close": 320, "loops": 3}
const MATCH := {"targets": 3}


## Which input a learning-off move uses. opts.timing: the grown-up "Timing taps" setting;
## opts.little: a little-kid fight (TFBattle.LITTLE), which taps the glowing target.
static func off_input_for(pathway: Variant, opts: Dictionary = {}) -> String:
	if TFUtil.truthy(opts.get("little")):
		return "match"
	var timing = opts.get("timing", true)
	if not TFUtil.truthy(timing) or pathway == "early" or not TFUtil.truthy(pathway):
		return "cheer"
	return "ring"


## ms: when the tap landed since the ring appeared (null = no tap).
## Returns 'indep' | 'hint' | 'support'.
static func judge_ring(ms: Variant, ring: Dictionary = RING) -> String:
	if ms == null or not TFUtil.is_finite_num(ms) or ms < 0:
		return "support"
	if ms > ring.beat * ring.loops + ring.close:
		return "support"
	var k = min(ring.loops, max(1, TFUtil.jround(float(ms) / float(ring.beat))))
	var off := absf(float(ms) - float(k * ring.beat))
	if off <= ring.perfect:
		return "indep"
	if off <= ring.close:
		return "hint"
	return "support"


## misses: taps on a target that wasn't glowing before the glowing one.
static func judge_match(misses: int) -> String:
	return TFChallenges.quality_for(misses)


## How long the UI waits before an untapped ring counts as a miss.
static func ring_timeout(ring: Dictionary = RING) -> Variant:
	return ring.beat * ring.loops + ring.close + 1


## XP for a learning-off input: the same as the matching answer quality.
static func xp_quality_for(quality: Variant) -> Variant:
	return "hint" if quality == "cheer" else quality
