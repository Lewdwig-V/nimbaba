// Finds rooms bigger than the screen, for World 4: ordinary pivots, no loops, no sliders and no square.
//   rustc -O -C target-cpu=native tools/big/find.rs -o target/big
//   target/big KIND SECONDS SEED [THREADS] [KEEP] [FOLDER]   writes the best to FOLDER/KIND_1.lua and so on
// Then play one with:  lovec . FOLDER/KIND_1.lua
// KIND is a brief in `brief`, which is the place to add one. The player starts on the screen with the first pivot, and
// each brief is about what can't be seen from there:
//   edge    an arrow has to be aimed at a rune on the other screen
//   remote  a rune here looks at one over there, which has a pivot of its own
//   third   what feeds the altar here cancels, but something over there feeds it too
//   back    what is turned here changes a rune there, which changes one here
//   both    an altar on each screen, and a rune that both rely on
//   tall    edge and remote in one, and the other screen is below
use std::collections::{HashMap, HashSet};
use std::fmt::Write;
use std::time::Instant;
type P = (i32, i32);
const ST: [P; 4] = [(0, -1), (1, 0), (0, 1), (-1, 0)];
const SW: i32 = 19; // a screen, in tiles
const SH: i32 = 12;

struct Rng(u64);
impl Rng {
    fn n(&mut self, n: usize) -> usize {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        ((self.0.wrapping_mul(0x2545F4914F6CDD1D) >> 16) % n.max(1) as u64) as usize
    }
    fn f(&mut self) -> f64 {
        self.n(1000000) as f64 / 1e6
    }
    fn range(&mut self, a: i32, b: i32) -> i32 {
        a + self.n((b - a + 1) as usize) as i32
    }
}
#[derive(Clone, Copy)]
struct Brief {
    w: i32,
    h: i32,
    pivots: usize,
    altars: usize,
    inputs: usize,
    runes: (usize, usize),
}
fn brief(kind: &str) -> Brief {
    let (w, h, pivots, altars, inputs, runes) = match kind {
        "edge" => (38, 12, 2, 1, 2, (6, 9)),
        "remote" => (38, 12, 3, 1, 2, (7, 11)),
        "third" => (38, 12, 3, 1, 3, (8, 12)),
        "back" => (38, 12, 4, 1, 2, (8, 13)),
        "both" => (38, 12, 4, 2, 2, (9, 14)),
        "tall" => (19, 24, 3, 1, 2, (7, 11)),
        _ => panic!("no such kind"),
    };
    Brief { w, h, pivots, altars, inputs, runes }
}
#[derive(Clone)]
struct Pivot {
    owner: usize,
    back: usize, // the way home
    len: i32,
}
#[derive(Clone)]
struct Room {
    n: Vec<P>, // the runes that feed the altars come first, `inputs` for each
    br: Vec<(usize, usize, bool)>,
    pv: Vec<Pivot>,
    al: Vec<P>,
}
impl Room {
    fn spot(&self, i: usize) -> P {
        let p = &self.pv[i];
        let (x, y) = self.n[p.owner];
        (x - ST[p.back].0 * p.len, y - ST[p.back].1 * p.len)
    }
}
fn page(p: P) -> i32 {
    p.0 / SW + p.1 / SH
}
// Where the screens meet: a rune there would be cut in half.
fn seam(b: &Brief, p: P) -> bool {
    b.w > SW && (p.0 == SW - 1 || p.0 == SW) || b.h > SH && (p.1 == SH - 1 || p.1 == SH)
}
// How two straight lines meet: 0 not at all, or only end to end, 1 crossing, 2 drawn over each other.
fn overlap(a: (P, P), b: (P, P)) -> i32 {
    let up = |l: (P, P)| l.0 .0 == l.1 .0;
    let on = |v: i32, p: i32, q: i32| v >= p.min(q) && v <= p.max(q);
    let (ua, ub) = (up(a), up(b));
    if ua == ub {
        let (fa, fb, a0, a1, b0, b1) = if ua {
            (a.0 .0, b.0 .0, a.0 .1, a.1 .1, b.0 .1, b.1 .1)
        } else {
            (a.0 .1, b.0 .1, a.0 .0, a.1 .0, b.0 .0, b.1 .0)
        };
        return if fa == fb && a0.max(a1).min(b0.max(b1)) > a0.min(a1).max(b0.min(b1)) { 2 } else { 0 };
    }
    let (v, h) = if ua { (a, b) } else { (b, a) };
    let (x, y) = (v.0 .0, h.0 .1);
    if !on(x, h.0 .0, h.1 .0) || !on(y, v.0 .1, v.1 .1) {
        return 0;
    }
    let (ev, eh) = (v.0 .1 == y || v.1 .1 == y, h.0 .0 == x || h.1 .0 == x);
    if ev && eh { 0 } else if ev || eh { 2 } else { 1 }
}

struct Verdict {
    cost: f64,
    ok: bool,
    plan: String,
    start: Vec<usize>,
    goal: Vec<usize>,
    note: String,
}
fn judge(kind: &str, b: &Brief, r: &Room) -> Verdict {
    let (np, nn) = (r.pv.len(), r.n.len());
    let inside = |p: P| p.0 >= 0 && p.1 >= 0 && p.0 < b.w && p.1 < b.h;
    let mut bad = 0.;
    let fail = |c: f64| Verdict { cost: c, ok: false, plan: String::new(), start: vec![], goal: vec![], note: String::new() };
    // -1 nothing, 100 a pivot, 200 an altar or its frame
    let mut grid = vec![-1i32; (b.w * b.h) as usize];
    let at = |p: P| (p.0 + p.1 * b.w) as usize;
    let spots: Vec<P> = (0..np).map(|i| r.spot(i)).collect();
    for &a in &r.al {
        if a.0 < 2 || a.1 < 2 || a.0 > b.w - 3 || a.1 > b.h - 3 || [(-1, 0), (1, 0), (0, -1), (0, 1)].iter().any(|d| seam(b, (a.0 + d.0, a.1 + d.1))) {
            return fail(900.);
        }
        for x in -1..2 {
            for y in -1..2 {
                grid[at((a.0 + x, a.1 + y))] = 200
            }
        }
    }
    let things: Vec<P> = r.n.iter().chain(&spots).cloned().collect();
    for (i, &p) in things.iter().enumerate() {
        if !inside(p) {
            bad += 8.;
            continue;
        }
        if seam(b, p) {
            bad += 4.
        }
        if grid[at(p)] != -1 {
            bad += 6.
        }
        grid[at(p)] = if i < nn { i as i32 } else { 100 };
        for &q in &things[..i] {
            if (p.0 - q.0).abs().max((p.1 - q.1).abs()) < 2 {
                bad += 3.
            }
        }
        for &a in &r.al {
            if (p.0 - a.0).abs().max((p.1 - a.1).abs()) < 3 {
                bad += 3.
            }
        }
    }
    if bad > 30. || !things.iter().all(|&p| inside(p)) {
        return fail(500. + bad);
    }
    // Whatever stands between two tiles.
    let blocked = |p: P, q: P| {
        let d = ((q.0 - p.0).signum(), (q.1 - p.1).signum());
        let (mut x, mut n) = ((p.0 + d.0, p.1 + d.1), 0);
        while x != q && inside(x) {
            if grid[at(x)] != -1 {
                n += 1
            }
            x = (x.0 + d.0, x.1 + d.1)
        }
        n as f64
    };
    let mut lines: Vec<(P, P)> = vec![];
    let mut reach = vec![0u32; nn];
    for (k, &a) in r.al.iter().enumerate() {
        for i in k * b.inputs..(k + 1) * b.inputs {
            let p = r.n[i];
            if p.0 != a.0 && p.1 != a.1 {
                return fail(800.);
            }
            let d = ((p.0 - a.0).signum(), (p.1 - a.1).signum());
            let edge = (a.0 + d.0 * 2, a.1 + d.1 * 2);
            if edge != p {
                bad += 4. * (blocked(edge, p) + if grid[at(edge)] != -1 { 1. } else { 0. })
            }
            lines.push((p, a))
        }
    }
    let mut met = HashSet::new();
    for &(f, t, bend) in &r.br {
        if f == t || !met.insert((f, t)) {
            bad += 4.;
            continue;
        }
        reach[f] |= 1 << t;
        let (p, q) = (r.n[f], r.n[t]);
        let long = |p: P, q: P| (p.0 - q.0).abs() + (p.1 - q.1).abs();
        if p.0 == q.0 || p.1 == q.1 {
            bad += 4. * blocked(p, q) + if long(p, q) < 3 { 2. } else { 0. };
            lines.push((p, q));
        } else {
            let v = if bend { (p.0, q.1) } else { (q.0, p.1) };
            if grid[at(v)] != -1 || seam(b, v) {
                bad += 4.
            }
            if long(p, v) < 2 || long(v, q) < 2 {
                bad += 2.
            }
            bad += 4. * (blocked(p, v) + blocked(v, q));
            lines.push((p, v));
            lines.push((v, q));
        }
    }
    // What each pivot can aim at: its way, and a rune or -1.
    let mut aims = vec![[(0usize, -1i32); 3]; np];
    let mut beams = vec![];
    for i in 0..np {
        let (o, s) = (r.n[r.pv[i].owner], spots[i]);
        bad += 4. * blocked(o, s);
        lines.push((o, s));
        let mut k = 0;
        for d in 0..4 {
            if d == r.pv[i].back {
                continue;
            }
            let (mut x, mut far, mut hit) = (s, 0, -1);
            loop {
                x = (x.0 + ST[d].0, x.1 + ST[d].1);
                far += 1;
                if !inside(x) {
                    break;
                }
                hit = grid[at(x)];
                if hit != -1 {
                    break;
                }
            }
            if hit >= 100 || hit == r.pv[i].owner as i32 {
                bad += 3.;
                hit = -1
            }
            if hit >= 0 {
                if far < 2 {
                    bad += 3.
                }
                beams.push((s, x));
                reach[r.pv[i].owner] |= 1 << hit
            }
            aims[i][k] = (d, hit);
            k += 1
        }
    }
    let mut cross = 0;
    for i in 0..lines.len() {
        for j in 0..i {
            let o = overlap(lines[i], lines[j]);
            if o == 2 { bad += 3. } else { cross += 2 * o }
        }
        for &m in &beams {
            let o = overlap(lines[i], m);
            if o == 2 { bad += 3. } else { cross += o }
        }
    }
    // Sinks first, and no loops in any setting.
    let (mut order, mut done, mut fed) = (vec![], 0u32, (1u32 << (b.altars * b.inputs)) - 1);
    while order.len() < nn {
        match (0..nn).find(|&i| done >> i & 1 == 0 && reach[i] & !done == 0) {
            Some(i) => {
                done |= 1 << i;
                order.push(i)
            }
            None => {
                bad += 4. * (nn - order.len()) as f64;
                break;
            }
        }
    }
    for _ in 0..nn {
        for i in 0..nn {
            if fed >> i & 1 > 0 {
                fed |= reach[i]
            }
        }
    }
    bad += 3. * (nn as u32 - (fed & ((1 << nn) - 1)).count_ones()) as f64; // runes that nothing relies on
    // Runes that could change.
    let mut live = r.pv.iter().fold(0u32, |m, p| m | 1 << p.owner);
    for _ in 0..nn {
        for &(f, t, _) in &r.br {
            if live >> t & 1 > 0 {
                live |= 1 << f
            }
        }
    }
    let over = |i: usize| page(r.n[i]) > 0;
    let pv_over: Vec<bool> = spots.iter().map(|&p| page(p) > 0).collect();
    // The brief. Each is counted in how much is missing, so that the search can climb.
    let mut miss = 0.;
    let mut want = |yes: bool| if !yes { miss += 1. };
    want(page(r.al[0]) == 0);
    want(!pv_over[0]);
    // A pivot and the rune that owns it are seen together.
    for i in 0..np {
        want(page(spots[i]) == page(r.n[r.pv[i].owner]))
    }
    let crossing = r.br.iter().filter(|e| over(e.0) != over(e.1)).count();
    match kind {
        "edge" => {
            want(pv_over.iter().all(|&o| !o));
            want(crossing == 1 && r.br.iter().any(|e| !over(e.0) && over(e.1))); // something has to lead the eye there
            want((0..b.inputs).all(|i| !over(i)));
        }
        "remote" | "tall" => {
            want(pv_over.iter().any(|&o| o));
            want(r.br.iter().any(|e| !over(e.0) && over(e.1) && live >> e.1 & 1 > 0));
            want((0..b.inputs).all(|i| !over(i)));
        }
        "third" => {
            want((0..3).filter(|&i| over(i)).count() == 1);
            want((0..3).all(|i| reach[i] != 0));
            want(pv_over.iter().filter(|&&o| o).count() == 1);
        }
        "back" => {
            want(r.br.iter().any(|e| !over(e.0) && over(e.1) && live >> e.1 & 1 > 0));
            want(r.br.iter().any(|e| over(e.0) && !over(e.1) && live >> e.1 & 1 > 0));
            want(pv_over.iter().any(|&o| o));
            want((0..b.inputs).all(|i| !over(i)));
        }
        _ => {
            want(page(r.al[1]) > 0);
            want(pv_over.iter().filter(|&&o| o).count() == 2);
            want((0..2).all(|i| !over(i)) && (2..4).all(over));
            want(r.br.iter().any(|e| over(e.0) != over(e.1) && live >> e.1 & 1 > 0));
        }
    }
    let here = things.iter().filter(|&&p| page(p) == 0).count() as i32;
    let blank = aims.iter().flatten().filter(|a| a.1 < 0).count();
    let xs: HashSet<i32> = things.iter().map(|p| p.0).collect();
    // How much of the first screen there is to look at.
    let on = |f: fn(&P) -> i32| { let v = things.iter().filter(|&&p| page(p) == 0).map(f); v.clone().max().unwrap_or(0) - v.min().unwrap_or(0) };
    let wide = on(|p| p.0);
    let ys: HashSet<i32> = things.iter().map(|p| p.1).collect();
    let ink: i32 = lines.iter().map(|l| (l.0 .0 - l.1 .0).abs() + (l.0 .1 - l.1 .1).abs()).sum();
    let look = 1.2 * cross as f64 + 0.35 * (xs.len() + ys.len()) as f64 + 0.03 * ink as f64 + 0.5 * nn as f64
        + 0.3 * (if b.w > SW { 12 } else { 8 } - wide).max(0) as f64 + 1.5 * blank as f64 + 0.4 * (here * 2 - things.len() as i32).abs() as f64;
    if bad > 0. {
        return fail(100. + 3. * bad + 3. * miss + look);
    }
    // Every setting, by the same rules as graph.lua.
    let total = 3usize.pow(np as u32);
    let digit = |s: usize, i: usize| s / 3usize.pow(i as u32) % 3;
    let mut vals = vec![[0u8; 16]; total];
    let mut left = vec![[0u8; 2]; total];
    let (mut wins, mut top, mut near) = (vec![], 0, 9);
    for s in 0..total {
        let v = &mut vals[s];
        for &i in &order {
            let mut m = 0u32;
            for &(f, t, _) in &r.br {
                if f == i {
                    m |= 1 << v[t]
                }
            }
            for p in 0..np {
                let a = aims[p][digit(s, p)].1;
                if r.pv[p].owner == i && a >= 0 {
                    m |= 1 << v[a as usize]
                }
            }
            v[i] = (!m).trailing_zeros() as u8;
            top = top.max(v[i])
        }
        for k in 0..b.altars {
            left[s][k] = (0..b.inputs).fold(0, |x, i| x ^ v[k * b.inputs + i])
        }
        let sum: u32 = left[s].iter().map(|x| x.count_ones()).sum();
        near = near.min(sum);
        if sum == 0 {
            wins.push(s)
        }
    }
    if top > 3 {
        miss += 2.
    }
    if wins.len() != 1 {
        let c = if wins.is_empty() { 8. + 5. * near as f64 } else { 4. + 3. * (wins.len() as f64).ln() };
        return fail(40. + c + 3. * miss + look);
    }
    let g = wins[0];
    let goal: Vec<usize> = (0..np).map(|p| digit(g, p)).collect();
    let aim = |s: usize, p: usize| aims[p][digit(s, p)].1;
    let mut want = |yes: bool, n: f64| if !yes { miss += n };
    // Aiming at nothing is its own lesson.
    want((0..np).all(|p| aim(g, p) >= 0), 1.);
    // Every rune that has a pivot matters at the end, as something other than a ring for at least half of them.
    want((0..np).filter(|&p| vals[g][r.pv[p].owner] > 0).count() * 2 >= np, 1.);
    want(vals[g][0] > 0 && (b.altars < 2 || vals[g][2] > 0), 1.);
    let far = (0..np).filter(|&p| aim(g, p) >= 0 && over(aim(g, p) as usize) != pv_over[p]).count();
    let mut bait = 0;
    // The two here match, and it looks as if that should do.
    let tempting = |s: usize| s != g && vals[s][0] > 0 && (0..3).filter(|&i| !over(i)).fold(0, |x, i| x ^ vals[s][i]) == 0
        && (0..3).filter(|&i| !over(i)).all(|i| vals[s][i] > 0);
    match kind {
        "edge" => {
            want(far == 1, 2.);
            // What it needs is not just a ring, and it is not the first thing that they see.
            want((0..np).any(|p| aim(g, p) >= 0 && over(aim(g, p) as usize) && vals[g][aim(g, p) as usize] > 0), 1.);
        }
        "third" => {
            bait = (0..total).filter(|&s| tempting(s)).count();
            want(bait >= 2, 2.);
            // The one over there is not empty at the end, so the two here must not match.
            want((0..3).filter(|&i| over(i)).all(|i| vals[g][i] > 0), 2.);
        }
        "tall" => want(far >= 1, 2.),
        "both" => {
            let alone = |k: usize| left.iter().filter(|l| l[k] == 0).count();
            want(alone(0) >= 4 && alone(1) >= 4, 2.);
            bait = alone(0) + alone(1) - 2;
        }
        _ => {}
    }
    // Each pivot over there has to be worth the trip: turning it, from the end, changes something here.
    for p in 0..np {
        if pv_over[p] && kind != "both" {
            let three = 3usize.pow(p as u32);
            let other = (0..3).filter(|&d| d != goal[p]).map(|d| g + d * three - goal[p] * three);
            let n = other.filter(|&s| (0..nn).any(|i| !over(i) && vals[s][i] != vals[g][i])).count();
            want(n == 2 || kind == "third", 1.)
        }
    }
    // Start as far off as possible, with every arrow on something, on its own screen if it can be.
    let mut best = (-99., 0);
    for s in 0..total {
        let mut f = 0.;
        for p in 0..np {
            let a = aim(s, p);
            f += if digit(s, p) != goal[p] { 7. } else { 0. } - if a < 0 { 3.5 } else { 0. };
            if a >= 0 && over(a as usize) == pv_over[p] {
                f += 1.
            }
        }
        if kind == "third" && tempting(s) {
            f += 9.
        }
        if s != g && f > best.0 {
            best = (f, s)
        }
    }
    let start: Vec<usize> = (0..np).map(|p| digit(best.1, p)).collect();
    let near_win = (0..np).filter(|&p| digit(best.1, p) == goal[p]).count();
    let look = look + 2. * near_win as f64 + 1.5 * (0..np).filter(|&p| aim(best.1, p) < 0).count() as f64;
    // How many presses a player needs who turns things at random: the mean of 200.
    let (mut rng, mut presses) = (Rng(99), 0);
    for _ in 0..200 {
        let mut s = best.1;
        while s != g && presses < 400000 {
            let p = rng.n(np);
            let t = 3usize.pow(p as u32);
            s = s - digit(s, p) * t + (digit(s, p) + 1 + rng.n(2)) % 3 * t;
            presses += 1
        }
    }
    let name = |i: usize| format!("{}{}{}", vals[g][i], if live >> i & 1 > 0 { "*" } else { "" }, if over(i) { "'" } else { "" });
    let mut plan: Vec<String> = (0..np).map(|p| format!("{}>{}", name(r.pv[p].owner), if aim(g, p) < 0 { "-".into() } else { name(aim(g, p) as usize) })).collect();
    plan.sort();
    let mut feeds: Vec<String> = (0..b.altars * b.inputs).map(name).collect();
    feeds.sort();
    let plan = format!("{} | {}", plan.join(" "), feeds.join(" "));
    let note = format!("{} settings, {} turns from the start, {} presses at random, {} arrows across, {} crossings, {} bait", total,
        (0..np).filter(|&p| start[p] != goal[p]).count(), presses / 200, crossing + far, cross, bait);
    Verdict { cost: 12. * miss + look, ok: miss == 0., plan, start, goal, note }
}

fn random(b: &Brief, g: &mut Rng) -> Room {
    let mut r = Room { n: vec![], br: vec![], pv: vec![], al: vec![] };
    for k in 0..b.altars {
        let (dx, dy) = if b.w > SW { (k as i32 * SW, 0) } else { (0, k as i32 * SH) };
        r.al.push((g.range(5, 13) + dx, g.range(3, 8) + dy));
    }
    for k in 0..b.altars {
        for i in 0..b.inputs {
            let a = r.al[k];
            let d = ST[[3, 1, 0, 2][(i + g.n(2)) % 4]];
            let l = if i == 2 { g.range(8, 20) } else { g.range(3, 5) };
            r.n.push(((a.0 + d.0 * l).clamp(0, b.w - 1), (a.1 + d.1 * l).clamp(0, b.h - 1)))
        }
    }
    let n = b.runes.0 + g.n(b.runes.1 - b.runes.0 + 1);
    while r.n.len() < n {
        r.n.push((g.range(0, b.w - 1), g.range(0, b.h - 1)))
    }
    for i in 0..b.pivots {
        r.pv.push(Pivot { owner: if i < 2 { i % n } else { g.n(n) }, back: g.n(4), len: g.range(2, 4) })
    }
    for _ in 0..n - 2 {
        r.br.push((g.n(n), g.n(n), g.n(2) == 0))
    }
    r
}
fn mutate(b: &Brief, old: &Room, g: &mut Rng) -> Room {
    let mut r = old.clone();
    let (n, feed) = (r.n.len(), b.altars * b.inputs);
    for _ in 0..1 + g.n(2) {
        let n = r.n.len();
        match g.n(20) {
            0..=3 => {
                let i = g.n(n);
                let d = ST[g.n(4)];
                let k = g.range(1, 2);
                if i < feed {
                    // along its arrow, or to another side
                    let a = r.al[i / b.inputs];
                    let e = if g.n(3) == 0 { ST[g.n(4)] } else { ((r.n[i].0 - a.0).signum(), (r.n[i].1 - a.1).signum()) };
                    let l = if g.n(3) == 0 { g.range(3, 24) } else { ((r.n[i].0 - a.0).abs() + (r.n[i].1 - a.1).abs() + g.range(-2, 2)).max(3) };
                    r.n[i] = (a.0 + e.0 * l, a.1 + e.1 * l)
                } else {
                    r.n[i] = (r.n[i].0 + d.0 * k, r.n[i].1 + d.1 * k)
                }
            }
            4 if n > feed => {
                let i = feed + g.n(n - feed);
                r.n[i] = (g.range(0, b.w - 1), g.range(0, b.h - 1))
            }
            5 if n > feed => {
                // in line with another
                let (i, j) = (feed + g.n(n - feed), g.n(n));
                if g.n(2) == 0 { r.n[i].0 = r.n[j].0 } else { r.n[i].1 = r.n[j].1 }
            }
            6..=8 => {
                // a rune where a pivot can aim
                let p = g.n(r.pv.len());
                let (s, d, l) = (r.spot(p), g.n(4), g.range(2, 22));
                let q = (s.0 + ST[d].0 * l, s.1 + ST[d].1 * l);
                if d != r.pv[p].back && q.0 >= 0 && q.1 >= 0 && q.0 < b.w && q.1 < b.h {
                    if n < b.runes.1 && g.n(3) == 0 { r.n.push(q) } else if n > feed { let i = feed + g.n(n - feed); r.n[i] = q }
                }
            }
            9..=13 => {
                let i = g.n(r.pv.len());
                match g.n(3) {
                    0 => r.pv[i].back = g.n(4),
                    1 => r.pv[i].len = g.range(2, 7),
                    _ => r.pv[i].owner = g.n(n),
                }
            }
            14 => {
                let k = g.n(r.al.len());
                let d = ST[g.n(4)];
                r.al[k] = (r.al[k].0 + d.0, r.al[k].1 + d.1);
                for i in k * b.inputs..(k + 1) * b.inputs {
                    r.n[i] = (r.n[i].0 + d.0, r.n[i].1 + d.1)
                }
            }
            15 | 16 => r.br.push((g.n(n), g.n(n), g.n(2) == 0)),
            17 if !r.br.is_empty() => {
                let i = g.n(r.br.len());
                r.br.swap_remove(i);
            }
            18 if !r.br.is_empty() => {
                let i = g.n(r.br.len());
                r.br[i] = (if g.n(2) == 0 { r.br[i].0 } else { g.n(n) }, g.n(n), g.n(2) == 0)
            }
            _ if n > b.runes.0 && n > feed => {
                let i = feed + g.n(n - feed);
                if r.pv.iter().all(|p| p.owner != i) {
                    r.n.remove(i);
                    let after = |a: usize| if a > i { a - 1 } else { a };
                    r.br.retain(|e| e.0 != i && e.1 != i);
                    for e in &mut r.br {
                        *e = (after(e.0), after(e.1), e.2)
                    }
                    for p in &mut r.pv {
                        p.owner = after(p.owner)
                    }
                }
            }
            _ => {}
        }
    }
    let _ = n;
    r
}

fn lua(kind: &str, b: &Brief, r: &Room, v: &Verdict) -> String {
    let mut s = String::new();
    let ways = |p: usize, k: usize| (0..4).filter(|&d| d != r.pv[p].back).nth(k).unwrap() + 1;
    let list = |d: &Vec<usize>| (0..d.len()).map(|p| ways(p, d[p]).to_string()).collect::<Vec<_>>().join(",");
    let name = |i: usize| (b'A' + i as u8) as char;
    writeln!(s, "-- {kind}: {}\n-- {}\n-- start {}, solution {}", v.note, v.plan, list(&v.start), list(&v.goal)).unwrap();
    writeln!(s, "return {{\n    tile = 16,\n    w = {},\n    h = {},\n    altars = {{", b.w, b.h).unwrap();
    for (k, a) in r.al.iter().enumerate() {
        let i: Vec<String> = (k * b.inputs..(k + 1) * b.inputs).map(|i| format!("\"{}\"", name(i))).collect();
        writeln!(s, "        {{ pos = {{ {}, {} }}, inputs = {{ {} }} }},", a.0, a.1, i.join(", ")).unwrap()
    }
    writeln!(s, "    }},\n    nodes = {{").unwrap();
    for (i, p) in r.n.iter().enumerate() {
        writeln!(s, "        {} = {{ {}, {} }},", name(i), p.0, p.1).unwrap()
    }
    writeln!(s, "    }},\n    bridges = {{").unwrap();
    for &(f, t, bend) in &r.br {
        let (p, q) = (r.n[f], r.n[t]);
        let c = if bend { (p.0, q.1) } else { (q.0, p.1) };
        let via = if p.0 == q.0 || p.1 == q.1 { String::new() } else { format!(", via = {{ {{ {}, {} }} }}", c.0, c.1) };
        writeln!(s, "        {{ \"{}\", \"{}\"{} }},", name(f), name(t), via).unwrap()
    }
    writeln!(s, "    }},\n    -- dir: 1 up, 2 right, 3 down, 4 left\n    pivots = {{").unwrap();
    for (i, p) in r.pv.iter().enumerate() {
        let q = r.spot(i);
        writeln!(s, "        {{ from = \"{}\", pos = {{ {}, {} }}, dir = {} }},", name(p.owner), q.0, q.1, ways(i, v.start[i])).unwrap()
    }
    s + "    },\n}\n"
}

fn main() {
    let a: Vec<String> = std::env::args().collect();
    let num = |i: usize, d: u64| a.get(i).map_or(d, |x| x.parse().unwrap());
    let (kind, secs, seed) = (a[1].clone(), num(2, 40), num(3, 1));
    let (threads, keep) = (num(4, 8), num(5, 6) as usize);
    let folder = a.get(6).cloned().unwrap_or("out".into());
    let b = brief(&kind);
    let t0 = Instant::now();
    let hands: Vec<_> = (0..threads)
        .map(|t| {
            let kind = kind.clone();
            std::thread::spawn(move || {
                let mut g = Rng((seed * 1000 + t + 1).wrapping_mul(0x9E3779B97F4A7C15));
                let mut found: HashMap<String, (f64, Room)> = HashMap::new();
                let mut tries = 0u64;
                while t0.elapsed().as_secs() < secs {
                    let mut r = random(&b, &mut g);
                    let mut c = judge(&kind, &b, &r).cost;
                    let long = 60000;
                    for i in 0..long {
                        let heat = 6. * (1. - i as f64 / long as f64).powi(2) + 0.15;
                        let q = mutate(&b, &r, &mut g);
                        let v = judge(&kind, &b, &q);
                        tries += 1;
                        if v.ok && found.get(&v.plan).map_or(true, |f| v.cost < f.0) {
                            found.insert(v.plan.clone(), (v.cost, q.clone()));
                        }
                        if v.cost <= c || g.f() < ((c - v.cost) / heat).exp() {
                            c = v.cost;
                            r = q
                        }
                        if i % 256 == 0 && t0.elapsed().as_secs() >= secs {
                            break;
                        }
                    }
                }
                (found, tries)
            })
        })
        .collect();
    let (mut all, mut tries): (HashMap<String, (f64, Room)>, u64) = (HashMap::new(), 0);
    for h in hands {
        let (f, n) = h.join().unwrap();
        tries += n;
        for (k, v) in f {
            if all.get(&k).map_or(true, |o| v.0 < o.0) {
                all.insert(k, v);
            }
        }
    }
    let mut all: Vec<_> = all.into_iter().collect();
    all.sort_by(|x, y| x.1 .0.total_cmp(&y.1 .0));
    println!("{kind}: {} tried, {} kinds of solution", tries, all.len());
    std::fs::create_dir_all(&folder).unwrap();
    for (i, (_, (c, r))) in all.iter().take(keep).enumerate() {
        let v = judge(&kind, &b, r);
        println!("  {} cost {:.1}: {} [{}]", i + 1, c, v.note, v.plan);
        std::fs::write(format!("{folder}/{kind}_{}.lua", i + 1), lua(&kind, &b, r, &v)).unwrap()
    }
}
