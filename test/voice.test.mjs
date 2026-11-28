// Emma, the recorded narrator (Nov 28). Checks how phrases map to clips, that the recording
// says letters as letter names, and that every question the game can make is fully recorded,
// using fresh seeds the recording script never saw, so no question falls back to the phone voice.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { tokens, phraseKey, planPhrase, spokenText } from '../src/audio/voice-key.js';
import { phrases } from '../src/audio/speech.js';
import { questionPhrases, STATIC_LINES } from '../scripts/voice-lines.mjs';
import { PRAISE, HELPED, CALLS } from '../src/audio/lines.js';

test('a phrase key keeps the words and how the sentence ends', () => {
  assert.equal(phraseKey('What sound does fish start with?'), 'what sound does fish start with|?');
  assert.equal(phraseKey('Great job!'), 'great job|!');
  assert.equal(phraseKey("That's it"), "that's it|.");
  assert.deepEqual(tokens('nine, ten?').map((t) => t.end), ['', '?'].map((e, i) => (i ? e : ',')));
});

test('a question is joined from recorded pieces when it has no whole clip', () => {
  const have = new Set(['what is|', 'twelve|', 'plus|', 'nine|?']);
  assert.deepEqual(planPhrase('What is twelve plus nine?', (k) => have.has(k)), ['what is|', 'twelve|', 'plus|', 'nine|?']);
  assert.equal(planPhrase('What is twelve plus eight?', (k) => have.has(k)), null); // missing piece: phone voice instead
  have.add('what is twelve plus eight|?');
  assert.deepEqual(planPhrase('What is twelve plus eight?', (k) => have.has(k)), ['what is twelve plus eight|?']);
});

test('letters are read as letter names, and "a" and "I" as words stay words', () => {
  assert.equal(spokenText('Spell cat with small letters: c, a, t.'), 'Spell cat with small letters, see, ay, tee.');
  assert.equal(spokenText('Find the letter Z.'), 'Find the letter zee.');
  assert.equal(spokenText('I see a dog.'), 'I see a dog.');
});

const manifestUrl = new URL('../public/voice/emma/manifest.json', import.meta.url);
const manifest = fs.existsSync(manifestUrl) ? JSON.parse(fs.readFileSync(manifestUrl, 'utf8')) : null;
const has = (k) => !!manifest && Object.prototype.hasOwnProperty.call(manifest.clips, k);

test('every recorded clip in the manifest is on disk', { skip: !manifest }, () => {
  const missing = Object.values(manifest.clips).filter((n) => !fs.existsSync(new URL(`../public/voice/emma/c/${n}.mp3`, import.meta.url)));
  assert.deepEqual(missing, []);
});

test('every fixed line (coaching, cheers, battle calls) has its own whole clip', { skip: !manifest }, () => {
  for (const line of [...STATIC_LINES, ...PRAISE, ...HELPED, ...Object.values(CALLS)]) {
    for (const p of phrases(line)) assert.ok(has(phraseKey(p)), `no clip for "${p}"`);
  }
});

test('questions from fresh seeds are all recorded (no line falls back to the phone voice)', { skip: !manifest }, () => {
  const fresh = questionPhrases(400, 100000);
  const gaps = [...fresh].filter((p) => !planPhrase(p, has));
  assert.deepEqual(gaps.slice(0, 10), [], `${gaps.length} of ${fresh.size} phrases have no clips`);
});
