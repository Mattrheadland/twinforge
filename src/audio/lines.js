// Spoken lines that are not questions: praise after a right answer, and the narrator's
// battle calls. Every line here is recorded (public/voice/), so keep this list short and
// warm, and add a line only together with its recording (npm run voice:build).
// Questions themselves are written in logic/challenges.js; coach lines in logic/first-session.js.

// After a right answer on the first try. Short, so it never talks over the next question.
export const PRAISE = ['Yes!', 'Great job!', 'You got it!', 'Brilliant!', 'Well done!', 'Super!', 'Nice one!', 'Amazing!'];
// After a right answer once the game has helped.
export const HELPED = ["That's it!", 'There you go!', 'Good trying!'];

// The narrator's battle calls.
export const CALLS = {
  fight: 'Ready? Fight!',
  boss: 'Boss battle! You can do it!',
  special: 'Super move!',
  hangOn: 'Hang on!',
  win: 'You win!',
  lose: "Nice try! Let's go again!",
};

export const pick = (list, r = Math.random()) => list[Math.floor(r * list.length) % list.length];
