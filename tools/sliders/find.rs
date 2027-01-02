// Finds rooms with runes that slide, with or without loops, and plays any room with simulated players.
//   rustc -O -C target-cpu=native tools/sliders/find.rs -o target/sliders
//   target/sliders find KIND SECONDS SEED [THREADS] [KEEP]   writes the best to out/KIND_1.lua and so on
//   target/sliders rank ROOM.lua...                          plays them, easiest first
//   target/sliders squeeze SECONDS ROOM.lua...               tries to fit a room without sliders onto one screen
//   target/sliders screen FOLDER SECONDS ROOM.lua...         does so, and keeps the ones that fit in FOLDER, to join up
//   target/sliders solve ROOM.lua...                         a shortest way: each piece, pivots first, and its new setting
// KIND is a brief in `kind`, which is the place to add one: what is fixed, and what the room should be like.
//
// rank: "set once" is how often a player wins who knows where every piece ends up and puts each there, once, in some
// order, turning it the shorter way round: in a room with loops, the longer way may win when this says never. "order" is the presses for one who knows that, but has to find out how to get there. "luck" is the presses for
// the luckiest of those who know nothing. 5000 means it never got there. None of this says whether a person can follow it.
//
// In a room with loops, a slide stops where it starts a ripple, as in the game.
//
// The kinds that start with "join" put such screens side by side, from the folder that SCREENS names, and tie them together.
// That is how to get rooms that could not have fit onto one. Rooms with loops come out too small, so let those grow: with GROW,
// a folder of such rooms, the search starts from them. The kinds that start with "far" grow from nothing, and are bigger
// than the screen, for World 4, but with few pieces. Neither has sliders. See also tools/big/find.rs.
use std::collections::{HashMap, VecDeque};
use std::fmt::Write;
use std::sync::{Arc, Mutex};
use std::time::Instant;
type P = (i32, i32);
// The ways, as in graph.lua: 4 straight, then 4 diagonal.
const ST: [P; 8] = [(0, -1), (1, 0), (0, 1), (-1, 0), (1, -1), (1, 1), (-1, 1), (-1, -1)];
// Where each way is on the way round, clockwise, and how far it is from one to another.
const ROUND: [i32; 8] = [0, 2, 4, 6, 1, 3, 5, 7];
fn round(a: u8, b: u8) -> i32 {
    (ROUND[b as usize] - ROUND[a as usize]).rem_euclid(8)
}
// Whether a pivot can point that way. reach: 0 straight, 1 diagonal, 2 all eight.
fn can(reach: u8, d: usize) -> bool {
    reach == 2 || (reach == 1) == (d > 3)
}
const N: usize = 64; // the most runes
const PV: usize = 7; // and pivots
const SL: usize = 4; // and sliders
const LIMIT: usize = 5000;
const PAGE: P = (19, 12); // a screen, in tiles
fn page(p: P) -> P {
    (p.0 / PAGE.0, p.1 / PAGE.1)
}

#[derive(Clone)]
struct Rng(u64);
impl Rng {
    fn n(&mut self) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0.wrapping_mul(0x2545F4914F6CDD1D) >> 16
    }
    fn b(&mut self, n: usize) -> usize {
        (self.n() % n.max(1) as u64) as usize
    }
    fn f(&mut self) -> f64 {
        (self.n() % 1000000) as f64 / 1e6
    }
}
#[derive(Clone)]
struct Ar {
    a: usize,
    b: usize,
    k: u8, // how it bends, 9 for the points in v
    v: Vec<P>,
}
#[derive(Clone)]
struct Sl {
    o: usize,
    a: P,
    down: bool,
    k: usize, // stops
    dir: i8,  // its own arrow, or -1
}
impl Sl {
    fn at(&self, i: usize) -> P {
        if self.down { (self.a.0, self.a.1 + i as i32) } else { (self.a.0 + i as i32, self.a.1) }
    }
}
#[derive(Clone)]
struct Rm {
    w: i32,
    h: i32,
    tile: i32,
    names: Vec<String>,
    n: Vec<P>, // the runes that slide last; their places are not used
    lock: usize, // the first runes are the example, and stay
    e: Vec<Ar>,
    elock: usize,
    p: Vec<(usize, P, u8)>, // whose, where, and its reach
    mix: Vec<u8>,           // the kinds of reach to pick from
    s: Vec<Sl>,
    al: Vec<(P, Vec<usize>)>,
    d: Vec<u8>, // start: pivots, then sliders
    shapes: HashMap<usize, u8>,
    loops: bool,
}
impl Rm {
    fn still(&self) -> usize {
        self.n.len() - self.s.len()
    }
    fn path(&self, e: &Ar) -> Vec<P> {
        let (a, b) = (self.n[e.a], self.n[e.b]);
        let mut out = vec![a];
        match e.k {
            1 => out.push((a.0, b.1)),
            2 => out.push((b.0, a.1)),
            3 | 4 => {
                let s = if e.k == 3 { 1 } else { -1 };
                if a.0 == b.0 {
                    let d = (b.1 - a.1).signum();
                    out.extend([(a.0 + s, a.1 + d), (a.0 + s, b.1 - d)])
                } else if a.1 == b.1 {
                    let d = (b.0 - a.0).signum();
                    out.extend([(a.0 + d, a.1 + s), (b.0 - d, a.1 + s)])
                } else {
                    out.push((-9, -9))
                }
            }
            9 => out.extend(&e.v),
            _ => {}
        }
        out.push(b);
        out
    }
}

// ---- the rules

// What every arrow hits, for each way the sliders can stand.
struct Sim {
    legal: Vec<bool>,
    t: Vec<[[i8; 8]; PV]>, // -1 nothing, -2 its own rune, or a way it can't point
    sb: Vec<[i8; SL]>,
    size: [usize; SL],
}
fn index(size: &[usize; SL], at: &[u8]) -> usize {
    (0..SL).rev().fold(0, |c, i| c * size[i] + *at.get(i).unwrap_or(&0) as usize)
}
fn simulate(r: &Rm) -> Sim {
    let mut size = [1; SL];
    for (i, s) in r.s.iter().enumerate() {
        size[i] = s.k
    }
    let total: usize = size.iter().product();
    let still = r.still();
    let mut grid = vec![-1i8; (r.w * r.h) as usize];
    for i in 0..still {
        grid[(r.n[i].0 + r.n[i].1 * r.w) as usize] = i as i8
    }
    let beam = |g: &Vec<i8>, from: P, d: usize| {
        let (mut x, mut y) = from;
        loop {
            x += ST[d].0;
            y += ST[d].1;
            if x < 0 || y < 0 || x >= r.w || y >= r.h {
                return -1;
            }
            let v = g[(x + y * r.w) as usize];
            if v >= 0 {
                return v;
            }
        }
    };
    let mut out = Sim { legal: vec![], t: vec![], sb: vec![], size };
    for c in 0..total {
        let (mut k, mut at) = (c, [0usize; SL]);
        for i in 0..SL {
            at[i] = k % size[i];
            k /= size[i]
        }
        let pos: Vec<P> = r.s.iter().enumerate().map(|(i, s)| s.at(at[i])).collect();
        let ok = (0..pos.len()).all(|i| {
            (0..i).all(|j| pos[i] != pos[j]) && !r.n[..still].contains(&pos[i])
        });
        let mut g = grid.clone();
        for (i, q) in pos.iter().enumerate() {
            g[(q.0 + q.1 * r.w) as usize] = (still + i) as i8
        }
        let mut t = [[-1i8; 8]; PV];
        for (i, v) in r.p.iter().enumerate() {
            for d in 0..8 {
                let x = if can(v.2, d) { beam(&g, v.1, d) } else { -2 };
                t[i][d] = if x == v.0 as i8 { -2 } else { x }
            }
        }
        let mut sb = [-1i8; SL];
        for (i, s) in r.s.iter().enumerate() {
            if s.dir >= 0 {
                sb[i] = beam(&g, pos[i], s.dir as usize)
            }
        }
        out.legal.push(ok);
        out.t.push(t);
        out.sb.push(sb)
    }
    out
}
type D = [u8; PV + SL];
#[derive(Clone, Copy, PartialEq, Eq, Hash)]
struct Brd {
    d: D,
    v: [u8; N],
}
fn looks(r: &Rm, sim: &Sim, d: &D) -> ([u64; N], usize) {
    let np = r.p.len();
    let c = index(&sim.size, &d[np..np + r.s.len()]);
    let mut o = [0u64; N];
    for e in &r.e {
        o[e.a] |= 1 << e.b
    }
    for (i, v) in r.p.iter().enumerate() {
        let x = sim.t[c][i][d[i] as usize];
        if x >= 0 {
            o[v.0] |= 1 << x
        }
    }
    for (i, s) in r.s.iter().enumerate() {
        if sim.sb[c][i] >= 0 {
            o[s.o] |= 1 << sim.sb[c][i]
        }
    }
    (o, c)
}
// Steps until the ripple is over, or None if it never is. moved: every rune that changed on the way.
fn wave(o: &[u64; N], n: usize, v: &mut [u8; N], moved: &mut u64) -> Option<usize> {
    let (mut steps, mut met) = (0, *v);
    loop {
        let mut nv = *v;
        let mut ch = 0u64;
        for a in 0..n {
            let (mut s, mut m) = (0u32, o[a]); // the values it sees, and the runes
            while m > 0 {
                s |= 1 << v[m.trailing_zeros() as usize];
                m &= m - 1
            }
            let x = (!s).trailing_zeros() as u8;
            if x != v[a] {
                nv[a] = x;
                ch |= 1 << a
            }
        }
        if ch == 0 {
            return Some(steps);
        }
        *moved |= ch;
        *v = nv;
        steps += 1;
        // a board that comes back will do so for ever
        if *v == met || steps > 60 {
            return None;
        }
        if steps & (steps - 1) == 0 {
            met = *v
        }
    }
}
fn cyclic(o: &[u64; N], n: usize) -> u64 {
    let mut re = *o;
    for k in 0..n {
        for i in 0..n {
            if re[i] >> k & 1 > 0 {
                re[i] |= re[k]
            }
        }
    }
    (0..n).filter(|&i| re[i] >> i & 1 > 0).fold(0, |m, i| m | 1 << i)
}
fn altars(r: &Rm, v: &[u8; N]) -> Vec<u8> {
    r.al.iter().map(|a| a.1.iter().fold(0, |x, &n| x ^ v[n])).collect()
}
#[derive(Clone, Copy)]
struct Mv {
    p: u8,
    to: u8,
    b: i32, // the board it leads to, -2 for a ripple that never ends
    steps: u8,
    moved: u64,
    blank: bool, // the arrow hits nothing
}
struct Dy {
    st: Vec<Brd>,
    tr: Vec<Vec<Mv>>,
    win: Vec<bool>,
    dist: Vec<i32>,
    endless: usize,
    knots: usize, // boards with a loop, where there should be none
    moved: u64,
    seen: u64, // runes that some arrow ever sees on a board
}
fn first(r: &Rm, sim: &Sim) -> Option<Brd> {
    let mut b = Brd { d: [0; PV + SL], v: [0; N] };
    b.d[..r.d.len()].copy_from_slice(&r.d);
    let (o, c) = looks(r, sim, &b.d);
    if !sim.legal[c] || (0..r.p.len()).any(|i| sim.t[c][i][b.d[i] as usize] == -2) {
        return None;
    }
    for (&n, &x) in &r.shapes {
        b.v[n] = x
    }
    // what the arrows decide, around the given shapes
    for _ in 0..r.n.len() + 1 {
        for a in 0..r.n.len() {
            if !r.shapes.contains_key(&a) {
                let s = (0..r.n.len()).filter(|&x| o[a] >> x & 1 > 0).fold(0u32, |s, x| s | 1 << b.v[x]);
                b.v[a] = (!s).trailing_zeros() as u8
            }
        }
    }
    wave(&o, r.n.len(), &mut b.v, &mut 0)?;
    Some(b)
}
// most: the solutions after which to give up, as there should be one.
fn explore(r: &Rm, sim: &Sim, b: Brd, cap: usize, most: usize) -> Option<Dy> {
    let (np, n) = (r.p.len(), r.n.len());
    let mut ix = HashMap::new();
    ix.insert(b, 0i32);
    let mut dy = Dy { st: vec![b], tr: vec![], win: vec![], dist: vec![], endless: 0, knots: 0, moved: 0, seen: 0 };
    let mut won: Vec<D> = vec![];
    let mut i = 0;
    while i < dy.st.len() {
        let b = dy.st[i];
        let (o, c) = looks(r, sim, &b.d);
        for a in 0..n {
            dy.seen |= o[a]
        }
        if !r.loops && cyclic(&o, n) > 0 {
            dy.knots += 1
        }
        let w = altars(r, &b.v).iter().all(|&x| x == 0);
        dy.win.push(w);
        if w && !won.contains(&b.d) {
            won.push(b.d);
            if won.len() > most {
                return None;
            }
        }
        let mut row = vec![];
        if !w {
            let mut go = |dy: &mut Dy, d: D, p: usize, blank: bool| -> Option<bool> {
                let (o, _) = looks(r, sim, &d);
                let (mut v, mut moved) = (b.v, 0);
                let steps = wave(&o, n, &mut v, &mut moved);
                dy.moved |= moved;
                let to = match steps {
                    None => {
                        dy.endless += 1;
                        -2
                    }
                    Some(_) => {
                        let k = Brd { d, v };
                        let q = *ix.entry(k).or_insert(dy.st.len() as i32);
                        if q as usize == dy.st.len() {
                            if dy.st.len() >= cap {
                                return None;
                            }
                            dy.st.push(k)
                        }
                        q
                    }
                };
                row.push(Mv { p: p as u8, to: d[p], b: to, steps: steps.unwrap_or(99) as u8, moved, blank });
                Some(moved > 0)
            };
            for p in 0..np {
                // one notch at a time, as in the game, for each sets off a ripple of its own
                let ways = || (0..8u8).filter(|&d| d != b.d[p] && sim.t[c][p][d as usize] != -2);
                let next = ways().min_by_key(|&d| round(b.d[p], d));
                let last = ways().min_by_key(|&d| round(d, b.d[p])).filter(|&d| Some(d) != next);
                for d in next.into_iter().chain(last) {
                    let mut e = b.d;
                    e[p] = d;
                    go(&mut dy, e, p, sim.t[c][p][d as usize] == -1)?;
                }
            }
            for s in 0..r.s.len() {
                for way in [-1i32, 1] {
                    let mut at = b.d[np + s] as i32 + way;
                    while at >= 0 && at < r.s[s].k as i32 {
                        let mut e = b.d;
                        e[np + s] = at as u8;
                        if !sim.legal[index(&sim.size, &e[np..np + r.s.len()])] {
                            break;
                        }
                        if go(&mut dy, e, np + s, false)? && r.loops {
                            break;
                        }
                        at += way
                    }
                }
            }
        }
        dy.tr.push(row);
        i += 1
    }
    let n = dy.st.len();
    let mut rev = vec![vec![]; n];
    for (a, row) in dy.tr.iter().enumerate() {
        for m in row {
            if m.b >= 0 {
                rev[m.b as usize].push(a)
            }
        }
    }
    dy.dist = vec![-1; n];
    let mut q: VecDeque<usize> = (0..n).filter(|&a| dy.win[a]).collect();
    for &a in &q {
        dy.dist[a] = 0
    }
    while let Some(a) = q.pop_front() {
        for &b in &rev[a] {
            if dy.dist[b] < 0 {
                dy.dist[b] = dy.dist[a] + 1;
                q.push_back(b)
            }
        }
    }
    Some(dy)
}

// ---- the simulated players

fn goals(dy: &Dy) -> Vec<D> {
    let mut g: Vec<D> = (0..dy.st.len()).filter(|&i| dy.win[i]).map(|i| dy.st[i].d).collect();
    g.sort();
    g.dedup();
    g
}
// Brings one piece where it belongs, going on after every ripple that stops it.
fn bring(dy: &Dy, np: usize, mut s: usize, p: usize, to: u8) -> Option<usize> {
    // the shorter way round, and no turning back, or an endless ripple on that side would have it go to and fro for ever
    let on = p < np && round(dy.st[s].d[p], to) <= 4;
    while dy.st[s].d[p] != to && !dy.win[s] {
        let at = dy.st[s].d[p] as i32;
        let m = dy.tr[s].iter().filter(|m| m.p as usize == p && m.b >= 0);
        let m = if p < np && dy.tr[s].iter().any(|m| m.p as usize == p && m.to == to) {
            m.filter(|m| m.to == to).next()
        } else if p < np {
            let far = |a: u8, b: u8| if on { round(a, b) } else { round(b, a) };
            m.filter(|m| far(at as u8, m.to) <= far(at as u8, to)).min_by_key(|m| far(at as u8, m.to))
        } else {
            m.filter(|m| (m.to as i32 - at).signum() == (to as i32 - at).signum() && (m.to as i32 - at).abs() <= (to as i32 - at).abs())
                .max_by_key(|m| (m.to as i32 - at).abs())
        }?;
        s = m.b as usize
    }
    Some(s)
}
// How many of the orders work, in which each wrong piece is brought to its place once.
fn once(dy: &Dy, np: usize, s: usize, goal: &D) -> f64 {
    fn go(dy: &Dy, np: usize, s: usize, left: &mut Vec<usize>, g: &D) -> f64 {
        if dy.win[s] {
            return 1.;
        }
        let n = left.len();
        let mut f = 0.;
        for i in 0..n {
            let p = left.remove(i);
            if let Some(t) = bring(dy, np, s, p, g[p]) {
                f += go(dy, np, t, left, g) / n as f64
            }
            left.insert(i, p)
        }
        f
    }
    let mut left: Vec<usize> = (0..PV + SL).filter(|&p| dy.st[s].d[p] != goal[p]).collect();
    go(dy, np, s, &mut left, goal)
}
// The players of World 2's rooms.py, and "order", who knows where everything goes.
const PLAYERS: [&str; 8] = ["random", "altar", "pieces", "steady", "picky", "pickyaltar", "pickypieces", "order"];
fn play(r: &Rm, dy: &Dy, s0: usize, who: usize, games: usize, rng: &mut Rng) -> f64 {
    let wins: Vec<usize> = (0..dy.st.len()).filter(|&i| dy.win[i]).collect();
    let goal = dy.st[wins[0]].d;
    let need: Vec<usize> = r.al.iter().flat_map(|a| a.1.clone()).collect();
    let mut shapes: Vec<Vec<u8>> = wins.iter().map(|&w| need.iter().map(|&n| dy.st[w].v[n]).collect()).collect();
    shapes.sort();
    shapes.dedup();
    // what each player can't bear to make worse
    let worth: Vec<i32> = dy.st.iter().map(|b| match who {
        1 | 5 => -altars(r, &b.v).iter().map(|x| x.count_ones() as i32).sum::<i32>(),
        2 | 6 => shapes.iter().map(|g| need.iter().zip(g).filter(|(&n, &x)| b.v[n] == x).count() as i32).max().unwrap(),
        3 => altars(r, &b.v).iter().filter(|&&x| x == 0).count() as i32,
        7 => -(0..PV + SL).filter(|&p| b.d[p] != goal[p]).map(|p| if p < r.p.len() && r.p[p].2 == 2 { 1 + round(b.d[p], goal[p]).min(round(goal[p], b.d[p])) } else if p < r.p.len() { 2 } else { (b.d[p] as i32 - goal[p] as i32).abs() }).sum::<i32>(),
        _ => 0,
    }).collect();
    let mut total = 0;
    for _ in 0..games {
        let (mut k, mut n) = (s0, 0);
        while !dy.win[k] && n < LIMIT {
            n += 1;
            if dy.tr[k].is_empty() || dy.dist[k] < 0 && rng.f() < 0.1 {
                k = s0;
                continue;
            }
            let m = dy.tr[k][rng.b(dy.tr[k].len())];
            if m.b < 0 || (4..7).contains(&who) && m.blank || worth[m.b as usize] < worth[k] && rng.f() > 0.05 {
                n += 1;
                continue;
            }
            k = m.b as usize
        }
        total += n.min(LIMIT)
    }
    total as f64 / games as f64
}
fn luck(r: &Rm, dy: &Dy, s: usize, games: usize, rng: &mut Rng) -> Vec<f64> {
    (0..8).map(|w| if w == 3 && r.al.len() < 2 { LIMIT as f64 } else { play(r, dy, s, w, games, rng) }).collect()
}

// ---- how it looks

fn o3(a: P, b: P, c: P) -> i32 {
    (b.0 - a.0) * (c.1 - a.1) - (b.1 - a.1) * (c.0 - a.0)
}
fn dist(p: P, a: P, b: P) -> f64 {
    let (dx, dy) = ((b.0 - a.0) as f64, (b.1 - a.1) as f64);
    let l = dx * dx + dy * dy;
    let (px, py) = ((p.0 - a.0) as f64, (p.1 - a.1) as f64);
    let t = if l > 0. { ((px * dx + py * dy) / l).clamp(0., 1.) } else { 0. };
    ((px - t * dx).powi(2) + (py - t * dy).powi(2)).sqrt()
}
fn crosses(a: P, b: P, c: P, d: P) -> bool {
    o3(a, b, c).signum() * o3(a, b, d).signum() < 0 && o3(c, d, a).signum() * o3(c, d, b).signum() < 0
}
fn overlaps(a: P, b: P, c: P, d: P) -> bool {
    if a == b || c == d || o3(a, b, c) != 0 || o3(a, b, d) != 0 {
        return false;
    }
    let u = |p: P| if a.0 != b.0 { p.0 } else { p.1 };
    u(a).max(u(b)).min(u(c).max(u(d))) > u(a).min(u(b)).max(u(c).min(u(d)))
}
fn gap(a: P, b: P, c: P, d: P) -> f64 {
    if crosses(a, b, c, d) {
        return 0.;
    }
    dist(a, c, d).min(dist(b, c, d)).min(dist(c, a, b)).min(dist(d, a, b))
}
fn slant(a: P, b: P) -> bool {
    (a.0 - b.0).abs() == (a.1 - b.1).abs()
}
fn faults(r: &Rm) -> f64 {
    let mut f = 0.;
    let inside = |p: P| p.0 >= 0 && p.1 >= 0 && p.0 < r.w && p.1 < r.h;
    let mut pts: Vec<(P, u8)> = r.n[..r.still()].iter().map(|&p| (p, 0)).collect();
    pts.extend(r.p.iter().map(|v| (v.1, 1)));
    pts.extend(r.al.iter().map(|a| (a.0, 2)));
    if pts.iter().any(|q| !inside(q.0)) || r.s.iter().any(|s| !inside(s.at(0)) || !inside(s.at(s.k - 1))) {
        return 99.;
    }
    for i in 0..pts.len() {
        for j in 0..i {
            let (p, q) = (pts[i], pts[j]);
            let m = (p.0 .0 - q.0 .0).abs().max((p.0 .1 - q.0 .1).abs());
            if m == 0 {
                return 99.;
            }
            f += (m < if p.1 == 2 || q.1 == 2 { 3 } else { 2 }) as u8 as f64
        }
    }
    // where two screens meet, a rune would be cut in half
    let seam = |p: P, by: i32| [(p.0, r.w, PAGE.0), (p.1, r.h, PAGE.1)].iter().any(|&(x, size, page)| {
        size > page && (1..size / page).any(|k| x + by >= k * page - 1 && x - by <= k * page)
    });
    f += 2. * r.al.iter().filter(|a| a.0 .0 < 1 || a.0 .1 < 1 || a.0 .0 > r.w - 2 || a.0 .1 > r.h - 2).count() as f64;
    f += 2. * pts.iter().filter(|q| seam(q.0, (q.1 == 2) as i32)).count() as f64;
    // still lines: 0 grey, 1 to an altar, 2 from a rune to its pivot
    let mut s: Vec<(P, P, P, P, u8)> = vec![];
    for e in &r.e {
        let v = r.path(e);
        for w in v.windows(2) {
            if !inside(w[0]) || !inside(w[1]) || w[0] == w[1] {
                return 99.;
            }
            f += (w[1] != v[v.len() - 1] && seam(w[1], 0)) as u8 as f64;
            s.push((w[0], w[1], v[0], v[v.len() - 1], 0))
        }
    }
    for a in &r.al {
        for &n in &a.1 {
            s.push((r.n[n], a.0, r.n[n], a.0, 1))
        }
    }
    for v in &r.p {
        let (a, b) = (r.n[v.0], v.1);
        let (x, y) = ((a.0 - b.0).abs(), (a.1 - b.1).abs());
        if a == b || !(x == y && v.2 > 0 || (x == 0 || y == 0) && v.2 != 1) {
            return 99.;
        }
        s.push((a, b, a, b, 2))
    }
    for x in &s {
        let l = (x.0 .0 - x.1 .0).abs() + (x.0 .1 - x.1 .1).abs();
        f += (l < [1, 3, 2][x.4 as usize]) as u8 as f64;
        for q in &pts {
            if q.0 != x.2 && q.0 != x.3 && dist(q.0, x.0, x.1) < [if slant(x.0, x.1) { 0.7 } else { 0.95 }, 0.6, 1.9][q.1 as usize] {
                f += 1.
            }
        }
    }
    for i in 0..s.len() {
        for j in 0..i {
            let (x, y) = (&s[i], &s[j]);
            if overlaps(x.0, x.1, y.0, y.1) {
                f += 1.5
            } else if crosses(x.0, x.1, y.0, y.1) {
                f += 0.5
            }
        }
    }
    // slots: clear of everything that stands still, and only crossing each other
    for (i, v) in r.s.iter().enumerate() {
        let (a, b) = (v.at(0), v.at(v.k - 1));
        for q in &pts {
            f += 1.5 * (dist(q.0, a, b) < [2., 1.9, 2.4][q.1 as usize]) as u8 as f64
        }
        for x in &s {
            f += 1.5 * (gap(a, b, x.0, x.1) < 0.9) as u8 as f64
        }
        for w in &r.s[..i] {
            let g = gap(a, b, w.at(0), w.at(w.k - 1));
            f += if v.down == w.down { 2. * (g < 2.) as u8 as f64 } else { (g > 0. && g < 2.) as u8 as f64 }
        }
    }
    // arrows that turn or ride, as far as they can ever reach: to the first still rune, or the last slot before the edge
    let stops: Vec<P> = r.s.iter().flat_map(|v| (0..v.k).map(move |i| v.at(i))).collect();
    let reach = |from: P, d: usize| {
        let (mut q, mut last) = (from, from);
        loop {
            q = (q.0 + ST[d].0, q.1 + ST[d].1);
            if !inside(q) {
                return (last, false);
            }
            if stops.contains(&q) {
                last = q
            }
            if r.n[..r.still()].contains(&q) {
                return (q, true);
            }
        }
    };
    let mut beams: Vec<(P, P, usize)> = vec![];
    for (i, v) in r.p.iter().enumerate() {
        let a = r.n[v.0];
        for d in 0..8 {
            if can(v.2, d) && ST[d] != ((a.0 - v.1 .0).signum(), (a.1 - v.1 .1).signum()) {
                let e = reach(v.1, d).0;
                beams.push((v.1, if e == v.1 { (e.0 + ST[d].0, e.1 + ST[d].1) } else { e }, i))
            }
        }
    }
    for (i, v) in r.s.iter().enumerate() {
        if v.dir >= 0 {
            let along = (v.dir % 2 == 0) == v.down;
            for k in 0..v.k {
                if !along || k == 0 || k == v.k - 1 {
                    beams.push((v.at(k), reach(v.at(k), v.dir as usize).0, 10 + i))
                }
            }
        }
    }
    for (i, b) in beams.iter().enumerate() {
        for q in &pts {
            if q.1 > 0 && q.0 != b.0 && dist(q.0, b.0, b.1) < [0., 0.6, 1.9][q.1 as usize] {
                f += 2.
            }
            if q.1 == 0 && q.0 != b.1 && dist(q.0, b.0, b.1) < if slant(b.0, b.1) { 0.7 } else { 0.95 } {
                f += 0.5
            }
        }
        for x in &s {
            if overlaps(b.0, b.1, x.0, x.1) {
                f += 1.5
            } else if crosses(b.0, b.1, x.0, x.1) {
                f += 0.2
            }
        }
        for c in &beams[..i] {
            if c.2 != b.2 && overlaps(b.0, b.1, c.0, c.1) {
                f += 1.
            }
        }
    }
    // the name and tally need the bottom left, or the top left
    let all: Vec<(P, P)> = s.iter().map(|x| (x.0, x.1)).chain(beams.iter().map(|b| (b.0, b.1))).chain(r.s.iter().map(|v| (v.at(0), v.at(v.k - 1)))).collect();
    let clear = |y0: i32| !pts.iter().any(|q| q.0 .0 <= 7 && (y0..y0 + 2).contains(&q.0 .1)) && !all.iter().any(|x| (0..=12).any(|k| {
        let u = k as f64 / 12.;
        let (px, py) = (x.0 .0 as f64 + u * (x.1 .0 - x.0 .0) as f64, x.0 .1 as f64 + u * (x.1 .1 - x.0 .1) as f64);
        px < 7.6 && py > y0 as f64 - 0.6 && py < y0 as f64 + 1.6
    }));
    if !clear(r.h - 2) {
        f += 0.7
    }
    f
}

// ---- finding

#[derive(Clone)]
struct Kind {
    base: Rm,
    reach: Vec<u8>,        // of each pivot, or none for straight ones
    free: (usize, usize),  // runes to add
    np: usize,             // pivots
    sl: Vec<(bool, usize, usize)>, // sliders: whether each brings an arrow, and how many stops
    far: i32,              // turns
    once: f64,             // the most that putting each piece right once may work
    same: bool,            // every piece starts where it ends
    stay: bool,            // every pivot does
    twice: &'static str,   // the lesson to need from both sliders, one up and down and one sideways
    luck: (f64, f64),      // presses for the luckiest player
    know: f64,             // the fewest for one who knows where everything ends up
    fin: usize,            // steps in the last ripple, or 0
    cap: usize,
    big: Option<Far>,
    screens: Arc<Vec<(Rm, D)>>, // to join up, each with its solution
    grow: Arc<Vec<(Rm, D)>>,    // or rooms to start from instead
}
// What a room bigger than the screen should be like.
#[derive(Clone)]
struct Far {
    pieces: usize, // at least, counting runes, pivots and altars: one screen has held 30
    hush: bool,   // every pivot on the first screen starts right
    knot: bool,   // a loop runs from one screen to another
    rune: u8,     // the biggest that an altar needs at the end, or 0 for any small one
    trips: usize, // pivots that an altar on another screen relies on, at the end
    spider: bool, // the turn that wins is an eight-way pivot's, and its ripple runs out in many directions
}
// The runes and altars that are given. The live ones come last, and have no arrows yet.
fn frame(name: &str) -> Rm {
    let (n, e, al): (Vec<P>, Vec<(usize, usize, u8)>, Vec<(P, Vec<usize>)>) = match name {
        // a dot, a diamond, or both, to match
        "dot" => (vec![(2, 6), (2, 9), (8, 6)], vec![(0, 1, 0)], vec![((5, 6), vec![0, 2])]),
        "diamond" => (vec![(2, 6), (0, 6), (2, 9), (8, 6)], vec![(0, 1, 0), (0, 2, 0), (1, 2, 1)], vec![((5, 6), vec![0, 3])]),
        "both" => (
            vec![(3, 5), (3, 2), (0, 5), (3, 8), (6, 2), (9, 5)],
            vec![(0, 1, 0), (0, 2, 0), (0, 3, 0), (1, 2, 2), (1, 4, 0), (2, 3, 1)],
            vec![((6, 5), vec![0, 5])],
        ),
        // two live runes that have to match, and no example
        "pair" => (vec![(6, 6), (12, 6)], vec![], vec![((9, 6), vec![0, 1])]),
        // three, one of them fixed
        "trio" => (vec![(2, 5), (2, 8), (5, 2), (8, 5)], vec![(0, 1, 0)], vec![((5, 5), vec![0, 2, 3])]),
        // two altars: a diamond above and a dot below
        "two" => (
            vec![(4, 2), (4, 8), (1, 5), (4, 5), (10, 2), (10, 8)],
            vec![(0, 3, 0), (0, 2, 2), (1, 3, 0), (2, 3, 0)],
            vec![((7, 2), vec![0, 4]), ((7, 8), vec![1, 5])],
        ),
        // two altars that share a live rune
        "shared" => (
            vec![(2, 3), (2, 0), (2, 8), (0, 6), (2, 10), (8, 3), (8, 8)],
            vec![(0, 1, 0), (2, 4, 0), (2, 3, 2), (3, 4, 1)],
            vec![((5, 3), vec![0, 5]), ((5, 8), vec![2, 6])],
        ),
        // bigger than the screen: one altar with two runes or three, two altars, or one on all but the last of four screens
        "far" | "fartall" => (vec![(3, 5), (9, 5)], vec![], vec![((6, 5), vec![0, 1])]),
        "joinwide" | "jointall" | "joinfour" => (vec![], vec![], vec![]),
        "farthree" => (vec![(3, 5), (9, 5), (6, 2)], vec![], vec![((6, 5), vec![0, 1, 2])]),
        "fartwo" => (vec![(4, 5), (10, 5), (28, 5), (34, 5)], vec![], vec![((7, 5), vec![0, 1]), ((31, 5), vec![2, 3])]),
        "farbelow" => (vec![(4, 5), (10, 5), (6, 17), (12, 17)], vec![], vec![((7, 5), vec![0, 1]), ((9, 17), vec![2, 3])]),
        "farboth" => (
            vec![(4, 5), (10, 5), (7, 8), (28, 5), (34, 5)],
            vec![],
            vec![((7, 5), vec![0, 1, 2]), ((31, 5), vec![3, 4])],
        ),
        "farfour" => (
            vec![(4, 5), (10, 5), (28, 5), (34, 5), (6, 17), (12, 17)],
            vec![],
            vec![((7, 5), vec![0, 1]), ((31, 5), vec![2, 3]), ((9, 17), vec![4, 5])],
        ),
        "farquad" => (vec![(4, 5), (10, 5), (28, 17), (34, 17)], vec![], vec![((7, 5), vec![0, 1]), ((31, 17), vec![2, 3])]),
        _ => panic!("no such frame"),
    };
    let (w, h) = match name {
        "farfour" | "farquad" | "joinfour" => (38, 24),
        "fartall" | "farbelow" | "jointall" => (19, 24),
        _ if name.starts_with("far") || name == "joinwide" => (38, 12),
        _ => PAGE,
    };
    Rm {
        w, h, tile: 16, names: vec![], lock: n.len(), n, elock: e.len(),
        e: e.into_iter().map(|(a, b, k)| Ar { a, b, k, v: vec![] }).collect(),
        p: vec![], mix: vec![0], s: vec![], al, d: vec![], shapes: HashMap::new(), loops: false,
    }
}
fn kind(k: &str) -> Kind {
    let mk = |f: &str, loops, free, np, sl: &[(bool, usize, usize)], far, luck| {
        let mut base = frame(f);
        base.loops = loops;
        Kind { base, reach: vec![], free, np, sl: sl.to_vec(), far, once: 0., same: false, stay: false, twice: "", luck, know: 0., fin: 0, cap: 4000, big: None, screens: Default::default(), grow: Default::default() }
    };
    let far = |f: &str, loops, free, np, turns, luck, hush, knot, trips| {
        Kind { big: Some(Far { pieces: 0, hush, knot, rune: 0, trips, spider: false }), once: if loops { 0. } else { 1. }, ..mk(f, loops, free, np, &[], turns, luck) }
    };
    let ring = (false, 2, 5);
    let rider = (true, 2, 5);
    let join = |f: &str, loops, reach: &[u8], turns, luck, trips| {
        let mut k = far(f, loops, (0, 0), reach.len(), turns, luck, false, loops, trips);
        k.big.as_mut().unwrap().pieces = if f == "joinfour" { 44 } else { 36 };
        k.reach = reach.to_vec();
        k.cap = 6000;
        k.far += reach.iter().filter(|&&r| r == 2).count() as i32; // those take more presses
        k.free = (8, if f == "joinfour" { 48 } else { 42 });
        let all = |from: String| {
            let mut files: Vec<_> = std::fs::read_dir(from).unwrap().map(|f| f.unwrap().path().to_str().unwrap().to_string()).collect();
            files.sort();
            files.iter().filter_map(|f| screen(f)).filter(|s| loops || !s.0.loops).collect::<Vec<_>>()
        };
        k.screens = Arc::new(all(std::env::var("SCREENS").expect("SCREENS has to name a folder of screens")));
        if let Ok(from) = std::env::var("GROW") {
            let like = |r: &Rm| (r.w, r.h, r.loops, r.p.len()) == (k.base.w, k.base.h, loops, k.np);
            k.grow = Arc::new(all(from).into_iter().filter(|s| like(&s.0)).collect());
        }
        k
    };
    let spider = |mut k: Kind| {
        k.big.as_mut().unwrap().spider = true;
        k
    };
    let hush = |mut k: Kind| {
        k.big.as_mut().unwrap().hush = true;
        k
    };
    let five = |mut k: Kind| {
        k.big.as_mut().unwrap().rune = 5;
        k
    };
    let square = |mut k: Kind| {
        k.big.as_mut().unwrap().rune = 4;
        k
    };
    match k {
        // teach: get into view, or look from elsewhere
        "view" => Kind { once: 1., twice: "view", ..mk("two", false, (2, 5), 2, &[(false, 2, 3); 2], 4, (12., 20.)) },
        "ride" => Kind { once: 0.5, twice: "ride", ..mk("two", false, (2, 5), 2, &[(true, 3, 5); 2], 4, (20., 28.)) },
        "share" => Kind { once: 1., ..mk("two", false, (3, 6), 2, &[(false, 3, 5)], 3, (30., 50.)) },
        // an old habit, and a mistake
        "cut" => mk("dot", true, (3, 5), 1, &[(false, 2, 4)], 3, (35., 70.)),
        "cutback" => Kind { same: true, ..mk("diamond", true, (3, 6), 2, &[(false, 3, 5)], 4, (60., 100.)) },
        "cutpair" => Kind { same: true, ..mk("pair", true, (3, 6), 2, &[ring], 4, (120., 170.)) },
        "stay" => Kind { stay: true, ..mk("both", false, (3, 6), 2, &[ring, rider], 3, (100., 150.)) },
        "staypair" => Kind { stay: true, ..mk("pair", false, (3, 7), 2, &[ring, rider], 3, (100., 150.)) },
        // both
        "three" => mk("pair", false, (3, 7), 2, &[ring, rider, ring], 6, (200., 500.)),
        "cuttwo" => mk("diamond", true, (3, 6), 2, &[ring, rider], 5, (300., 400.)),
        "cutboth" => mk("both", true, (3, 6), 2, &[ring, rider], 5, (300., 500.)),
        "twoaltars" => mk("two", false, (3, 7), 3, &[ring, rider], 6, (580., 700.)),
        "shared" => mk("shared", false, (3, 6), 3, &[ring, rider], 6, (580., 700.)),
        "twoloops" => mk("two", true, (3, 6), 3, &[ring, ring], 6, (1150., 1400.)),
        "boss" => mk("two", true, (3, 6), 3, &[ring, rider, ring], 8, (1700., 2600.)),
        "bossend" => Kind { fin: 5, ..kind("boss") },
        "bossdag" => mk("two", false, (4, 7), 3, &[ring, rider, rider], 8, (1700., 2600.)),
        // the secret rooms, which are mean: knowing where every piece ends up is not enough
        "knot" => Kind { know: 1500., ..mk("trio", true, (4, 7), 2, &[ring, rider, rider], 7, (2000., 4600.)) },
        "right" => Kind { same: true, know: 3000., ..mk("both", true, (3, 6), 2, &[ring, rider], 6, (700., 3000.)) },
        "much" => Kind { know: 1500., ..mk("two", true, (3, 6), 3, &[ring, rider, ring], 8, (2800., 4600.)) },
        // screens joined up: to teach, first with ordinary pivots, then with one that reaches further
        "jointeach" => join("joinwide", false, &[0; 3], 3, (14., 50.), 1),
        "jointeachtall" => join("jointall", false, &[0; 3], 3, (14., 50.), 1),
        "joindiagonal" => join("joinwide", false, &[1, 0], 2, (8., 30.), 1),
        "joindiagonals" => join("joinwide", false, &[1, 1, 0], 3, (16., 60.), 1),
        "joineight" => join("joinwide", false, &[2, 1], 2, (14., 60.), 1),
        "joineighttall" => join("jointall", false, &[2, 1], 2, (14., 60.), 1),
        // a habit, and a mistake
        "joinspider" => spider(join("joinwide", false, &[2, 1], 2, (14., 60.), 1)),
        "joinspidertall" => spider(join("jointall", false, &[2, 1], 2, (14., 60.), 1)),
        "joinhush" => hush(join("joinwide", false, &[1, 1, 2, 0], 2, (80., 250.), 2)),
        "joinhushtall" => hush(join("jointall", false, &[1, 1, 2, 0], 2, (80., 250.), 2)),
        "joinsame" => Kind { same: true, ..join("joinwide", true, &[1, 1, 2], 4, (80., 300.), 1) },
        "joinsametall" => Kind { same: true, ..join("jointall", true, &[1, 1, 2], 4, (80., 300.), 1) },
        "joinhushloop" => hush(join("joinwide", true, &[1, 1, 2, 1], 3, (100., 500.), 1)),
        // both
        "joinmix" => join("joinwide", false, &[1, 1, 1, 2], 4, (120., 500.), 2),
        "joinmixtall" => join("jointall", false, &[1, 1, 2, 2], 4, (200., 700.), 2),
        "joinsquare" => square(join("joinwide", false, &[1, 1, 1, 2], 4, (120., 700.), 2)),
        "joinloop" => join("joinwide", true, &[1, 1, 1, 2], 5, (250., 900.), 2),
        "joinlooptall" => join("jointall", true, &[1, 1, 1, 2], 5, (250., 900.), 2),
        "joinfour" => square(join("joinfour", false, &[1, 1, 1, 2, 2], 5, (300., 1000.), 3)),
        // the boss, which is the first to show a square with a dot
        "joinboss" => five(join("joinfour", false, &[1, 1, 2, 2, 2], 5, (1000., 3000.), 3)),
        "joinbosswide" => five(join("joinwide", false, &[1, 1, 2, 2, 2], 5, (1000., 3000.), 2)),
        "joinbossloop" => five(join("joinfour", true, &[1, 1, 1, 2, 2], 6, (1200., 3000.), 3)),
        "joinbosstwo" => five(join("joinwide", true, &[1, 1, 2, 2], 6, (1200., 3000.), 2)),
        // the secret rooms
        "joinmean" => Kind { know: 1500., ..join("joinwide", true, &[1, 1, 2, 2], 7, (1500., 4700.), 2) },
        "joinmeantall" => Kind { know: 1500., ..join("jointall", true, &[1, 1, 2, 2], 7, (1500., 4700.), 2) },
        "joinmeansame" => Kind { same: true, know: 3000., ..join("joinwide", true, &[1, 1, 1, 2], 6, (700., 4700.), 2) },
        "joinmeanfour" => square(Kind { know: 1500., ..join("joinfour", true, &[1, 1, 1, 2, 2], 7, (2000., 4800.), 3) }),
        // bigger than the screen. An old habit, and a mistake: nothing is wrong on the first screen, or the arrows are not the answer
        "farhush" => far("far", false, (5, 9), 3, 2, (40., 100.), true, false, 2),
        "farhushthree" => far("farthree", false, (5, 9), 4, 2, (60., 160.), true, false, 2),
        "farhushloop" => far("far", true, (4, 8), 3, 3, (60., 160.), true, true, 1),
        "farsame" => Kind { same: true, ..far("far", true, (4, 8), 2, 4, (30., 100.), false, true, 1) },
        "farsamethree" => Kind { same: true, ..far("farthree", true, (4, 8), 3, 4, (60., 200.), false, true, 1) },
        // both
        "farloop" => far("far", true, (4, 9), 3, 4, (60., 200.), false, true, 1),
        "fartall" => far("fartall", true, (4, 9), 3, 4, (60., 200.), false, true, 1),
        "fartwo" => far("fartwo", false, (4, 9), 4, 4, (90., 300.), false, false, 2),
        "farbelow" => far("farbelow", false, (4, 9), 4, 4, (90., 300.), false, false, 2),
        "fartwoloop" => far("fartwo", true, (4, 9), 4, 5, (300., 700.), false, true, 2),
        "farbelowloop" => far("farbelow", true, (4, 9), 4, 5, (300., 700.), false, true, 2),
        "farquad" => far("farquad", false, (6, 12), 5, 5, (300., 700.), false, false, 2),
        "farsquare" => square(far("far", false, (7, 12), 4, 4, (90., 400.), false, false, 2)),
        // the boss
        "farboss" => far("farfour", false, (7, 14), 6, 6, (1300., 2600.), false, false, 3),
        "farbosssquare" => square(far("farfour", false, (8, 14), 6, 6, (1300., 2600.), false, false, 3)),
        "farbossloop" => far("farfour", true, (6, 12), 5, 6, (1300., 2600.), false, true, 3),
        "farbossquad" => far("farquad", true, (6, 13), 5, 7, (1300., 2600.), false, true, 2),
        "farbosstwo" => square(far("fartwo", true, (6, 12), 5, 6, (1300., 2600.), false, true, 2)),
        // the secret rooms
        "farmean" => Kind { know: 1500., ..far("farthree", true, (4, 9), 4, 7, (1500., 4600.), false, true, 2) },
        "farmeansame" => Kind { same: true, know: 3000., ..far("farthree", true, (4, 9), 4, 6, (700., 4600.), false, true, 2) },
        "farmeantwo" => Kind { know: 1500., ..far("farboth", true, (4, 9), 4, 7, (1500., 4600.), false, true, 2) },
        "farmeanfour" => Kind { know: 1500., ..far("farfour", true, (6, 12), 5, 7, (2800., 4800.), false, true, 3) },
        "farmeanhush" => Kind { know: 1500., ..far("fartwo", true, (4, 9), 4, 5, (1500., 4600.), true, true, 2) },
        _ => panic!("no such kind"),
    }
}
struct Info {
    brd: Brd,
    far: i32,
    boards: usize,
    once: f64,
    endless: usize,
    last: usize,
    luck: f64,
    order: f64,
}
// Without loops the order of the turns doesn't matter, so every setting can be tried at once, which is much quicker. What is
// wrong with the room, or 0.
fn quick(r: &Rm, sim: &Sim) -> f64 {
    let (np, n) = (r.p.len(), r.n.len());
    let ways: Vec<Vec<u8>> = (0..np).map(|p| (0..8).filter(|&d| sim.t[0][p][d as usize] != -2).collect()).collect();
    let (mut wins, mut knots, mut near) = (0, 0, 99);
    for mut c in 0..ways.iter().map(|w| w.len()).product() {
        let mut d: D = [0; PV + SL];
        for p in 0..np {
            d[p] = ways[p][c % ways[p].len()];
            c /= ways[p].len()
        }
        let (o, _) = looks(r, sim, &d);
        let mut v = [0; N];
        if cyclic(&o, n) > 0 || wave(&o, n, &mut v, &mut 0).is_none() {
            knots += 1;
            continue;
        }
        let left = altars(r, &v).iter().map(|x| x.count_ones()).sum::<u32>();
        near = near.min(left);
        wins += (left == 0) as usize
    }
    if knots > 0 {
        100. + (knots as f64).min(20.) * 0.5
    } else if wins == 0 {
        60. + 3. * near as f64
    } else if wins > 1 {
        40. + 2. * (wins as f64).ln()
    } else {
        0.
    }
}
// The biggest rune that feeds an altar by its grey arrows alone.
fn built(r: &Rm) -> u8 {
    let (mut o, mut v) = ([0u64; N], [0; N]);
    r.e.iter().for_each(|e| o[e.a] |= 1 << e.b);
    if cyclic(&o, r.n.len()) > 0 {
        return 0;
    }
    wave(&o, r.n.len(), &mut v, &mut 0);
    r.al.iter().flat_map(|a| &a.1).map(|&i| v[i]).max().unwrap()
}
// How far a room is from being big enough, and well spread over its screens. This counts from the start of the search, or it
// would throw out most of the room to get to a single solution.
fn spread(r: &Rm, big: &Far, sim: &Sim) -> f64 {
    let (np, n) = (r.p.len(), r.n.len());
    let home = page(r.p[0].1);
    let on = |i: usize| page(r.n[i]);
    // only what some altar could ever rely on is part of the puzzle
    let mut could = [0u64; N];
    r.e.iter().for_each(|e| could[e.a] |= 1 << e.b);
    r.p.iter().zip(&sim.t[0]).for_each(|(v, t)| t.iter().filter(|&&x| x >= 0).for_each(|x| could[v.0] |= 1 << x));
    // nor is an altar that no pivot can touch, or what only feeds that
    let turns = r.p.iter().fold(0u64, |m, v| m | 1 << v.0);
    let (mut part, mut dead) = (0u64, 0);
    for a in &r.al {
        let mut all = a.1.iter().fold(0u64, |m, &i| m | 1 << i);
        for _ in 0..n {
            all = (0..n).filter(|&i| all >> i & 1 > 0).fold(all, |m, i| m | could[i])
        }
        if all & turns > 0 { part |= all } else { dead += 1 }
    }
    let idle = n - part.count_ones() as usize;
    let mut cost = 1.2 * idle as f64 + 2.5 * big.pieces.saturating_sub(n - idle + np + r.al.len() - dead) as f64 + 6. * dead as f64;
    // the player starts at the first pivot, at the top left, and sees each together with its rune
    cost += 3. * (home != (0, 0)) as u8 as f64;
    cost += 2. * r.p.iter().filter(|v| page(v.1) != on(v.0)).count() as f64;
    // no screen is empty, or too full
    for x in 0..r.w / PAGE.0 {
        for y in 0..r.h / PAGE.1 {
            let here = (0..n).filter(|&i| on(i) == (x, y)).count();
            cost += 1.5 * 2usize.saturating_sub(here) as f64 + 0.7 * here.saturating_sub(if big.pieces > 0 { 13 } else { 8 }) as f64;
            cost += 1.5 * !r.p.iter().any(|v| page(v.1) == (x, y)) as u8 as f64
        }
    }
    for (i, a) in r.al.iter().enumerate() {
        cost += 3. * r.al[..i].iter().any(|b| page(b.0) == page(a.0)) as u8 as f64
    }
    cost
}
// How far it is from what was wanted in every other way. g: the board that wins, b: the start.
fn farther(r: &Rm, big: &Far, sim: &Sim, dy: &Dy, g: &Brd, b: &Brd) -> f64 {
    let (np, n) = (r.p.len(), r.n.len());
    let home = page(r.p[0].1);
    let on = |i: usize| page(r.n[i]);
    let mut cost = 0.;
    // one turn has to send a ripple through many runes, and over the edge
    if big.pieces > 0 {
        let (mut most, mut wide) = (0, 0);
        for m in dy.tr.iter().flatten().filter(|m| m.b >= 0) {
            let mut pages: Vec<P> = (0..n).filter(|&i| m.moved >> i & 1 > 0).map(on).collect();
            most = most.max(pages.len());
            pages.sort();
            pages.dedup();
            wide = wide.max(pages.len())
        }
        cost += 0.7 * (3 + big.trips).saturating_sub(most) as f64;
        cost += 1.5 * (if r.al.len() > 3 { 3usize } else { 2 }).saturating_sub(wide) as f64
    }
    if big.spider {
        cost += dy.tr.iter().flatten().filter(|m| m.b >= 0 && dy.win[m.b as usize] && (m.p as usize) < np && r.p[m.p as usize].2 == 2).map(|m| {
            let (from, mut ways, mut pages) = (r.n[r.p[m.p as usize].0], vec![], vec![]);
            let ran: Vec<usize> = (0..n).filter(|&i| m.moved >> i & 1 > 0).collect();
            for &i in &ran {
                let d = (r.n[i].0 - from.0, r.n[i].1 - from.1);
                if d != (0, 0) { ways.push((((d.1 as f64).atan2(d.0 as f64) / std::f64::consts::FRAC_PI_4).round() as i32).rem_euclid(8)) }
                pages.push(on(i))
            }
            ways.sort(); ways.dedup(); pages.sort(); pages.dedup();
            1.5 * 8usize.saturating_sub(ran.len()) as f64 + 2. * 4usize.saturating_sub(ways.len()) as f64 + 3. * 2usize.saturating_sub(pages.len()) as f64
        }).fold(20., f64::min)
    }
    // what each altar relies on, at the end
    let (o, _) = looks(r, sim, &g.d);
    let mut all = 0u64;
    let mut trips = 0;
    for a in &r.al {
        let mut m = a.1.iter().fold(0u64, |m, &i| m | 1 << i);
        for _ in 0..n {
            m = (0..n).filter(|&i| m >> i & 1 > 0).fold(m, |m, i| m | o[i])
        }
        all |= m;
        trips += r.p.iter().filter(|v| m >> v.0 & 1 > 0 && on(v.0) != page(a.0)).count()
    }
    cost += 3. * big.trips.saturating_sub(trips) as f64;
    cost += 2. * r.p.iter().filter(|v| all >> v.0 & 1 == 0).count() as f64;
    // an arrow over the edge has to lead the eye there, and some orange one has to cross it
    let grey = r.e.iter().filter(|e| on(e.a) != on(e.b)).count();
    let orange = (0..np).filter(|&p| { let t = sim.t[0][p][g.d[p] as usize]; t >= 0 && on(t as usize) != page(r.p[p].1) }).count();
    cost += 2. * (grey + orange == 0) as u8 as f64 + 1.5 * (orange == 0) as u8 as f64 + 0.4 * (grey as f64 - 4.).max(0.);
    if big.hush {
        let here = || (0..np).filter(|&p| page(r.p[p].1) == home);
        cost += 3. * here().filter(|&p| b.d[p] != g.d[p]).count() as f64 + 3. * (here().count() == 0) as u8 as f64;
        cost += 2. * (0..np).all(|p| b.d[p] == g.d[p]) as u8 as f64
    }
    if big.knot {
        let crossing = dy.st.iter().any(|b| {
            let c = cyclic(&looks(r, sim, &b.d).0, n);
            (0..n).any(|i| c >> i & 1 > 0 && (0..i).any(|j| c >> j & 1 > 0 && on(i) != on(j)))
        });
        cost += 5. * !crossing as u8 as f64
    }
    // the square comes only where it is wanted, and nothing bigger ever does
    let most = dy.st.iter().flat_map(|b| b.v).max().unwrap();
    cost += 4. * most.saturating_sub(big.rune.max(3)) as f64;
    if big.rune > 0 {
        let fed = r.al.iter().flat_map(|a| &a.1).map(|&i| g.v[i]).max().unwrap();
        cost += 4. * big.rune.saturating_sub(fed) as f64
    }
    // an altar that only ever needs rings is open at once, or nearly
    cost += 2. * r.al.iter().filter(|a| a.1.iter().all(|&i| g.v[i] == 0)).count() as f64;
    // several altars are on different screens, and need different runes
    for (i, a) in r.al.iter().enumerate() {
        cost += 1.5 * r.al[..i].iter().any(|b| g.v[b.1[0]] == g.v[a.1[0]]) as u8 as f64
    }
    cost
}
fn judge(r: &Rm, k: &Kind, rng: &mut Rng, keen: f64) -> (f64, Option<Info>) {
    let mut f = faults(r);
    // the biggest rune must not be lost while the lines are tidied, so this counts first of all
    let short = k.big.as_ref().map_or(0., |b| if b.rune > 0 { 5. * b.rune.saturating_sub(built(r)) as f64 } else { 0. });
    if f > if !k.screens.is_empty() { 16. } else if k.big.is_some() { 9. } else { 6. } {
        return (200. + f + short, None);
    }
    let sim = simulate(r);
    // half, as faults count twice until there is one solution
    let size = short + k.big.as_ref().map_or(0., |b| spread(r, b, &sim));
    f += size / 2.;
    if k.big.is_some() && !r.loops {
        let wrong = quick(r, &sim);
        if wrong > 0. {
            return (wrong + 2. * f, None);
        }
    }
    let Some(b) = first(r, &sim) else { return (150. + 2. * f, None) };
    let Some(dy) = explore(r, &sim, b, k.cap, if k.big.is_some() { 8 } else { usize::MAX }) else { return (if k.big.is_some() { 55. } else { 120. } + 2. * f, None) };
    if dy.knots > 0 {
        return (100. + 2. * f + (dy.knots as f64).min(20.) * 0.5, None);
    }
    let g = goals(&dy);
    if g.is_empty() {
        let best = dy.st.iter().map(|b| altars(r, &b.v).iter().map(|x| x.count_ones()).sum::<u32>()).min().unwrap();
        return (60. + 2. * f + 3. * best as f64, None);
    }
    if g.len() > 1 {
        return (40. + 2. * f + (g.len() as f64).min(12.), None);
    }
    let g = g[0];
    let np = r.p.len();
    let mut cost = 2.5 * (f - size / 2.) + size;
    // the layout: every rune is there for something, and lines are short and straight
    for i in r.lock..r.n.len() {
        if dy.seen >> i & 1 == 0 {
            cost += 2.
        }
    }
    for e in &r.e[r.elock..] {
        let (a, b) = (r.n[e.a], r.n[e.b]);
        let (x, y) = ((a.0 - b.0).abs(), (a.1 - b.1).abs());
        cost += if e.k == 0 && x > 0 && y > 0 { 0.3 + 0.4 * (x != y) as u8 as f64 } else { 0. } + if k.screens.is_empty() { 0.05 } else { 0.02 } * (x + y).min(20) as f64;
        cost += if k.big.is_some() && e.k != 1 && e.k != 2 && x > 0 && y > 0 && x != y { 1.5 } else { 0. }
    }
    cost += if k.screens.is_empty() { 0.15 } else { 0.02 } * (r.n.len() - r.lock) as f64;
    if !k.twice.is_empty() {
        let (a, b) = (&r.s[0], &r.s[1]);
        cost += 4. * (a.down == b.down) as u8 as f64;
        if k.twice == "ride" {
            cost += 3. * (!crosses(a.at(0), a.at(a.k - 1), b.at(0), b.at(b.k - 1))) as u8 as f64;
            cost += 3. * r.s.iter().filter(|s| (s.dir % 2 == 0) == s.down).count() as f64
        }
    }
    // whether some pivot looks at this slider
    let seen = |d: &D, s: usize| {
        let c = index(&sim.size, &d[np..np + r.s.len()]);
        (0..np).any(|p| sim.t[c][p][d[p] as usize] == (r.still() + s) as i8)
    };
    // or does so head on, which hides what this one looks at
    let met = |s: usize| {
        let c = index(&sim.size, &g[np..np + r.s.len()]);
        (0..np).any(|p| sim.t[c][p][g[p] as usize] == (r.still() + s) as i8 && (g[p] as i8 + 2) % 4 == r.s[s].dir)
    };
    let worth = dy.st[(0..dy.st.len()).find(|&i| dy.win[i]).unwrap()].v;
    // the best place to start
    let want = k.far;
    let most = dy.dist.iter().cloned().max().unwrap();
    let mut best: (f64, usize, f64) = (1e9, 0, 0.);
    let mut looked = 0;
    let n = dy.st.len();
    let off = rng.b(n);
    // a big room has to be looked at whole, so the start that suits it has to be found among them all
    let home = k.big.as_ref().filter(|b| b.hush).map(|_| page(r.p[0].1));
    for j in 0..n {
        let i = (j * 7919 + off) % n;
        let b = &dy.st[i];
        if home.is_some_and(|h| (0..np).any(|p| page(r.p[p].1) == h && b.d[p] != g[p])) {
            continue;
        }
        if dy.win[i] || dy.dist[i] < 0 || dy.dist[i] < want.min(most) || dy.dist[i] > want + 1 {
            continue;
        }
        let mut c = 2.5 * (want - dy.dist[i]).max(0) as f64;
        let wrong = (0..np).filter(|&p| b.d[p] != g[p]).count();
        let moved = (0..r.s.len()).filter(|&s| b.d[np + s] != g[np + s]).count();
        if k.same {
            c += 2. * (wrong + moved) as f64
        } else if k.stay {
            c += 2. * wrong as f64 + 2. * (moved == 0) as u8 as f64
        }
        c += 3. * (0..r.s.len()).filter(|&s| match k.twice {
            "view" => seen(&b.d, s) || !seen(&g, s),
            "ride" => b.v[r.still() + s] == worth[r.still() + s] || !seen(&g, s) || met(s),
            _ => false,
        }).count() as f64;
        if c >= best.0 {
            continue;
        }
        let (_, cf) = looks(r, &sim, &b.d);
        c += 0.6 * (0..np).filter(|&p| sim.t[cf][p][b.d[p] as usize] == -1).count() as f64;
        c += 1. * (0..r.s.len()).filter(|&s| r.s[s].dir >= 0 && sim.sb[cf][s] == -1).count() as f64;
        if c >= best.0 {
            continue;
        }
        let on = once(&dy, np, i, &g);
        c += if on > k.once { 4. + 4. * on } else { 0. };
        if c < best.0 {
            best = (c, i, on)
        }
        looked += 1;
        if looked > 12 {
            break;
        }
    }
    if best.0 > 1e8 {
        return (35. + cost, None);
    }
    cost += best.0;
    if let Some(big) = &k.big {
        let win = (0..n).find(|&i| dy.win[i]).unwrap();
        cost += farther(r, big, &sim, &dy, &dy.st[win], &dy.st[best.1])
    }
    // every piece has to do something, and no kind of piece may be enough alone
    for p in 0..np + r.s.len() {
        let does = dy.tr.iter().flatten().any(|m| m.p as usize == p && m.moved > 0);
        cost += 5. * !does as u8 as f64
    }
    // what wobbles has to be able to change, and a rune that brings an arrow should change as it slides
    let mut live = r.p.iter().fold(0u64, |m, v| m | 1 << v.0);
    for s in &r.s {
        if s.dir >= 0 {
            live |= 1 << s.o
        }
    }
    for _ in 0..r.n.len() {
        for e in &r.e {
            live |= (live >> e.b & 1) << e.a
        }
    }
    cost += 1.5 * (live & !dy.moved).count_ones() as f64;
    // in the shortest ways, each slider moves
    let mut used = 0u32;
    let mut at = vec![best.1];
    let mut last = 99;
    while !at.is_empty() {
        let mut next = vec![];
        for &a in &at {
            for m in &dy.tr[a] {
                if m.b >= 0 && dy.dist[m.b as usize] == dy.dist[a] - 1 {
                    used |= 1 << m.p;
                    if dy.win[m.b as usize] {
                        last = last.min(m.steps as usize)
                    } else if !next.contains(&(m.b as usize)) {
                        next.push(m.b as usize)
                    }
                }
            }
        }
        at = next
    }
    cost += 2.5 * (0..r.s.len()).filter(|&s| used >> (np + s) & 1 == 0).count() as f64;
    cost += k.fin.saturating_sub(last) as f64;
    if r.loops {
        // some loop has to be made or cut, by sliding
        let mut cut = false;
        let mut any = false;
        for (i, row) in dy.tr.iter().enumerate() {
            let c = cyclic(&looks(r, &sim, &dy.st[i].d).0, r.n.len());
            any |= c > 0;
            cut |= row.iter().any(|m| m.p as usize >= np && m.b >= 0 && m.moved & c > 0);
            if cut {
                break;
            }
        }
        cost += 6. * !any as u8 as f64 + 4. * (!cut && !r.s.is_empty()) as u8 as f64;
        let memory: HashMap<D, usize> = dy.st.iter().fold(HashMap::new(), |mut m, b| {
            *m.entry(b.d).or_insert(0) += 1;
            m
        });
        cost += 4. * (memory.values().all(|&x| x < 2)) as u8 as f64;
        cost += 3. * ((dy.endless as f64 / dy.tr.iter().map(|t| t.len()).sum::<usize>().max(1) as f64) - 0.35).max(0.) * 4.
    }
    // playing is slow, so only what could win gets played
    let (mut lk, mut order) = (0., 0.);
    if cost < keen {
        let games = 24;
        let l = luck(r, &dy, best.1, games, rng);
        lk = l[..7].iter().cloned().fold(1e9, f64::min);
        order = l[7];
        if lk < k.luck.0 {
            cost += 3. * (k.luck.0 / lk.max(1.)).ln()
        }
        if order < k.know {
            cost += 3. * (k.know / order.max(1.)).ln()
        }
        if lk > k.luck.1 {
            cost += 3. * (lk / k.luck.1).ln()
        }
    } else {
        cost += 2.
    }
    let i = best.1;
    (cost, Some(Info { brd: dy.st[i], far: dy.dist[i], boards: n, once: best.2, endless: dy.endless, last, luck: lk, order }))
}
fn spot(r: &Rm, g: &mut Rng) -> P {
    if (r.w, r.h) != PAGE {
        return (g.b(r.w as usize) as i32, g.b(r.h as usize) as i32);
    }
    (g.b((r.w as usize + 1) / 2) as i32 * 2, g.b(r.h as usize / 2) as i32 * 2 + (r.n[0].1 % 2))
}
fn drop_node(r: &mut Rm, i: usize) {
    r.n.remove(i);
    r.e.retain(|e| e.a != i && e.b != i);
    for e in &mut r.e {
        e.a -= (e.a > i) as usize;
        e.b -= (e.b > i) as usize
    }
    for v in &mut r.p {
        if v.0 == i {
            v.0 = r.lock - 1
        }
        v.0 -= (v.0 > i) as usize
    }
    for s in &mut r.s {
        s.o -= 1
    }
}
fn add_node(r: &mut Rm, g: &mut Rng) {
    let i = r.still();
    let p = spot(r, g);
    r.n.insert(i, p);
    for s in &mut r.s {
        s.o += 1
    }
}
// Every rune with an arrow to spare: the live ones of the frame, and those added.
fn owner(r: &Rm, g: &mut Rng) -> usize {
    let given: Vec<usize> = (0..r.lock).filter(|i| !r.e[..r.elock].iter().any(|e| e.a == *i || e.b == *i)).collect();
    let i = g.b(given.len() + r.still() - r.lock);
    if i < given.len() { given[i] } else { r.lock + i - given.len() }
}
// Where a pivot with this reach could stand.
fn stand(from: P, reach: u8, g: &mut Rng) -> P {
    let d = ST[if reach == 1 || reach == 2 && g.b(3) == 0 { 4 } else { 0 } + g.b(4)];
    let m = if reach > 0 { [2, 2, 2, 3, 4] } else { [2, 2, 2, 4, 6] }[g.b(5)];
    (from.0 + d.0 * m, from.1 + d.1 * m)
}
fn pivot(r: &Rm, g: &mut Rng) -> (usize, P, u8) {
    let (o, reach) = (owner(r, g), r.mix[g.b(r.mix.len())]);
    (o, stand(r.n[o], reach, g), reach)
}
fn slot(r: &Rm, o: usize, v: (bool, usize, usize), g: &mut Rng) -> Sl {
    let p = spot(r, g);
    Sl { o, a: p, down: g.b(2) > 0, k: v.1 + g.b(v.2 - v.1 + 1), dir: if v.0 { g.b(4) as i8 } else { -1 } }
}
// A room on one screen, with the runes that feed its altars first, as they have to stay, and its solution.
fn screen(path: &str) -> Option<(Rm, D)> {
    let mut r = read(path);
    let mut order: Vec<usize> = r.al.iter().flat_map(|a| a.1.clone()).collect();
    order.sort();
    order.dedup();
    r.lock = order.len();
    order.extend((0..r.n.len()).filter(|i| !order.contains(i)).collect::<Vec<_>>());
    let to = |i: usize| order.iter().position(|&x| x == i).unwrap();
    r.n = order.iter().map(|&i| r.n[i]).collect();
    r.shapes = r.shapes.iter().map(|(&i, &v)| (to(i), v)).collect();
    r.p.iter_mut().for_each(|v| v.0 = to(v.0));
    r.al.iter_mut().for_each(|a| a.1.iter_mut().for_each(|i| *i = to(*i)));
    r.names = vec![];
    for i in 0..r.e.len() {
        let e = Ar { a: to(r.e[i].a), b: to(r.e[i].b), ..r.e[i].clone() };
        let old = r.path(&e);
        let k = (0..5).find(|&k| r.path(&Ar { k, ..e.clone() }) == old)?;
        r.e[i] = Ar { k, v: vec![], ..e }
    }
    let sim = simulate(&r);
    let dy = explore(&r, &sim, first(&r, &sim)?, 4000, 1)?;
    let g = *goals(&dy).first()?;
    Some((r, g))
}
// Puts screens side by side. Pivots that are too many turn grey, where the solution has them, so a whole screen can become
// an example that is already solved.
fn join(k: &Kind, g: &mut Rng) -> Rm {
    let mut r = k.base.clone();
    let mut later = vec![];
    for y in 0..r.h / PAGE.1 {
        for x in 0..r.w / PAGE.0 {
            // not more runes than there is room for
            let most = (N - 3) / (r.w / PAGE.0 * r.h / PAGE.1) as usize;
            let (s, d) = loop {
                let s = &k.screens[g.b(k.screens.len())];
                if s.0.n.len() <= most { break s }
            };
            later.push((s.clone(), *d, (x * PAGE.0, y * PAGE.1)))
        }
    }
    // what feeds the altars comes first, from every screen
    let mut at: Vec<Vec<usize>> = later.iter().map(|l| vec![0; l.0.n.len()]).collect();
    for fed in [true, false] {
        for (j, (s, _, o)) in later.iter().enumerate() {
            for i in (0..s.n.len()).filter(|&i| (i < s.lock) == fed) {
                at[j][i] = r.n.len();
                r.n.push((s.n[i].0 + o.0, s.n[i].1 + o.1))
            }
        }
        if fed {
            r.lock = r.n.len()
        }
    }
    let mut pivots: Vec<(usize, usize)> = (0..later.len()).flat_map(|j| (0..later[j].0.p.len()).map(move |p| (j, p))).collect();
    while pivots.len() > k.np {
        let (j, p) = pivots.remove(1 + g.b(pivots.len() - 1));
        let (s, d, _) = &later[j];
        let t = simulate(s).t[0][p][d[p] as usize];
        if t >= 0 {
            let (a, b, v) = (s.n[s.p[p].0], s.n[t as usize], s.p[p].1);
            r.e.push(Ar { a: at[j][s.p[p].0], b: at[j][t as usize], k: if (a.0, b.1) == v { 1 } else if (b.0, a.1) == v { 2 } else { 0 }, v: vec![] })
        }
    }
    for (j, (s, _, o)) in later.iter().enumerate() {
        r.e.extend(s.e.iter().map(|e| Ar { a: at[j][e.a], b: at[j][e.b], ..e.clone() }));
        r.al.extend(s.al.iter().map(|a| ((a.0 .0 + o.0, a.0 .1 + o.1), a.1.iter().map(|&i| at[j][i]).collect())));
    }
    r.p = pivots.iter().map(|&(j, p)| { let (s, _, o) = &later[j]; (at[j][s.p[p].0], (s.p[p].1 .0 + o.0, s.p[p].1 .1 + o.1), s.p[p].2) }).collect();
    // each pivot takes a reach that the room should have
    let mut reaches = k.reach.clone();
    (1..reaches.len()).for_each(|i| reaches.swap(i, g.b(i + 1)));
    for (i, &reach) in reaches.iter().enumerate() {
        if r.p.len() > i && r.p[i].2 != reach {
            let from = r.n[r.p[i].0];
            r.p[i].2 = reach;
            if reach == 1 {
                r.p[i].1 = stand(from, 1, g)
            }
        }
    }
    while r.p.len() < k.np {
        let (o, reach) = (owner(&r, g), reaches[r.p.len()]);
        let at = stand(r.n[o], reach, g);
        r.p.push((o, at, reach));
    }
    if k.big.as_ref().unwrap().rune > 0 && !ladder(&mut r, k.big.as_ref().unwrap().rune as usize, g) {
        return join(k, g);
    }
    for _ in 0..1 + g.b(3) {
        across(&mut r, g)
    }
    r.d = vec![0; k.np];
    r
}
// A big rune never turns up by chance, as it has to see every smaller one. So make one of each, feed an altar with one that
// sees them all, and with another that misses one and has a pivot to find it.
fn ladder(r: &mut Rm, top: usize, g: &mut Rng) -> bool {
    let pairs: Vec<usize> = (0..r.al.len()).filter(|&a| r.al[a].1.len() == 2 && r.al[a].1.iter().all(|&i| r.p[0].0 != i)).collect();
    if pairs.is_empty() || r.p.len() < 2 {
        return false;
    }
    let a = pairs[g.b(pairs.len())];
    let (c, one, two) = (r.al[a].0, r.al[a].1[0], r.al[a].1[1]);
    r.e.retain(|e| e.a != one && e.a != two);
    let low = r.n.len();
    for _ in 0..top {
        let p = page(c);
        r.n.push((p.0 * PAGE.0 + 1 + g.b(17) as i32, p.1 * PAGE.1 + 1 + g.b(10) as i32))
    }
    let less = g.b(top);
    let old = std::mem::take(&mut r.e);
    for i in 0..top {
        let mut add = |a, b| r.e.push(Ar { a, b, k: g.b(3) as u8, v: vec![] });
        (0..i).for_each(|j| add(low + i, low + j));
        add(one, low + i);
        if i != less {
            add(two, low + i)
        }
    }
    // these stay, however they bend
    r.elock = r.e.len();
    r.e.extend(old);
    // any other pivot of these two goes elsewhere, so that one finds what is missing
    for p in 1..r.p.len() {
        if p == 1 || r.p[p].0 == one || r.p[p].0 == two {
            let o = if p == 1 { two } else { g.b(low) };
            r.p[p] = (o, stand(r.n[o], r.p[p].2, g), r.p[p].2)
        }
    }
    true
}
// An arrow from one screen to another.
fn across(r: &mut Rm, g: &mut Rng) {
    let (a, b) = (g.b(r.still()), g.b(r.still()));
    if page(r.n[a]) != page(r.n[b]) && !r.e.iter().any(|e| e.a == a && e.b == b) {
        r.e.push(Ar { a, b, k: 1 + g.b(2) as u8, v: vec![] })
    }
}
fn create(k: &Kind, g: &mut Rng) -> Rm {
    if !k.grow.is_empty() {
        return k.grow[g.b(k.grow.len())].0.clone();
    }
    if !k.screens.is_empty() {
        // one that can't be drawn at all gives the search nothing to climb, so go on until one can
        loop {
            let r = join(k, g);
            if faults(&r) < 99. {
                return r;
            }
        }
    }
    let mut r = k.base.clone();
    for _ in 0..k.free.0 + g.b(k.free.1 - k.free.0 + 1) {
        add_node(&mut r, g)
    }
    let still = r.n.len();
    for v in &k.sl {
        r.n.push((0, 0));
        let s = slot(&r, r.n.len() - 1, *v, g);
        r.s.push(s)
    }
    for _ in 0..k.np {
        let v = pivot(&r, g);
        r.p.push(v)
    }
    for _ in 0..2 + g.b(still - r.lock + 1) {
        link(&mut r, g)
    }
    r.d = vec![0; k.np + k.sl.len()];
    r
}
fn link(r: &mut Rm, g: &mut Rng) {
    let (a, b) = (owner(r, g), if g.b(4) > 0 { owner(r, g) } else { g.b(r.still()) });
    if a != b && !r.e.iter().any(|e| e.a == a && e.b == b) {
        r.e.push(Ar { a, b, k: [0, 0, 0, 1, 2, 3, 4][g.b(7)], v: vec![] })
    }
}
fn mutate(r0: &Rm, k: &Kind, g: &mut Rng) -> Rm {
    let mut r = r0.clone();
    for _ in 0..[1, 1, 2, 3][g.b(4)] {
        let still = r.still();
        match g.b(20) {
            0..=4 if still > r.lock => {
                let i = r.lock + g.b(still - r.lock);
                let d = ST[g.b(4)];
                let old = r.n[i];
                r.n[i] = if g.b(3) > 0 { { let m = if k.big.is_some() { 1 + g.b(2) as i32 } else { 2 }; (old.0 + m * d.0, old.1 + m * d.1) } } else { spot(&r, g) };
                let new = r.n[i];
                // its pivots come along
                for v in &mut r.p {
                    if v.0 == i {
                        v.1 = (v.1 .0 + new.0 - old.0, v.1 .1 + new.1 - old.1)
                    }
                }
            }
            5..=7 => {
                if !k.screens.is_empty() && r.elock > 0 && g.b(2) == 0 {
                    let i = g.b(r.elock);
                    r.e[i].k = g.b(5) as u8
                } else if !k.screens.is_empty() && g.b(4) == 0 {
                    across(&mut r, g)
                } else if g.b(2) > 0 {
                    link(&mut r, g)
                } else if r.e.len() > r.elock {
                    let i = r.elock + g.b(r.e.len() - r.elock);
                    if g.b(3) == 0 { r.e[i].k = g.b(5) as u8 } else { r.e.remove(i); }
                }
            }
            8..=12 => {
                let i = g.b(r.p.len());
                if g.b(3) == 0 {
                    let (o, reach) = (owner(&r, g), r.p[i].2);
                    r.p[i] = (o, stand(r.n[o], reach, g), reach)
                } else {
                    r.p[i].1 = stand(r.n[r.p[i].0], r.p[i].2, g)
                }
            }
            13..=15 if k.big.is_some() => {
                // an altar moves with what feeds it, or one of those goes further off or to another side
                let a = g.b(r.al.len());
                let (d, m) = (ST[g.b(4)], 1 + g.b(2) as i32);
                let c = r.al[a].0;
                if g.b(2) == 0 {
                    r.al[a].0 = (c.0 + d.0 * m, c.1 + d.1 * m);
                    for i in r.al[a].1.clone() {
                        let to = (r.n[i].0 + d.0 * m, r.n[i].1 + d.1 * m);
                        shift(&mut r, i, to)
                    }
                } else {
                    let i = r.al[a].1[g.b(r.al[a].1.len())];
                    let l = [3, 3, 4, 5, 20, 24][g.b(6)];
                    shift(&mut r, i, (c.0 + d.0 * l, c.1 + d.1 * l))
                }
            }
            16 | 17 if k.big.is_some() => {
                // in line with another, so that an arrow can go straight there
                if still > r.lock {
                    let (i, j) = (r.lock + g.b(still - r.lock), g.b(still));
                    if g.b(2) == 0 { r.n[i].0 = r.n[j].0 } else { r.n[i].1 = r.n[j].1 }
                }
            }
            13..=17 => {
                let i = g.b(r.s.len());
                match g.b(6) {
                    0 => r.s[i] = slot(&r, r.s[i].o, k.sl[i], g),
                    1 if r.s[i].dir >= 0 => r.s[i].dir = g.b(4) as i8,
                    2 => r.s[i].k = k.sl[i].1 + g.b(k.sl[i].2 - k.sl[i].1 + 1),
                    _ => {
                        let (d, m) = (ST[g.b(4)], 1 + g.b(2) as i32);
                        let s = &mut r.s[i];
                        s.a = (s.a.0 + d.0 * m, s.a.1 + d.1 * m)
                    }
                }
            }
            18 if still - r.lock < k.free.1 && still < N - 1 => {
                add_node(&mut r, g);
                // one that nothing looks at is no use to a room that has to get bigger
                if !k.screens.is_empty() && g.b(3) > 0 {
                    let (i, a, b) = (r.still() - 1, owner(&r, g), g.b(r.still()));
                    if a != i { r.e.push(Ar { a, b: i, k: g.b(5) as u8, v: vec![] }) }
                    if b != i && g.b(2) > 0 { r.e.push(Ar { a: i, b, k: g.b(5) as u8, v: vec![] }) }
                }
            }
            19 if still - r.lock > k.free.0 => {
                let i = r.lock + g.b(still - r.lock);
                if !r.e[..r.elock].iter().any(|e| e.a == i || e.b == i) {
                    drop_node(&mut r, i)
                }
            }
            _ => {}
        }
    }
    // any start that can stand: the best is chosen later
    let np = r.p.len();
    if g.b(4) == 0 || r.d.len() != np + r.s.len() {
        r.d = (0..np).map(|_| g.b(8) as u8).collect();
        r.d.extend(r.s.iter().map(|s| g.b(s.k) as u8))
    }
    for i in 0..r.s.len() {
        r.d[np + i] = r.d[np + i].min(r.s[i].k as u8 - 1)
    }
    for i in 0..np {
        let (a, b) = (r.n[r.p[i].0], r.p[i].1);
        let back = ((a.0 - b.0).signum(), (a.1 - b.1).signum());
        while !can(r.p[i].2, r.d[i] as usize) || ST[r.d[i] as usize] == back {
            r.d[i] = (r.d[i] + 1) % 8
        }
    }
    r
}
fn name(r: &Rm, i: usize) -> String {
    if !r.names.is_empty() {
        r.names[i].clone()
    } else if i >= r.still() {
        format!("S{}", i - r.still())
    } else {
        // after Z comes A2, and then A3
        format!("{}{}", (b'A' + (i % 26) as u8) as char, ["", "2", "3"][i / 26])
    }
}
fn lua(r: &Rm, b: &Brd, note: &str) -> String {
    let np = r.p.len();
    let mut o = format!("-- {note}\nreturn {{\n    name = \"Try\",\n    tile = {}, w = {}, h = {},\n    altars = {{\n", r.tile, r.w, r.h);
    for a in &r.al {
        let n: Vec<String> = a.1.iter().map(|&i| format!("\"{}\"", name(r, i))).collect();
        writeln!(o, "        {{ pos = {{ {}, {} }}, inputs = {{ {} }} }},", a.0 .0, a.0 .1, n.join(", ")).unwrap()
    }
    o += "    },\n    nodes = {\n";
    for i in 0..r.n.len() {
        let p = if i < r.still() { r.n[i] } else { let s = i - r.still(); r.s[s].at(b.d[np + s] as usize) };
        writeln!(o, "        {} = {{ {}, {} }},", name(r, i), p.0, p.1).unwrap()
    }
    o += "    },\n    bridges = {\n";
    for e in &r.e {
        let v = r.path(e);
        let mid: Vec<String> = v[1..v.len() - 1].iter().map(|p| format!("{{ {}, {} }}", p.0, p.1)).collect();
        let via = if mid.is_empty() { String::new() } else { format!(", via = {{ {} }}", mid.join(", ")) };
        writeln!(o, "        {{ \"{}\", \"{}\"{via} }},", name(r, e.a), name(r, e.b)).unwrap()
    }
    o += "    },\n";
    if r.loops {
        let sim = simulate(r);
        let c = cyclic(&looks(r, &sim, &b.d).0, r.n.len());
        let s: Vec<String> = (0..r.n.len()).filter(|&i| c >> i & 1 > 0).map(|i| format!("{} = {}", name(r, i), b.v[i])).collect();
        writeln!(o, "    shapes = {{ {} }},", s.join(", ")).unwrap()
    }
    o += "    -- dir: 1 up, 2 right, 3 down, 4 left, then 5 up and right, and on clockwise\n    pivots = {\n";
    for (i, v) in r.p.iter().enumerate() {
        writeln!(o, "        {{ from = \"{}\", pos = {{ {}, {} }}, dir = {}{} }},", name(r, v.0), v.1 .0, v.1 .1, b.d[i] + 1, ["", ", reach = \"diagonal\"", ", reach = \"all\""][v.2 as usize]).unwrap()
    }
    if r.s.is_empty() {
        return o + "    },\n}\n";
    }
    o += "    },\n    sliders = {\n";
    for (i, s) in r.s.iter().enumerate() {
        let st: Vec<String> = (0..s.k).map(|j| format!("{{ {}, {} }}", s.at(j).0, s.at(j).1)).collect();
        let dir = if s.dir >= 0 { format!("dir = {}, ", s.dir + 1) } else { String::new() };
        writeln!(o, "        {{ node = \"{}\", at = {}, {dir}stops = {{ {} }} }},", name(r, s.o), b.d[np + i] + 1, st.join(", ")).unwrap()
    }
    o + "    },\n}\n"
}
// Hard rooms are rare, so for big ones the threads share their best, and mostly start again from one of those.
fn search(k: &Kind, seed: u64, secs: f64, shared: &Mutex<Vec<(f64, Rm)>>) -> (f64, Option<(Rm, Info)>) {
    let mut g = Rng(seed * 0x9E3779B97F4A7C15 + 12345);
    let t0 = Instant::now();
    let mut best = (1e9, None);
    while t0.elapsed().as_secs_f64() < secs {
        let old = if k.big.is_some() && g.b(10) < 7 {
            let all = shared.lock().unwrap();
            if all.len() > 5 { Some(all[g.b(all.len())].1.clone()) } else { None }
        } else {
            None
        };
        let (mut t, tries) = if old.is_some() { (2., 5000) } else if k.big.is_some() { (if !k.grow.is_empty() { 1. } else if k.screens.is_empty() { 4. } else { 2.5 }, 8000) } else { (4., 25000) };
        let mut r = old.unwrap_or_else(|| create(k, &mut g));
        let (mut c, _) = judge(&r, k, &mut g, 0.);
        let mut here: (f64, Option<Rm>) = (1e9, None);
        for _ in 0..tries {
            if t0.elapsed().as_secs_f64() > secs {
                break;
            }
            let q = mutate(&r, k, &mut g);
            let (d, i) = judge(&q, k, &mut g, if k.screens.is_empty() { 9. } else { 18. });
            if d <= c || g.f() < ((c - d) / t).exp() {
                r = q;
                c = d;
                if k.big.is_some() && d < here.0 {
                    here = (d, Some(r.clone()))
                }
                if let (Some(i), true) = (i, d < best.0) {
                    best = (d, Some((r.clone(), i)))
                }
            }
            t = f64::max(0.15, t * if k.big.is_some() { 0.9994 } else { 0.9998 })
        }
        if let (c, Some(r)) = here {
            let mut all = shared.lock().unwrap();
            all.push((c, r));
            all.sort_by(|a, b| a.0.total_cmp(&b.0));
            all.truncate(12)
        }
    }
    best
}

// ---- reading a room

fn read(path: &str) -> Rm {
    let text: String = std::fs::read_to_string(path).unwrap().lines().map(|l| l.split("--").next().unwrap().to_string() + "\n").collect();
    // each list of the room, as its entries, with everything but words, numbers and braces gone
    let part = |key: &str| -> String {
        let Some(i) = text.find(&format!("{key} = {{")) else { return String::new() };
        let s = &text[i + key.len() + 3..];
        let mut deep = 0;
        for (j, c) in s.char_indices() {
            deep += (c == '{') as i32 - (c == '}') as i32;
            if deep == 0 {
                return s[1..j].to_string();
            }
        }
        panic!("{path}: {key} doesn't end")
    };
    fn entries(s: &str) -> Vec<String> {
        let (mut out, mut deep, mut cur) = (vec![], 0, String::new());
        for c in s.chars() {
            deep += (c == '{') as i32;
            if deep > 0 {
                cur.push(c)
            }
            deep -= (c == '}') as i32;
            if deep == 0 && !cur.is_empty() {
                out.push(std::mem::take(&mut cur))
            }
        }
        out
    }
    fn nums(s: &str) -> Vec<i32> {
        s.split(|c: char| !c.is_ascii_digit()).filter(|x| !x.is_empty()).map(|x| x.parse().unwrap()).collect()
    }
    fn words(s: &str) -> Vec<String> {
        s.split('"').skip(1).step_by(2).map(|x| x.to_string()).collect()
    }
    let after = |s: &str, key: &str| s.find(&format!("{key} = ")).map(|i| nums(&s[i + key.len() + 3..]));
    let mut places: Vec<(String, P)> = vec![];
    let body = part("nodes");
    for x in body.split('}') {
        if let Some((n, p)) = x.split_once('=') {
            let p = nums(p);
            places.push((n.trim().trim_start_matches(',').trim().to_string(), (p[0], p[1])))
        }
    }
    let sl = entries(&part("sliders"));
    let rides: Vec<String> = sl.iter().map(|s| words(s)[0].clone()).collect();
    places.sort_by_key(|x| rides.iter().position(|y| *y == x.0).map_or(0, |i| i + 1));
    let names: Vec<String> = places.iter().map(|x| x.0.clone()).collect();
    let id = |n: &str| names.iter().position(|x| x == n).unwrap_or_else(|| panic!("{path}: no rune {n}"));
    let mut d = vec![];
    let p = entries(&part("pivots")).iter().map(|s| {
        d.push(after(s, "dir").unwrap()[0] as u8 - 1);
        let q = after(s, "pos").unwrap();
        (id(&words(s)[0]), (q[0], q[1]), if s.contains("\"all\"") { 2 } else { s.contains("\"diagonal\"") as u8 })
    }).collect();
    let s = sl.iter().map(|s| {
        let q = after(s, "stops").unwrap();
        d.push(after(s, "at").unwrap()[0] as u8 - 1);
        let n = &s[..s.find("stops").unwrap()];
        Sl { o: id(&words(s)[0]), a: (q[0], q[1]), down: q.len() > 2 && q[0] == q[2], k: q.len() / 2, dir: after(n, "dir").map_or(-1, |x| x[0] as i8 - 1) }
    }).collect();
    let shapes = part("shapes").split(',').filter_map(|x| x.split_once('=')).map(|(n, v)| (id(n.trim()), v.trim().parse().unwrap())).collect();
    Rm {
        w: after(&text, "w").unwrap()[0], h: after(&text, "h").unwrap()[0], tile: 16,
        n: places.iter().map(|x| x.1).collect(), lock: 0, elock: 0,
        e: entries(&part("bridges")).iter().map(|s| {
            let (w, v) = (words(s), nums(s.split_once("via").map_or("", |x| x.1)));
            Ar { a: id(&w[0]), b: id(&w[1]), k: 9, v: v.chunks(2).map(|c| (c[0], c[1])).collect() }
        }).collect(),
        p, mix: vec![0], s, d, shapes, loops: text.contains("shapes ="),
        al: entries(&part("altars")).iter().map(|s| {
            let q = after(s, "pos").unwrap();
            ((q[0], q[1]), words(s).iter().map(|n| id(n)).collect())
        }).collect(),
        names,
    }
}
fn rank(path: &str) -> (f64, String) {
    let r = read(path);
    let sim = simulate(&r);
    let b = first(&r, &sim).expect("the start can't stand");
    let dy = explore(&r, &sim, b, 200000, usize::MAX).unwrap();
    let g = goals(&dy);
    let short = path.rsplit(['/', '\\']).next().unwrap();
    if g.is_empty() {
        return (1e9, format!("{short}: can't be solved"));
    }
    let l = luck(&r, &dy, 0, 600, &mut Rng(7));
    let lk = l[..7].iter().cloned().fold(1e9, f64::min);
    let all: Vec<String> = (0..7).map(|i| format!("{} {:.0}", PLAYERS[i], l[i])).collect();
    (lk, format!("{short:<24} pivots {} sliders {} boards {:>5} turns {} solutions {} endless {} set once {:>3.0}% order {:>4.0} luck {:>4.0} faults {:.1} | {}",
        r.p.len(), r.s.len(), dy.st.len(), dy.dist[0], g.len(), dy.endless, 100. * once(&dy, r.p.len(), 0, &g[0]), l[7], lk, faults(&r), all.join(" ")))
}
// Whether the same puzzle fits onto one screen: every arrow still sees what it saw, whichever way it is turned. It can't prove
// that a room doesn't fit, only fail to do it. It misses some that do fit, so give it time.
// out: a folder to write it to, as a screen to join to others, with nothing at its edges.
fn squeeze(path: &str, secs: f64, threads: u64, out: Option<&str>) -> String {
    let big = read(path);
    let want = simulate(&big);
    let (np, pieces) = (big.p.len(), big.n.len() + big.p.len() + big.al.len());
    let see = |t: [i8; 8]| { let mut t = t; t.sort(); t };
    let mut small = big.clone();
    let edge = out.is_some() as i32;
    (small.w, small.h) = (PAGE.0 - 2 * edge, PAGE.1 - 2 * edge);
    let enough = if out.is_some() { 0.3 } else { 1.5 };
    let (best, t0) = (Mutex::new((999f64, small.clone())), Instant::now());
    std::thread::scope(|scope| for i in 0..threads {
        let (want, small, best) = (&want, &small, &best);
        scope.spawn(move || {
            let mut g = Rng((i + 1) * 0x9E3779B97F4A7C15);
            let cost = |r: &Rm| {
                let f = faults(r);
                if f >= 99. {
                    return 99.;
                }
                let t = simulate(r).t[0];
                f + 3. * (0..np).map(|p| { let (a, b) = (see(t[p]), see(want.t[0][p])); (0..8).filter(|&k| a[k] != b[k]).count() }).sum::<usize>() as f64
            };
            while t0.elapsed().as_secs_f64() < secs && best.lock().unwrap().0 > enough {
                let mut r = small.clone();
                // each altar with what feeds it, then the rest anywhere
                for a in 0..r.al.len() {
                    r.al[a].0 = (3 + g.b(small.w as usize - 6) as i32, 3 + g.b(small.h as usize - 6) as i32);
                    for i in r.al[a].1.clone() {
                        let d = ST[g.b(4)];
                        r.n[i] = (r.al[a].0 .0 + 3 * d.0, r.al[a].0 .1 + 3 * d.1)
                    }
                }
                let fed: Vec<usize> = r.al.iter().flat_map(|a| a.1.clone()).collect();
                let at = |g: &mut Rng| (g.b(small.w as usize) as i32, g.b(small.h as usize) as i32);
                for i in (0..r.n.len()).filter(|i| !fed.contains(i)) {
                    r.n[i] = at(&mut g)
                }
                for e in &mut r.e {
                    *e = Ar { a: e.a, b: e.b, k: g.b(3) as u8, v: vec![] }
                }
                for p in 0..np {
                    r.p[p].1 = stand(r.n[r.p[p].0], r.p[p].2, &mut g)
                }
                let score = |r: &Rm| { let out = |p: P| (-p.0).max(p.0 - small.w + 1).max(0) + (-p.1).max(p.1 - small.h + 1).max(0);
                    let o: i32 = r.n.iter().chain(r.p.iter().map(|v| &v.1)).chain(r.al.iter().map(|a| &a.0)).map(|&p| out(p)).sum();
                    if o > 0 { 200. + o as f64 } else { cost(r) } };
                let (mut c, mut t) = (score(&r), 5.);
                for _ in 0..60000 {
                    if t0.elapsed().as_secs_f64() > secs {
                        break;
                    }
                    let mut q = r.clone();
                    let d = ST[g.b(4)];
                    let m = 1 + g.b(2) as i32;
                    match g.b(10) {
                        0..=3 => {
                            let i = g.b(q.n.len());
                            if let Some(a) = q.al.iter().find(|a| a.1.contains(&i)) {
                                let l = 3 + g.b(4) as i32;
                                let to = (a.0 .0 + d.0 * l, a.0 .1 + d.1 * l);
                                // one that feeds two altars has to be in line with both
                                if q.al.iter().filter(|b| b.1.contains(&i)).all(|b| b.0 .0 == to.0 || b.0 .1 == to.1) { shift(&mut q, i, to) }
                            } else {
                                let to = if g.b(3) == 0 { at(&mut g) } else { (q.n[i].0 + d.0 * m, q.n[i].1 + d.1 * m) };
                                shift(&mut q, i, to)
                            }
                        }
                        4 | 5 => {
                            let i = g.b(np);
                            q.p[i].1 = stand(q.n[q.p[i].0], q.p[i].2, &mut g)
                        }
                        6 | 7 if !q.e.is_empty() => {
                            let i = g.b(q.e.len());
                            q.e[i].k = g.b(5) as u8
                        }
                        8 => {
                            let a = g.b(q.al.len());
                            q.al[a].0 = (q.al[a].0 .0 + d.0 * m, q.al[a].0 .1 + d.1 * m);
                            for i in q.al[a].1.clone() {
                                let to = (q.n[i].0 + d.0 * m, q.n[i].1 + d.1 * m);
                                shift(&mut q, i, to)
                            }
                        }
                        _ => {
                            // everything at once
                            q.n.iter_mut().chain(q.p.iter_mut().map(|v| &mut v.1)).chain(q.al.iter_mut().map(|a| &mut a.0)).for_each(|p| *p = (p.0 + d.0, p.1 + d.1))
                        }
                    }
                    let e = score(&q);
                    if e <= c || g.f() < ((c - e) / t).exp() {
                        r = q;
                        c = e
                    }
                    let mut all = best.lock().unwrap();
                    if c < all.0 {
                        *all = (c, r.clone())
                    }
                    if all.0 <= enough {
                        break;
                    }
                    t = f64::max(0.12, t * 0.9999)
                }
            }
        });
    });
    let (left, mut r) = best.into_inner().unwrap();
    // what is left is only untidy, which joining it will put right
    let enough = if out.is_some() { 2.9 } else { enough };
    if let (Some(out), true) = (out, left <= enough) {
        for p in r.n.iter_mut().chain(r.p.iter_mut().map(|v| &mut v.1)).chain(r.al.iter_mut().map(|a| &mut a.0)) {
            *p = (p.0 + 1, p.1 + 1)
        }
        (r.w, r.h) = PAGE;
        // the same settings mean other ways now, so any start does
        for p in 0..np {
            r.d[p] = (0..8).find(|&d| simulate(&r).t[0][p][d] != -2).unwrap() as u8
        }
        if let Some(b) = first(&r, &simulate(&r)) {
            std::fs::create_dir_all(out).unwrap();
            std::fs::write(format!("{out}/{}", path.rsplit(['/', '\\']).next().unwrap()), lua(&r, &b, "a screen")).unwrap()
        }
    }
    format!("{path}: {pieces} pieces, {} ({left:.1} wrong after {:.0} s)", if left <= enough { "FITS one screen" } else { "doesn't fit" }, t0.elapsed().as_secs_f64())
}
// Moves a rune, and its pivots with it.
fn shift(r: &mut Rm, i: usize, to: P) {
    let old = r.n[i];
    r.n[i] = to;
    for v in &mut r.p {
        if v.0 == i {
            v.1 = (v.1 .0 + to.0 - old.0, v.1 .1 + to.1 - old.1)
        }
    }
}
fn solve(path: &str) -> String {
    let r = read(path);
    let sim = simulate(&r);
    let dy = explore(&r, &sim, first(&r, &sim).expect("the start can't stand"), 200000, usize::MAX).unwrap();
    let (mut at, mut out) = (0, String::new());
    while !dy.win[at] {
        let m = dy.tr[at].iter().find(|m| m.b >= 0 && dy.dist[m.b as usize] == dy.dist[at] - 1).expect("can't be solved");
        write!(out, " {}={}", m.p + 1, m.to + 1).unwrap();
        at = m.b as usize
    }
    out
}
fn main() {
    let a: Vec<String> = std::env::args().collect();
    if a.len() > 2 && a[1] == "solve" {
        return a[2..].iter().for_each(|p| println!("{p}{}", solve(p)));
    }
    if a.len() > 3 && a[1] == "squeeze" {
        return a[3..].iter().for_each(|p| println!("{}", squeeze(p, a[2].parse().unwrap(), 4, None)));
    }
    if a.len() > 4 && a[1] == "screen" {
        return a[4..].iter().for_each(|p| println!("{}", squeeze(p, a[3].parse().unwrap(), 2, Some(&a[2]))));
    }
    if a.len() > 2 && a[1] == "rank" {
        let jobs: Vec<_> = a[2..].iter().cloned().map(|p| std::thread::spawn(move || rank(&p))).collect();
        let mut out: Vec<_> = jobs.into_iter().map(|j| j.join().unwrap()).collect();
        out.sort_by(|a, b| a.0.partial_cmp(&b.0).unwrap());
        out.iter().for_each(|x| println!("{}", x.1));
        return;
    }
    if a.len() < 5 || a[1] != "find" {
        eprintln!("see the top of tools/sliders/find.rs");
        std::process::exit(1)
    }
    let (k, secs, seed) = (kind(&a[2]), a[3].parse().unwrap(), a[4].parse::<u64>().unwrap());
    let num = |i: usize, d: usize| a.get(i).map_or(d, |x| x.parse().unwrap());
    let shared = Arc::new(Mutex::new(vec![]));
    let jobs: Vec<_> = (0..num(5, 8) as u64).map(|i| {
        let (k, shared) = (k.clone(), shared.clone());
        std::thread::spawn(move || search(&k, seed * 1000 + i + 1, secs, &shared))
    }).collect();
    let mut out: Vec<_> = jobs.into_iter().map(|j| j.join().unwrap()).collect();
    out.sort_by(|a, b| a.0.partial_cmp(&b.0).unwrap());
    std::fs::create_dir_all("out").unwrap();
    for (i, (c, x)) in out.iter().take(num(6, 3)).enumerate() {
        if let Some((r, f)) = x {
            let note = format!("{} cost {c:.1} faults {:.1} turns {} boards {} set once {:.0}% endless {} last {} luck {:.0} order {:.0}",
                a[2], faults(r), f.far, f.boards, f.once * 100., f.endless, f.last, f.luck, f.order);
            println!("{}_{} {note}", a[2], i + 1);
            std::fs::write(format!("out/{}_{}.lua", a[2], i + 1), lua(r, &f.brd, &note)).unwrap()
        }
    }
}
