// Finds rooms that are hard to guess, and ranks them with simulated players.
//   node tools/search.mjs <output folder> [--seconds 40] [--pivots 5] [--seed 1] [--chain 0] [--altars 1] [--trap] [--boss]
// chain: how many runes, altar included, the best winning turn must change at once.
// altars: with 2, both must be emptied, and rooms where fixing one breaks the other are preferred.
// trap: aiming at nothing must be a tempting mistake: it nearly works, but the solution never does it.
// boss: like two altars, but the player can change the upper example, and copying it as it stands is wrong.
// Then play one with:  lovec . <output folder>/1.lua
// shortcut: every room gets the same locked example and the same goals; upgrade when that feels samey
import { Worker, isMainThread, parentPort, workerData } from "node:worker_threads";
import { mkdirSync, writeFileSync } from "node:fs";
import { availableParallelism } from "node:os";
import { fileURLToPath } from "node:url";
import { parseArgs } from "node:util";

const W = 19, H = 12, TILE = 16, EXAMPLE_EDGE = 6;
const STEP = [[0, -1], [1, 0], [0, 1], [-1, 0]]; // up, right, down, left
// roots: the runes the player builds for the altars, with the value each needs.
// nodes: the locked ones. Beams may reach them, so their values matter. Their codes start at 100.
const ONE = {
  altars: [{ pos: [7, 3], inputs: ["L3", "R"] }],
  roots: [["R", [10, 3], 3]],
  nodes: [["L3", [4, 3], 3], ["L2", [1, 3], 2], ["L1", [1, 6], 1], ["L0", [4, 6], 0], ["Z", [1, 0], 0]],
  bridges: [["L3", "L2"], ["L3", "L1"], ["L3", "L0"], ["L2", "L1"], ["L2", "Z"], ["L1", "L0"]],
  edge: EXAMPLE_EDGE,
};
// Both altars need a diamond. If one needed a diamond with a dot, the easy way to build it would be to
// aim at the other altar's diamond, and then emptying the first would always empty the second.
const TWO = {
  altars: [{ pos: [7, 3], inputs: ["L", "R"] }, { pos: [7, 9], inputs: ["M", "S"] }],
  roots: [["R", [10, 3], 2], ["S", [10, 9], 2]],
  nodes: [["L", [4, 3], 2], ["M", [4, 9], 2], ["L1", [1, 6], 1], ["L0", [4, 6], 0]],
  bridges: [["L", "L0"], ["L", "L1", [1, 3]], ["M", "L0"], ["M", "L1", [1, 9]], ["L1", "L0"]],
  edge: EXAMPLE_EDGE,
};
// Looks like TWO, but R, in the example's place, has pivots of its own. It is always a diamond or more, and
// the solution needs it to be more, so the example on show is wrong. S's arrow to T is what rules out two plain
// diamonds: T has to be one, and a rune that sees a diamond can't be one.
const BOSS = {
  altars: [{ pos: [9, 3], inputs: ["R", "S"] }, { pos: [9, 9], inputs: ["L", "T"] }],
  roots: [["R", [6, 3], 3], ["S", [12, 3], 3], ["T", [12, 9], 2]],
  nodes: [["L", [6, 9], 2], ["L1", [3, 6], 1], ["L0", [6, 6], 0]],
  bridges: [["R", "L0"], ["R", "L1", [3, 3]], ["L", "L0"], ["L", "L1", [3, 9]], ["L1", "L0"], ["S", "T"]],
  edge: 0,
};
let altars, roots, given, links, needed, LOCKED, LOCKED_BRIDGES, LOCKED_LINES, LEFT_EDGE, boss;
export function useLayout(altarCount, wantBoss = false) {
  boss = wantBoss;
  const layout = boss ? BOSS : altarCount > 1 ? TWO : ONE;
  ({ roots, nodes: LOCKED, bridges: LOCKED_BRIDGES, edge: LEFT_EDGE } = layout);
  const at = name => (LOCKED.find(l => l[0] === name) ?? roots.find(r => r[0] === name))[1];
  const root = name => roots.findIndex(r => r[0] === name);
  // The runes each root sees through locked arrows, one bit per value.
  given = roots.map(r => LOCKED_BRIDGES.reduce((sees, b) => b[0] === r[0] && root(b[1]) < 0 ? sees | 1 << LOCKED.find(l => l[0] === b[1])[2] : sees, 0));
  // Locked arrows between roots, whose values the player can change.
  links = LOCKED_BRIDGES.map(b => [root(b[0]), root(b[1])]).filter(([a, b]) => a >= 0 && b >= 0);
  // Each altar gets its built runes, as node numbers, and what its locked rune is worth.
  altars = layout.altars.map(a => ({ ...a, built: a.inputs.map(root).filter(i => i >= 0),
    locked: LOCKED.find(l => a.inputs.includes(l[0]))?.[2] ?? 0 }));
  // The most `pieces` a setting can have: see judge.
  needed = roots.reduce((n, r) => n + r[2], 0);
  // The diagonal one is left out: overlap() only knows straight lines, and nothing can get near it.
  LOCKED_LINES = [...altars.flatMap(a => a.inputs.map(name => [at(name), a.pos])),
    ...LOCKED_BRIDGES.flatMap(([a, b, via]) => via ? [[at(a), via], [via, at(b)]] : [[at(a), at(b)]])]
    .filter(([a, b]) => a[0] === b[0] || a[1] === b[1]);
}
useLayout(1);

let state = 1;
let chain = 0;
let trap = false; // see the top
const rnd = () => { // seeded, so a search can be repeated
  state = state + 0x6D2B79F5 | 0;
  let t = Math.imul(state ^ state >>> 15, 1 | state);
  t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
  return ((t ^ t >>> 14) >>> 0) / 4294967296;
};
const pick = n => Math.floor(rnd() * n);
const key = (x, y) => y * W + x;
const steps = (a, b) => Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]);
const gap = (a, b) => Math.max(Math.abs(a[0] - b[0]), Math.abs(a[1] - b[1]));
const layers = v => (v & 1) + (v >> 1 & 1) + (v >> 2 & 1);
const digits = (i, n) => Array.from({ length: n }, (_, p) => Math.floor(i / 3 ** p) % 3);
const inside = ([x, y]) => x >= 0 && y >= 0 && x < W && y < H;

// How two straight lines meet: 0 not at all (or only end to end), 1 crossing, 2 drawn over each other.
// Written without arrays, because the search spends much of its time here.
function overlap([[ax, ay], [aX, aY]], [[bx, by], [bX, bY]]) {
  const upA = ax === aX, upB = bx === bX;
  if (upA && upB) return ax === bx && Math.min(Math.max(ay, aY), Math.max(by, bY)) > Math.max(Math.min(ay, aY), Math.min(by, bY)) ? 2 : 0;
  if (!upA && !upB) return ay === by && Math.min(Math.max(ax, aX), Math.max(bx, bX)) > Math.max(Math.min(ax, aX), Math.min(bx, bX)) ? 2 : 0;
  const x = upA ? ax : bx, y = upA ? by : ay;
  if (upA ? x < Math.min(bx, bX) || x > Math.max(bx, bX) || y < Math.min(ay, aY) || y > Math.max(ay, aY)
    : x < Math.min(ax, aX) || x > Math.max(ax, aX) || y < Math.min(by, bY) || y > Math.max(by, bY)) return 0;
  const endA = ax === x && ay === y || aX === x && aY === y, endB = bx === x && by === y || bX === x && bY === y;
  return endA && endB ? 0 : endA || endB ? 2 : 1;
}

// A room: the first nodes feed the altars, one each. A pivot sits `length` tiles from its owner; `back` points home.
const randomCell = () => [LEFT_EDGE + pick(W - LEFT_EDGE), pick(H)];
const randomBridge = n => ({ from: 1 + pick(n - 1), to: 1 + pick(n - 1), bend: pick(2) });
function randomRoom(pivots) {
  const n = (boss ? 9 : chain || trap || altars.length > 1 ? 7 : 6) + pick(3);
  return {
    nodes: [...roots.map(r => r[1]), ...Array.from({ length: n - roots.length }, randomCell)],
    pivots: Array.from({ length: pivots }, (_, i) => ({ owner: boss ? [0, 1, 1, 2, 2][i] ?? 3 : i < 3 ? 0 : 1 + pick(3), back: pick(4), length: 2 + pick(3) })),
    bridges: Array.from({ length: n - 3 }, () => randomBridge(n)),
  };
}
const MOST_RUNES = 11; // that the player's side can have, besides the altars'
function mutate(old) {
  const room = { nodes: [...old.nodes], pivots: old.pivots.map(p => ({ ...p })), bridges: old.bridges.map(b => ({ ...b })) };
  const n = room.nodes.length, what = rnd();
  if (boss && rnd() < 0.2) {
    const p = room.pivots[pick(room.pivots.length)], dir = pick(4), far = 2 + pick(8), i = roots.length + pick(n - roots.length);
    if (rnd() < 0.2) { // take away a rune that owns no pivot
      if (n <= roots.length + 4 || room.pivots.some(q => q.owner === i)) return room;
      const after = a => a > i ? a - 1 : a;
      room.nodes.splice(i, 1);
      room.bridges = room.bridges.filter(b => b.from !== i && b.to !== i).map(b => ({ ...b, from: after(b.from), to: after(b.to) }));
      for (const q of room.pivots) q.owner = after(q.owner);
      return room;
    }
    // Put a rune where a pivot can aim: a new one, or one from elsewhere.
    const at = [0, 1].map(k => room.nodes[p.owner][k] - STEP[p.back][k] * p.length + STEP[dir][k] * far);
    if (dir === p.back || !inside(at)) return room;
    if (n < roots.length + MOST_RUNES && rnd() < 0.5) room.nodes.push(at); else room.nodes[i] = at;
    return room;
  }
  if (what < 0.4) {
    const i = roots.length + pick(n - roots.length), [dx, dy] = STEP[pick(4)], [x, y] = room.nodes[i];
    room.nodes[i] = rnd() < 0.4 ? randomCell()
      : [Math.min(W - 1, Math.max(LEFT_EDGE, x + dx)), Math.min(H - 1, Math.max(0, y + dy))];
  } else if (what < 0.8) {
    const p = room.pivots[pick(room.pivots.length)], part = rnd();
    if (part < 0.35) p.back = pick(4); else if (part < 0.75) p.length = 2 + pick(5); else p.owner = pick(n);
  } else if (what < 0.9 || !room.bridges.length) room.bridges.push(randomBridge(n));
  else if (what < 0.95) room.bridges.splice(pick(room.bridges.length), 1);
  else room.bridges[pick(room.bridges.length)] = randomBridge(n);
  return room;
}

// Lower cost is better. `ok` rooms are readable, have no loops, and have exactly one solution.
export function judge(room) {
  const { nodes, pivots, bridges } = room, count = pivots.length;
  let bad = 0, crossings = 0;
  const tiles = new Map(altars.map(a => [key(...a.pos), "altar"]));
  LOCKED.forEach(([, pos], i) => tiles.set(key(...pos), 100 + i));
  nodes.forEach((pos, i) => tiles.set(key(...pos), i));
  const spots = pivots.map(p => [nodes[p.owner][0] - STEP[p.back][0] * p.length, nodes[p.owner][1] - STEP[p.back][1] * p.length]);
  for (const spot of spots) {
    if (!inside(spot) || spot[0] < LEFT_EDGE - 1) bad += 6;
    else if (tiles.has(key(...spot))) bad += 5;
    else tiles.set(key(...spot), "pivot");
  }
  const things = [...LOCKED.map(l => l[1]), ...nodes, ...spots];
  for (let i = LOCKED.length; i < things.length; i++) {
    for (let j = 0; j < i; j++) if (gap(things[i], things[j]) < 2) bad += 3;
    if (i >= LOCKED.length + roots.length) for (const a of altars) if (gap(things[i], a.pos) < 3) bad += 3;
  }
  if (bad > 40) return { cost: bad + 50 };

  const blocked = (a, b) => {
    const dx = Math.sign(b[0] - a[0]), dy = Math.sign(b[1] - a[1]);
    let n = 0;
    for (let x = a[0] + dx, y = a[1] + dy; x !== b[0] || y !== b[1]; x += dx, y += dy) if (tiles.has(key(x, y))) n++;
    return n;
  };
  const lines = [...LOCKED_LINES], beams = [], reach = nodes.map(() => []), seen = new Set();
  for (const [a, b] of links) reach[a].push(b);
  for (const b of bridges) {
    const from = nodes[b.from], to = nodes[b.to], id = b.from * 99 + b.to;
    if (b.from === b.to || seen.has(id)) { bad += 4; continue; }
    seen.add(id);
    reach[b.from].push(b.to);
    b.via = from[0] === to[0] || from[1] === to[1] ? null : b.bend ? [from[0], to[1]] : [to[0], from[1]];
    const points = b.via ? [from, b.via, to] : [from, to];
    if (b.via && tiles.has(key(...b.via))) bad += 4;
    for (let i = 1; i < points.length; i++) {
      if (steps(points[i - 1], points[i])) bad += 4 * blocked(points[i - 1], points[i]);
      lines.push([points[i - 1], points[i]]);
    }
    if (steps(points.at(-2), to) < (b.via ? 2 : 3)) bad += 2;
    if (b.via && steps(from, b.via) < 2) bad += 2;
  }
  // targets[pivot] = its three settings, each [direction, node code or null]
  const targets = pivots.map((p, i) => {
    lines.push([nodes[p.owner], spots[i]]);
    if (steps(nodes[p.owner], spots[i])) bad += 4 * blocked(nodes[p.owner], spots[i]);
    const settings = [];
    for (let dir = 0; dir < 4; dir++) {
      if (dir === p.back) continue;
      let pos = spots[i], hit = null, far = 0;
      while (hit === null) {
        pos = [pos[0] + STEP[dir][0], pos[1] + STEP[dir][1]];
        far++;
        if (!inside(pos)) break;
        hit = tiles.get(key(...pos)) ?? null;
      }
      if (typeof hit === "string" || hit === p.owner) { bad += 3; hit = null; }
      if (hit !== null) {
        if (far < 2) bad += 3;
        beams.push([spots[i], pos]);
        if (hit < 100) reach[p.owner].push(hit);
      }
      settings.push([dir, hit]);
    }
    return settings;
  });
  const empty = targets.map(t => t.filter(s => s[1] === null).length);
  bad += 3 * empty.filter(n => n === 3).length;
  // Lines through an altar's frame look like they feed it.
  if (boss) for (const [p, q] of [...lines.slice(LOCKED_LINES.length), ...beams]) for (const { pos } of altars) {
    if ([0, 1].every(k => Math.min(p[k], q[k]) <= pos[k] + 1 && Math.max(p[k], q[k]) >= pos[k] - 1)) bad += 3;
  }
  for (let i = 0; i < lines.length; i++) for (let j = 0; j < i; j++) {
    const o = overlap(lines[i], lines[j]);
    if (o === 2) bad += 3; else crossings += 2 * o;
  }
  for (const beam of beams) for (const line of lines) {
    const o = overlap(beam, line);
    if (o === 2) bad += 3; else crossings += o;
  }
  // Sinks first. A loop in any setting shows up as a loop here.
  const mark = nodes.map(() => 0), order = [];
  let loops = false;
  const visit = a => {
    mark[a] = 1;
    for (const b of reach[a]) if (mark[b] === 1) { bad += 3; loops = true; } else if (!mark[b]) visit(b);
    mark[a] = 2;
    order.push(a);
  };
  roots.forEach((_, a) => { if (!mark[a]) visit(a); });
  nodes.forEach((_, a) => { if (!mark[a]) { bad += 2; visit(a); } });

  // Settings left for a player who never aims at nothing.
  const live = empty.reduce((n, e) => n * Math.max(1, 3 - e), 1);
  // Runes with pivots that two others could use: fixing one part can then break another.
  const contested = nodes.filter((_, a) => pivots.some(p => p.owner === a) && reach.filter(r => r.includes(a)).length > 1).length;
  // The longest path down from the last rune: a chain reaction needs somewhere to run.
  const depth = nodes.map(() => 0);
  for (const a of order) depth[a] = 1 + Math.max(0, ...reach[a].map(b => depth[b]));
  const shape = crossings * (boss ? 1.5 : 0.4) - (trap ? 3 : boss ? 12 : 6) * Math.log2(live) - (chain || trap || boss ? 5 * Math.min(chain || 5, Math.max(...roots.map((_, a) => depth[a]))) : (altars.length > 1 ? 4 : 8) * Math.min(2, contested));
  // Bosses are so tightly packed that nearly legal ones are played out too. Otherwise a legal room that
  // can't be won yet looks worse than an illegal one.
  if (bad && (!boss || loops || bad > 8)) return { cost: bad * (chain || trap || altars.length > 1 ? 4 : 2) + (boss ? 300 : 60) + shape };

  // Play out every setting, with the same rules as graph.lua.
  const total = 3 ** count, altar = new Uint8Array(total), pieces = new Uint8Array(total), runes = new Int32Array(total), empties = new Uint8Array(total), solutions = [];
  const alone = altars.map(() => 0); // settings that empty each altar, whatever the others hold
  let highest = 0, solvedValues, grand = false;
  const fixed = nodes.map((_, a) => [...bridges.filter(b => b.from === a && b.to !== a).map(b => b.to), ...links.filter(l => l[0] === a).map(l => l[1])]);
  const turning = nodes.map((_, a) => pivots.flatMap((p, j) => p.owner === a ? [j] : []));
  const set = new Uint8Array(count), values = new Uint8Array(nodes.length);
  for (let i = 0; i < total; i++) {
    for (let j = 0, rest = i; j < count; j++) { set[j] = rest % 3; rest = (rest - set[j]) / 3; }
    for (const a of order) {
      let sees = given[a] ?? 0;
      for (const b of fixed[a]) sees |= 1 << values[b];
      for (const j of turning[a]) {
        const hit = targets[j][set[j]][1];
        if (hit !== null) sees |= 1 << (hit >= 100 ? LOCKED[hit - 100][2] : values[hit]);
      }
      let mex = 0;
      while (sees >> mex & 1) mex++;
      values[a] = mex;
      highest = Math.max(highest, mex);
      if (a < roots.length) pieces[i] += layers(sees & (1 << roots[a][2]) - 1); // needed runes it can see
    }
    altars.forEach((a, k) => {
      const left = a.built.reduce((sum, b) => sum ^ values[b], a.locked);
      altar[i] += layers(left);
      if (!left) { empties[i]++; alone[k]++; }
    });
    for (let a = 0; a < values.length; a++) runes[i] |= (values[a] & 3) << 2 * a;
    if (altar[i]) continue;
    // A boss's example must be wrong as it stands: both runes need to be more than a diamond.
    if (boss && values[0] === 3 && !grand) {
      grand = true;
      solutions.unshift(i);
      solvedValues = [...values];
    } else {
      solutions.push(i);
      solvedValues ??= [...values];
    }
  }
  // With two altars, each must have wrong answers of its own: if one is only ever empty in the
  // solution, the other adds nothing.
  const fewest = altars.length > 1 ? Math.min(...alone) : 0;
  const ok = !bad && solutions.length === 1 && highest <= 3 && (altars.length < 2 || fewest >= 4);
  // Above 1, emptying one altar makes it less likely than chance that the other is empty too.
  const conflict = altars.length > 1 ? alone[0] * alone[1] / total : 0;
  // Traps: an arrow aimed at nothing has the last rune one short of what it needs, moving that arrow
  // loses another, and no single turn wins.
  let traps = 0, honest = false, blanks = 0;
  if ((trap || boss) && solutions.length) {
    const goal = digits(solutions[0], count);
    const aims = (set, j) => targets[j][set[j]][1];
    const value = code => code >= 100 ? LOCKED[code - 100][2] : solvedValues[code];
    // The solution aims at something every time, and makes a ring out of a dot: either an arrow the player
    // turned to one, or a fixed arrow to one the player built.
    honest = pivots.every((_, j) => aims(goal, j) !== null)
      && (pivots.some((p, j) => solvedValues[p.owner] === 0 && value(aims(goal, j)) === 1)
        || bridges.some(b => solvedValues[b.from] === 0 && solvedValues[b.to] === 1 && pivots.some(p => p.owner === b.to)));
    blanks = goal.filter((_, j) => aims(goal, j) === null).length;
    if (solutions.length < 4) for (let i = 0; i < total; i++) {
      if (pieces[i] !== needed - 1) continue;
      const set = digits(i, count), turned = (j, by) => i + ((set[j] + by) % 3 - set[j]) * 3 ** j;
      if (pivots.some((_, j) => !altar[turned(j, 1)] || !altar[turned(j, 2)])) continue;
      if (pivots.some((_, j) => aims(set, j) === null && set[j] !== goal[j] && pieces[turned(j, 1)] < pieces[i] && pieces[turned(j, 2)] < pieces[i])) traps++;
    }
  }
  const tricky = honest && traps >= 4;
  let shared = 0, plan = "", cascade = 0;
  if (ok) {
    // The most runes that one turn changes on its way to the solution, plus the altar.
    for (let p = 0; p < count; p++) for (let s = 0; s < 3; s++) {
      const before = runes[solutions[0] + (s - digits(solutions[0], count)[p]) * 3 ** p] ^ runes[solutions[0]];
      cascade = Math.max(cascade, 1 + nodes.filter((_, a) => before >> 2 * a & 3).length);
    }
    // Runes the player must build that two or more parts of the solution rely on.
    const set = digits(solutions[0], count);
    const edges = [...links, ...bridges.map(b => [b.from, b.to]), ...pivots.map((p, j) => [p.owner, targets[j][set[j]][1]])];
    const built = new Set(pivots.map(p => p.owner));
    shared = nodes.filter((_, a) => built.has(a) && edges.filter(e => e[1] === a).length > 1).length;
    // The shape of the solution, so that lookalike rooms can be dropped.
    const name = c => c === null ? "-" : c >= 100 ? "L" + LOCKED[c - 100][2] : solvedValues[c] + (built.has(c) ? "*" : "");
    plan = pivots.map((p, j) => name(p.owner) + ">" + name(targets[j][set[j]][1])).sort().join(" ");
  }
  // No way to win yet: the more of the needed runes some setting shows, the closer the room is.
  const missing = needed - pieces.reduce((a, b) => Math.max(a, b));
  const cost = 30 + bad * (solutions.length ? 20 : 8) + (solutions.length ? 8 * Math.log2(solutions.length) : 40 + (boss ? 25 : 8) * missing) + (highest > 3 ? 10 : 0) + shape - (chain ? 8 * Math.min(chain, cascade) : 12 * shared) - 6 * Math.min(5, Math.log2(fewest + 1)) - (ok ? 6 * Math.min(4, conflict) : 0)
    + (boss ? (grand ? 0 : 70) + 25 * Math.abs(blanks - 1) - 3 * Math.min(6, Math.log2(traps + 1)) : 0)
    + (trap ? (honest ? 0 : 15) - 5 * Math.min(6, Math.log2(traps + 1)) : 0);
  return { cost, ok: ok && (!trap || tricky) && (!boss || grand), traps, blanks, altar, pieces, solution: solutions[0], targets, spots, live, crossings, shared, cascade, conflict, alone, empties, plan };
}

// Simulated players. Each turns random pivots, but takes back turns it dislikes (which costs a press).
//   altar:  dislikes leaving more layers on the altar
//   pieces: dislikes losing one of the runes the last node needs. It gives up on a rule 1 time in 20.
//   picky:  never leaves an arrow pointing at nothing
//   hopeful: dislikes moving an arrow off nothing, or losing a needed rune (only when looking for traps)
//   steady: dislikes filling an altar it has emptied (only differs from random with two altars)
export const PLAYERS = {
  random: {}, altar: { altar: true }, pieces: { pieces: true },
  picky: { picky: true }, "picky altar": { picky: true, altar: true }, "picky pieces": { picky: true, pieces: true },
  hopeful: { hopeful: true, pieces: true },
  steady: { steady: true }, "picky steady": { picky: true, steady: true },
};
const LIMIT = 2000;
export function play(found, start, player, runs) {
  const count = found.targets.length;
  let sum = 0;
  for (let run = 0; run < runs; run++) {
    const set = digits(start, count);
    let i = start, presses = 0;
    while (found.altar[i] && presses < LIMIT) {
      const p = pick(count), turn = rnd() < 0.5 ? 1 : 2;
      let next = (set[p] + turn) % 3;
      presses++;
      if (player.picky && found.targets[p][next][1] === null) {
        next = (next + turn) % 3;
        if (found.targets[p][next][1] === null) { presses++; continue; } // nowhere else to aim: turn back
        presses++;
      }
      const to = i + (next - set[p]) * 3 ** p;
      const worse = player.altar && found.altar[to] > found.altar[i]
        || player.pieces && found.pieces[to] < found.pieces[i]
        || player.hopeful && found.targets[p][set[p]][1] === null
        || player.steady && found.empties[to] < found.empties[i];
      if (worse && rnd() > 0.05) { presses++; continue; }
      set[p] = next;
      i = to;
    }
    sum += presses;
  }
  return Math.round(sum / runs);
}

// Start with one pivot already right, so "turn everything" is not a hint, and few arrows aimed at nothing.
function chooseStart(found) {
  const count = found.targets.length, goal = digits(found.solution, count);
  let best, fewest = Infinity;
  for (let i = 0; i < found.altar.length; i++) {
    const set = digits(i, count);
    if (!found.altar[i] || found.empties[i] || set.filter((s, p) => s === goal[p]).length !== 1) continue;
    const blanks = set.filter((s, p) => found.targets[p][s][1] === null).length;
    if (blanks < fewest) { fewest = blanks; best = i; }
  }
  return best;
}

export function rate(room, found) {
  const start = chooseStart(found);
  if (start === undefined) return null;
  const players = Object.fromEntries(Object.entries(PLAYERS).filter(([, p]) => (!p.steady || altars.length > 1) && (!p.hopeful || trap)).map(([name, p]) => [name, play(found, start, p, 100)]));
  // A room is only as hard as its luckiest kind of player finds it. Traps are for players who have learned
  // to aim at nothing, so there the picky ones don't count.
  return { room, found, start, players, score: Math.min(...Object.entries(players).filter(([name]) => !trap || !PLAYERS[name].picky).map(([, presses]) => presses)) - 4 * found.crossings };
}

// Best rated first, one room per solution shape.
function shortlist(rated, size) {
  const plans = new Set();
  return rated.sort((a, b) => b.score - a.score)
    .filter(r => !plans.has(r.found.plan) && plans.add(r.found.plan)).slice(0, size);
}

function search(seed, seconds, pivots, want, altarCount, wantTrap, wantBoss, from) {
  useLayout(altarCount, wantBoss);
  state = seed * 7919 + 13;
  chain = want;
  trap = wantTrap;
  const kept = new Map(), end = Date.now() + seconds * 1000, length = boss ? 20000 : chain || trap || altars.length > 1 ? 40000 : 12000; // bigger rooms settle slower
  const origin = from ? { room: from, now: judge(from) } : {};
  let best = origin, stale = 0; // the best legal room, and how many attempts ago it was found
  let lead = origin; // the best room that can be won
  while (Date.now() < end) {
    // Few boss layouts are even legal, so most attempts carry on from the best so far, a little cooler.
    const resume = boss && best.now && stale < 8 && rnd() < 0.8;
    if (stale >= 8) { best = origin; stale = 0; }
    let room = resume ? best.room : randomRoom(pivots), now = judge(room);
    stale++;
    for (let i = 0; i < length && (i % 256 || Date.now() < end); i++) {
      const heat = (resume ? 4 : 6) * (1 - i / length) + 0.3, next = mutate(room), then = judge(next);
      if (then.cost > now.cost && rnd() >= Math.exp((now.cost - then.cost) / heat)) continue;
      room = next;
      now = then;
      if (boss && now.altar && !(now.cost >= best.now?.cost)) {
        best = { room, now };
        stale = 0;
        if (now.solution !== undefined && !(now.cost >= lead.now?.cost)) lead = best;
      }
      if (!now.ok || now.live < (trap || boss ? 8 : 16) || now.cascade < chain) continue;
      const same = kept.get(now.plan);
      if (!same || now.cost < same.found.cost) kept.set(now.plan, { room, found: now });
    }
  }
  const cheapest = [...kept.values()].sort((a, b) => a.found.cost - b.found.cost).slice(0, 60);
  return { rooms: shortlist(cheapest.map(k => rate(k.room, k.found)).filter(Boolean), 10), lead: lead.room, cost: lead.now?.cost };
}

function toLua({ room, found, start, players }) {
  const name = c => c >= 100 ? LOCKED[c - 100][0] : c < roots.length ? roots[c][0] : "ABCDEFGHIJK"[c - roots.length];
  const pos = p => `{ ${p[0]}, ${p[1]} }`, set = digits(start, room.pivots.length), goal = digits(found.solution, room.pivots.length);
  const dirs = s => found.targets.map((t, j) => t[s[j]][0] + 1).join(",");
  return `-- Found by tools/search.mjs. Mean presses to win: ${Object.entries(players).map(([k, v]) => `${k} ${v}`).join(", ")}.
-- test.lua entry: { start = "${dirs(set)}", states = ${found.altar.length}, solution = "${dirs(goal)}" }
return {
    tile = ${TILE},
    w = ${W},
    h = ${H},
    altars = { ${altars.map(a => `{ pos = ${pos(a.pos)}, inputs = { "${a.inputs.join('", "')}" } }`).join(", ")} },
    nodes = {
        ${LOCKED.map(l => `${l[0]} = ${pos(l[1])}`).join(", ")},
        ${room.nodes.map((p, i) => `${name(i)} = ${pos(p)}`).join(", ")},
    },
    bridges = {
${LOCKED_BRIDGES.map(b => `        { "${b[0]}", "${b[1]}"${b[2] ? `, via = { ${pos(b[2])} }` : ""} },`).join("\n")}
${room.bridges.map(b => `        { "${name(b.from)}", "${name(b.to)}"${b.via ? `, via = { ${pos(b.via)} }` : ""} },`).join("\n")}
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
${room.pivots.map((p, j) => `        { from = "${name(p.owner)}", pos = ${pos(found.spots[j])}, dir = ${found.targets[j][set[j]][0] + 1} },`).join("\n")}
    },
}
`;
}

if (!isMainThread && workerData?.search) {
  parentPort.postMessage(search(...workerData.search));
} else if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const option = value => ({ type: "string", default: value });
  const { positionals: [folder], values: options } = parseArgs({ allowPositionals: true, options: {
    seconds: option("40"), pivots: option("5"), seed: option("1"), chain: option("0"), altars: option("1"),
    trap: { type: "boolean", default: false }, boss: { type: "boolean", default: false },
  } });
  const [seconds, pivots, seed, want, altarCount] = ["seconds", "pivots", "seed", "chain", "altars"].map(o => Number(options[o]));
  if (!folder) { console.error("Give an output folder. See the top of tools/search.mjs."); process.exit(1); }
  useLayout(altarCount, options.boss);
  trap = options.trap;
  const workers = Math.max(1, Math.floor(availableParallelism() / 2)); // leave the computer usable
  const round = (time, offset, from = () => undefined) => Promise.all(Array.from({ length: workers }, (_, i) => new Promise((done, fail) => {
    new Worker(new URL(import.meta.url), { workerData: { search: [seed * 1000 + offset + i, time, pivots, want, altarCount, options.trap, options.boss, from(i)] } })
      .on("message", done).on("error", fail);
  })));
  let results = await round(options.boss ? seconds * 0.6 : seconds, 0);
  // Bosses that can be won at all are rare, so share the best few out and spend the rest of the time on them.
  const leads = results.filter(r => r.lead).sort((a, b) => a.cost - b.cost).slice(0, 4);
  if (options.boss && leads.length) results = results.concat(await round(seconds * 0.4, 500, i => leads[i % leads.length].lead));
  const best = shortlist(results.flatMap(r => r.rooms), 10);
  mkdirSync(folder, { recursive: true });
  best.forEach((r, i) => {
    writeFileSync(`${folder}/${i + 1}.lua`, toLua(r));
    console.log(`${i + 1}. score ${r.score}  crossings ${r.found.crossings}  shared ${r.found.shared}  chain ${r.found.cascade}  traps ${r.found.traps}  blanks ${r.found.blanks}  conflict ${r.found.conflict.toFixed(1)}  alone ${r.found.alone.join()}  ${Object.entries(r.players).map(([k, v]) => `${k} ${v}`).join(", ")}  | ${r.found.plan}`);
  });
  if (!best.length) console.log("Nothing found. Try more seconds or another seed.");
}
