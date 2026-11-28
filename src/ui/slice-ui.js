// The /fight/ preview: one near-final answer-is-the-attack fight (docs/decisions/007-answer-is-the-attack.md).
// A grown-up picks the age band and whether questions are on, then Rex fights Spooky Tree in
// the Moonlit Grove. Nothing is saved on the device in this preview (SaveStore memory mode).
import { h, onTap } from './dom.js';
import { ICON } from './icons.js';

export const SLICE_BANDS = [
  { id: 'early', label: '3 to 5', note: 'Attack, Guard, Special' },
  { id: 'growing', label: '6 to 7', note: 'plus Jab and the brace' },
  { id: 'older', label: '8 to 10', note: 'harder foe, real choices' },
];

export function showSlicePicker(ui, { band = 'early', learning = true, onGo }) {
  ui.clear();
  let pick = band, on = learning, busy = false;
  const cards = SLICE_BANDS.map((b) => {
    const c = h('button', { class: `slice-band ${b.id === pick ? 'on' : ''}`, 'aria-label': `Ages ${b.label}` },
      h('b', null, b.label), h('small', null, b.note));
    onTap(c, () => { pick = b.id; cards.forEach((x) => x.classList.toggle('on', x === c)); }, 150);
    return c;
  });
  const qOn = h('button', { class: `slice-q ${on ? 'on' : ''}` }, 'Questions on');
  const qOff = h('button', { class: `slice-q ${on ? '' : 'on'}` }, 'Questions off');
  onTap(qOn, () => { on = true; qOn.classList.add('on'); qOff.classList.remove('on'); }, 150);
  onTap(qOff, () => { on = false; qOff.classList.add('on'); qOn.classList.remove('on'); }, 150);
  const go = h('button', { class: 'slice-go', 'aria-label': 'Fight' }, h('span', { html: ICON.play }), 'Fight!');
  onTap(go, () => { if (!busy) { busy = true; onGo({ band: pick, learning: on }); } }, 600);
  const scr = h('div', { class: 'screen slice-pick' },
    h('div', { class: 'slice-panel' },
      h('div', { class: 'slice-kicker' }, 'Preview: one fight'),
      h('div', { class: 'slice-title' }, 'Battle Rex vs Spooky Tree'),
      h('div', { class: 'slice-sub' }, 'Tap the right answer to power the attack.'),
      h('div', { class: 'slice-row' }, ...cards),
      h('div', { class: 'slice-row small' }, qOn, qOff),
      go));
  ui.layer.appendChild(scr);
}

export function showSliceResult(ui, { win, turns, onAgain, onChange }) {
  ui.clear();
  const again = h('button', { class: 'slice-go' }, h('span', { html: ICON.retry }), 'Fight again');
  const change = h('button', { class: 'slice-q on' }, 'Change age');
  let busy = false;
  onTap(again, () => { if (!busy) { busy = true; onAgain(); } }, 600);
  onTap(change, () => { if (!busy) { busy = true; onChange(); } }, 600);
  const scr = h('div', { class: `overlay slice-result ${win ? 'win' : 'lose'}` },
    h('div', { class: 'slice-panel' },
      h('div', { class: 'slice-title' }, win ? 'You win!' : 'So close!'),
      h('div', { class: 'slice-sub' }, win ? `Spooky Tree is down in ${turns} turns.` : 'Spooky Tree won this one. Want another go?'),
      h('div', { class: 'slice-row small' }, change, again)));
  ui.layer.appendChild(scr);
}
