// R8: city 1 (assets/config/stage1.json + city1.json): the late lane steps are split into N sub-steps each.
// The first FROM published levels stay as they are (the first minutes play exactly as published); every later published
// step (level L -> L+1) becomes N steps whose prices sum to the published price (geometric inside the step) and whose
// income gains add up to the published gain (linear). Cumulative cost and income at every published level boundary are
// unchanged, so the finish time barely moves while the wait between two purchases shrinks to 1/N.
// Written as tables (`costs`, `incomes` of the building, `migration.levelMap`, city `laneOldLevel`).
// usage: node tools/r8_split.js [--cap 31 | --nl 2,4,4,6,5,8,8] [--from 10,7,3] [--scale 1] [--neutral 65] [--blackout 0.01 --blackoutcost 2]
// Reads the published files from git (R8_BASE) so it is idempotent.
'use strict';
const fs = require('fs'), path = require('path'), cp = require('child_process');
const root = path.join(__dirname, '..');
const a = process.argv.slice(2);
const arg = (k, d) => (a.includes(k) ? parseFloat(a[a.indexOf(k) + 1]) : d);
const CAP = arg('--cap', 31), SCALE = arg('--scale', 1), NEUTRAL = arg('--neutral', 65);
const FROMS = (a.includes('--from') ? a[a.indexOf('--from') + 1] : '8,6,3').split(',').map(Number); // per lane: first published step that is split
const PRESS = arg('--press', 0), CITYP = arg('--cityprice', 1), BLK = arg('--blackout', 0), BLKC = arg('--blackoutcost', 2);
const BASE = process.env.R8_BASE || 'd767e60';
const git = (f) => JSON.parse(cp.execSync(`git show ${BASE}:${f}`, { cwd: root }).toString());
const s = git('assets/config/stage1.json'), c = git('assets/config/city1.json');
const OC = s.cap; // published cap (10)
// sub-steps of every published step per lane: steps before FROM stay one step, the extras (CAP - OC) go to the later steps, more to the last ones
const NL = a.includes('--nl') ? a[a.indexOf('--nl') + 1].split(',').map(Number) : null; // explicit sub-steps for the split steps of the last lane
const subs = FROMS.map((from, lane) => {
  const n = new Array(OC).fill(1);
  const nl = a.includes('--nl' + lane) ? a[a.indexOf('--nl' + lane) + 1].split(',').map(Number) : lane === FROMS.length - 1 ? NL : null;
  if (nl) { nl.forEach((x, i) => { n[from + i] = x; }); return n; }
  const late = OC - from;
  if (late > 0) {
    const extra = CAP - OC;
    for (let i = 0; i < late; i++) n[from + i] += Math.floor(extra / late) + (i >= late - (extra % late) ? 1 : 0);
  }
  return n;
});
const maps = subs.map((n) => { const m = [0]; for (let L = 0; L < OC; L++) m.push(m[L] + n[L]); return m; });
const mult = (L) => s.milestones.reduce((m, e) => (L >= e.level ? m * e.mult : m), 1);
const I = (L) => (L <= 0 ? 0 : L * mult(L));
s.buildings.forEach((b, lane) => {
  const costs = [], incomes = [0];
  for (let L = 0; L < OC; L++) {
    const n = subs[lane][L], C = b.baseCost * Math.pow(b.costGrowth, L) * (n > 1 && lane > 0 ? SCALE : 1);
    const r = Math.pow(b.costGrowth, 1 / n);
    for (let i = 0; i < n; i++) {
      costs.push(n === 1 ? C : (C * Math.pow(r, i) * (r - 1)) / (Math.pow(r, n) - 1));
      incomes.push(I(L) + ((I(L + 1) - I(L)) * (i + 1)) / n);
    }
  }
  b.costs = costs.map((x) => +x.toPrecision(7));
  b.incomes = incomes.map((x) => +x.toPrecision(7));
});
s.startCoins = arg('--start', 215); // R8: the first bakery upgrade (204) is affordable at once
s.cap = Math.max(...maps.map((m) => m[m.length - 1]));
// levelGates, levelForms and milestones stay in published levels (the engine converts per lane)
s.quests.forEach((q) => { if (q.type === 'upgrade') q.level = maps[q.lane][q.level]; });
s.migration = Object.assign({}, s.migration, { levelMaps: maps });
c.laneOldLevels = maps.map((m, lane) => {
  const out = [];
  for (let L = 0; L < OC; L++) for (let i = 0; i < subs[lane][L]; i++) out.push(+(L + i / subs[lane][L]).toFixed(4));
  out.push(OC);
  return out;
});
if (NEUTRAL) c.incomeMult.neutral = NEUTRAL;
// stakes: what the player's choices are worth in city 1 (multipliers read by the engine from scenario.stakes)
c.scenario.stakes = { request: arg('--sreq', 1), incident: arg('--sinc', 1), finale: arg('--sfin', 1) };
if (PRESS) {
  for (const lane of [0, 1, 2]) {
    const w = [0.5, 1, 1][lane];
    for (const need of ['education', 'health', 'clean', 'parks', 'safety', 'power', 'water']) c.laneEffects.push({ lane, need, needPerLevel: +(PRESS * w).toFixed(4) });
  }
}
if (BLK) c.problems.kinds.blackout = { trigger: 'chance', chance: BLK, minAge: 300, incomePenalty: 0.5, fixedBy: 'power', costMinutes: BLKC, minCost: 600, anchor: 'lane', maxAge: 240 };
if (CITYP !== 1) for (const b of c.buildings) b.levels.forEach((l, i) => { if (i > 0) l.costMinutes = +(l.costMinutes * CITYP).toFixed(3); });
fs.writeFileSync(path.join(root, 'assets/config/stage1.json'), JSON.stringify(s, null, 2) + '\n');
fs.writeFileSync(path.join(root, 'assets/config/city1.json'), JSON.stringify(c, null, 2) + '\n');
console.log('table split cap', CAP, 'from', FROMS.join(','), 'sub-steps', subs.map((n) => n.join('')).join(' / '));
