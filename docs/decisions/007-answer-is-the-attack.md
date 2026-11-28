# 007: The answer is the attack

## Context
Nov 28: the designer review (task "Full designer review", Claude Doc) ranked one overhaul first:
the question and the fight felt like two separate things. A move opened a quiz card that covered
the arena, and the hit came after. Kids 6 to 10 also had little to decide, and tapping at random
still won most fights. Matt said go on the top pick ("Start the top pick").

## Decision
Build it as one near-final fight, behind the preview link /fight/, before it touches the live game.
- **Answers are gems in the arena.** The question shrinks to a slim banner at the top; the answers
  float over the floor as crystal gems. Tapping the right gem fires it as a bolt into your toy, which
  charges and hits. A wrong gem cracks. The hint and second-try help are unchanged (ui/challenge.js).
- **Better answers hit harder, never zero.** Same shared formula as before
  (`hitFor(slot, q)`). First-try answers on Attack or Special build a combo: x1, x1.15, x1.3.
  A hint or a helped answer resets the combo but still hits.
- **Real choices from age 6** (logic/battle.js `strike` rules):
  - *Brace.* When the foe charges up, it braces behind a crystal cage. Normal hits do half.
    Special shatters the cage for x1.5, cancels the charge and stuns the foe.
    Guard still blocks the slam. So the older kid has to choose: guard, save the special, or chip.
  - *Jab* (6 and up): quick hit, keeps the combo alive without risking it.
  - *Combo* rewards answering first try, so speed and care both matter.
  Ages 3 to 5 keep three buttons and no brace.
- **Learning-off is the same fight.** With questions off, the move button fires the bolt and the same
  damage maths applies. Measured: on 98.7% vs off 98.7% (6 to 7, 70% accuracy).
- **A random tapper sometimes loses past the youngest band** (test/strike.test.mjs, seed 7, 300 fights):

  | Age band | 90% right | 50% right | random taps | thoughtful at 50% |
  |---|---|---|---|---|
  | 3 to 5 | 100% | 99.7% | 92.7% | 99.5% |
  | 6 to 7 | 100% | 92.7% | 54.0% | 98.0% |
  | 8 to 10 | 100% | 83.8% | 42.7% | 95.7% |

- **Engine stays three.js.** The fight uses one new fully 3D arena (render3d/grove.js, the Moonlit Grove)
  and 3D hit effects (render3d/strike-fx.js), in the art direction in docs/ART_BIBLE.md.

## Cut list (not in this slice)
- **Swap toys mid-fight**: cut. It needs a team screen and a second toy loaded, which doubles the
  memory on a phone; worth doing after the roster art is final.
- **Type matchups** (fire beats leaf and so on): deferred. Needs every toy's moves tagged and taught;
  brace and shatter give the same "pick the right tool" choice for now.
- The rest of the game (campaign, board, arcade) still uses the old fight until Matt says yes.

## Consequences
Turning it on everywhere is one flag per fight (`stop.strike`) plus moving the grove look to the other
arenas. The old quiz card stays for the board games and any mode that isn't a fight.
