// Finds rooms with wheels, on triangles, and plays them with the same simulated players as tools/sliders/find.rs.
//   rustc --edition 2021 -O -C target-cpu=native tools/wheels/find.rs -o target/wheels
//   target/wheels find KIND SECONDS SEED [THREADS] [KEEP] [FOLDER]   writes the best to FOLDER/KIND_SEED_1.lua and so on
//   target/wheels rank ROOM.lua...                                   plays them, easiest first
//   target/wheels solve ROOM.lua...                                  a shortest way: each piece, pivots first, and which way
//   target/wheels trim FOLDER ROOM.lua...                            takes out what no altar would miss, and writes it there
//   target/wheels boards ROOM.lua...                                 every board, to compare with graph.lua
// KIND is a brief in `kind`, which is the place to add one: what the room is made of, and what it should be like.
//
// rank: "set once" is how often a player wins who knows where every piece ends up and puts each there, once, in some order,
// going the shorter way round, or either way from straight across. "order" is the presses for one who knows that, but has to
// find out how to get there. "luck" is the presses for the luckiest of those who know nothing. 5000 means it never got there.
// "chance" is how often 30 random moves win, as in test.lua. None of this says whether a person can follow it.
//
// A room is found by changing a random one a little at a time, and keeping what costs less: see `judge`. Runes that only
// stand for a number get it all at once, from `give`, with the grey arrows that it takes.
use std::collections::{HashMap, VecDeque};
use std::fmt::Write;
use std::sync::{Arc, Mutex};
use std::time::Instant;

type P = (i32, i32);
// The six ways, clockwise from the top right, and what graph.lua calls them.
const ST: [P; 6] = [(1, -1), (2, 0), (1, 1), (-1, 1), (-2, 0), (-1, -1)];
const DIR: [i32; 6] = [5, 9, 6, 7, 10, 8];
const N: usize = 64; // the most runes
const PV: usize = 5; // and pivots
const WH: usize = 3; // and wheels
const LIMIT: usize = 5000;
const BAD: f64 = 1e6; // a room that can't even be written down
fn go(p: P, d: usize, k: i32) -> P {
    (p.0 + ST[d].0 * k, p.1 + ST[d].1 * k)
}
// The way and the distance from one place to another, if an arrow can go there.
fn line(a: P, b: P) -> Option<(usize, i32)> {
    let k = (b.1 - a.1).abs().max((b.0 - a.0).abs() / 2);
    (0..6).find(|&d| k > 0 && go(a, d, k) == b).map(|d| (d, k))
}
fn round(a: u8, b: u8) -> i32 {
    (b as i32 - a as i32).rem_euclid(6)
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
    fn of(&mut self, v: (usize, usize)) -> usize {
        v.0 + self.b(v.1 + 1 - v.0)
    }
}
#[derive(Clone)]
struct Nd {
    p: P,
    ride: Option<(usize, usize)>, // its wheel, and its place there at the first setting
    dirs: Vec<usize>,             // its own arrows, which swing with a wheel, and are eyes without one
}
#[derive(Clone)]
struct Rm {
    w: i32,
    h: i32,
    names: Vec<String>,
    n: Vec<Nd>,
    e: Vec<(usize, usize)>,
    p: Vec<(usize, P)>,
    wh: Vec<(P, i32)>,
    al: Vec<(P, Vec<usize>)>,
    d: Vec<u8>, // start: pivots, then wheels
    shapes: HashMap<usize, u8>,
    lock: usize, // the first arrows are a loop on a wheel, and stay
}
impl Rm {
    fn at(&self, i: usize, turns: &[usize]) -> P {
        match self.n[i].ride {
            Some((w, k)) => go(self.wh[w].0, (k + turns[w]) % 6, self.wh[w].1),
            None => self.n[i].p,
        }
    }
    fn riders(&self, w: usize) -> Vec<usize> {
        (0..self.n.len()).filter(|&i| self.n[i].ride.is_some_and(|r| r.0 == w)).collect()
    }
    fn inside(&self, p: P) -> bool {
        p.0 >= 1 && p.1 >= 1 && p.0 < self.w - 1 && p.1 < self.h - 1 && (p.0 + p.1) % 2 == 0
    }
    fn combos(&self) -> usize {
        6usize.pow(self.wh.len() as u32)
    }
}
fn turns(c: usize) -> [usize; WH] {
    [c % 6, c / 6 % 6, c / 36 % 6]
}

// ---- the rules

// What every arrow hits, for each way the wheels can stand.
struct Sim {
    legal: Vec<bool>,
    t: Vec<[[i8; 6]; PV]>, // -1 nothing, -2 its own rune
    o: Vec<[u64; N]>,      // what each rune looks at without its pivots
}
struct Grid {
    w: i32,
    h: i32,
    g: Vec<i8>,
}
impl Grid {
    fn new(r: &Rm) -> Grid {
        let mut g = Grid { w: r.w, h: r.h, g: vec![-1; (r.w * r.h) as usize] };
        for (i, n) in r.n.iter().enumerate() {
            if n.ride.is_none() {
                g.g[(n.p.0 + n.p.1 * r.w) as usize] = i as i8
            }
        }
        g
    }
    fn beam(&self, from: P, d: usize) -> i8 {
        let (mut x, mut y) = from;
        loop {
            x += ST[d].0;
            y += ST[d].1;
            if x < 0 || y < 0 || x >= self.w || y >= self.h {
                return -1;
            }
            let v = self.g[(x + y * self.w) as usize];
            if v >= 0 {
                return v;
            }
        }
    }
}
fn simulate(r: &Rm) -> Sim {
    let mut g = Grid::new(r);
    let mut base = [0u64; N];
    r.e.iter().for_each(|e| base[e.0] |= 1 << e.1);
    let riders: Vec<usize> = (0..r.n.len()).filter(|&i| r.n[i].ride.is_some()).collect();
    let mut out = Sim { legal: vec![], t: vec![], o: vec![] };
    for c in 0..r.combos() {
        let tn = turns(c);
        let mut ok = true;
        let mut old = vec![];
        for &i in &riders {
            let p = r.at(i, &tn);
            let k = (p.0 + p.1 * r.w) as usize;
            ok &= g.g[k] < 0;
            old.push((k, g.g[k]));
            g.g[k] = i as i8
        }
        let mut t = [[-1i8; 6]; PV];
        for (i, v) in r.p.iter().enumerate() {
            for d in 0..6 {
                let x = g.beam(v.1, d);
                t[i][d] = if x == v.0 as i8 { -2 } else { x }
            }
        }
        let mut o = base;
        for (i, n) in r.n.iter().enumerate() {
            let (p, swing) = (r.at(i, &tn), n.ride.map_or(0, |x| tn[x.0]));
            for &d in &n.dirs {
                let x = g.beam(p, (d + swing) % 6);
                if x >= 0 {
                    o[i] |= 1 << x
                }
            }
        }
        old.iter().rev().for_each(|&(k, v)| g.g[k] = v);
        out.legal.push(ok);
        out.t.push(t);
        out.o.push(o)
    }
    out
}
type D = [u8; PV + WH];
#[derive(Clone, Copy, PartialEq, Eq, Hash)]
struct Brd {
    d: D,
    v: [u8; N],
}
fn combo(d: &[u8]) -> usize {
    d.iter().rev().fold(0, |c, &x| c * 6 + x as usize)
}
fn looks(r: &Rm, sim: &Sim, d: &D) -> ([u64; N], usize) {
    let np = r.p.len();
    let c = combo(&d[np..np + r.wh.len()]);
    let mut o = sim.o[c];
    for (i, v) in r.p.iter().enumerate() {
        let x = sim.t[c][i][d[i] as usize];
        if x >= 0 {
            o[v.0] |= 1 << x
        }
    }
    (o, c)
}
fn mex(o: u64, v: &[u8; N]) -> u8 {
    let (mut s, mut m) = (0u32, o);
    while m > 0 {
        s |= 1 << v[m.trailing_zeros() as usize];
        m &= m - 1
    }
    (!s).trailing_zeros() as u8
}
// Steps until the ripple is over, or None if it never is. moved: every rune that changed on the way. top: the biggest.
fn wave(o: &[u64; N], n: usize, v: &mut [u8; N], moved: &mut u64, top: &mut u8) -> Option<usize> {
    let (mut steps, mut met) = (0, *v);
    loop {
        let mut nv = *v;
        let mut ch = 0u64;
        for a in 0..n {
            let x = mex(o[a], v);
            if x != v[a] {
                nv[a] = x;
                ch |= 1 << a;
                *top = x.max(*top)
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
    moved: u64,
    blank: bool, // the arrow hits nothing
}
struct Dy {
    st: Vec<Brd>,
    tr: Vec<Vec<Mv>>,
    win: Vec<bool>,
    dist: Vec<i32>,
    endless: usize,
    knots: usize, // boards with a loop
    bumps: usize, // turns that a rune on another wheel is in the way of
    seen: u64,    // runes that some arrow ever sees on a board
    top: u8,      // the biggest rune there ever is
}
fn first(r: &Rm, sim: &Sim) -> Option<Brd> {
    let mut b = Brd { d: [0; PV + WH], v: [0; N] };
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
                b.v[a] = mex(o[a], &b.v)
            }
        }
    }
    wave(&o, r.n.len(), &mut b.v, &mut 0, &mut 0)?;
    Some(b)
}
// most: the solutions after which to give up, as there should be one.
fn explore(r: &Rm, sim: &Sim, b: Brd, cap: usize, most: usize) -> Option<Dy> {
    let (np, n) = (r.p.len(), r.n.len());
    let mut ix = HashMap::new();
    ix.insert(b, 0i32);
    let top = b.v.iter().cloned().max().unwrap();
    let mut dy = Dy { st: vec![b], tr: vec![], win: vec![], dist: vec![], endless: 0, knots: 0, bumps: 0, seen: 0, top };
    let mut won: Vec<D> = vec![];
    let mut i = 0;
    while i < dy.st.len() {
        let b = dy.st[i];
        let (o, c) = looks(r, sim, &b.d);
        (0..n).for_each(|a| dy.seen |= o[a]);
        dy.knots += (cyclic(&o, n) > 0) as usize;
        let w = altars(r, &b.v).iter().all(|&x| x == 0);
        dy.win.push(w);
        if w && !won.contains(&b.d) {
            won.push(b.d);
            if won.len() > most {
                return None;
            }
        }
        let mut row = vec![];
        for p in 0..if w { 0 } else { np + r.wh.len() } {
            for step in [1, 5] {
                let mut d = b.d;
                loop {
                    d[p] = (d[p] + step) % 6;
                    if p >= np || sim.t[c][p][d[p] as usize] != -2 {
                        break;
                    }
                }
                if p >= np && !sim.legal[combo(&d[np..np + r.wh.len()])] {
                    dy.bumps += 1;
                    continue;
                }
                let (o, _) = looks(r, sim, &d);
                let (mut v, mut moved) = (b.v, 0);
                let steps = wave(&o, n, &mut v, &mut moved, &mut dy.top);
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
                let blank = p < np && sim.t[c][p][d[p] as usize] == -1;
                row.push(Mv { p: p as u8, to: d[p], b: to, moved, blank })
            }
        }
        dy.tr.push(row);
        i += 1
    }
    dy.dist = far(&dy, |_| true);
    Some(dy)
}
// How many turns each board is from a win, going only through those that are allowed. -1 is never.
fn far(dy: &Dy, allowed: impl Fn(usize) -> bool) -> Vec<i32> {
    let n = dy.st.len();
    let mut rev = vec![vec![]; n];
    for (a, row) in dy.tr.iter().enumerate() {
        for m in row {
            if m.b >= 0 {
                rev[m.b as usize].push(a)
            }
        }
    }
    let mut dist = vec![-1; n];
    let mut q: VecDeque<usize> = (0..n).filter(|&a| dy.win[a]).collect();
    q.iter().for_each(|&a| dist[a] = 0);
    while let Some(a) = q.pop_front() {
        for &b in &rev[a] {
            if dist[b] < 0 && allowed(b) {
                dist[b] = dist[a] + 1;
                q.push_back(b)
            }
        }
    }
    dist
}

// ---- the simulated players

fn goals(dy: &Dy) -> Vec<D> {
    let mut g: Vec<D> = (0..dy.st.len()).filter(|&i| dy.win[i]).map(|i| dy.st[i].d).collect();
    g.sort();
    g.dedup();
    g
}
// Brings one piece where it belongs, one place at a time.
fn bring(dy: &Dy, mut s: usize, p: usize, to: u8, on: bool) -> Option<usize> {
    while dy.st[s].d[p] != to && !dy.win[s] {
        let at = dy.st[s].d[p];
        // a pivot skips its own rune, and so takes one step or two
        let near = |x: u8| if on { round(at, x) } else { round(x, at) };
        let m = dy.tr[s].iter().filter(|m| m.p as usize == p && m.b >= 0 && near(m.to) <= near(to).min(2)).min_by_key(|m| near(m.to))?;
        s = m.b as usize
    }
    Some(s)
}
// How many of the orders work, in which each wrong piece is brought to its place once.
fn once(dy: &Dy, s: usize, goal: &D) -> f64 {
    fn all(dy: &Dy, s: usize, left: &mut Vec<usize>, g: &D) -> f64 {
        if dy.win[s] {
            return 1.;
        }
        let n = left.len();
        let mut f = 0.;
        for i in 0..n {
            let p = left.remove(i);
            let k = round(dy.st[s].d[p], g[p]);
            let ways: &[bool] = if k < 3 { &[true] } else if k > 3 { &[false] } else { &[true, false] };
            for &on in ways {
                if let Some(t) = bring(dy, s, p, g[p], on) {
                    f += all(dy, t, left, g) / (n * ways.len()) as f64
                }
            }
            left.insert(i, p)
        }
        f
    }
    let mut left: Vec<usize> = (0..PV + WH).filter(|&p| dy.st[s].d[p] != goal[p]).collect();
    all(dy, s, &mut left, goal)
}
// Whether that works in some order, by whichever way round.
fn eitherway(dy: &Dy, s: usize, goal: &D) -> bool {
    dy.win[s] || (0..PV + WH).filter(|&p| dy.st[s].d[p] != goal[p]).any(|p| {
        // one piece less is wrong each time, so this ends
        [true, false].iter().any(|&on| bring(dy, s, p, goal[p], on).is_some_and(|t| eitherway(dy, t, goal)))
    })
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
        7 => -(0..PV + WH).map(|p| round(b.d[p], goal[p]).min(round(goal[p], b.d[p]))).sum::<i32>(),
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
// As in test.lua: how often 30 random moves win. Each turns a pivot clockwise, or a wheel either way.
fn chance(r: &Rm, dy: &Dy, s: usize) -> f64 {
    let np = r.p.len();
    let share = 1. / (2 * (np + r.wh.len())) as f64;
    let (mut now, mut won) = (vec![0.; dy.st.len()], 0.);
    now[s] = 1.;
    for _ in 0..30 {
        let mut next = vec![0.; dy.st.len()];
        for (i, &x) in now.iter().enumerate().filter(|x| *x.1 > 0.) {
            let mut stay = x;
            for (j, m) in dy.tr[i].iter().enumerate() {
                // of a pivot's two, the first is clockwise, and both halves of its chance go there
                let on = (m.p as usize) >= np || j % 2 == 0;
                let part = if (m.p as usize) < np { 2. } else { 1. } * share * x;
                if on && m.b >= 0 {
                    stay -= part;
                    if dy.win[m.b as usize] { won += part } else { next[m.b as usize] += part }
                }
            }
            next[i] += stay
        }
        now = next
    }
    won
}

// ---- how it looks, in pixels

type Q = (f64, f64);
fn px(p: P) -> Q {
    (p.0 as f64 * 8., p.1 as f64 * 14.)
}
fn apart(a: P, b: P) -> f64 {
    (((a.0 - b.0) * 8) as f64).hypot(((a.1 - b.1) * 14) as f64)
}
fn off(p: P, a: P, b: P) -> f64 {
    let (p, a, b) = (px(p), px(a), px(b));
    let (dx, dy) = (b.0 - a.0, b.1 - a.1);
    let t = (((p.0 - a.0) * dx + (p.1 - a.1) * dy) / (dx * dx + dy * dy).max(1.)).clamp(0., 1.);
    (p.0 - a.0 - t * dx).hypot(p.1 - a.1 - t * dy)
}
fn o3(a: P, b: P, c: P) -> i32 {
    ((b.0 - a.0) * (c.1 - a.1) - (b.1 - a.1) * (c.0 - a.0)).signum()
}
fn crosses(a: P, b: P, c: P, d: P) -> bool {
    o3(a, b, c) * o3(a, b, d) < 0 && o3(c, d, a) * o3(c, d, b) < 0
}
// Whether two lines lie along each other, for longer than a point.
fn along(a: P, b: P, c: P, d: P) -> bool {
    if a == b || c == d || o3(a, b, c) != 0 || o3(a, b, d) != 0 {
        return false;
    }
    let u = |p: P| if a.0 != b.0 { p.0 } else { p.1 };
    u(a).max(u(b)).min(u(c).max(u(d))) > u(a).min(u(b)).max(u(c).min(u(d)))
}
#[derive(Clone, Copy, PartialEq)]
enum What {
    Rune,
    Pivot,
    Altar,
    Hub,
}
// How near an arrow may come to each.
fn room(w: What) -> f64 {
    match w { What::Rune => 13., What::Pivot => 13.5, What::Altar => 21., What::Hub => 13.5 }
}
// What is wrong with how a room looks. every: how many of the ways that the wheels can stand to skip, to be quicker.
fn faults(r: &Rm, every: usize) -> f64 {
    let mut f = 0.;
    let still: Vec<usize> = (0..r.n.len()).filter(|&i| r.n[i].ride.is_none()).collect();
    let mut pts: Vec<(P, What)> = still.iter().map(|&i| (r.n[i].p, What::Rune)).collect();
    pts.extend(r.p.iter().map(|v| (v.1, What::Pivot)));
    pts.extend(r.al.iter().map(|a| (a.0, What::Altar)));
    pts.extend(r.wh.iter().map(|w| (w.0, What::Hub)));
    if pts.iter().any(|q| !r.inside(q.0)) || r.wh.iter().any(|w| (0..6).any(|k| !r.inside(go(w.0, k, w.1)))) {
        return BAD;
    }
    // nothing stands where the name goes
    let signed = |a: P, b: P| (0..=12).any(|k| {
        let (a, b, u) = (px(a), px(b), k as f64 / 12.);
        a.0 + (b.0 - a.0) * u < 172. && a.1 + (b.1 - a.1) * u > r.h as f64 * 14. - 36.
    });
    for (i, p) in pts.iter().enumerate() {
        f += 2. * signed(p.0, p.0) as u8 as f64;
        f += 1. * (p.1 == What::Altar && (p.0 .0 < 3 || p.0 .1 < 2 || p.0 .0 > r.w - 4 || p.0 .1 > r.h - 3)) as u8 as f64;
        for q in &pts[..i] {
            let far = apart(p.0, q.0);
            if far == 0. {
                return BAD;
            }
            f += 2. * (far < if p.1 == What::Altar || q.1 == What::Altar { 40. } else { 30. }) as u8 as f64
        }
        for w in &r.wh {
            let far = apart(p.0, w.0);
            if far > 0. {
                f += 2. * ((far - w.1 as f64 * 16.).abs() < if p.1 == What::Altar { 32. } else { 25. } || w.1 < 5 && far < w.1 as f64 * 16.) as u8 as f64
            }
        }
    }
    for (i, a) in r.wh.iter().enumerate() {
        for b in &r.wh[..i] {
            let (far, ra, rb) = (apart(a.0, b.0), a.1 as f64 * 16., b.1 as f64 * 16.);
            let shared = (0..6).filter(|&k| line(b.0, go(a.0, k, a.1)).is_some_and(|l| l.1 == b.1)).count();
            if shared == 0 {
                f += 3. * !(far > ra + rb + 24. || far + ra.min(rb) + 24. < ra.max(rb)) as u8 as f64
            } else {
                for (x, y) in [(a, b), (b, a)] {
                    for k in 0..6 {
                        let p = go(x.0, k, x.1);
                        let gap = (apart(p, y.0) - y.1 as f64 * 16.).abs();
                        f += 1.5 * (gap > 1. && gap < 24. || apart(p, y.0) < 30.) as u8 as f64
                    }
                }
            }
        }
    }
    // lines that never change: 0 grey, 1 to an altar, 2 from a rune to its pivot
    let mut s: Vec<(P, P, u8)> = vec![];
    for &(a, b) in &r.e {
        if let (Some(x), Some(y)) = (r.n[a].ride, r.n[b].ride) {
            // what rides together can look across, but not over the middle
            if x.0 != y.0 || (x.1 + 3) % 6 == y.1 { return BAD }
            f += 0.5 * (r.wh[x.0].1 < 3) as u8 as f64;
            continue;
        }
        if r.n[a].ride.is_some() || r.n[b].ride.is_some() {
            return BAD;
        }
        let Some((_, k)) = line(r.n[a].p, r.n[b].p) else { return BAD };
        f += (k < 2) as u8 as f64 + 0.05 * (k - 4).max(0) as f64;
        s.push((r.n[a].p, r.n[b].p, 0))
    }
    // grey arrows that cross inside a wheel are hard to tell apart
    let chords: Vec<(usize, P, P)> = r.e.iter().filter_map(|&(a, b)| r.n[a].ride.map(|x| (x.0, r.at(a, &[0; WH]), r.at(b, &[0; WH])))).collect();
    f += (0..chords.len()).map(|i| (0..i).filter(|&j| {
        let (x, y) = (chords[i], chords[j]);
        x.0 == y.0 && (crosses(x.1, x.2, y.1, y.2) || along(x.1, x.2, y.1, y.2))
    }).count()).sum::<usize>() as f64;
    for a in &r.al {
        for &n in &a.1 {
            let Some((_, k)) = line(r.n[n].p, a.0) else { return BAD };
            if r.n[n].ride.is_some() { return BAD }
            f += 2. * (k < 3) as u8 as f64 + 0.5 * (k > 4) as u8 as f64;
            s.push((r.n[n].p, a.0, 1))
        }
    }
    for v in &r.p {
        if r.n[v.0].ride.is_some() || !line(r.n[v.0].p, v.1).is_some_and(|l| l.1 == 2) {
            return BAD;
        }
        s.push((r.n[v.0].p, v.1, 2))
    }
    for (i, x) in s.iter().enumerate() {
        f += 1.5 * signed(x.0, x.1) as u8 as f64;
        for q in &pts {
            if q.0 != x.0 && q.0 != x.1 {
                f += 2. * (off(q.0, x.0, x.1) < room(q.1)) as u8 as f64
            }
        }
        for w in &r.wh {
            f += 2. * (w.1 < 5 && off(w.0, x.0, x.1) < w.1 as f64 * 16. + 12.) as u8 as f64;
            f += 2. * (w.1 >= 5 && (0..6).any(|k| off(go(w.0, k, w.1), x.0, x.1) < 20.)) as u8 as f64
        }
        for y in &s[..i] {
            f += if along(x.0, x.1, y.0, y.1) { 3. } else if crosses(x.0, x.1, y.0, y.1) { 0.7 } else { 0. }
        }
    }
    if f > 14. {
        return f;
    }
    // one that only ever sees a rune that rides along would be grey
    for x in r.n.iter() {
        let Some((w, k)) = x.ride else { continue };
        let beside = |j: usize| r.n.iter().any(|y| y.ride == Some((w, (k + j) % 6)));
        f += 3. * x.dirs.iter().filter(|&&d| [(2, 1), (3, 3), (4, 5)].iter().any(|&(turn, j)| d == (k + turn) % 6 && (beside(j) || j == 3))).count() as f64
    }
    // Lines that move, or end at something that does. A fault counts once for each, however often it happens.
    let mut g = Grid::new(r);
    let riders: Vec<usize> = (0..r.n.len()).filter(|&i| r.n[i].ride.is_some()).collect();
    let mut wrong: HashMap<(usize, usize, usize), f64> = HashMap::new();
    let mut cross = 0;
    for c in (0..r.combos()).step_by(every) {
        let tn = turns(c);
        let at: Vec<P> = (0..r.n.len()).map(|i| r.at(i, &tn)).collect();
        for (i, &a) in riders.iter().enumerate() {
            if riders[..i].iter().any(|&b| at[a] == at[b]) { break }
        }
        riders.iter().for_each(|&i| g.g[(at[i].0 + at[i].1 * r.w) as usize] = i as i8);
        // who it belongs to, as a number, and its ends
        let mut m: Vec<(usize, P, P)> = vec![];
        let reach = |from: P, d: usize, own: Option<usize>| {
            let x = g.beam(from, d);
            if x >= 0 {
                return at[x as usize];
            }
            // nothing there: a stub, and dots to the last place where something could come by
            let mut last = go(from, d, 1);
            for (i, w) in r.wh.iter().enumerate() {
                for k in 0..if own == Some(i) { 0 } else { 6 } {
                    let p = go(w.0, k, w.1);
                    if line(from, p).is_some_and(|l| l.0 == d && l.1 > line(from, last).unwrap().1) { last = p }
                }
            }
            last
        };
        for (i, n) in r.n.iter().enumerate() {
            let swing = n.ride.map_or(0, |x| tn[x.0]);
            for (j, &d) in n.dirs.iter().enumerate() {
                m.push((100 + i * 8 + j, at[i], reach(at[i], (d + swing) % 6, n.ride.map(|x| x.0))))
            }
        }
        for (i, &(a, b)) in r.e.iter().enumerate() {
            if r.n[a].ride.is_some() { m.push((1000 + i, at[a], at[b])) }
        }
        for (i, v) in r.p.iter().enumerate() {
            for d in 0..6 {
                if go(v.1, d, 2) != r.n[v.0].p { m.push((2000 + i * 8 + d, v.1, reach(v.1, d, None))) }
            }
        }
        for (i, x) in m.iter().enumerate() {
            let light = if x.0 >= 2000 { 1.5 } else { 2.5 };
            for (j, q) in pts.iter().enumerate() {
                if q.0 != x.1 && q.0 != x.2 && off(q.0, x.1, x.2) < room(q.1) {
                    wrong.insert((x.0, 0, j), light);
                }
            }
            if x.0 >= 1000 && x.0 < 2000 {
                for &k in &riders {
                    if at[k] != x.1 && at[k] != x.2 && off(at[k], x.1, x.2) < 13. { wrong.insert((x.0, 1, k), 2.5); }
                }
            }
            if signed(x.1, x.2) { wrong.insert((x.0, 2, 0), 0.8); }
            for (j, y) in s.iter().enumerate() {
                if along(x.1, x.2, y.0, y.1) { wrong.insert((x.0, 3, j), light); } else if crosses(x.1, x.2, y.0, y.1) { cross += 1 }
            }
            for y in &m[..i] {
                if (x.0 < 2000 || y.0 < 2000 || x.0 / 8 != y.0 / 8) && along(x.1, x.2, y.1, y.2) {
                    wrong.insert((x.0, 4, y.0), if x.0 >= 2000 && y.0 >= 2000 { 0.8 } else { light });
                }
            }
        }
        riders.iter().for_each(|&i| g.g[(at[i].0 + at[i].1 * r.w) as usize] = -1);
    }
    f + wrong.values().sum::<f64>() + 0.1 * (cross * every) as f64 / r.combos() as f64
}

// ---- finding

// One wheel of a brief: its size, its runes, their arrows, and how many of them make a loop (0, 3, 4 or 6).
type Wheel = ((usize, usize), (usize, usize), (usize, usize), usize);
#[derive(Clone)]
struct Kind {
    size: P,
    wh: Vec<Wheel>,
    touch: usize, // places that wheels share: 0 for none, 1 where two touch, 2 where they cross. 3: one is inside the other
    np: usize,
    al: (usize, usize),
    eyes: (usize, usize),
    free: (usize, usize), // still runes
    top: u8,
    far: i32,           // turns
    once: f64,          // at most how often setting everything right once works
    luck: (f64, f64),   // presses, for the luckiest who know nothing
    chance: f64,        // at most how often 30 random moves win
    apart: bool,        // each piece changes only one altar, and no altar listens to two
    spoil: bool,        // some move changes what one arrow sees and what another shows
    swing: bool,        // the win relies on an arrow that rides, and that saw something else before
    gap: bool,          // and on one that looks through an empty place
    back: bool,         // every piece is right from the start, and a wheel has to go all the way round
    hand: bool,         // every piece has to be brought home once, but not by the shorter way round
    shatter: bool,      // an altar is open at the start, and has to be shut again
    bump: bool,         // wheels get in each other's way
    memory: bool,       // loops that can rest in two ways
}
fn kind(k: &str) -> Kind {
    let one = (38, 13);
    let wide = (76, 13);
    let base = Kind {
        size: one, wh: vec![], touch: 0, np: 0, al: (1, 1), eyes: (1, 3), free: (4, 16), top: 3, far: 3, once: 1., luck: (20., 30.),
        chance: 0.8, apart: false, spoil: false, swing: false, gap: false, back: false, hand: false, shatter: false, bump: false, memory: false,
    };
    let big = (76, 27);
    match k {
        // 1: turning a wheel brings a rune into the view of an arrow that never moves, and nothing else. Twice
        "alone" => Kind { wh: vec![((2, 3), (3, 5), (0, 0), 0); 2], al: (2, 2), eyes: (3, 4), free: (9, 15), far: 4, apart: true, luck: (19., 24.), ..base },
        // 2: a rune that rides brings its own arrow
        "swing" => Kind { wh: vec![((2, 3), (2, 3), (1, 1), 0); 2], al: (2, 2), eyes: (2, 3), free: (7, 15), far: 4, apart: true, swing: true, luck: (24., 30.), ..base },
        // 3: both at once, so that putting one right spoils another
        "both" => Kind { size: wide, wh: vec![((2, 3), (2, 4), (1, 3), 0); 2], al: (2, 2), eyes: (2, 4), free: (8, 20), far: 4, swing: true, spoil: true, luck: (29., 36.), ..base },
        // 4: an empty place lets an arrow through
        "gap" => Kind { size: wide, wh: vec![((3, 4), (3, 5), (0, 1), 0); 2], al: (1, 2), eyes: (2, 4), free: (8, 20), far: 4, gap: true, luck: (34., 42.), ..base },
        // 5: a pivot and a wheel that need each other
        "pair" => Kind { size: wide, wh: vec![((2, 4), (2, 4), (1, 2), 0)], np: 2, al: (1, 2), eyes: (1, 2), free: (8, 20), far: 4, spoil: true, luck: (43., 54.), ..base },
        // 6: the wheel carries a loop, which remembers
        "loop" => Kind { size: wide, wh: vec![((3, 3), (4, 5), (1, 3), 4)], np: 1, al: (1, 2), eyes: (1, 3), free: (8, 22), far: 4, once: 0., luck: (56., 72.), chance: 0.5, memory: true, ..base },
        // 7: everything is right but the runes, so a wheel has to go away and come back
        "back" => Kind { size: wide, wh: vec![((3, 3), (3, 6), (1, 3), 4)], np: 1, al: (1, 2), eyes: (1, 3), free: (8, 22), far: 5, once: 0., luck: (74., 95.), chance: 0.5, back: true, memory: true, ..base },
        // 8: clockwise and the other way round are not the same
        "hand" => Kind { size: wide, wh: vec![((3, 3), (4, 5), (1, 3), 4), ((2, 4), (2, 4), (0, 2), 0)], al: (1, 2), eyes: (1, 4), free: (8, 22), far: 5, once: 0., luck: (95., 125.), chance: 0.5, hand: true, memory: true, ..base },
        // 9: an altar that looks finished has to be broken
        "shatter" => Kind { size: big, wh: vec![((3, 3), (4, 5), (1, 3), 4), ((2, 4), (2, 4), (1, 2), 0)], al: (2, 3), eyes: (2, 5), free: (14, 28), far: 6, once: 0., luck: (125., 160.), chance: 0.4, shatter: true, memory: true, ..base },
        // 10: as big as the room
        "giant" => Kind { size: big, wh: vec![((9, 10), (3, 4), (1, 3), 0)], np: 2, al: (2, 3), eyes: (2, 4), free: (16, 30), far: 5, once: 0., luck: (165., 220.), chance: 0.3, memory: true, spoil: true, ..base },
        // 11: wheels that get in each other's way
        "cross" => Kind { size: big, wh: vec![((3, 5), (2, 4), (1, 2), 0); 2], touch: 2, np: 1, al: (2, 3), eyes: (2, 4), free: (14, 28), top: 4, far: 6, once: 0., luck: (230., 330.), chance: 0.18, bump: true, spoil: true, ..base },
        "kiss" => Kind { touch: 1, ..kind("cross") },
        // 12: two wheels and a loop
        "knot" => Kind { size: big, wh: vec![((3, 4), (3, 5), (1, 3), 4), ((2, 4), (2, 4), (1, 2), 0)], np: 1, al: (2, 3), eyes: (2, 4), free: (16, 30), top: 4, far: 6, once: 0., luck: (380., 520.), chance: 0.18, memory: true, spoil: true, ..base },
        // 13: one inside the other
        "nest" => Kind { size: big, touch: 3, wh: vec![((3, 4), (4, 5), (1, 3), 4), ((9, 10), (2, 4), (1, 3), 0)], np: 1, al: (2, 3), eyes: (1, 4), free: (16, 30), top: 4, far: 6, once: 0., luck: (600., 850.), chance: 0.15, spoil: true, memory: true, ..base },
        // 14: three of them
        "trio" => Kind { wh: vec![((3, 4), (4, 5), (1, 3), 4), ((2, 4), (2, 4), (1, 2), 0), ((2, 4), (2, 4), (1, 2), 0)], np: 0, ..kind("three") },
        "three" => Kind { size: big, wh: vec![((2, 4), (2, 5), (1, 3), 0); 3], np: 1, al: (2, 3), eyes: (2, 5), free: (16, 30), top: 5, far: 7, once: 0., luck: (1100., 1700.), chance: 0.1, memory: true, spoil: true, ..base },
        _ => panic!("no such kind"),
    }
}
struct Info {
    brd: Brd,
    far: i32,
    boards: usize,
    once: f64,
    endless: usize,
    luck: f64,
    order: f64,
    chance: f64,
}
// Without loops the order of the turns doesn't matter, unless wheels are in each other's way, so every setting can be tried at
// once, which is quicker. What is wrong with the room, or 0.
fn quick(r: &Rm, sim: &Sim) -> f64 {
    let (np, n) = (r.p.len(), r.n.len());
    let sets = 6usize.pow(np as u32) * r.combos();
    let (mut wins, mut knots, mut near) = (0, 0, 99);
    for mut c in 0..sets {
        let mut d: D = [0; PV + WH];
        for p in 0..np + r.wh.len() {
            d[p] = (c % 6) as u8;
            c /= 6
        }
        let (o, c) = looks(r, sim, &d);
        if !sim.legal[c] || (0..np).any(|p| sim.t[c][p][d[p] as usize] == -2) {
            continue;
        }
        let mut v = [0; N];
        if wave(&o, n, &mut v, &mut 0, &mut 0).is_none() || cyclic(&o, n) > 0 {
            knots += 1;
            continue;
        }
        let left = altars(r, &v).iter().map(|x| x.count_ones()).sum::<u32>();
        near = near.min(left);
        wins += (left == 0) as usize
    }
    if knots > 0 {
        100. + 20. * knots as f64 / sets as f64
    } else if wins == 0 {
        60. + 3. * near as f64
    } else if wins > 1 {
        40. + 2. * (wins as f64).ln()
    } else {
        0.
    }
}
// What the altars rely on, by what each rune looks at.
fn relies(r: &Rm, o: &[u64; N], altar: usize) -> u64 {
    let mut m = r.al[altar].1.iter().fold(0u64, |m, &i| m | 1 << i);
    for _ in 0..r.n.len() {
        m = (0..r.n.len()).filter(|&i| m >> i & 1 > 0).fold(m, |m, i| m | o[i])
    }
    m
}
// keen: how little it has to cost to be played, this many times.
fn judge(r: &Rm, k: &Kind, rng: &mut Rng, keen: f64, games: usize) -> (f64, Option<Info>) {
    let f = faults(r, if r.wh.len() > 2 && games < 100 { 7 } else { 1 });
    if f > 9. {
        return (200. + f, None);
    }
    let sim = simulate(r);
    let (np, n) = (r.p.len(), r.n.len());
    if !k.memory {
        let wrong = quick(r, &sim);
        if wrong > 0. {
            return (wrong + 2. * f, None);
        }
    }
    let Some(b) = first(r, &sim) else { return (150. + 2. * f, None) };
    let Some(dy) = explore(r, &sim, b, 12000, 6) else { return (55. + 2. * f, None) };
    let g = goals(&dy);
    if g.is_empty() {
        let best = dy.st.iter().map(|b| altars(r, &b.v).iter().map(|x| x.count_ones()).sum::<u32>()).min().unwrap();
        return (60. + 2. * f + 3. * best as f64, None);
    }
    if g.len() > 1 {
        return (40. + 2. * f + g.len() as f64, None);
    }
    let g = g[0];
    let win = (0..dy.st.len()).find(|&i| dy.win[i]).unwrap();
    // wheels meet where they should, and nowhere else
    let mut cost = 8. * (meet(r) != k.touch) as u8 as f64 + 2.5 * f + 0.06 * n as f64 + 4. * dy.top.saturating_sub(k.top) as f64;

    // the middle of a wheel as big as the room is where the screens meet
    cost += r.wh.iter().map(|w| if k.touch == 0 && w.1 > 8 { 0.05 * (apart(w.0, (38, 13)) - 50.).max(0.) } else { 0. }).sum::<f64>();
    if k.memory {
        cost += 0.7 * r.e[r.lock..].iter().filter(|e| r.n[e.0].ride.is_some()).count() as f64
    }
    // every rune is there for some altar
    let mut could = [0u64; N];
    for c in (0..sim.o.len()).filter(|&c| sim.legal[c]) {
        (0..n).for_each(|i| could[i] |= sim.o[c][i]);
        for (v, t) in r.p.iter().zip(&sim.t[c]) {
            t.iter().filter(|&&x| x >= 0).for_each(|x| could[v.0] |= 1 << x)
        }
    }
    let used = (0..r.al.len()).fold(0u64, |m, a| m | relies(r, &could, a));
    cost += 2. * (n as u32 - (used & ((1u64 << n) - 1)).count_ones()) as f64;
    // and so is every arrow: two that never see different things are one too many
    cost += 1.5 * r.n.iter().enumerate().filter(|(i, x)| x.ride.is_none() && !x.dirs.is_empty() && !x.dirs.iter().all(|&d| (0..r.wh.len()).any(|w| (0..6).any(|k| line(r.n[*i].p, go(r.wh[w].0, k, r.wh[w].1)).is_some_and(|l| l.0 == d))))).count() as f64;
    // an altar that only ever needs rings is open at once, or nearly
    cost += 2. * r.al.iter().filter(|a| a.1.iter().all(|&i| dy.st[win].v[i] == 0)).count() as f64;
    for (i, a) in r.al.iter().enumerate() {
        cost += r.al[..i].iter().any(|b| dy.st[win].v[b.1[0]] == dy.st[win].v[a.1[0]]) as u8 as f64
    }
    // a turn should do something to see, and not too much
    let all = dy.tr.iter().flatten().filter(|m| m.b >= 0);
    let (mut count, mut idle) = (0., 0.);
    for m in all {
        count += 1.;
        idle += (m.moved == 0) as u8 as f64
    }
    cost += 6. * (idle / f64::max(count, 1.) - 0.4).max(0.);
    // which altars each piece can change
    let mut hears = vec![0u32; r.al.len()];
    let mut spoils = vec![0u32; np + r.wh.len()];
    for (i, row) in dy.tr.iter().enumerate() {
        let now = altars(r, &dy.st[i].v);
        for m in row.iter().filter(|m| m.b >= 0) {
            let next = altars(r, &dy.st[m.b as usize].v);
            for a in 0..now.len() {
                if now[a] != next[a] {
                    hears[a] |= 1 << m.p;
                    spoils[m.p as usize] |= 1 << a
                }
            }
        }
    }
    if k.apart {
        // and each half is on a screen of its own, or nearly
        for a in 0..r.al.len() {
            let m = relies(r, &could, a);
            let mut x: Vec<i32> = (0..n).filter(|&i| m >> i & 1 > 0).map(|i| r.n[i].ride.map_or(r.n[i].p, |w| r.wh[w.0].0).0).collect();
            x.sort();
            cost += 0.3 * (x[x.len() - 1] - x[0] - 30).max(0) as f64
        }
    }
    cost += 1. * k.free.0.saturating_sub(r.n.iter().filter(|x| x.ride.is_none()).count()) as f64;
    cost += 5. * spoils.iter().filter(|&&s| s == 0).count() as f64;
    if k.apart {
        cost += 3. * hears.iter().map(|h| h.count_ones() as f64 - 1.).sum::<f64>().abs()
    }
    if k.spoil {
        cost += if r.al.len() > 1 { 2. * hears.iter().filter(|h| h.count_ones() < 2).count() as f64 } else { 0. };
        cost += 2. * (0..r.wh.len()).filter(|&w| !r.riders(w).iter().any(|&i| !r.n[i].dirs.is_empty() && dy.seen >> i & 1 > 0)).count() as f64
    }
    let (o, c) = looks(r, &sim, &g);
    let at_win = (0..r.al.len()).fold(0u64, |m, a| m | relies(r, &o, a));
    if k.apart {
        // in the end each wheel has brought something into view, and not only cleared the way
        cost += 3. * (0..r.wh.len()).filter(|&w| !r.riders(w).iter().any(|&i| at_win >> i & 1 > 0)).count() as f64
    }
    // runes that don't matter in the end cost more, and no screen is without one that does
    cost += 0.15 * (n as u32 - at_win.count_ones()) as f64;
    let screen = |p: P| p.0 / 38 + 2 * (p.1 * 14 / 192);
    for s in 0..if k.size.1 > 13 { 4 } else { k.size.0 / 38 } {
        let here = (0..n).any(|i| at_win >> i & 1 > 0 && screen(r.at(i, &turns(c))) == s);
        cost += 1.5 * !here as u8 as f64
    }
    if k.swing {
        // every wheel has a rune that matters in the end and that shows something else elsewhere
        cost += 3. * (0..r.wh.len()).filter(|&w| !r.riders(w).iter().any(|&i| {
            at_win >> i & 1 > 0 && !r.n[i].dirs.is_empty() && dy.st.iter().any(|b| b.v[i] != dy.st[win].v[i])
        })).count() as f64
    }
    if k.gap {
        let tn = turns(c);
        let through = |from: P, d: usize| {
            let mut q = from;
            let mut met = false;
            loop {
                q = go(q, d, 1);
                if !r.inside(q) { return false }
                if let Some(i) = (0..n).find(|&i| r.at(i, &tn) == q) { return met && r.n[i].ride.is_none() }
                met |= r.wh.iter().any(|w| (0..6).any(|k| go(w.0, k, w.1) == q))
            }
        };
        let eyes = (0..n).filter(|&i| r.n[i].ride.is_none() && at_win >> i & 1 > 0).any(|i| r.n[i].dirs.iter().any(|&d| through(r.n[i].p, d)));
        let heads = (0..np).any(|p| at_win >> r.p[p].0 & 1 > 0 && through(r.p[p].1, g[p] as usize));
        cost += 5. * !(eyes || heads && k.np > 1) as u8 as f64
    }
    if k.bump {
        cost += 5. * (dy.bumps == 0) as u8 as f64
    }
    if k.memory {
        cost += 6. * (dy.knots == 0) as u8 as f64;
        let twice = { let mut d: Vec<D> = dy.st.iter().map(|b| b.d).collect(); d.sort(); d.dedup(); dy.st.len() - d.len() };
        cost += 4. * (twice == 0) as u8 as f64;
        cost += 12. * (dy.endless as f64 / f64::max(count, 1.) - 0.25).max(0.)
    }
    let kept: Vec<Vec<i32>> = if k.shatter { (0..r.al.len()).map(|a| far(&dy, |i| altars(r, &dy.st[i].v)[a] == 0)).collect() } else { vec![] };

    // the best place to start
    let most = dy.dist.iter().cloned().max().unwrap();
    let mut best: (f64, usize, f64) = (1e9, 0, 0.);
    let (count, offset) = (dy.st.len(), rng.b(dy.st.len()));
    let mut looked = 0;
    for j in 0..count {
        let i = (j * 7919 + offset) % count;
        let b = &dy.st[i];
        if dy.win[i] || dy.dist[i] < k.far.min(most) || dy.dist[i] > k.far + 2 {
            continue;
        }
        let mut c = 2.5 * (k.far - dy.dist[i]).max(0) as f64;
        let same = (0..np + r.wh.len()).filter(|&p| b.d[p] == g[p]).count();
        c += if k.back { 3. * (np + r.wh.len() - same) as f64 } else { 1. * same as f64 };
        if k.shatter {
            let now = altars(r, &b.v);
            c += 5. * !(0..now.len()).any(|a| now[a] == 0 && kept[a][i] < 0) as u8 as f64
        }
        if k.back {
            let lap = |p: usize, step: u8| {
                let mut s = i;
                for _ in 0..6 {
                    let Some(m) = dy.tr[s].iter().find(|m| m.b >= 0 && m.p as usize == p && m.to == (dy.st[s].d[p] + step) % 6) else { return false };
                    s = m.b as usize
                }
                dy.win[s]
            };
            c += 4. * !(np..np + r.wh.len()).any(|p| lap(p, 1) || lap(p, 5)) as u8 as f64
        }
        if c >= best.0 {
            continue;
        }
        if k.hand {
            c += 5. * !eitherway(&dy, i, &g) as u8 as f64
        }
        let on = once(&dy, i, &g);
        c += if on > k.once { 3. + 4. * on } else { 0. };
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
    // playing is slow, so only what could win gets played
    let (mut lk, mut order) = (0., 0.);
    let ch = chance(r, &dy, best.1);
    cost += 12. * (ch - k.chance + 0.02).max(0.);
    if cost < keen {
        let l = luck(r, &dy, best.1, games, rng);
        lk = l[..7].iter().cloned().fold(1e9, f64::min);
        order = l[7];
        if lk < k.luck.0 {
            cost += 4. * (k.luck.0 / lk.max(1.)).ln()
        }
        if lk > k.luck.1 {
            cost += 4. * (lk / k.luck.1).ln()
        }
    } else {
        cost += 3.
    }
    let i = best.1;
    (cost, Some(Info { brd: dy.st[i], far: dy.dist[i], boards: count, once: best.2, endless: dy.endless, luck: lk, order, chance: ch }))
}
// How many places the wheels share with each other, or 3 if one is inside another.
fn meet(r: &Rm) -> usize {
    if r.wh.iter().any(|a| r.wh.iter().any(|b| apart(a.0, b.0) + b.1 as f64 * 16. < a.1 as f64 * 16. - 20.)) {
        return 3;
    }
    let on = |a: usize, b: usize| (0..6).filter(|&q| line(r.wh[b].0, go(r.wh[a].0, q, r.wh[a].1)).is_some_and(|l| l.1 == r.wh[b].1)).count();
    (1..r.wh.len()).map(|a| (0..a).map(|b| on(a, b)).sum::<usize>()).sum()
}
fn spot(r: &Rm, g: &mut Rng) -> P {
    let (x, y) = (2 + g.b(r.w as usize - 4) as i32, 1 + g.b(r.h as usize - 2) as i32);
    (x - (x + y) % 2, y)
}
fn stand(r: &mut Rm, p: P) -> usize {
    r.n.push(Nd { p, ride: None, dirs: vec![] });
    r.n.len() - 1
}
fn drop_node(r: &mut Rm, i: usize) {
    r.n.remove(i);
    r.lock = if r.e[..r.lock].iter().any(|e| e.0 == i || e.1 == i) { 0 } else { r.lock };
    r.e.retain(|e| e.0 != i && e.1 != i);
    let f = |x: &mut usize| *x -= (*x > i) as usize;
    r.e.iter_mut().for_each(|e| { f(&mut e.0); f(&mut e.1) });
    r.p.iter_mut().for_each(|v| f(&mut v.0));
    r.al.iter_mut().for_each(|a| a.1.iter_mut().for_each(f));
    r.shapes = r.shapes.iter().filter(|x| *x.0 != i).map(|(&j, &v)| (j - (j > i) as usize, v)).collect();
    if i < r.names.len() { r.names.remove(i); }
}
// Whether a rune stands there only to be looked at by grey arrows, or not even that.
fn spare(r: &Rm, i: usize) -> bool {
    r.n[i].ride.is_none() && !r.al.iter().any(|a| a.1.contains(&i)) && !r.p.iter().any(|v| v.0 == i)
}
// Gives a rune a number, by what it looks at. What it looked at before goes, unless something else needs it.
fn give(r: &mut Rm, mut i: usize, v: u8, g: &mut Rng) {
    let mut old: Vec<usize> = r.e.iter().filter(|e| e.0 == i).map(|e| e.1).collect();
    r.e.retain(|e| e.0 != i);
    while let Some(j) = old.pop() {
        if j != i && spare(r, j) && r.n[j].dirs.is_empty() && !r.e.iter().any(|e| e.1 == j) {
            old.extend(r.e.iter().filter(|e| e.0 == j).map(|e| e.1));
            old.sort();
            old.dedup();
            drop_node(r, j);
            old.iter_mut().for_each(|x| *x -= (*x > j) as usize);
            i -= (i > j) as usize
        }
    }
    let (d, k, p) = (g.b(6), 2 + g.b(3) as i32, r.n[i].p);
    let side = [1, 5][g.b(2)];
    if v == 0 {
        return;
    }
    let a = stand(r, go(p, d, k));
    r.e.push((i, a));
    if v > 1 {
        let b = stand(r, go(p, (d + side) % 6, k));
        r.e.extend([(i, b), (b, a)]);
    }
    if v > 2 {
        // the third looks at the ring and the dot, where they can share one
        let c = stand(r, go(p, (d + 2 * side) % 6, k));
        let z = stand(r, go(go(p, (d + 2 * side) % 6, k), (d + [1, 2, 3][g.b(3)] * side) % 6, 2 + g.b(2) as i32));
        let b = c - 1;
        r.e.extend([(i, c), (c, b), (c, z)])
    }
}
// Everything that has to move with a rune for its grey and gold arrows to stay in line.
fn group(r: &Rm, i: usize) -> Vec<usize> {
    let (mut all, mut at) = (vec![i], 0);
    while at < all.len() {
        let j = all[at];
        let near = r.e.iter().filter_map(|e| if e.0 == j { Some(e.1) } else if e.1 == j { Some(e.0) } else { None });
        let fed = r.al.iter().filter(|a| a.1.contains(&j)).flat_map(|a| a.1.clone());
        for x in near.chain(fed).collect::<Vec<_>>() {
            if !all.contains(&x) { all.push(x) }
        }
        at += 1
    }
    all
}
fn shift(r: &mut Rm, i: usize, by: P) {
    let all = group(r, i);
    let f = |p: &mut P| { p.0 += by.0; p.1 += by.1 };
    for a in &mut r.al { if all.contains(&a.1[0]) { f(&mut a.0) } }
    for v in &mut r.p { if all.contains(&v.0) { f(&mut v.1) } }
    for &j in &all { f(&mut r.n[j].p) }
}
fn still(r: &Rm, g: &mut Rng) -> usize {
    loop {
        let i = g.b(r.n.len());
        if r.n[i].ride.is_none() { return i }
    }
}
fn link(r: &mut Rm, a: usize, b: usize) {
    if a != b && !r.e.iter().any(|e| *e == (a, b) || *e == (b, a)) { r.e.push((a, b)) }
}
fn create(k: &Kind, g: &mut Rng) -> Rm {
    loop {
        let mut r = Rm { w: k.size.0, h: k.size.1, names: vec![], n: vec![], e: vec![], p: vec![], wh: vec![], al: vec![], d: vec![], shapes: HashMap::new(), lock: 0 };
        for (i, w) in k.wh.iter().enumerate() {
            let size = g.of(w.0) as i32;
            r.wh.push((if size > 7 { [(37, 13), (39, 13), (38, 12), (38, 14)][g.b(4)] } else { spot(&r, g) }, size));
            let mut places = vec![0, 1, 2, 3, 4, 5];
            let turn = g.b(6);
            if w.3 > 0 {
                places = match w.3 { 4 => vec![0, 1, 3, 4, 2, 5], 3 => vec![0, 2, 4, 1, 3, 5], _ => places }
            } else {
                for a in 0..5 { let b = a + g.b(6 - a); places.swap(a, b) }
            }
            let from = r.n.len();
            for &p in places.iter().take(g.of(w.1).max(w.3)) {
                r.n.push(Nd { p: (0, 0), ride: Some((i, (p + turn) % 6)), dirs: vec![] })
            }
            for a in 0..w.3 { r.e.push((from + a, from + (a + 1) % w.3)) }
            r.lock = r.e.len();
            for _ in 0..g.of(w.2) {
                let a = from + g.b(r.n.len() - from);
                let d = (r.n[a].ride.unwrap().1 + [0, 0, 1, 5][g.b(4)]) % 6;
                if !r.n[a].dirs.contains(&d) { r.n[a].dirs.push(d) }
            }
        }
        if k.touch > 0 && meet(&r) != k.touch { continue }
        for _ in 0..g.of(k.al) {
            let (p, d) = (spot(&r, g), g.b(6));
            let e = (d + [3, 3, 2][g.b(3)]) % 6;
            let (a, b) = (stand(&mut r, go(p, d, 3)), stand(&mut r, go(p, e, 3)));
            r.al.push((p, vec![a, b]))
        }
        for _ in 0..k.np {
            let i = still(&r, g);
            let p = go(r.n[i].p, g.b(6), 2);
            r.p.push((i, p))
        }
        let eyes = g.of(k.eyes);
        for _ in 0..eyes { let i = still(&r, g); let d = g.b(6); if !r.n[i].dirs.contains(&d) { r.n[i].dirs.push(d) } }
        r.d = vec![0; k.np + k.wh.len()];
        fix(&mut r);
        if faults(&r, 7) < 60. { return r }
    }
}
// A pivot can't start by pointing at its own rune.
fn fix(r: &mut Rm) {
    for i in 0..r.p.len() {
        if go(r.p[i].1, r.d[i] as usize, 2) == r.n[r.p[i].0].p { r.d[i] = (r.d[i] + 1) % 6 }
    }
}
// Gives the rune beside each altar the number that only one setting asks for.
fn tune(r: &mut Rm, k: &Kind, g: &mut Rng) {
    if faults(r, 7) > 14. {
        return;
    }
    let sim = simulate(r);
    let Some(b) = first(r, &sim) else { return };
    let Some(dy) = boards(r, &sim, b) else { return };
    let mut by: HashMap<Vec<u8>, Option<D>> = HashMap::new();
    for b in &dy {
        by.entry(altars(r, &b.v)).and_modify(|x| if *x != Some(b.d) { *x = None }).or_insert(Some(b.d));
    }
    let good: Vec<Vec<u8>> = by.into_iter().filter(|x| x.1.is_some() && x.0.iter().all(|&v| v < 4)).map(|x| x.0).collect();
    if good.is_empty() { return }
    let mut good = good;
    good.sort();
    let pick = good[g.b(good.len())].clone();
    for a in 0..r.al.len() {
        if pick[a] == 0 { continue }
        // one that never changes
        let fixed: Vec<usize> = r.al[a].1.iter().cloned().filter(|&i| dy.iter().all(|b| b.v[i] == dy[0].v[i])).collect();
        if fixed.is_empty() { return }
        let i = fixed[g.b(fixed.len())];
        let v = dy[0].v[i] ^ pick[a];
        if v < 4 && v <= k.top {
            give(r, i, v, g);
            // the numbers of the rest have changed now, but not their places among the altars: those are found again next time
            if a + 1 < r.al.len() { return }
        }
    }
}
// Every board, going on from those that win as well.
fn boards(r: &Rm, sim: &Sim, b: Brd) -> Option<Vec<Brd>> {
    let (np, n) = (r.p.len(), r.n.len());
    let mut met = std::collections::HashSet::from([b]);
    let mut all = vec![b];
    let mut i = 0;
    while i < all.len() {
        let c = looks(r, sim, &all[i].d).1;
        for p in 0..np + r.wh.len() {
            let mut d = all[i].d;
            loop {
                d[p] = (d[p] + 1) % 6;
                if p >= np || sim.t[c][p][d[p] as usize] != -2 { break }
            }
            if p >= np && !sim.legal[combo(&d[np..np + r.wh.len()])] { continue }
            let mut v = all[i].v;
            if wave(&looks(r, sim, &d).0, n, &mut v, &mut 0, &mut 0).is_some() && met.insert(Brd { d, v }) {
                all.push(Brd { d, v });
                if all.len() > 6000 { return None }
            }
        }
        i += 1
    }
    Some(all)
}
fn mutate(r0: &Rm, k: &Kind, g: &mut Rng) -> Rm {
    let mut r = r0.clone();
    for _ in 0..[1, 1, 1, 2, 3][g.b(5)] {
        let count = (0..r.n.len()).filter(|&i| r.n[i].ride.is_none()).count();
        let w = g.b(r.wh.len());
        match g.b(30) {
            0..=4 => {
                let i = still(&r, g);
                shift(&mut r, i, go((0, 0), g.b(6), 1 + g.b(2) as i32))
            }
            5..=7 => {
                // something in line with a place on a wheel
                let i = still(&r, g);
                let at = go(r.wh[w].0, g.b(6), r.wh[w].1);
                let own: Vec<usize> = (0..r.p.len()).filter(|&p| r.p[p].0 == i).collect();
                let (from, d) = if !own.is_empty() && g.b(2) > 0 { (r.p[own[g.b(own.len())]].1, g.b(6)) } else if !r.n[i].dirs.is_empty() { (r.n[i].p, r.n[i].dirs[g.b(r.n[i].dirs.len())]) } else { continue };
                let to = go(at, (d + 3) % 6, 2 + g.b(8) as i32);
                shift(&mut r, i, (to.0 - from.0, to.1 - from.1))
            }
            8 | 9 => {
                // a rune that hangs by one arrow goes somewhere else around it
                let i = still(&r, g);
                let near: Vec<usize> = r.e.iter().filter_map(|e| if e.0 == i { Some(e.1) } else if e.1 == i { Some(e.0) } else { None }).collect();
                if near.len() == 1 && spare(&r, i) { r.n[i].p = go(r.n[near[0]].p, g.b(6), 2 + g.b(4) as i32) }
            }
            10 => {
                let (a, d) = (g.b(r.al.len()), g.b(6));
                let j = r.al[a].1[g.b(r.al[a].1.len())];
                let c = r.al[a].0;
                if r.al.iter().filter(|b| b.1.contains(&j)).count() > 1 { continue }
                let (fed, to) = (r.al[a].1.clone(), go(c, d, 3 + (g.b(4) == 0) as i32));
                // only what hangs on this rune comes along
                r.al[a].1 = vec![j];
                let from = r.n[j].p;
                shift(&mut r, j, (to.0 - from.0, to.1 - from.1));
                r.al[a] = (c, fed)
            }
            11 | 12 if count < k.free.1 => {
                // where an arrow that moves could find it
                let tn = [g.b(6), g.b(6), g.b(6)];
                let own: Vec<(usize, usize)> = (0..r.n.len()).filter(|&i| r.n[i].ride.is_some()).flat_map(|i| r.n[i].dirs.iter().map(move |&d| (i, d)).collect::<Vec<_>>()).collect();
                let (from, d) = if !r.p.is_empty() && (own.is_empty() || g.b(3) == 0) { (r.p[g.b(r.p.len())].1, g.b(6)) } else if !own.is_empty() {
                    let (i, d) = own[g.b(own.len())];
                    (r.at(i, &tn), (d + tn[r.n[i].ride.unwrap().0]) % 6)
                } else { let i = still(&r, g); if r.n[i].dirs.is_empty() { continue } (r.n[i].p, r.n[i].dirs[0]) };
                let i = stand(&mut r, go(from, d, 2 + g.b(if k.size.1 > 13 { 14 } else { 9 }) as i32));
                let v = g.b(3) as u8;
                give(&mut r, i, v, g)
            }
            13 if count < k.free.1 => {
                let i = still(&r, g);
                let to = go(r.n[i].p, g.b(6), 2 + g.b(3) as i32);
                let j = stand(&mut r, to);
                if g.b(2) > 0 { link(&mut r, i, j) } else { link(&mut r, j, i) }
            }
            14 | 15 if count > k.free.0 => {
                let i = still(&r, g);
                if spare(&r, i) { drop_node(&mut r, i) }
            }
            16 => {
                // an arrow between two that are in line
                let i = still(&r, g);
                let j = (0..r.n.len()).filter(|&j| j != i && r.n[j].ride.is_none() && line(r.n[i].p, r.n[j].p).is_some()).collect::<Vec<_>>();
                if !j.is_empty() { let j = j[g.b(j.len())]; link(&mut r, i, j) }
            }
            17 if r.e.len() > r.lock => {
                let i = r.lock + g.b(r.e.len() - r.lock);
                let e = r.e.remove(i);
                if g.b(2) > 0 { r.e.push((e.1, e.0)) }
            }
            18 => {
                let i = still(&r, g);
                let v = g.b(k.top.min(3) as usize + 1) as u8;
                give(&mut r, i, v, g)
            }
            19 | 20 => tune(&mut r, k, g),
            21 => {
                // eyes
                let i = still(&r, g);
                let all: usize = r.n.iter().filter(|n| n.ride.is_none()).map(|n| n.dirs.len()).sum();
                let d = g.b(6);
                if !r.n[i].dirs.is_empty() && (all > k.eyes.0 || g.b(2) > 0) {
                    let j = g.b(r.n[i].dirs.len());
                    r.n[i].dirs.remove(j);
                    if g.b(2) > 0 && !r.n[i].dirs.contains(&d) { r.n[i].dirs.push(d) }
                } else if all < k.eyes.1 && !r.n[i].dirs.contains(&d) {
                    r.n[i].dirs.push(d)
                }
            }
            22 | 23 if !r.p.is_empty() => {
                let p = g.b(r.p.len());
                if g.b(3) == 0 { r.p[p].0 = still(&r, g) }
                r.p[p].1 = go(r.n[r.p[p].0].p, g.b(6), 2)
            }
            24 => {
                // a wheel moves, or grows
                if g.b(3) == 0 { r.wh[w].1 = g.of(k.wh[w].0) as i32 } else if r.wh[w].1 < 8 || g.b(4) == 0 { r.wh[w].0 = go(r.wh[w].0, g.b(6), 1) }
                if k.touch > 0 && meet(&r) != k.touch { return r0.clone() }
            }
            25..=27 => {
                // who rides, where, and with what
                let all = r.riders(w);
                let i = all[g.b(all.len())];
                let locked = r.e[..r.lock].iter().any(|e| e.0 == i || e.1 == i);
                let place = g.b(6);
                let taken = all.iter().any(|&j| r.n[j].ride.unwrap().1 == place);
                let arrows: usize = all.iter().map(|&j| r.n[j].dirs.len()).sum();
                match g.b(6) {
                    0 if !locked && !taken => r.n[i].ride = Some((w, place)),
                    1 if !taken && all.len() < k.wh[w].1 .1 => r.n.push(Nd { p: (0, 0), ride: Some((w, place)), dirs: vec![] }),
                    2 if !locked && all.len() > k.wh[w].1 .0 => drop_node(&mut r, i),
                    3 if arrows < k.wh[w].2 .1 && !r.n[i].dirs.contains(&place) => r.n[i].dirs.push(place),
                    4 if !r.n[i].dirs.is_empty() => {
                        let j = g.b(r.n[i].dirs.len());
                        if arrows > k.wh[w].2 .0 && g.b(2) > 0 { r.n[i].dirs.remove(j); } else if !r.n[i].dirs.contains(&place) { r.n[i].dirs[j] = place }
                    }
                    5 => {
                        let j = all[g.b(all.len())];
                        if let Some(x) = (r.lock..r.e.len()).find(|&x| r.e[x] == (i, j) || r.e[x] == (j, i)) { r.e.remove(x); } else { link(&mut r, i, j) }
                    }
                    _ => {}
                }
            }
            28 if k.al.1 > k.al.0 => {
                if r.al.len() < k.al.1 && g.b(2) > 0 {
                    let (p, d) = (spot(&r, g), g.b(6));
                    let (a, b) = (stand(&mut r, go(p, d, 3)), stand(&mut r, go(p, (d + 3) % 6, 3)));
                    r.al.push((p, vec![a, b]))
                } else if r.al.len() > k.al.0 {
                    r.al.remove(g.b(r.al.len()));
                }
            }
            _ => {
                let i = g.b(r.d.len());
                r.d[i] = g.b(6) as u8
            }
        }
        if r.n.len() > N - 8 { return r0.clone() }
    }
    fix(&mut r);
    r
}
fn name(r: &Rm, i: usize) -> String {
    // after Z comes A2
    r.names.get(i).cloned().unwrap_or_else(|| format!("{}{}", (b'A' + (i % 26) as u8) as char, ["", "2", "3"][i / 26]))
}
// The room as it stands on a board. Riders come first, by wheel.
fn lua(r: &Rm, b: &Brd, note: &str) -> String {
    let np = r.p.len();
    let tn: Vec<usize> = (0..WH).map(|w| b.d.get(np + w).map_or(0, |&x| x as usize)).collect();
    let mut order: Vec<usize> = (0..r.n.len()).collect();
    order.sort_by_key(|&i| r.n[i].ride.map_or((9, i), |x| (x.0, x.1)));
    let id = |i: usize| name(r, order.iter().position(|&j| j == i).unwrap());
    let mut o = format!("-- {note}\nreturn {{\n    name = \"Try\",\n    six = true, w = {}, h = {},\n    altars = {{\n", r.w, r.h);
    for a in &r.al {
        let n: Vec<String> = a.1.iter().map(|&i| format!("\"{}\"", id(i))).collect();
        writeln!(o, "        {{ pos = {{ {}, {} }}, inputs = {{ {} }} }},", a.0 .0, a.0 .1, n.join(", ")).unwrap()
    }
    o += "    },\n    nodes = {\n";
    for &i in &order {
        let p = r.at(i, &tn);
        writeln!(o, "        {} = {{ {}, {} }},{}", id(i), p.0, p.1, if r.n[i].ride.is_some() { " -- rides" } else { "" }).unwrap()
    }
    let c = cyclic(&looks(r, &simulate(r), &b.d).0, r.n.len());
    let s: Vec<String> = order.iter().filter(|&&i| c >> i & 1 > 0).map(|&i| format!("{} = {}", id(i), b.v[i])).collect();
    writeln!(o, "    }},\n    shapes = {{{}}},", if s.is_empty() { String::new() } else { format!(" {} ", s.join(", ")) }).unwrap();
    o += "    bridges = {\n";
    r.e.iter().for_each(|e| writeln!(o, "        {{ \"{}\", \"{}\" }},", id(e.0), id(e.1)).unwrap());
    o += "    },\n    -- dir: 5 up and right, 9 right, 6 down and right, 7 down and left, 10 left, 8 up and left\n    eyes = {\n";
    for &i in order.iter().filter(|&&i| r.n[i].ride.is_none()) {
        r.n[i].dirs.iter().for_each(|&d| writeln!(o, "        {{ from = \"{}\", dir = {} }},", id(i), DIR[d]).unwrap())
    }
    o += "    },\n    pivots = {\n";
    for (i, v) in r.p.iter().enumerate() {
        writeln!(o, "        {{ from = \"{}\", pos = {{ {}, {} }}, dir = {}, reach = \"six\" }},", id(v.0), v.1 .0, v.1 .1, DIR[b.d[i] as usize]).unwrap()
    }
    o += "    },\n    wheels = {\n";
    for (w, x) in r.wh.iter().enumerate() {
        writeln!(o, "        {{ pos = {{ {}, {} }}, r = {}, runes = {{", x.0 .0, x.0 .1, x.1).unwrap();
        for &i in order.iter().filter(|&&i| r.n[i].ride.is_some_and(|y| y.0 == w)) {
            let d: Vec<String> = r.n[i].dirs.iter().map(|&d| DIR[(d + tn[w]) % 6].to_string()).collect();
            let d = if d.is_empty() { String::new() } else { format!(", dirs = {{ {} }}", d.join(", ")) };
            writeln!(o, "            {{ node = \"{}\", place = {}{d} }},", id(i), (r.n[i].ride.unwrap().1 + tn[w]) % 6 + 1).unwrap()
        }
        o += "        } },\n"
    }
    o + "    },\n}\n"
}
// Takes out whatever no altar would miss on any board. b: where the room starts.
fn trim(r: &Rm, b: &Brd) -> (Rm, Brd) {
    let mut r = r.clone();
    r.d = b.d[..r.p.len() + r.wh.len()].to_vec();
    let c = cyclic(&looks(&r, &simulate(&r), &b.d).0, r.n.len());
    r.shapes = (0..r.n.len()).filter(|&i| c >> i & 1 > 0).map(|i| (i, b.v[i])).collect();
    let all = |r: &Rm| {
        let sim = simulate(r);
        let b = first(r, &sim)?;
        let dy = explore(r, &sim, b, 20000, usize::MAX)?;
        let mut l: Vec<(D, Vec<u8>, i32)> = dy.st.iter().zip(&dy.dist).map(|(b, &far)| (b.d, altars(r, &b.v), far)).collect();
        l.sort();
        Some((l, dy.endless, b))
    };
    let Some(want) = all(&r) else { return (r, *b) };
    let (mut b, mut i) = (want.2, 0);
    loop {
        // runes, then grey arrows, then those of the runes themselves
        let (n, e) = (r.n.len(), r.e.len());
        let mut q = r.clone();
        if i < n {
            let alone = r.n[i].ride.is_some_and(|x| r.riders(x.0).len() < 2);
            if alone || r.n[i].ride.is_none() && !spare(&r, i) { i += 1; continue }
            drop_node(&mut q, i)
        } else if i < n + e {
            q.e.remove(i - n);
        } else {
            let arrows: Vec<(usize, usize)> = (0..n).flat_map(|a| (0..r.n[a].dirs.len()).map(move |j| (a, j))).collect();
            let Some(&(a, j)) = arrows.get(i - n - e) else { return (r, b) };
            q.n[a].dirs.remove(j);
        }
        match all(&q) {
            Some(x) if x.0 == want.0 && x.1 == want.1 && faults(&q, 1) <= faults(&r, 1) => (r, b) = (q, x.2),
            _ => i += 1,
        }
    }
}
// Hard rooms are rare, so for big ones the threads share their best, and mostly start again from one of those.
fn search(k: &Kind, seed: u64, secs: f64, shared: &Mutex<Vec<(f64, Rm)>>) -> (f64, Option<(Rm, Info)>) {
    let mut g = Rng(seed * 0x9E3779B97F4A7C15 + 12345);
    let t0 = Instant::now();
    let mut best = (1e9, None);
    while t0.elapsed().as_secs_f64() < secs {
        let old = {
            let all = shared.lock().unwrap();
            if k.size.1 > 13 && all.len() > 7 && g.b(10) < 6 { Some(all[g.b(all.len())].1.clone()) } else { None }
        };
        let mut t = if old.is_some() { 1.5 } else { 4. };
        let mut r = old.unwrap_or_else(|| create(k, &mut g));
        let (mut c, _) = judge(&r, k, &mut g, 0., 0);
        let (mut here, mut since) = ((1e9, r.clone()), 0);
        // until nothing better has turned up for a while
        while since < 9000 && t0.elapsed().as_secs_f64() < secs {
            let q = mutate(&r, k, &mut g);
            let (d, i) = judge(&q, k, &mut g, 11., 24);
            since += 1;
            if d <= c || g.f() < ((c - d) / t).exp() {
                r = q;
                c = d;
                if c < here.0 - 0.05 {
                    here = (c, r.clone());
                    since = 0
                }
                if i.is_some() && d < best.0 {
                    // a few games flatter it
                    if let (d, Some(i)) = judge(&r, k, &mut g, 1e9, 300) {
                        if d < best.0 { best = (d, Some((r.clone(), i))) }
                    }
                }
            }
            t = f64::max(0.15, t * 0.9997)
        }
        let mut all = shared.lock().unwrap();
        all.push(here);
        all.sort_by(|a, b| a.0.total_cmp(&b.0));
        all.truncate(12)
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
            deep -= (c == '}') as i32;
            if deep > 0 {
                cur.push(c)
            }
            deep += (c == '{') as i32;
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
    let way = |x: i32| DIR.iter().position(|&d| d == x).unwrap();
    let mut n = vec![];
    let mut names: Vec<String> = vec![];
    for x in part("nodes").split('}') {
        if let Some((name, p)) = x.split_once('=') {
            let p = nums(p);
            names.push(name.trim().trim_start_matches(',').trim().to_string());
            n.push(Nd { p: (p[0], p[1]), ride: None, dirs: vec![] })
        }
    }
    let id = |n: &str| names.iter().position(|x| x == n).unwrap_or_else(|| panic!("{path}: no rune {n}"));
    for s in entries(&part("eyes")) {
        n[id(&words(&s)[0])].dirs.push(way(after(&s, "dir").unwrap()[0]))
    }
    let (mut d, mut wh) = (vec![], vec![]);
    let p = entries(&part("pivots")).iter().map(|s| {
        assert!(s.contains("\"six\""), "{path}: only pivots that reach six ways");
        d.push(way(after(s, "dir").unwrap()[0]) as u8);
        let q = after(s, "pos").unwrap();
        (id(&words(s)[0]), (q[0], q[1]))
    }).collect();
    for s in entries(&part("wheels")) {
        let (q, size) = (after(&s, "pos").unwrap(), after(&s, "r").unwrap()[0]);
        for x in entries(&s[s.find("runes").unwrap()..]).iter().flat_map(|x| entries(x)) {
            let i = id(&words(&x)[0]);
            n[i].ride = Some((wh.len(), after(&x, "place").unwrap()[0] as usize - 1));
            n[i].dirs = after(&x, "dirs").unwrap_or_default().iter().map(|&x| way(x)).collect()
        }
        wh.push(((q[0], q[1]), size));
        d.push(0)
    }
    let shapes = part("shapes").split(',').filter_map(|x| x.split_once('=')).map(|(n, v)| (id(n.trim()), v.trim().parse().unwrap())).collect();
    Rm {
        w: after(&text, "w").unwrap()[0], h: after(&text, "h").unwrap()[0],
        e: entries(&part("bridges")).iter().map(|s| { let w = words(s); (id(&w[0]), id(&w[1])) }).collect(),
        al: entries(&part("altars")).iter().map(|s| {
            let q = after(s, "pos").unwrap();
            ((q[0], q[1]), words(s).iter().map(|n| id(n)).collect())
        }).collect(),
        n, p, wh, d, shapes, lock: 0, names,
    }
}
fn load(path: &str) -> (Rm, Dy) {
    let r = read(path);
    let sim = simulate(&r);
    let b = first(&r, &sim).expect("the start can't stand");
    let dy = explore(&r, &sim, b, 200000, usize::MAX).unwrap();
    (r, dy)
}
fn rank(path: &str) -> (f64, String) {
    let (r, dy) = load(path);
    let g = goals(&dy);
    let short = path.rsplit(['/', '\\']).next().unwrap();
    if g.is_empty() {
        return (1e9, format!("{short}: can't be solved"));
    }
    let l = luck(&r, &dy, 0, 600, &mut Rng(7));
    let lk = l[..7].iter().cloned().fold(1e9, f64::min);
    let all: Vec<String> = (0..7).map(|i| format!("{} {:.0}", PLAYERS[i], l[i])).collect();
    (lk, format!("{short:<24} pivots {} wheels {} altars {} runes {:>2} top {} boards {:>5} turns {} solutions {} endless {} set once {:>3.0}% chance {:>3.0}% order {:>4.0} luck {:>4.0} faults {:.1} | {}",
        r.p.len(), r.wh.len(), r.al.len(), r.n.len(), dy.top, dy.st.len(), dy.dist[0], g.len(), dy.endless, 100. * once(&dy, 0, &g[0]), 100. * chance(&r, &dy, 0), l[7], lk, faults(&r, 1), all.join(" ")))
}
fn solve(path: &str) -> String {
    let (r, dy) = load(path);
    let (mut at, mut out) = (0, String::new());
    while !dy.win[at] {
        let m = dy.tr[at].iter().find(|m| m.b >= 0 && dy.dist[m.b as usize] == dy.dist[at] - 1).expect("can't be solved");
        let p = m.p as usize;
        if p < r.p.len() {
            write!(out, " {}={}", p + 1, DIR[m.to as usize]).unwrap()
        } else {
            write!(out, " {}{}", p + 1, if round(dy.st[at].d[p], m.to) == 1 { "+" } else { "-" }).unwrap()
        }
        at = m.b as usize
    }
    out
}
fn main() {
    let a: Vec<String> = std::env::args().collect();
    match a.get(1).map_or("", |x| x.as_str()) {
        "solve" => a[2..].iter().for_each(|p| println!("{p}{}", solve(p))),
        "trim" => for p in &a[3..] {
            let r = read(p);
            let b = first(&r, &simulate(&r)).expect("the start can't stand");
            let (q, b) = trim(&r, &b);
            println!("{p}: {} runes of {}", q.n.len(), r.n.len());
            std::fs::create_dir_all(&a[2]).unwrap();
            std::fs::write(format!("{}/{}", a[2], p.rsplit(['/', '\\']).next().unwrap()), lua(&q, &b, "trimmed")).unwrap()
        },
        "boards" => for p in &a[2..] {
            let (r, dy) = load(p);
            let mut all: Vec<String> = dy.st.iter().map(|b| {
                let np = r.p.len();
                let d: Vec<String> = (0..np + r.wh.len()).map(|i| if i < np { DIR[b.d[i] as usize] } else { b.d[i] as i32 + 1 }.to_string()).collect();
                let mut v: Vec<String> = (0..r.n.len()).map(|i| format!("{}{}", r.names[i], b.v[i])).collect();
                v.sort();
                format!("{}:{}", d.join(","), v.join(" "))
            }).collect();
            all.sort();
            println!("{p} turns {} endless {}\n{}", dy.dist[0], dy.endless, all.join("\n"))
        },
        "rank" => {
            let jobs: Vec<_> = a[2..].iter().cloned().map(|p| std::thread::spawn(move || rank(&p))).collect();
            let mut out: Vec<_> = jobs.into_iter().map(|j| j.join().unwrap()).collect();
            out.sort_by(|a, b| a.0.partial_cmp(&b.0).unwrap());
            out.iter().for_each(|x| println!("{}", x.1))
        }
        "find" if a.len() > 4 => {
            let (k, secs, seed) = (kind(&a[2]), a[3].parse().unwrap(), a[4].parse::<u64>().unwrap());
            let num = |i: usize, d: usize| a.get(i).map_or(d, |x| x.parse().unwrap());
            let shared = Arc::new(Mutex::new(vec![]));
            let jobs: Vec<_> = (0..num(5, 8) as u64).map(|i| {
                let (k, shared) = (k.clone(), shared.clone());
                std::thread::spawn(move || search(&k, seed * 1000 + i + 1, secs, &shared))
            }).collect();
            let mut out: Vec<_> = jobs.into_iter().map(|j| j.join().unwrap()).collect();
            out.sort_by(|a, b| a.0.partial_cmp(&b.0).unwrap());
            let folder = a.get(7).map_or("out", |x| x.as_str());
            std::fs::create_dir_all(folder).unwrap();
            for (i, (c, x)) in out.iter().take(num(6, 3)).enumerate() {
                if let Some((r, f)) = x {
                    let (r, b) = trim(r, &f.brd);
                    let note = format!("{} cost {c:.1} faults {:.1} turns {} boards {} set once {:.0}% endless {} luck {:.0} order {:.0} chance {:.0}%",
                        a[2], faults(&r, 1), f.far, f.boards, f.once * 100., f.endless, f.luck, f.order, f.chance * 100.);
                    println!("{}_{seed}_{} {note}", a[2], i + 1);
                    std::fs::write(format!("{folder}/{}_{seed}_{}.lua", a[2], i + 1), lua(&r, &b, &note)).unwrap()
                }
            }
        }
        _ => {
            eprintln!("see the top of tools/wheels/find.rs");
            std::process::exit(1)
        }
    }
}
