// Finds rooms that are hard to guess, and ranks them with simulated players.
//   node tools/search.mjs <output folder> [seconds] [pivots] [seed] [chain]
// chain: how many runes, altar included, the best winning turn must change at once.
// Then play one with:  lovec . <output folder>/1.lua
// shortcut: every room gets the same locked example and needs a diamond with a dot; upgrade when that feels samey
import { Worker, isMainThread, parentPort, workerData } from "node:worker_threads";
import { mkdirSync, writeFileSync } from "node:fs";
import { availableParallelism } from "node:os";
import { fileURLToPath } from "node:url";

const W = 19, H = 12, TILE = 16, LEFT_EDGE = 6;
const STEP = [[0, -1], [1, 0], [0, 1], [-1, 0]]; // up, right, down, left
const ALTAR = [7, 3], ROOT = [10, 3], GOAL = 3;
// The locked example. Beams may reach these runes, so their values matter. Codes start at 100.
const LOCKED = [["L3", [4, 3], 3], ["L2", [1, 3], 2], ["L1", [1, 6], 1], ["L0", [4, 6], 0], ["Z", [1, 0], 0]];
const LOCKED_BRIDGES = [["L3", "L2"], ["L3", "L1"], ["L3", "L0"], ["L2", "L1"], ["L2", "Z"], ["L1", "L0"]];
const at = name => LOCKED.find(l => l[0] === name)[1];
// The diagonal one is left out: overlap() only knows straight lines, and nothing can get near it.
const LOCKED_LINES = [[at("L3"), ALTAR], [ROOT, ALTAR], ...LOCKED_BRIDGES.map(([a, b]) => [at(a), at(b)])]
  .filter(([a, b]) => a[0] === b[0] || a[1] === b[1]);

let state = 1;
let chain = 0;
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
function overlap(a, b) {
  const upA = a[0][0] === a[1][0], upB = b[0][0] === b[1][0];
  const range = (line, axis) => [line[0][axis], line[1][axis]].sort((p, q) => p - q);
  if (upA === upB) {
    const axis = upA ? 0 : 1;
    if (a[0][axis] !== b[0][axis]) return 0;
    const [p, q] = range(a, 1 - axis), [u, v] = range(b, 1 - axis);
    return Math.min(q, v) > Math.max(p, u) ? 2 : 0;
  }
  const up = upA ? a : b, flat = upA ? b : a, x = up[0][0], y = flat[0][1];
  const [p, q] = range(flat, 0), [u, v] = range(up, 1);
  if (x < p || x > q || y < u || y > v) return 0;
  const ends = line => line.some(e => e[0] === x && e[1] === y);
  return ends(a) && ends(b) ? 0 : ends(a) || ends(b) ? 2 : 1;
}

// A room: nodes[0] feeds the altar. A pivot sits `length` tiles from its owner; `back` points home.
const randomCell = () => [LEFT_EDGE + pick(W - LEFT_EDGE), pick(H)];
const randomBridge = n => ({ from: 1 + pick(n - 1), to: 1 + pick(n - 1), bend: pick(2) });
function randomRoom(pivots) {
  const n = (chain ? 7 : 6) + pick(3);
  return {
    nodes: [ROOT, ...Array.from({ length: n - 1 }, randomCell)],
    pivots: Array.from({ length: pivots }, (_, i) => ({ owner: i < 3 ? 0 : 1 + pick(3), back: pick(4), length: 2 + pick(3) })),
    bridges: Array.from({ length: n - 3 }, () => randomBridge(n)),
  };
}
function mutate(old) {
  const room = { nodes: [...old.nodes], pivots: old.pivots.map(p => ({ ...p })), bridges: old.bridges.map(b => ({ ...b })) };
  const n = room.nodes.length, what = rnd();
  if (what < 0.4) {
    const i = 1 + pick(n - 1), [dx, dy] = STEP[pick(4)], [x, y] = room.nodes[i];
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
  const tiles = new Map([[key(...ALTAR), "altar"]]);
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
    if (i > LOCKED.length && gap(things[i], ALTAR) < 3) bad += 3;
  }
  if (bad > 40) return { cost: bad + 50 };

  const blocked = (a, b) => {
    const dx = Math.sign(b[0] - a[0]), dy = Math.sign(b[1] - a[1]);
    let n = 0;
    for (let x = a[0] + dx, y = a[1] + dy; x !== b[0] || y !== b[1]; x += dx, y += dy) if (tiles.has(key(x, y))) n++;
    return n;
  };
  const lines = [...LOCKED_LINES], beams = [], reach = nodes.map(() => []), seen = new Set();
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
  const visit = a => {
    mark[a] = 1;
    for (const b of reach[a]) if (mark[b] === 1) bad += 3; else if (!mark[b]) visit(b);
    mark[a] = 2;
    order.push(a);
  };
  visit(0);
  nodes.forEach((_, a) => { if (!mark[a]) { bad += 2; visit(a); } });

  // Settings left for a player who never aims at nothing.
  const live = empty.reduce((n, e) => n * Math.max(1, 3 - e), 1);
  // Runes with pivots that two others could use: fixing one part can then break another.
  const contested = nodes.filter((_, a) => pivots.some(p => p.owner === a) && reach.filter(r => r.includes(a)).length > 1).length;
  // The longest path down from the last rune: a chain reaction needs somewhere to run.
  const depth = nodes.map(() => 0);
  for (const a of order) depth[a] = 1 + Math.max(0, ...reach[a].map(b => depth[b]));
  const shape = crossings * 0.4 - 6 * Math.log2(live) - (chain ? 5 * Math.min(chain, depth[0]) : 8 * Math.min(2, contested));
  if (bad) return { cost: bad * (chain ? 4 : 2) + 60 + shape };

  // Play out every setting, with the same rules as graph.lua.
  const total = 3 ** count, altar = new Uint8Array(total), pieces = new Uint8Array(total), runes = new Int32Array(total), solutions = [];
  let highest = 0, solvedValues;
  for (let i = 0; i < total; i++) {
    const set = digits(i, count), values = [];
    for (const a of order) {
      let sees = 0;
      for (const b of bridges) if (b.from === a) sees |= 1 << values[b.to];
      pivots.forEach((p, j) => {
        const hit = p.owner === a ? targets[j][set[j]][1] : null;
        if (hit !== null) sees |= 1 << (hit >= 100 ? LOCKED[hit - 100][2] : values[hit]);
      });
      let mex = 0;
      while (sees >> mex & 1) mex++;
      values[a] = mex;
      highest = Math.max(highest, mex);
      if (a === 0) pieces[i] = layers(sees & 7); // how many of the three needed runes it can see
    }
    altar[i] = values[0] ^ GOAL;
    values.forEach((v, a) => { runes[i] |= (v & 3) << 2 * a; });
    if (!altar[i]) { solutions.push(i); solvedValues = values; }
  }
  const ok = solutions.length === 1 && highest <= 3;
  let shared = 0, plan = "", cascade = 0;
  if (ok) {
    // The most runes that one turn changes on its way to the solution, plus the altar.
    for (let p = 0; p < count; p++) for (let s = 0; s < 3; s++) {
      const before = runes[solutions[0] + (s - digits(solutions[0], count)[p]) * 3 ** p] ^ runes[solutions[0]];
      cascade = Math.max(cascade, 1 + nodes.filter((_, a) => before >> 2 * a & 3).length);
    }
    // Runes the player must build that two or more parts of the solution rely on.
    const set = digits(solutions[0], count);
    const edges = [...bridges.map(b => [b.from, b.to]), ...pivots.map((p, j) => [p.owner, targets[j][set[j]][1]])];
    const built = new Set(pivots.map(p => p.owner));
    shared = nodes.filter((_, a) => built.has(a) && edges.filter(e => e[1] === a).length > 1).length;
    // The shape of the solution, so that lookalike rooms can be dropped.
    const name = c => c === null ? "-" : c >= 100 ? "L" + LOCKED[c - 100][2] : solvedValues[c] + (built.has(c) ? "*" : "");
    plan = pivots.map((p, j) => name(p.owner) + ">" + name(targets[j][set[j]][1])).sort().join(" ");
  }
  const cost = 30 + (solutions.length ? 8 * Math.log2(solutions.length) : 40) + (highest > 3 ? 10 : 0) + shape - (chain ? 8 * Math.min(chain, cascade) : 12 * shared);
  return { cost, ok, altar, pieces, solution: solutions[0], targets, spots, live, crossings, shared, cascade, plan };
}

// Simulated players. Each turns random pivots, but takes back turns it dislikes (which costs a press).
//   altar:  dislikes leaving more layers on the altar
//   pieces: dislikes losing one of the runes the last node needs. It gives up on a rule 1 time in 20.
//   picky:  never leaves an arrow pointing at nothing
export const PLAYERS = {
  random: {}, altar: { altar: true }, pieces: { pieces: true },
  picky: { picky: true }, "picky altar": { picky: true, altar: true }, "picky pieces": { picky: true, pieces: true },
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
      const worse = player.altar && layers(found.altar[to]) > layers(found.altar[i])
        || player.pieces && found.pieces[to] < found.pieces[i];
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
    if (!found.altar[i] || set.filter((s, p) => s === goal[p]).length !== 1) continue;
    const blanks = set.filter((s, p) => found.targets[p][s][1] === null).length;
    if (blanks < fewest) { fewest = blanks; best = i; }
  }
  return best;
}

export function rate(room, found) {
  const start = chooseStart(found);
  if (start === undefined) return null;
  const players = Object.fromEntries(Object.entries(PLAYERS).map(([name, p]) => [name, play(found, start, p, 100)]));
  // A room is only as hard as its luckiest kind of player finds it.
  return { room, found, start, players, score: Math.min(...Object.values(players)) - 4 * found.crossings };
}

// Best rated first, one room per solution shape.
function shortlist(rated, size) {
  const plans = new Set();
  return rated.sort((a, b) => b.score - a.score)
    .filter(r => !plans.has(r.found.plan) && plans.add(r.found.plan)).slice(0, size);
}

function search(seed, seconds, pivots, want) {
  state = seed * 7919 + 13;
  chain = want;
  const kept = new Map(), end = Date.now() + seconds * 1000, length = chain ? 40000 : 12000; // chain rooms are bigger and settle slower
  while (Date.now() < end) {
    let room = randomRoom(pivots), now = judge(room);
    for (let i = 0; i < length && (i % 256 || Date.now() < end); i++) {
      const heat = 6 * (1 - i / length) + 0.3, next = mutate(room), then = judge(next);
      if (then.cost > now.cost && rnd() >= Math.exp((now.cost - then.cost) / heat)) continue;
      room = next;
      now = then;
      if (!now.ok || now.live < 16 || now.cascade < chain) continue;
      const best = kept.get(now.plan);
      if (!best || now.cost < best.found.cost) kept.set(now.plan, { room, found: now });
    }
  }
  const cheapest = [...kept.values()].sort((a, b) => a.found.cost - b.found.cost).slice(0, 60);
  return shortlist(cheapest.map(k => rate(k.room, k.found)).filter(Boolean), 10);
}

function toLua({ room, found, start, players }) {
  const name = c => c >= 100 ? LOCKED[c - 100][0] : c === 0 ? "R" : "ABCDEFGH"[c - 1];
  const pos = p => `{ ${p[0]}, ${p[1]} }`, set = digits(start, room.pivots.length), goal = digits(found.solution, room.pivots.length);
  const dirs = s => found.targets.map((t, j) => t[s[j]][0] + 1).join(",");
  return `-- Found by tools/search.mjs. Mean presses to win: ${Object.entries(players).map(([k, v]) => `${k} ${v}`).join(", ")}.
-- test.lua entry: { start = "${dirs(set)}", states = ${found.altar.length}, solution = "${dirs(goal)}" }
return {
    tile = ${TILE},
    w = ${W},
    h = ${H},
    altar = ${pos(ALTAR)},
    inputs = { "L3", "R" },
    nodes = {
        ${LOCKED.map(l => `${l[0]} = ${pos(l[1])}`).join(", ")},
        ${room.nodes.map((p, i) => `${name(i)} = ${pos(p)}`).join(", ")},
    },
    bridges = {
${LOCKED_BRIDGES.map(b => `        { "${b[0]}", "${b[1]}" },`).join("\n")}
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
  const [folder, seconds = "40", pivots = "5", seed = "1", want = "0"] = process.argv.slice(2);
  if (!folder) { console.error("node tools/search.mjs <output folder> [seconds] [pivots] [seed] [chain]"); process.exit(1); }
  const workers = Math.max(1, Math.floor(availableParallelism() / 2)); // leave the computer usable
  const results = await Promise.all(Array.from({ length: workers }, (_, i) => new Promise((done, fail) => {
    new Worker(new URL(import.meta.url), { workerData: { search: [Number(seed) * 1000 + i, Number(seconds), Number(pivots), Number(want)] } })
      .on("message", done).on("error", fail);
  })));
  const best = shortlist(results.flat(), 10);
  mkdirSync(folder, { recursive: true });
  best.forEach((r, i) => {
    writeFileSync(`${folder}/${i + 1}.lua`, toLua(r));
    console.log(`${i + 1}. score ${r.score}  crossings ${r.found.crossings}  shared ${r.found.shared}  chain ${r.found.cascade}  ${Object.entries(r.players).map(([k, v]) => `${k} ${v}`).join(", ")}  | ${r.found.plan}`);
  });
  if (!best.length) console.log("Nothing found. Try more seconds or another seed.");
}
