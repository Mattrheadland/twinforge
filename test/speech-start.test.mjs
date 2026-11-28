// The question voice on iPhones (Matt, Nov 28: "the sound questions don't have any sound or voice").
// A fake phone voice with Safari's habits checks that the game keeps trying to wake the voice,
// doesn't lose a line spoken straight after cancel(), retries with the phone's default voice when
// the chosen one never starts, and tells the card when nothing starts so a grown-up can read it.
import test from 'node:test';
import assert from 'node:assert/strict';

const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const log = { heard: [], lost: [] };
let cancelledAt = -1, now = 0, deadVoices = new Set(), allDead = false;
setInterval(() => now++, 1).unref();
class U { constructor(t) { this.text = t; this.volume = 1; this.voice = null; } }
const synth = {
  speaking: false, pending: false, paused: false,
  getVoices: () => [{ name: 'Samantha', lang: 'en-US', localService: true }, { name: 'Default', lang: 'en-US', localService: true, default: true }],
  cancel() { cancelledAt = now; this.speaking = false; },
  resume() { this.paused = false; },
  speak(u) {
    if (allDead || cancelledAt === now || (u.voice && deadVoices.has(u.voice.name))) { log.lost.push(u.text); return; }
    log.heard.push(`${u.voice ? u.voice.name : '-'}: ${u.text}`);
    this.speaking = true;
    setTimeout(() => u.onstart && u.onstart(), 5);
    setTimeout(() => { this.speaking = false; u.onend && u.onend(); }, 60);
  },
};
globalThis.window = { speechSynthesis: synth, SpeechSynthesisUtterance: U };
const sp = await import('../src/audio/speech.js');

test('a tap wakes the voice, and it keeps trying until the voice has really started', async () => {
  allDead = true;
  sp.unlockSpeech();
  await wait(30);
  assert.equal(sp.voiceStarted(), false);
  allDead = false;
  sp.unlockSpeech(); // the next tap tries again (it used to give up after the first touch)
  await wait(30);
  assert.equal(sp.voiceStarted(), true);
});

test('a line said while another is playing is not lost', async () => {
  log.heard.length = 0;
  sp.say('Tap the glowing button to attack!');
  await wait(10);
  sp.say('Find the letter C.'); // cancels the first; Safari would drop a speak() made right after
  await wait(200);
  assert.ok(log.heard.some((l) => l.endsWith('Find the letter C.')), log.heard.join(' | '));
});

test('a voice that never starts: one retry with the phone default voice', async () => {
  log.heard.length = 0;
  deadVoices.add('Samantha');
  let trouble = null;
  sp.onVoiceTrouble((t) => { trouble = t; });
  sp.say('Find the shape.');
  await wait(1900);
  assert.ok(log.heard.includes('Default: Find the shape.'), log.heard.join(' | '));
  assert.equal(trouble, null);
});

test('no voice at all: the card is told, so the grown-up line shows', async () => {
  allDead = true;
  let trouble = null;
  sp.onVoiceTrouble((t) => { trouble = t; });
  sp.say('Find the word: the.');
  await wait(3600);
  assert.match(String(trouble), /Find the word/);
  sp.onVoiceTrouble(null);
  allDead = false;
});
