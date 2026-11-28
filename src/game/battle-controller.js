// Explicit battle state machine. Rules come from logic/battle.js, animation from
// Director, questions from ChallengeUI. Input is only accepted in CHOOSE, and the
// first accepted tap locks it until the whole turn has resolved.
import { arenaFor } from '../data/arenas.js';
import { wordStyle } from '../render/pixel.js';
import { battleTrackFor } from '../audio/music.js';
import { BOSS_SCALE } from './modes.js';
import { createBattle, heroAct, foeAct, canAct, foeIntent, RULES, moveFor, learningFor, meterOf, strikeSlots } from '../logic/battle.js';
import { settleBattle } from '../logic/outcome.js';
import { pickQuestion } from '../logic/question-picker.js';
import { recordResult, playLevel, bandFor } from '../logic/difficulty.js';
import { awardXp, xpForAnswer, xpForWin } from '../logic/progression.js';
import { awardToyXp, levelOf } from '../logic/gear.js';
import { recordAnswer, noteLevel } from '../logic/learning-log.js';
import { offInputFor, xpQualityFor } from '../logic/skill-input.js';
import { Rng } from '../logic/rng.js';
import { Hud } from '../ui/hud.js';
import { ChallengeUI, GEM_COLORS } from '../ui/challenge.js';
import { StrikeHud } from '../ui/strike-hud.js';
import { StrikeFX } from '../render3d/strike-fx.js';
import { strikeSet, strikeStep } from '../data/strike-moves.js';
import { h } from '../ui/dom.js';
import { SkillInputUI } from '../ui/skill-input.js';
import { Director } from './director.js';
import { buzz } from '../haptics.js';
import { say } from '../audio/speech.js';
import { COACH } from '../logic/first-session.js';
import { CALLS } from '../audio/lines.js';

export const PHASE = {
  INTRO: 'intro', CHOOSE: 'choose', CHALLENGE: 'challenge', HERO_ANIM: 'hero-anim',
  FOE: 'foe', END: 'end', PAUSED: 'paused', GONE: 'gone',
};

export class BattleController {
  // stop: { arenaId, boss } from a game-mode run (game/modes.js)
  // startEnergy: a retry hand (logic/outcome.js); 0 for a first try
  constructor({ app, chars, heroId, foeId, resume, stop = null, startEnergy = 0 }) {
    this.app = app;
    this.chars = chars;
    this.stage = app.stage;
    this.audio = app.audio;
    this.save = app.save;
    this.rng = new Rng((Date.now() ^ 0x5eed) >>> 0);
    // the player's pathway sets the stakes (charge meter, foe strength); a resumed battle keeps its own
    // stop.strike: the answer-is-the-attack fight (docs/decisions/007-answer-is-the-attack.md)
    this.state = resume || createBattle({ heroId, foeId, chars, arenaId: stop?.arenaId || arenaFor(foeId), boss: !!stop?.boss, pathway: this.save.pathway, startEnergy, guided: !!stop?.guided, strike: !!stop?.strike });
    if (!resume && stop?.scale) this.state.foeScale = stop.scale;
    this.resumed = !!resume;
    this.phase = PHASE.INTRO;
    this.locked = true;
    this.token = 0;
    this.log = []; // phase history, used by tests
    this.currentChallenge = null;
    this.fails = 0;
    this.xpStart = this.save.data.player?.xp || 0; // for the level-up celebration afterwards
    const toy = (this.save.data.toys || {})[this.state.heroId] || {};
    this.toyStart = { xp: toy.xp || 0, level: levelOf(toy) }; // this toy's own level (logic/gear.js)
  }

  get learning() {
    return this.save.data.settings.learning !== false;
  }

  setPhase(p) {
    this.phase = p;
    this.log.push(p);
    this.app.debug && (window.__tbb.phase = p);
  }

  async start() {
    const s = this.state;
    const heroDef = this.chars[s.heroId], foeDef = this.chars[s.foeId];
    this.stage.setArena(s.arenaId || arenaFor(s.foeId));
    this.stage.setFighters(heroDef, foeDef, { foeBig: s.foeScale || (s.boss ? BOSS_SCALE : 1) });
    this.director = new Director(this.stage, this.audio);
    this.strike = !!s.strike;
    const hudOpts = { heroDef, foeDef, px: this.app.px, toVirtual: this.app.ui.toVirtual, learning: this.learning };
    this.hud = this.strike ? new StrikeHud(this.app.ui.layer, { ...hudOpts, slots: strikeSlots(s), pathway: s.pathway }) : new Hud(this.app.ui.layer, hudOpts);
    if (this.strike && this.stage.scene) {
      this.stage.fx3d && this.stage.fx3d.dispose();
      this.stage.fx3d = new StrikeFX(this.stage);
      if (s.foe.braced) this.stage.fx3d.brace(this.stage.fighters.foe);
    }
    document.documentElement.classList.toggle('strike', this.strike);
    this.director.strikeLook = this.strike;
    wordStyle.round = this.strike;
    this.challenge = new ChallengeUI(this.app.ui.layer, this.audio, buzz);
    this.skillInput = new SkillInputUI(this.app.ui.layer, this.audio, buzz);
    this.hud.on('action', (k) => this.guard(this.onAction(k)));
    this.hud.on('pause', () => this.pause());
    this.hud.setHP('hero', s.hero.hp, s.hero.maxHp, true);
    this.hud.setHP('foe', s.foe.hp, s.foe.maxHp, true);
    this.hud.setEnergy(s.hero.energy);
    this.syncStatus();
    const vsCzernobog = this.state.foeId === 'nightwing';
    this.audio.play(vsCzernobog ? 'czernobog' : battleTrackFor(this.state.arenaId || arenaFor(this.state.foeId), this.state.boss));
    this.director.setStorm(vsCzernobog);
    this.app.wakeLock(true);
    const tok = ++this.token;
    this.setPhase(PHASE.INTRO);
    say(this.state.boss || vsCzernobog ? CALLS.boss : CALLS.fight); // the narrator calls the fight
    await this.director.intro();
    if (tok !== this.token) return;
    // restore visual statuses when resuming
    const f = this.stage.fighters;
    f.foe.charged = !!(s.foe.charged || s.foe.windup);
    f.foe.dizzy = s.foe.dizzy;
    if (f.foe.charged) f.foe.aura = 0.45;
    if (s.hero.guard || s.hero.shield) {
      const gm = moveFor(heroDef, 'guard') || {};
      f.hero.guardType = s.hero.guard || 'block';
      f.hero.guardColor = gm.color;
      f.hero.shield = 1;
    }
    if (s.turn === 'foe') return this.foeTurn();
    return this.heroTurn();
  }

  // Every async battle step runs through here: if one throws, log it and put
  // the battle back on its feet instead of leaving a 4-year-old stuck.
  guard(p) {
    return Promise.resolve(p).catch((e) => {
      console.error('[twinforge] battle step failed', e);
      this.recover();
    });
  }

  recover() {
    if (this.phase === PHASE.GONE) return;
    // the results screen itself failed, or this keeps failing: back to the menu (the battle is saved)
    if (this.phase === PHASE.END || ++this.fails > 3) return this.app.goModes();
    this.token++; // stop whatever was still running
    this.currentChallenge = null;
    this.app.ui.layer.querySelectorAll('.challenge, .skill-input').forEach((n) => n.remove());
    this.stage.dim = 0;
    const s = this.state;
    try {
      for (const f of Object.values(this.stage.fighters)) f && this.director.reset(f);
      this.hud.setHP('hero', s.hero.hp, s.hero.maxHp, true);
      this.hud.setHP('foe', s.foe.hp, s.foe.maxHp, true);
      this.syncStatus();
    } catch {}
    if (s.result) return this.guard(this.end());
    return this.guard(s.turn === 'foe' ? this.foeTurn() : this.heroTurn());
  }

  syncStatus() {
    const s = this.state;
    this.hud.setStatus('hero', { shield: !!(s.hero.guard || s.hero.shield) });
    this.hud.setStatus('foe', { charged: s.foe.charged, dizzy: s.foe.dizzy, braced: !!s.foe.braced });
    if (this.strike) {
      this.hud.setCombo(s.hero.combo || 0);
      this.hud.setNextAttack(this.moveOf('power'));
    }
    this.hud.setMeter(meterOf(s));
  }

  // The move a slot plays. In the strike fight the Attack button climbs through the toy's three
  // named attacks with the first-try streak (data/strike-moves.js); with questions off it steps
  // through them one Attack at a time. landed: the hit just happened.
  moveOf(kind, { landed = false } = {}) {
    const def = this.chars[this.state.heroId];
    if (this.strike && kind === 'power') {
      const set = strikeSet(def);
      if (set.length && !this.learning) {
        // questions off: no first-try streak to climb with, so each Attack plays the next of the three
        const n = (this.offN || 0) - (landed ? 1 : 0);
        return set[((n % set.length) + set.length) % set.length];
      }
      if (set.length) return set[Math.min(strikeStep(this.state.hero.combo || 0, landed), set.length - 1)];
    }
    return moveFor(def, kind);
  }

  // As the foe, a toy cycles through its three named attacks in order.
  foeMove(action) {
    const def = this.chars[this.state.foeId];
    if (this.strike && action === 'power') {
      const set = strikeSet(def);
      const i = this.foeN || 0;
      this.foeN = i + 1;
      if (set.length) return set[i % set.length];
    }
    return moveFor(def, action);
  }

  // the foe shows its red "!" while it's charged up (its own charge, or a full meter)
  syncFoeLook() {
    const foe = this.stage.fighters.foe;
    if (foe) foe.charged = !!(this.state.foe.charged || this.state.foe.windup);
  }

  persist() {
    const d = this.save.data;
    d.battle = this.state.result ? null : this.state;
    this.save.save();
  }

  async heroTurn() {
    if (this.phase === PHASE.GONE) return;
    this.persist();
    this.setPhase(PHASE.CHOOSE);
    this.director.setTurn('hero');
    this.audio.sfx('turn');
    const s = this.state;
    const intent = foeIntent({ ...s, turn: 'foe' }, this.chars);
    // a big hit is coming: the foe's own slam, or a charged attack from a full meter
    const threat = intent === 'slam' || (s.foe.windup && (intent === 'quick' || intent === 'power'));
    const tut = this.save.data.progress.tutorial;
    this.hud.setEnergy(s.hero.energy);
    this.hud.btn.guard.classList.toggle('locked', !canAct(s, 'guard'));
    this.hud.showActions(true, {
      suggestDefend: threat,
      suggestSpecial: canAct(s, 'special'),
      breakIt: !!s.foe.braced && canAct(s, 'special'), // strike: a Special breaks the brace
    });
    // first-battle helper hand
    const first = 'power';
    const point = !tut[first] ? first : canAct(s, 'special') && !tut.special ? 'special' : threat && !tut.guard ? 'guard' : null;
    this.hud.pointAt(point);
    // the guided first battle says each new step out loud (logic/first-session.js)
    if (s.guided && point && point !== this.coached) { this.coached = point; say(COACH[point]); }
    this.locked = false;
  }

  // Button handler. Guards against double taps, wrong phase, and locked specials.
  async onAction(kind) {
    if (this.phase !== PHASE.CHOOSE || this.locked) return;
    if (!canAct(this.state, kind)) {
      const b = this.hud.btn[kind];
      if (b) {
        this.audio.sfx('tryAgain');
        b.classList.remove('nudge');
        void b.offsetWidth;
        b.classList.add('nudge');
      }
      return;
    }
    this.locked = true;
    this.audio.sfx('select');
    buzz('light');
    const tut = this.save.data.progress.tutorial;
    tut[kind] = true;
    this.hud.pointAt(null);
    this.hud.showActions(false);
    this.director.setTurn(null);
    const tok = this.token;
    // the attack the button showed when it was pressed is the one the toy plays, even on a
    // second try (the miss then drops the button back to attack 1 for the next turn)
    this.pressedMove = this.strike && kind === 'power' ? this.moveOf('power') : null;

    let quality = 'none';
    const domain = this.learning ? learningFor(kind) : null;
    if (domain) {
      this.setPhase(PHASE.CHALLENGE);
      const skillKey = domain === 'math' ? 'math' : 'letters';
      const pathway = this.save.pathway;
      const lvl = playLevel(this.save.data.skills[skillKey], pathway);
      const force = window.__TBB_FORCE__ || {};
      const off = this.save.data.settings.offKinds;
      const L = this.save.data.learning;
      const ch = pickQuestion(domain === 'math' ? 'math' : 'reading', lvl, this.rng, { force: domain === 'math' ? force.math : force.reading, off, mem: L && L.mem, pathway });
      this.currentChallenge = ch;
      this.stage.dim = this.strike ? 0 : 0.35;
      const strikeOpts = this.strike ? { strike: true, onRight: (b, q) => this.fireGem(b, q, kind), onWrong: (b) => this.crackGem(b) } : undefined;
      quality = await this.challenge.run(ch, kind === 'special' ? 'special' : 'attack', this.moveOf(kind), strikeOpts);
      this.currentChallenge = null;
      this.stage.dim = 0;
      if (tok !== this.token) return;
      // a strand asked a level easier (logic/elo.js) doesn't step the subject level
      if (!ch.eased) this.save.data.skills[skillKey] = recordResult(this.save.data.skills[skillKey], quality, bandFor(pathway));
      recordAnswer(L, ch, quality, this.challenge.lastStats || {});
      noteLevel(L, skillKey, lvl, playLevel(this.save.data.skills[skillKey], pathway), 'auto');
      this.save.data.player = awardXp(this.save.data.player, xpForAnswer(quality)).player;
      this.save.data.toys = awardToyXp(this.save.data.toys, this.state.heroId, xpForAnswer(quality)).toys; // the toy learns with you
    } else if (learningFor(kind)) {
      // learning off: a power move or special still asks for a little skill (logic/skill-input.js),
      // with the same bonus range and the same foe meter as a question. Nothing goes in the learning log.
      this.setPhase(PHASE.CHALLENGE);
      const input = offInputFor(this.save.pathway, { timing: this.save.data.settings.offTiming !== false });
      this.stage.dim = 0.25;
      quality = await this.skillInput.run(input, kind === 'special' ? 'special' : 'attack', this.moveOf(kind));
      this.stage.dim = 0;
      if (tok !== this.token) return;
      const xp = xpForAnswer(xpQualityFor(quality)); // same toy and player XP as an answer of that quality
      this.save.data.player = awardXp(this.save.data.player, xp).player;
      this.save.data.toys = awardToyXp(this.save.data.toys, this.state.heroId, xp).toys;
    }

    this.setPhase(PHASE.HERO_ANIM);
    const before = this.state;
    const { state, events } = heroAct(before, kind, quality, this.chars);
    this.state = state;
    await this.playHeroEvents(kind, quality, events, before);
    if (tok !== this.token) return;
    this.syncStatus();
    if (this.state.result) return this.end();
    await this.director.wait(250);
    return this.foeTurn();
  }

  async playHeroEvents(kind, quality, events, before) {
    const d = this.director;
    const { hero, foe } = this.stage.fighters;
    if (this.strike && kind === 'power' && !this.learning) this.offN = (this.offN || 0) + 1;
    const shown = kind === 'power' ? this.pressedMove : null;
    this.pressedMove = null;
    const move = shown || this.moveOf(kind, { landed: true }) || { slot: kind, name: kind, color: '#FFC914' };
    const dmg = events.find((e) => e.type === 'damage');
    let applyHit = () => dmg && this.hud.setHP('foe', dmg.hp, dmg.maxHp);
    if (this.strike) applyHit = await this.strikeLead(kind, quality, dmg, events, move, applyHit);
    if (kind === 'quick' || kind === 'power') {
      await d.attack(hero, foe, move, { quality, applyHit });
      const heal = kind === 'power' && events.find((e) => e.type === 'heal'); // HEAL power style (logic/gear.js)
      if (heal) {
        this.hud.setHP('hero', heal.hp, heal.maxHp);
        if (heal.amount > 0) d.healGlow(hero, heal.amount, 'HEAL!');
      }
    } else if (kind === 'guard') await d.guardUp(hero, move);
    else if (kind === 'special') {
      this.hud.setEnergy(this.state.hero.energy); // a FAST special leaves the extra pip
      say(CALLS.special);
      this.audio.sfx('whooshBig');
      await d.special(hero, foe, move, { quality, applyHit });
      const dz = events.find((e) => e.type === 'dizzy');
      if (dz) {
        d.setDizzy(foe, true);
        if (dz.cancelledCharge) {
          const hd = foe.head();
          this.stage.fx.word('FIZZLE!', hd.x, hd.top - 30, { size: 40, color: '#F46036' });
        }
      }
      const sh = events.find((e) => e.type === 'shield' && e.on);
      if (sh) await d.guardUp(hero, { name: 'Shielded', guard: 'block', color: move.color });
      const heal = events.find((e) => e.type === 'heal');
      if (heal) {
        this.hud.setHP('hero', heal.hp, heal.maxHp);
        if (heal.amount > 0) d.healGlow(hero, heal.amount, move.healWord);
      }
    }
    for (const e of events) {
      if (e.type === 'ko') return d.wait(200);
      if (e.type === 'energy' && e.gained > 0) {
        const start = e.energy - e.gained;
        if (e.reason === 'bonus') this.stage.fx.word('BONUS!', hero.center().x, hero.center().y - 150, { size: 40, color: '#FFC914' });
        await d.energyOrbs(e.gained, (i) => this.app.toStage(this.hud.energyAnchor(i)), start);
        this.hud.setEnergy(e.energy, true);
        { const c = this.state.hero.specialCost || RULES.maxEnergy; if (e.gained > 0 && e.energy >= c && e.energy - e.gained < c) this.audio.sfx('ready'); }
      }
      // charge meter: wrong taps light flames, a first-try answer puts one out
      if (e.type === 'meter') {
        this.hud.setMeter({ meter: e.meter, max: e.max, windup: false }, true);
        this.audio.sfx(e.delta > 0 ? 'blockDrop' : 'pop');
        await d.wait(300);
      }
      if (e.type === 'windup') {
        this.hud.setMeter(meterOf(this.state));
        const foeDef = this.chars[this.state.foeId];
        await d.foeWindup(moveFor(foeDef, 'special')?.color, this.app.toStage(this.hud.meterAnchor()));
      }
    }
  }

  // ---------- strike fight (docs/decisions/007-answer-is-the-attack.md) ----------

  // 3D point under a DOM element's centre, at depth z (in front of the toys).
  pointOf(el, z = 210) {
    const r = this.hud.toVirtual(el.getBoundingClientRect());
    return this.stage.unprojectAt(this.app.toStage({ x: r.x + r.w / 2, y: r.y + r.h / 2 }), z);
  }

  // The right gem was tapped: it flies into the toy as a crystal (the toy then attacks with it).
  fireGem(b, q, kind) {
    const fx = this.stage.fx3d, hero = this.stage.fighters.hero;
    if (!fx || !hero) return;
    const color = getComputedStyle(b).getPropertyValue('--c').trim() || GEM_COLORS[0];
    const big = q === 'indep' || kind === 'special';
    const to = hero.world('center');
    this.strikeColor = color;
    this.audio.sfx('select');
    this.boltP = fx.bolt(this.pointOf(b), to, color, { big }).then(() => {
      fx.charge(hero.world('center'), color, { big });
      this.audio.sfx(big ? 'powerUp' : 'pop');
      this.stage.lightPulse(color, 0.9, 380);
    });
  }

  crackGem(b) {
    const fx = this.stage.fx3d;
    if (fx) fx.crack(this.pointOf(b), getComputedStyle(b).getPropertyValue('--c').trim() || '#ffffff');
  }

  // A short word that pops up over a toy (DOM, crisp at any size). at: stage 2D point.
  popWord(text, at, cls = '') {
    const p = this.app.fromStage(at);
    const el = h('div', { class: `strike-pop ${cls}`, style: { left: p.x + 'px', top: p.y + 'px' } }, text);
    this.app.ui.layer.appendChild(el);
    setTimeout(() => el.remove(), 1300);
  }

  // Before the hero's move plays: wait for the gem to land in the toy (learning off: the move
  // button's crystal flies instead), and return applyHit wrapped with the 3D impact.
  async strikeLead(kind, quality, dmg, events, move, applyHit) {
    const fx = this.stage.fx3d, { hero, foe } = this.stage.fighters;
    if (!fx) return applyHit;
    const asks = kind === 'power' || kind === 'special';
    if (asks && !this.boltP && this.hud.btn[kind]) this.fireGem(this.hud.btn[kind], quality, kind);
    if (this.boltP) { await this.boltP; this.boltP = null; }
    const color = asks ? this.strikeColor || move.color : move.color || '#FFC914';
    this.strikeColor = null;
    if (!dmg) return applyHit;
    const shatter = events.some((e) => e.type === 'shatter');
    return () => {
      applyHit();
      const at = foe.world('center');
      const power = kind === 'special' ? 2 : kind === 'quick' ? 0.7 : quality === 'indep' ? 1.4 : 1;
      fx.impact(at, color, { power, combo: dmg.combo || 0, armored: !!dmg.armored, shatter });
      // hit words sit on the foe's body, under the move's name and the dizzy stars above its head
      const c = foe.center(), hd = { x: c.x - 60, top: c.y + 70 };
      if (shatter) {
        fx.shatter();
        this.stage.shake && this.stage.shake(0.9);
        this.popWord('SHATTERED!', { x: hd.x, y: hd.top - 40 }, 'big');
        this.director.setDizzy(foe, true);
      } else if (dmg.armored) this.popWord('Braced: half!', { x: hd.x, y: hd.top - 30 }, 'dim');
      else if (dmg.combo >= 2) this.popWord(`COMBO x${dmg.combo}!`, { x: hd.x, y: hd.top - 36 }, 'combo');
      this.hud.setCombo(this.state.hero.combo || 0, true);
    };
  }

  async foeTurn() {
    if (this.phase === PHASE.GONE) return;
    this.setPhase(PHASE.FOE);
    this.persist();
    const tok = this.token;
    const d = this.director;
    d.setTurn('foe');
    this.audio.sfx('foeTurn');
    await d.wait(550);
    if (tok !== this.token) return;
    const before = this.state;
    const { state, events } = foeAct(before, this.chars);
    this.state = state;
    const act = events.find((e) => e.type === 'action');
    const dmg = events.find((e) => e.type === 'damage' && e.target === 'hero');
    const reflect = events.find((e) => e.type === 'damage' && e.kind === 'reflect');
    const foeDef = this.chars[this.state.foeId];
    const { hero, foe } = this.stage.fighters;
    d.setTurn(null);
    if (act.action === 'dizzy') await d.foeDizzySkip();
    else if (act.action === 'charge') await d.foeCharge(moveFor(foeDef, 'special'));
    else {
      foe.charged = false;
      const applyHit = () => this.hud.setHP('hero', dmg.hp, dmg.maxHp);
      // a charged attack (full meter) plays as the foe's big special, wind-up and all
      if (act.action === 'slam' || act.charged) await d.special(foe, hero, moveFor(foeDef, 'special'), { ev: dmg, applyHit });
      else await d.attack(foe, hero, this.foeMove(act.action), { ev: dmg, applyHit });
      if (reflect) d.singe(foe, () => this.hud.setHP('foe', reflect.hp, reflect.maxHp));
      foe.aura = 0;
    }
    if (tok !== this.token) return;
    this.syncFoeLook();
    if (this.stage.fx3d) {
      const br = events.find((e) => e.type === 'brace');
      if (br && br.on) {
        this.stage.fx3d.brace(foe);
        this.audio.sfx('blockDrop');
        const hd = foe.head();
        this.popWord('Braced!', { x: hd.x, y: hd.top - 36 }, 'brace');
      } else if (br) this.stage.fx3d.unbrace();
    }
    for (const e of events) {
      if (e.type === 'meter') this.hud.setMeter({ meter: e.meter, max: e.max, windup: false });
      if (e.type === 'secondwind') { // once a battle, at low health: a breath, not a rescue
        this.stage.fx.word('HANG ON!', hero.center().x, hero.center().y - 150, { size: 40, color: '#FFC914' });
        this.audio.sfx('powerUp');
        say(CALLS.hangOn);
        await d.wait(350);
      }
      if (e.type === 'energy' && e.gained > 0) {
        await d.energyOrbs(e.gained, (i) => this.app.toStage(this.hud.energyAnchor(i)), e.energy - e.gained);
        this.hud.setEnergy(e.energy, true);
        { const c = this.state.hero.specialCost || RULES.maxEnergy; if (e.gained > 0 && e.energy >= c && e.energy - e.gained < c) this.audio.sfx('ready'); }
      }
      if (e.type === 'shield' && !e.on) d.shieldOff(this.stage.fighters.hero);
    }
    this.syncStatus();
    if (this.state.result) return this.end();
    await d.wait(200);
    return this.heroTurn();
  }

  async end() {
    if (this.phase === PHASE.END) return;
    this.setPhase(PHASE.END);
    this.hud.showActions(false);
    this.hud.setPauseVisible(false);
    const s = this.state;
    // a win adds stars and XP; a loss only counts the battle (logic/outcome.js)
    const settled = settleBattle(this.save.data, s);
    const p = Object.assign(this.save.data.progress, settled.progress);
    this.save.data.player = settled.player;
    const stars = settled.stars;
    if (s.result === 'win') this.save.data.toys = awardToyXp(this.save.data.toys, s.heroId, xpForWin(stars)).toys;
    this.save.data.battle = null;
    this.save.save();
    // a broken victory dance must never cost the stars or the results screen
    try {
      this.audio.stopMusic(s.result === 'win' ? 0.2 : 0.4);
      // the narrator calls the result, and a crowd of kids cheers a win
      say(s.result === 'win' ? (s.guided ? COACH.win : CALLS.win) : CALLS.lose);
      this.audio.sfx(s.result === 'win' ? 'cheer' : 'ooh');
      await (s.result === 'win' ? this.director.win() : this.director.lose());
      this.audio.play(s.result === 'win' ? 'victory' : 'nap');
      await this.director.wait(500);
    } catch (e) {
      console.error('[twinforge] ending animation failed', e);
    }
    this.app.wakeLock(false);
    if (this.phase !== PHASE.END) return;
    const toyNow = (this.save.data.toys || {})[s.heroId] || {};
    this.app.onBattleEnd({ win: s.result === 'win', stars, total: p.stars, state: s, xpStart: this.xpStart,
      toy: { id: s.heroId, from: this.toyStart, to: { xp: toyNow.xp || 0, level: levelOf(toyNow) } } });
  }

  pause() {
    if (this.phase === PHASE.END || this.phase === PHASE.GONE) return;
    this.stage.clock.scale = 0;
    this.audio.suspend();
    this.app.ui.showPause({
      onResume: () => {
        this.stage.clock.scale = 1;
        this.audio.resume();
      },
      onHome: () => {
        this.stage.clock.scale = 1;
        this.audio.resume();
        try {
          this.app.goTitle();
        } catch (e) {
          console.error('[twinforge] going home failed', e);
          location.reload(); // the battle is saved; the title offers to resume it
        }
      },
    });
  }

  destroy() {
    this.token++;
    this.setPhase(PHASE.GONE);
    this.hud && this.hud.destroy();
    this.app.ui.layer.querySelectorAll('.challenge, .skill-input').forEach((n) => n.remove());
    this.stage.dim = 0;
    this.stage.vignette = 0;
    this.director.storm = null;
    this.stage.fx.clear();
    if (this.stage.fx3d) { this.stage.fx3d.dispose(); this.stage.fx3d = null; }
    document.documentElement.classList.remove('strike');
    wordStyle.round = false;
    if (this.director) this.director.strikeLook = false;
    this.app.wakeLock(false);
  }
}
