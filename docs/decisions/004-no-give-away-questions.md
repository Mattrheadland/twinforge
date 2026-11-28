# 004: No give-away questions

Date: 2026-11-28

## Context
Matt, playing the live build (tbb-202611281701): "I see some of the educational questions as like the letter C equals, obviously, C equals C. So that's a bit of a silly one."

An audit (`node scripts/question-audit.mjs`) made 1,500 questions of every type at every level (138,000 in all) and checked what a child actually sees on the card. 23% failed. The worst:
- Reading level 1 was nothing but "find the same letter" (C next to C). Levels 2, 3 and 5 too; level 4's capital-to-small match used letters like C/c, O/o, S/s that only change size.
- "Find the same shape" drew the shape, then asked for it.
- "What does cat start with?", "What does bug end with?", "Which letter is missing in sun?" and "Which sound does ship start with?" printed the word in the prompt, so the answer letter was on the card.
- Copy-a-word spelling matched each letter to the same letter.
- Grade 2-4 story questions had one name and one color in the text, so the answer could be spotted without reading.

## Decision
- Letters: hear it and find it (levels 1-2), capital to small (3), small to capital or hear a small letter (4), hear the tricky ones b/d/p (5). No case match for letters that only change size.
- Shapes: hear the name, find the shape.
- Sound questions say the word out loud and never print it; the picture carries it.
- Copy spelling prints the word in capitals and the buttons are small letters; peek starts at level 3.
- Story questions name two toys, two colors, two things; the paragraph adds order (first/last), who got more, and a sum.
- Tens and ones at level 7 sometimes says the ones first or has more than nine ones.
- Wrong letter choices avoid spelling an everyday word (bat → "fat") where the slot allows.
- `test/question-quality.test.mjs` runs the same audit on every type and level and fails on any give-away, look-alike choice, second right answer or wrong sum. It also checks that it still catches the old silly cards.

## Consequences
- Level 1 letters are harder (letter names by ear, not shape matching). The per-strand rating adapts, but watch the first few sessions.
- With "Read questions aloud" off, the grown-up line still names the letter or shape for a grown-up to read; there is no way to ask by ear without sound.
