// HUD for the answer-is-the-attack fight, in the locked art direction (docs/ART_BIBLE.md):
// sculpted panels and round carved buttons instead of the pixel-font menu, big icons first
// (about 2 cm on a phone for the youngest), one short word under each for a grown-up.
// The two attack buttons carry the attack's own name (Attack climbs through three, see setNextAttack).
// Same interface as Hud (ui/hud.js), so BattleController drives either one.
//   Early (3-5): Attack, Guard, Special. Growing and Older add Jab (logic/battle.js strikeSlots).
//   Combo chip: shows the streak of first-try answers (the next one hits harder).
import { h, onTap } from './dom.js';
import { ICON } from './icons.js';
import { Hud } from './hud.js';

const WORD = { power: 'Attack', quick: 'Jab', guard: 'Guard', special: 'Special' };

export class StrikeHud extends Hud {
  constructor(layer, opts) {
    super(layer, opts);
    const { slots = ['power', 'quick', 'guard', 'special'], pathway = 'early' } = opts;
    this.el.classList.add('strike-hud', `band-${pathway}`);
    // names in plain carved type, no pixel font
    for (const side of ['hero', 'foe']) {
      const def = side === 'hero' ? opts.heroDef : opts.foeDef;
      const name = this.panels[side].root.querySelector('.pname');
      name.replaceChildren(h('span', { class: 'sname' }, def.name));
    }
    this.ko.classList.add('hidden');
    // round carved buttons, the toy's own move icon on each
    const moves = Object.fromEntries((opts.heroDef.moves || []).map((m) => [m.slot, m]));
    const ring = this.ring;
    const mk = (slot) => {
      const move = moves[slot] || { slot, icon: 'fist', color: '#FFC914' };
      const b = h('button', { class: `smove smove-${slot}`, style: { '--mc': move.color || '#FFC914' }, 'aria-label': `${WORD[slot]}: ${move.name || slot}` },
        h('span', { class: 'smove-stone' }),
        h('span', { class: 'smove-ico', html: ICON[move.icon] || ICON.fist }),
        h('span', { class: `smove-word${slot === 'quick' && (move.name || '').length > 12 ? ' long' : ''}` }, slot === 'quick' && move.name ? move.name : WORD[slot]));
      b.dataset.slot = slot;
      onTap(b, () => this.handlers.action && this.handlers.action(slot), 400);
      return b;
    };
    this.btn = {};
    for (const slot of ['power', 'quick', 'guard', 'special']) this.btn[slot] = mk(slot);
    this.btn.special.appendChild(ring);
    if (!slots.includes('quick')) this.btn.quick.classList.add('hidden');
    const left = h('div', { class: 'sgroup sgroup-l' }, this.btn.guard, this.btn.quick);
    const right = h('div', { class: 'sgroup sgroup-r' }, this.btn.special, this.btn.power);
    const actions = h('div', { class: 'actions strike-actions hidden' }, left, right);
    this.actions.replaceWith(actions);
    this.actions = actions;
    this.comboEl = h('div', { class: 'combo-chip hidden' });
    this.panels.hero.root.querySelector('.panel-body').appendChild(this.comboEl);
    this.setEnergy(0);
  }

  // streak: first-try answers in a row (logic/battle.js comboOf). Shows from 2 on.
  setCombo(streak, pulse = false) {
    const on = streak >= 2;
    this.comboEl.classList.toggle('hidden', !on);
    if (!on) return;
    this.comboEl.replaceChildren(h('b', null, `Combo x${streak}`));
    if (pulse) {
      this.comboEl.classList.remove('pop');
      void this.comboEl.offsetWidth;
      this.comboEl.classList.add('pop');
    }
  }

  // The Attack button shows the attack it will throw next (data/strike-moves.js): its icon,
  // its colour and, for Growing and Older, its name. A new one pops in.
  setNextAttack(move) {
    if (!move) return;
    const b = this.btn.power;
    if (b.dataset.move === move.name) return;
    const first = !b.dataset.move;
    b.dataset.move = move.name;
    b.style.setProperty('--mc', move.color || '#FFC914');
    b.setAttribute('aria-label', `Attack: ${move.name}`);
    b.querySelector('.smove-ico').innerHTML = ICON[move.icon] || ICON.fist;
    const w = b.querySelector('.smove-word');
    w.textContent = move.name;
    w.classList.toggle('long', move.name.length > 12);
    if (!first) {
      b.classList.remove('swap');
      void b.offsetWidth;
      b.classList.add('swap');
    }
  }

  setStatus(side, st) {
    super.setStatus(side, st);
    if (st.braced) this.panels[side].status.appendChild(h('span', { class: 'st st-brace', html: ICON.ward }));
  }

  showActions(on, opts = {}) {
    super.showActions(on, opts);
    this.btn.special.classList.toggle('break', !!(on && opts.breakIt));
  }
}
