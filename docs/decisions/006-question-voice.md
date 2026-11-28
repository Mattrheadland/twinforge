# 006: Question voice on iPhones

## Context
Nov 28: Matt reported that the listening questions ("Listen, then pick") had no sound or voice on his
iPhone. Since the question check (004, PR 21), reading level 1 is all listening cards, so a
silent voice leaves a card that can't be answered.

The game was asking for the voice correctly (checked in a phone-sized browser with a fake voice that
follows Safari's rules). The cause is on the phone side, and could not be reproduced on a real iPhone
from the cloud. Known iPhone causes: the voice is only woken by a speak() made during a finished tap,
and the game tried just once, on the first touch; speak() straight after cancel() is dropped; a stuck
voice stays silent until resume(); some named voices never start; and the phone's voice follows the
Silent switch even though the game's music and effects don't (navigator.audioSession 'playback').

## Decision
- audio/speech.js keeps trying to wake the voice on every tap until it has really started; resumes
  before speaking; waits a moment after cancel(); retries once with the phone's default voice when
  the chosen one never starts; and tells the card when nothing starts.
- "Hear it" buttons speak when the finger lifts (onTapUp), the moment Safari accepts.
- Listening cards get a small "Can't hear it?" button. It, or a voice that never starts, puts the
  line on the card for a grown-up with "No voice? Turn off Silent mode and turn the volume up."

## Consequences
The voice can't be made to ignore the Silent switch from a web page, so the card line is the safety net.
The full fix for every phone is recorded voice clips played like the sound effects; that needs a voice
(an actor, or a licensed text-to-speech voice) and is a follow-up decision.
