# 007: Retro looks off by default, and a written speed budget

Context: the Nov 28 designer review found the TV scanlines and the retro resolution on by default, working
against the sculpted, halfway-to-Fortnite look Matt asked for. It also found that nobody had measured frame
rate on a real iPhone or iPad, while the last character pass doubled triangles on four heroes. It said
learning-off answers earn no toy XP.

Decision:
- Scanlines (TV look) and retro resolution start off. Saves from before this change had both written in as
  on, so a one-time look revision (`LOOK_REV = 2` in `src/save.js`) switches them off once. Both stay in
  Settings, and a choice made after that sticks.
- With retro off the 3D renders at the screen's full resolution, so the slow-phone safety net now works in
  the sharp look too, half a pixel size per step.
- The speed readout (Settings > Speed readout, or `?fps`) shows fps, worst frame, slow-frame share, triangles,
  draw calls, render size, build and device over the last 10 seconds, graded against
  `docs/PERFORMANCE_BUDGET.md`.
- Learning-off XP: the review was wrong on this one. Since decision 001 the timing ring and the cheer tap
  earn the same player and toy XP as the matching answer quality. A misleading code comment
  ("learning off earns nothing") was the likely source; it is fixed and a test now guards the parity.

Consequences: sharp mode draws about four times the pixels of retro mode on an iPhone, so the first real
reading from Luca's device matters. If a fight isn't SMOOTH there, the fix is in the assets and draws, not in
switching retro back on.
