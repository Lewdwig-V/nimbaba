// Finds rooms with loops where working out the arrows is not enough: turning each one right, once, fails in any order.
// It follows the live rules, where the player steps each ripple and a loop remembers.
//   rustc -O -C target-cpu=native tools/loops/find.rs -o target/find
//   target/find KIND SECONDS SEED [THREADS] [KEEP]
// It writes the best to out/KIND_1.lua and so on, with their measurements on the first line. Then see rooms.py.
// KIND is a layout in `base`, which is the place to add one: what is fixed, and what the room should be like.
// Every kind there has made a room but boss, bossfree and bossone, which came to nothing.
// bossend, bossrelay and oddend want a long last ripple. So do those that start from a room that is there, which finds
// far more: oddgrow made Odd Couple, bosssame the boss, and sixgrow the start of sixhard, which made Six of One.
// It doesn't check that a room is worth playing, or that a solution can be reasoned out.
use std::collections::HashMap;
use std::env;
use std::fmt::Write;
use std::time::Instant;
type P = (i32, i32);
const W: i32 = 19;
const H: i32 = 12;
const ST: [P; 4] = [(0, -1), (1, 0), (0, 1), (-1, 0)];
struct Rng(u64);
impl Rng {
    fn n(&mut self) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0.wrapping_mul(0x2545F4914F6CDD1D) >> 16
    }
    fn b(&mut self, n: usize) -> usize {
        (self.n() % n as u64) as usize
    }
    fn f(&mut self) -> f64 {
        (self.n() % 1000000) as f64 / 1e6
    }
}
#[derive(Clone, Copy, PartialEq)]
struct Ar {
    a: usize,
    b: usize,
    k: u8,
    lock: bool,
}
#[derive(Clone, Copy)]
struct Pv {
    o: usize,
    p: P,
}
#[derive(Clone)]
struct Rm {
    n: Vec<P>,
    lock: usize,
    e: Vec<Ar>,
    p: Vec<Pv>,
    al: Vec<(P, Vec<usize>)>,
    fixal: bool,
}
fn via(r: &Rm, e: &Ar) -> Vec<P> {
    let (a, b) = (r.n[e.a], r.n[e.b]);
    match e.k {
        0 => vec![a, b],
        1 => vec![a, (a.0, b.1), b],
        2 => vec![a, (b.0, a.1), b],
        k => {
            let s = if k == 3 { 1 } else { -1 };
            if a.0 == b.0 {
                let d = (b.1 - a.1).signum();
                vec![a, (a.0 + s, a.1 + d), (a.0 + s, b.1 - d), b]
            } else if a.1 == b.1 {
                let d = (b.0 - a.0).signum();
                vec![a, (a.0 + d, a.1 + s), (b.0 - d, a.1 + s), b]
            } else {
                vec![a, (-9, -9), b]
            }
        }
    }
}
fn targets(r: &Rm) -> Option<Vec<[i8; 4]>> {
    let mut at = [[-1i8; 12]; 19];
    for (i, p) in r.n.iter().enumerate() {
        at[p.0 as usize][p.1 as usize] = i as i8
    }
    let mut out = vec![];
    for v in &r.p {
        let mut t = [-1i8; 4];
        let mut home = 0;
        for d in 0..4 {
            let (mut x, mut y) = v.p;
            loop {
                x += ST[d].0;
                y += ST[d].1;
                if x < 0 || y < 0 || x >= W || y >= H {
                    break;
                }
                if at[x as usize][y as usize] >= 0 {
                    t[d] = at[x as usize][y as usize];
                    break;
                }
            }
            if t[d] == v.o as i8 {
                t[d] = -2;
                home += 1
            }
        }
        if home != 1 {
            return None;
        }
        out.push(t)
    }
    Some(out)
}
fn dist(p: P, a: P, b: P) -> f64 {
    let (ax, ay, bx, by, px, py) = (a.0 as f64, a.1 as f64, b.0 as f64, b.1 as f64, p.0 as f64, p.1 as f64);
    let (dx, dy) = (bx - ax, by - ay);
    let l = dx * dx + dy * dy;
    let t = if l > 0. {
        (((px - ax) * dx + (py - ay) * dy) / l).clamp(0., 1.)
    } else {
        0.
    };
    ((px - ax - t * dx).powi(2) + (py - ay - t * dy).powi(2)).sqrt()
}
fn o3(a: P, b: P, c: P) -> i32 {
    (b.0 - a.0) * (c.1 - a.1) - (b.1 - a.1) * (c.0 - a.0)
}
fn faults(r: &Rm, t: &[[i8; 4]]) -> f64 {
    let mut pts: Vec<(P, u8)> = r.n.iter().map(|&p| (p, 0)).collect();
    pts.extend(r.p.iter().map(|v| (v.p, 1)));
    pts.extend(r.al.iter().map(|a| (a.0, 2)));
    let mut f = 0.;
    for i in 0..pts.len() {
        for j in 0..i {
            let (p, q) = (pts[i].0, pts[j].0);
            let m = (p.0 - q.0).abs().max((p.1 - q.1).abs());
            if m == 0 {
                return 99.;
            }
            if m < (if pts[i].1 == 2 || pts[j].1 == 2 { 3 } else { 2 }) {
                f += 1.
            }
        }
    }
    let mut s: Vec<(P, P, P, P, u8)> = vec![]; // a,b,own1,own2,kind (0 bridge 1 altar 2 stem 10+i beam)
    for e in &r.e {
        let v = via(r, e);
        for w in v.windows(2) {
            if w[1].0 < 0 || w[1].1 < 0 || w[1].0 >= W || w[1].1 >= H || w[0].0 < 0 || w[0].1 < 0 {
                return 99.;
            }
            if w[0] == w[1] {
                return 99.;
            }
            s.push((w[0], w[1], r.n[e.a], r.n[e.b], 0))
        }
    }
    for a in &r.al {
        for &n in &a.1 {
            s.push((r.n[n], a.0, r.n[n], a.0, 1))
        }
    }
    for (i, v) in r.p.iter().enumerate() {
        s.push((r.n[v.o], v.p, r.n[v.o], v.p, 2));
        for d in 0..4 {
            if t[i][d] == -2 {
                continue;
            }
            let e = if t[i][d] >= 0 {
                r.n[t[i][d] as usize]
            } else {
                (v.p.0 + ST[d].0, v.p.1 + ST[d].1)
            };
            s.push((v.p, e, v.p, if t[i][d] >= 0 { e } else { v.p }, 10 + i as u8))
        }
    }
    for x in &s {
        let l = (x.0 .0 - x.1 .0).abs() + (x.0 .1 - x.1 .1).abs();
        if l < (if x.4 == 1 {
            3
        } else if x.4 == 0 {
            1
        } else {
            2
        }) && !(x.4 >= 10 && x.3 == x.0)
        {
            f += 1.
        }
        for q in &pts {
            if q.0 == x.2 || q.0 == x.3 {
                continue;
            }
            let m = match q.1 {
                0 => 0.95,
                1 => 0.6,
                _ => 1.5,
            };
            if dist(q.0, x.0, x.1) < m {
                f += 1.
            }
        }
    }
    for i in 0..s.len() {
        for j in 0..i {
            let (x, y) = (&s[i], &s[j]);
            if x.4 == y.4 && x.4 >= 10 {
                continue;
            }
            let (a, b, c, d) = (x.0, x.1, y.0, y.1);
            if o3(a, b, c) == 0 && o3(a, b, d) == 0 {
                let (dx, dy) = ((b.0 - a.0) as f64, (b.1 - a.1) as f64);
                let l = dx * dx + dy * dy;
                let u = |p: P| ((p.0 - a.0) as f64 * dx + (p.1 - a.1) as f64 * dy) / l;
                let (p, q) = (u(c), u(d));
                if p.max(q).min(1.) - p.min(q).max(0.) > 1e-6 {
                    f += 1.
                }
            } else if (o3(a, b, c) as i64 * o3(a, b, d) as i64) < 0
                && (o3(c, d, a) as i64 * o3(c, d, b) as i64) < 0
                && !(x.4 >= 10 && y.4 >= 10)
            {
                f += 0.34
            }
        }
    }
    // the name and tally need a corner
    let clear = |x0: i32, y0: i32, x1: i32, y1: i32| {
        !pts.iter()
            .any(|q| q.0 .0 >= x0 - 1 && q.0 .0 <= x1 && q.0 .1 >= y0 && q.0 .1 <= y1)
            && !s.iter().any(|x| {
                (0..=8).any(|k| {
                    let u = k as f64 / 8.;
                    let (px, py) = (
                        x.0 .0 as f64 + u * (x.1 .0 - x.0 .0) as f64,
                        x.0 .1 as f64 + u * (x.1 .1 - x.0 .1) as f64,
                    );
                    px > x0 as f64 - 0.6 && px < x1 as f64 + 0.6 && py > y0 as f64 - 0.6 && py < y1 as f64 + 0.6
                })
            })
    };
    if !(clear(0, 10, 6, 11) || clear(12, 10, 18, 11) || clear(0, 0, 6, 1) || clear(12, 0, 18, 1)) {
        f += 0.7
    }
    f
}
struct Brd {
    d: [u8; 7],
    v: [u8; 16],
}
struct Dy {
    st: Vec<Brd>,
    tr: Vec<Vec<i32>>,
    win: Vec<bool>,
    dist: Vec<i32>,
    alt: Vec<[u8; 2]>,
    endless: usize,
    turns: usize,
    longest: usize,
    moved: u32,
    fin: usize,   // steps in the shortest last ripple, on the shortest ways from the start
    sweep: usize, // and the fewest runes that one changes
    len: Vec<Vec<(u8, u8)>>, // both, for every turn
    luck: f64,
}
fn mexs(m: u32) -> u8 {
    (!m).trailing_zeros() as u8
}
fn adj(r: &Rm, t: &[[i8; 4]], d: &[u8]) -> ([u32; 16], [u32; 16]) {
    let mut o = [0u32; 16];
    let mut l = [0u32; 16];
    for e in &r.e {
        o[e.a] |= 1 << e.b
    }
    for (i, v) in r.p.iter().enumerate() {
        let x = t[i][d[i] as usize];
        if x >= 0 {
            o[v.o] |= 1 << x
        }
    }
    for a in 0..r.n.len() {
        let mut m = o[a];
        while m > 0 {
            let b = m.trailing_zeros() as usize;
            m &= m - 1;
            l[b] |= 1 << a
        }
    }
    (o, l)
}
fn wave(o: &[u32; 16], l: &[u32; 16], v: &mut [u8; 16], mut front: u32, mv: &mut u32) -> Option<usize> {
    let mut n = 0;
    loop {
        let mut ch = 0u32;
        let mut nv = *v;
        let mut f = front;
        while f > 0 {
            let a = f.trailing_zeros() as usize;
            f &= f - 1;
            let mut s = 0u32;
            let mut m = o[a];
            while m > 0 {
                let b = m.trailing_zeros() as usize;
                m &= m - 1;
                s |= 1 << v[b]
            }
            let x = mexs(s);
            if x != v[a] {
                nv[a] = x;
                ch |= 1 << a
            }
        }
        if ch == 0 {
            return Some(n);
        }
        *mv |= ch;
        *v = nv;
        n += 1;
        if n > 40 {
            return None;
        }
        front = 0;
        while ch > 0 {
            let a = ch.trailing_zeros() as usize;
            ch &= ch - 1;
            front |= l[a]
        }
    }
}
fn alts(r: &Rm, v: &[u8; 16]) -> [u8; 2] {
    let mut a = [0u8; 2];
    for (i, x) in r.al.iter().enumerate() {
        for &n in &x.1 {
            a[i] ^= v[n]
        }
    }
    a
}
fn explore(r: &Rm, t: &[[i8; 4]], cap: usize, rng: &mut Rng) -> Option<Dy> {
    let np = r.p.len();
    let mut b = Brd { d: [0; 7], v: [0; 16] };
    for i in 0..np {
        loop {
            b.d[i] = rng.b(4) as u8;
            if t[i][b.d[i] as usize] != -2 {
                break;
            }
        }
    }
    let (o, l) = adj(r, t, &b.d);
    wave(&o, &l, &mut b.v, (1 << r.n.len()) - 1, &mut 0)?;
    let key = |b: &Brd| {
        let mut k = 0u128;
        for x in b.d {
            k = k << 2 | x as u128
        }
        for x in b.v {
            k = k << 3 | x as u128
        }
        k
    };
    let mut ix = HashMap::new();
    ix.insert(key(&b), 0i32);
    let mut dy = Dy {
        st: vec![b],
        tr: vec![],
        win: vec![],
        dist: vec![],
        alt: vec![],
        endless: 0,
        turns: 0,
        longest: 0,
        moved: 0,
        fin: 0,
        sweep: 0,
        len: vec![],
        luck: 0.,
    };
    let mut i = 0;
    while i < dy.st.len() {
        let a = alts(r, &dy.st[i].v);
        dy.alt.push(a);
        let w = a == [0, 0];
        dy.win.push(w);
        let mut row = vec![-1; np * 4];
        let mut lens = vec![(0, 0); np * 4];
        if !w {
            for p in 0..np {
                for d in 0..4u8 {
                    if t[p][d as usize] == -2 || d == dy.st[i].d[p] {
                        continue;
                    }
                    let mut c = Brd {
                        d: dy.st[i].d,
                        v: dy.st[i].v,
                    };
                    c.d[p] = d;
                    let (o, l) = adj(r, t, &c.d);
                    dy.turns += 1;
                    let mut mv = 0;
                    let w = wave(&o, &l, &mut c.v, 1 << r.p[p].o, &mut mv);
                    dy.moved |= mv;
                    match w {
                        None => {
                            dy.endless += 1;
                            row[p * 4 + d as usize] = -2
                        }
                        Some(n) => {
                            dy.longest = dy.longest.max(n);
                            lens[p * 4 + d as usize] = (n as u8, mv.count_ones() as u8);
                            if c.v.iter().any(|&x| x > 4) {
                                return None;
                            }
                            let k = key(&c);
                            let q = *ix.entry(k).or_insert(dy.st.len() as i32);
                            if q as usize == dy.st.len() {
                                if dy.st.len() >= cap {
                                    return None;
                                }
                                dy.st.push(c)
                            }
                            row[p * 4 + d as usize] = q
                        }
                    }
                }
            }
        }
        dy.tr.push(row);
        dy.len.push(lens);
        i += 1
    }
    let n = dy.st.len();
    let mut rev = vec![vec![]; n];
    for (a, row) in dy.tr.iter().enumerate() {
        for &b in row {
            if b >= 0 {
                rev[b as usize].push(a)
            }
        }
    }
    dy.dist = vec![-1; n];
    let mut q = std::collections::VecDeque::new();
    for a in 0..n {
        if dy.win[a] {
            dy.dist[a] = 0;
            q.push_back(a)
        }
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
fn finish(dy: &Dy, s: usize) -> (usize, usize) {
    let mut at = vec![s];
    let mut f = (99, 99);
    while !at.is_empty() {
        let mut next = vec![];
        for &a in &at {
            for (i, &b) in dy.tr[a].iter().enumerate() {
                if b < 0 || dy.dist[b as usize] != dy.dist[a] - 1 {
                    continue;
                }
                if dy.win[b as usize] {
                    let l = dy.len[a][i];
                    f = (f.0.min(l.0 as usize), f.1.min(l.1 as usize))
                } else if !next.contains(&(b as usize)) {
                    next.push(b as usize)
                }
            }
        }
        at = next
    }
    f
}
fn thinker(dy: &Dy, s: usize, goal: &[u8; 7], np: usize) -> (f64, usize) {
    let wr: Vec<usize> = (0..np).filter(|&i| dy.st[s].d[i] != goal[i]).collect();
    if wr.is_empty() {
        return (0., 0);
    }
    fn go(dy: &Dy, s: usize, left: &mut Vec<usize>, g: &[u8; 7]) -> (u32, u32) {
        if dy.win[s] {
            return (1, 1);
        }
        if left.is_empty() {
            return (0, 1);
        }
        let mut r = (0, 0);
        for i in 0..left.len() {
            let p = left.remove(i);
            let t = dy.tr[s][p * 4 + g[p] as usize];
            let x = if t < 0 { (0, 1) } else { go(dy, t as usize, left, g) };
            left.insert(i, p);
            let sc = 720 / left.len() as u32;
            r.0 += x.0 * sc / x.1.max(1);
            r.1 += sc
        }
        (r.0, r.1)
    }
    let mut l = wr.clone();
    let x = go(dy, s, &mut l, goal);
    (x.0 as f64 / x.1 as f64, wr.len())
}
fn cyc(o: &[u32; 16], n: usize) -> u32 {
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
struct Kind {
    turns: i32,
    same: bool,
    cap: usize,
    maxend: f64,
    minend: f64,
    maxlen: usize,
    fin: usize, // how many steps the last ripple should take, or 0
    luck: (f64, f64), // how many presses the luckiest simulated player should need, or 0
}
fn base(k: &str) -> (Rm, Kind, usize, usize) {
    // room, aims, pivots, free nodes; free ones come after the locked
    let ex2 = |al: P| {
        (
            vec![(3, 5), (0, 5), (3, 8)],
            vec![(0, 1, 0), (0, 2, 0), (1, 2, 1)],
            vec![(al, vec![0, 3])],
        )
    };
    let mk = |n: Vec<P>, lock: usize, e: Vec<(usize, usize, u8)>, al: Vec<(P, Vec<usize>)>, fixal: bool| Rm {
        n,
        lock,
        e: e.into_iter().map(|(a, b, k)| Ar { a, b, k, lock: true }).collect(),
        p: vec![],
        al,
        fixal,
    };
    let kd = |turns, same, cap, maxend, minend, maxlen| Kind {
        turns,
        same,
        cap,
        maxend,
        minend,
        maxlen,
        fin: 0,
        luck: (0., 0.),
    };
    match k {
        "blink" => {
            let (mut n, mut e, a) = ex2((6, 5));
            n.push((9, 5));
            n.push((14, 3));
            n.push((14, 7));
            e.push((4, 5, 0));
            e.push((5, 4, 3));
            (mk(n, 3, e, a, true), kd(4, false, 400, 0.4, 0., 8), 3, 4)
        }
        "cold" => {
            let n = vec![(3, 5), (3, 8), (9, 5), (13, 5)];
            let e = vec![(0, 1, 0), (2, 3, 0), (3, 2, 4)];
            (
                mk(n, 2, e, vec![((6, 5), vec![0, 2])], true),
                kd(4, false, 400, 0.4, 0., 8),
                3,
                5,
            )
        }
        "odd" => {
            let n = vec![(3, 5), (3, 2), (0, 5), (3, 8), (6, 2), (10, 3), (10, 7)];
            let e = vec![
                (0, 1, 0),
                (0, 2, 0),
                (0, 3, 0),
                (1, 2, 2),
                (1, 4, 0),
                (2, 3, 1),
                (5, 6, 0),
                (6, 5, 3),
            ];
            (
                mk(n, 5, e, vec![((6, 5), vec![0, 5, 6])], true),
                kd(5, false, 700, 0.4, 0., 9),
                4,
                4,
            )
        }
        "double" => {
            let n = vec![(3, 5), (3, 2), (0, 5), (3, 8), (6, 2), (10, 7), (10, 3)];
            let e = vec![
                (0, 1, 0),
                (0, 2, 0),
                (0, 3, 0),
                (1, 2, 2),
                (1, 4, 0),
                (2, 3, 1),
                (6, 5, 0),
                (5, 6, 3),
            ];
            (
                mk(n, 5, e, vec![((6, 5), vec![0, 5])], true),
                kd(5, false, 700, 0.4, 0., 9),
                4,
                5,
            )
        }
        "six" => {
            let n = vec![(4, 3), (4, 9), (1, 6), (4, 6), (10, 3), (10, 9)];
            let e = vec![(0, 3, 0), (0, 2, 2), (1, 3, 0), (2, 3, 0), (4, 5, 0), (5, 4, 3)];
            (
                mk(n, 4, e, vec![((7, 3), vec![0, 4]), ((7, 9), vec![1, 5])], true),
                kd(6, false, 900, 0.45, 0., 10),
                4,
                6,
            )
        }
        "boss" => {
            let n = vec![(4, 3), (4, 9), (1, 6), (4, 6), (10, 3), (10, 9)];
            let e = vec![(0, 3, 0), (0, 2, 2), (1, 3, 0), (2, 3, 0), (4, 5, 0), (5, 4, 3)];
            (
                mk(n, 4, e, vec![((7, 3), vec![0, 4]), ((7, 9), vec![1, 5])], true),
                kd(7, true, 1500, 0.45, 0., 12),
                5,
                6,
            )
        }
        "bossfour" => {
            let n = vec![(4, 3), (4, 9), (1, 6), (4, 6), (10, 3), (10, 9)];
            let e = vec![(0, 3, 0), (0, 2, 2), (1, 3, 0), (2, 3, 0), (4, 5, 0), (5, 4, 3)];
            (
                mk(n, 4, e, vec![((7, 3), vec![0, 4]), ((7, 9), vec![1, 5])], true),
                kd(6, true, 900, 0.5, 0., 12),
                4,
                6,
            )
        }
        // the boss and Odd Couple, with a long last ripple
        "bossend" => {
            let (r, k, p, n) = base("bossfour");
            (r, Kind { fin: 6, maxlen: 14, ..k }, p, n + 1)
        }
        // as bossend, with a relay in front of the altars: a ring at its far end makes a dot, and that a diamond
        "bossrelay" => {
            let n = vec![(4, 3), (4, 9), (1, 6), (4, 6), (10, 3), (10, 9), (12, 6)];
            let e = vec![(0, 3, 0), (0, 2, 2), (1, 3, 0), (2, 3, 0), (4, 5, 0), (5, 6, 0), (4, 6, 0)];
            (
                mk(n, 4, e, vec![((7, 3), vec![0, 4]), ((7, 9), vec![1, 5])], true),
                Kind { fin: 6, ..kd(6, true, 900, 0.5, 0., 14) },
                4,
                6,
            )
        }
        // the same two, starting from a room that is there
        "bossgrow" => {
            let n = vec![
                (4, 3), (4, 9), (1, 6), (4, 6), (18, 0), (12, 4), (11, 7), (18, 11), (18, 7), (16, 9), (13, 11),
            ];
            let e = vec![
                (0, 3, 0), (0, 2, 2), (1, 3, 0), (2, 3, 0), (4, 5, 0), (5, 4, 1), (5, 9, 0), (5, 8, 0), (9, 10, 0),
                (7, 9, 0), (5, 3, 0),
            ];
            let mut r = mk(n, 4, e, vec![((7, 3), vec![0, 4]), ((7, 9), vec![1, 5])], true);
            r.e.iter_mut().skip(4).for_each(|x| x.lock = false);
            r.p = [(7, (15, 11)), (4, (18, 4)), (8, (13, 7)), (9, (18, 9))].map(|(o, p)| Pv { o, p }).to_vec();
            (r, Kind { fin: 6, ..kd(6, true, 900, 0.5, 0., 14) }, 4, 4)
        }
        "oddgrow" => {
            let n = vec![
                (3, 5), (3, 2), (0, 5), (3, 8), (6, 2), (12, 2), (9, 6), (17, 9), (14, 0), (14, 9), (16, 2),
            ];
            let e = vec![
                (0, 1, 0), (0, 2, 0), (0, 3, 0), (1, 2, 2), (1, 4, 0), (2, 3, 1), (5, 6, 1), (6, 5, 0), (9, 7, 0),
            ];
            let mut r = mk(n, 5, e, vec![((6, 5), vec![0, 5, 6])], true);
            r.e[8].lock = false;
            r.p = [(5, (12, 0)), (7, (17, 0)), (8, (14, 2)), (6, (9, 9))].map(|(o, p)| Pv { o, p }).to_vec();
            (r, Kind { fin: 6, ..kd(5, false, 700, 0.4, 0., 14) }, 4, 4)
        }
        "bosshard" => {
            let n = vec![
                (4, 3), (4, 9), (1, 6), (4, 6), (12, 2), (12, 9), (15, 11), (18, 11), (18, 5), (16, 9), (16, 2),
            ];
            let e = vec![
                (0, 3, 0), (0, 2, 2), (1, 3, 0), (2, 3, 0), (4, 5, 0), (7, 9, 0), (8, 4, 0), (10, 8, 0), (6, 4, 0), (6, 9, 0),
            ];
            let mut r = mk(n, 4, e, vec![((7, 3), vec![0, 4]), ((7, 9), vec![1, 5])], true);
            r.e.iter_mut().skip(4).for_each(|x| x.lock = false);
            r.p = [(5, (12, 11)), (4, (14, 2)), (8, (18, 2)), (9, (18, 9))].map(|(o, p)| Pv { o, p }).to_vec();
            (r, Kind { fin: 6, luck: (1300., 2400.), ..kd(7, false, 900, 0.5, 0., 14) }, 4, 4)
        }
        "bosssame" => {
            let (r, k, p, n) = base("bosshard");
            (r, Kind { same: true, turns: 6, ..k }, p, n)
        }
        "sixgrow" => {
            let n = vec![
                (4, 3), (4, 9), (1, 6), (4, 6), (10, 4), (10, 11), (12, 2), (18, 8), (0, 10), (18, 4), (12, 6),
            ];
            let e = vec![(0, 3, 0), (0, 2, 2), (1, 3, 0), (2, 3, 0), (4, 5, 4), (5, 4, 4)];
            let mut r = mk(n, 4, e, vec![((7, 3), vec![0, 4]), ((7, 9), vec![1, 5])], true);
            r.p = [(4, (10, 2)), (5, (12, 11)), (10, (18, 6)), (10, (10, 6))].map(|(o, p)| Pv { o, p }).to_vec();
            (r, Kind { fin: 6, luck: (450., 900.), ..kd(6, false, 900, 0.45, 0., 14) }, 4, 4)
        }
        "sixhard" => {
            let n = vec![
                (4, 3), (4, 9), (1, 6), (4, 6), (10, 6), (10, 11), (17, 5), (10, 2), (0, 1), (6, 0), (13, 5), (16, 2),
            ];
            let e = vec![(0, 3, 0), (0, 2, 2), (1, 3, 0), (2, 3, 0), (4, 5, 0), (5, 4, 0), (4, 7, 0), (9, 8, 0), (11, 10, 0), (8, 2, 0)];
            let mut r = mk(n, 4, e, vec![((7, 3), vec![0, 4]), ((7, 9), vec![1, 5])], true);
            r.e.iter_mut().skip(4).for_each(|x| x.lock = false);
            r.p = [(8, (0, 11)), (5, (16, 11)), (7, (10, 0)), (10, (13, 2))].map(|(o, p)| Pv { o, p }).to_vec();
            (r, Kind { fin: 6, luck: (450., 900.), ..kd(6, false, 900, 0.45, 0., 14) }, 4, 4)
        }
        "oddend" => {
            let (r, k, p, n) = base("odd");
            (r, Kind { fin: 6, maxlen: 14, ..k }, p, n + 1)
        }
        "bossfree" => {
            let n = vec![(6, 4), (12, 4), (6, 8), (12, 8)];
            let e = vec![(0, 2, 0), (2, 0, 3), (1, 3, 0), (3, 1, 3)];
            (
                mk(n, 0, e, vec![((9, 3), vec![0, 1]), ((9, 9), vec![2, 3])], false),
                kd(6, true, 1200, 0.5, 0., 12),
                4,
                5,
            )
        }
        "bossone" => {
            let n = vec![(3, 5), (3, 2), (0, 5), (3, 8), (6, 2), (10, 3), (10, 7)];
            let e = vec![
                (0, 1, 0),
                (0, 2, 0),
                (0, 3, 0),
                (1, 2, 2),
                (1, 4, 0),
                (2, 3, 1),
                (5, 6, 0),
                (6, 5, 3),
            ];
            (
                mk(n, 5, e, vec![((6, 5), vec![0, 5, 6])], true),
                kd(6, true, 900, 0.5, 0., 12),
                4,
                5,
            )
        }
        "yet" => {
            let n = vec![(5, 5), (13, 5), (9, 9)];
            let e = vec![(0, 1, 0)];
            (
                mk(n, 0, e, vec![((9, 2), vec![0, 1, 2])], false),
                kd(7, false, 1000, 0.75, 0.25, 14),
                4,
                7,
            )
        }
        "well" => {
            let n = vec![(6, 3), (12, 3), (9, 6), (6, 9), (12, 9)];
            (
                mk(
                    n,
                    0,
                    vec![],
                    vec![((9, 3), vec![0, 1, 2]), ((9, 9), vec![3, 4, 2])],
                    false,
                ),
                kd(7, false, 1500, 0.5, 0., 12),
                5,
                6,
            )
        }
        _ => panic!("no such kind"),
    }
}
struct Ev {
    c: f64,
    f: f64,
    s: usize,
    th: f64,
    wr: usize,
}
// The presses that the simulated players of rooms.py need on average, for the luckiest of them. Worked out, not played.
fn luck(r: &Rm, dy: &Dy, s: usize) -> f64 {
    let n = dy.st.len();
    let fed: Vec<usize> = r.al.iter().flat_map(|a| a.1.iter().copied()).collect();
    let wins: Vec<usize> = (0..n).filter(|&i| dy.win[i]).collect();
    let marks: Vec<[i32; 3]> = (0..n)
        .map(|i| {
            let left = (dy.alt[i][0].count_ones() + dy.alt[i][1].count_ones()) as i32;
            let same = |w: &usize| fed.iter().filter(|&&f| dy.st[i].v[f] == dy.st[*w].v[f]).count() as i32;
            [-left, wins.iter().map(same).max().unwrap_or(0), dy.alt[i].iter().filter(|&&a| a == 0).count() as i32]
        })
        .collect();
    let mut best = f64::MAX;
    for player in 0..if r.al.len() > 1 { 4 } else { 3 } {
        // One equation for every board: m[i] * presses = the last column.
        let mut m = vec![vec![0f64; n + 1]; n];
        for i in 0..n {
            m[i][i] = 1.;
            if dy.win[i] || dy.dist[i] < 0 {
                continue;
            }
            let all = dy.tr[i].iter().filter(|&&t| t != -1).count() as f64;
            for &t in dy.tr[i].iter().filter(|&&t| t != -1) {
                let worse = t >= 0 && player > 0 && marks[t as usize][player - 1] < marks[i][player - 1];
                let go = if t < 0 { 0. } else if worse { 0.05 } else { 1. };
                m[i][i] -= (1. - go) / all;
                m[i][n] += (2. - go) / all;
                if t >= 0 && dy.dist[t as usize] < 0 {
                    m[i][s] -= go / all; // lost, so back to the start
                    m[i][n] += 10. * go / all;
                } else if t >= 0 {
                    m[i][t as usize] -= go / all;
                }
            }
        }
        for c in 0..n {
            let q = (c..n).max_by(|&x, &y| m[x][c].abs().total_cmp(&m[y][c].abs())).unwrap();
            m.swap(c, q);
            let row = m[c].clone();
            if row[c].abs() < 1e-12 {
                return 0.;
            }
            for i in c + 1..n {
                let f = m[i][c] / row[c];
                if f != 0. {
                    for j in c..=n {
                        m[i][j] -= f * row[j]
                    }
                }
            }
        }
        let mut e = vec![0f64; n];
        for c in (0..n).rev() {
            e[c] = (m[c][n] - (c + 1..n).map(|j| m[c][j] * e[j]).sum::<f64>()) / m[c][c]
        }
        best = best.min(e[s]);
    }
    best
}
fn eval(r: &Rm, k: &Kind, rng: &mut Rng, geo: f64) -> Option<(Ev, Option<Dy>)> {
    let t = targets(r)?;
    let f = faults(r, &t);
    if f >= 90. {
        return None;
    }
    let mut c = (f - 0.7).max(0.) * geo;
    if f > 6. {
        return Some((
            Ev {
                c: c + 110.,
                f,
                s: 0,
                th: 1.,
                wr: 0,
            },
            None,
        ));
    }
    let mut dy = match explore(r, &t, k.cap, rng) {
        None => {
            return Some((
                Ev {
                    c: c + 100.,
                    f,
                    s: 0,
                    th: 1.,
                    wr: 0,
                },
                None,
            ))
        }
        Some(d) => d,
    };
    let np = r.p.len();
    let mut goals: HashMap<[u8; 7], usize> = HashMap::new();
    for i in 0..dy.st.len() {
        if dy.win[i] {
            *goals.entry(dy.st[i].d).or_insert(0) += 1
        }
    }
    if goals.is_empty() {
        let left = dy
            .alt
            .iter()
            .map(|a| a[0].count_ones() + a[1].count_ones())
            .min()
            .unwrap() as f64;
        return Some((
            Ev {
                c: c + 80. + 6. * left - (dy.st.len() as f64 / 40.).min(6.),
                f,
                s: 0,
                th: 1.,
                wr: 0,
            },
            None,
        ));
    }
    c += 4. * (goals.len() as f64).log2() + if goals.len() > 1 { 2. } else { 0. };
    let g = *goals.iter().max_by_key(|x| (x.1, x.0)).unwrap().0;
    let o = adj(r, &t, &g).0;
    let cy = cyc(&o, r.n.len());
    let fed: u32 = r.al.iter().flat_map(|a| a.1.iter()).fold(0, |m, &n| m | 1 << n);
    // the loop must reach an altar
    let mut re = o;
    for a in 0..r.n.len() {
        for b in 0..r.n.len() {
            if re[b] >> a & 1 > 0 {
                re[b] |= re[a]
            }
        }
    }
    let mut reach = fed;
    for a in 0..r.n.len() {
        if fed >> a & 1 > 0 {
            reach |= re[a]
        }
    }
    if cy & reach == 0 {
        c += 8.
    }
    let mut lv = r.p.iter().fold(0u32, |m, v| m | 1 << v.o);
    loop {
        let b = lv;
        for e in &r.e {
            if lv >> e.b & 1 > 0 {
                lv |= 1 << e.a
            }
        }
        if b == lv {
            break;
        }
    }
    let liars = (lv & !dy.moved).count_ones();
    c += 5. * liars as f64;
    // every altar input that isn't locked must need work: no idle nodes
    let mut used = 0u32;
    for x in &t {
        for d in 0..4 {
            if x[d] >= 0 {
                used |= 1 << x[d]
            }
        }
    }
    for e in &r.e {
        used |= 1 << e.b
    }
    for v in &r.p {
        used |= 1 << v.o
    }
    c += ((fed | used) ^ ((1 << r.n.len()) - 1)).count_ones() as f64 * 1.5;
    // each altar must be empty for a reason: not all rings
    let w = (0..dy.st.len()).find(|&i| dy.win[i] && dy.st[i].d == g).unwrap();
    for a in &r.al {
        if a.1.iter().all(|&n| dy.st[w].v[n] == 0) {
            c += 5.
        }
    }
    let lost = dy.dist.iter().filter(|&&d| d < 0).count();
    c += (lost as f64 * 0.5).min(8.);
    let er = dy.endless as f64 / dy.turns.max(1) as f64;
    c += 30. * (er - k.maxend).max(0.) + 20. * (k.minend - er).max(0.);
    c += (dy.longest as f64 - k.maxlen as f64).max(0.) * 0.7;
    let mut best = (1e9, 0, 1., 0);
    let mut last = (0, 0);
    for s in 0..dy.st.len() {
        if dy.dist[s] < 1 || dy.alt[s] == [0, 0] {
            continue;
        }
        let same = dy.st[s].d == g;
        let mut q = 3. * (k.turns - dy.dist[s]).max(0) as f64 - 0.4 * (dy.dist[s] - k.turns).clamp(0, 4) as f64;
        if q > best.0 {
            continue;
        }
        let (th, wr) = if same { (0., 0) } else { thinker(&dy, s, &g, np) };
        if k.same && !same {
            q += 5. + wr as f64 * 2.
        } else if !k.same {
            q += 10. * th;
            if wr == 0 {
                q += 6.
            }
            if wr == 1 {
                q += 1.
            }
        }
        if r.al.len() > 1 && dy.alt[s].contains(&0) {
            q += 1.
        }
        let f = if k.fin > 0 { finish(&dy, s) } else { (0, 0) };
        q += 2. * k.fin.saturating_sub(f.0) as f64 + 1.5 * k.fin.saturating_sub(f.1 + 1) as f64;
        if q < best.0 {
            best = (q, s, th, wr);
            last = f
        }
    }
    (dy.fin, dy.sweep) = last;
    if k.luck.0 > 0. {
        // Only worth the time for a room that is nearly good.
        c += if best.0 + c < 12. {
            let l = luck(r, &dy, best.1).max(1.);
            dy.luck = l;
            3. * ((k.luck.0 / l).log2().max(0.) + (l / k.luck.1).log2().max(0.))
        } else {
            12.
        }
    }
    if best.0 > 1e8 {
        return Some((
            Ev {
                c: c + 70.,
                f,
                s: 0,
                th: 1.,
                wr: 0,
            },
            None,
        ));
    }
    Some((
        Ev {
            c: c + best.0,
            f,
            s: best.1,
            th: best.2,
            wr: best.3,
        },
        Some(dy),
    ))
}
fn liar_free(r: &Rm, d: &Dy) -> bool {
    let mut lv = r.p.iter().fold(0u32, |m, v| m | 1 << v.o);
    loop {
        let b = lv;
        for e in &r.e {
            if lv >> e.b & 1 > 0 {
                lv |= 1 << e.a
            }
        }
        if b == lv {
            break;
        }
    }
    lv & !d.moved == 0
}
fn mutate(r: &Rm, rng: &mut Rng, mn: usize, mx: usize) -> Option<Rm> {
    let mut r = r.clone();
    for _ in 0..1 + rng.b(2) {
        let n = r.n.len();
        let fr = r.lock;
        match rng.b(20) {
            0..=4 => {
                let i = fr + rng.b(n - fr);
                let (dx, dy) = if rng.f() < 0.6 {
                    (rng.b(5) as i32 - 2, rng.b(5) as i32 - 2)
                } else {
                    (rng.b(19) as i32 - r.n[i].0, rng.b(12) as i32 - r.n[i].1)
                };
                let q = (r.n[i].0 + dx, r.n[i].1 + dy);
                if q.0 < 0 || q.1 < 0 || q.0 >= W || q.1 >= H {
                    return None;
                }
                let old = r.n[i];
                r.n[i] = q;
                for v in r.p.iter_mut() {
                    if v.o == i {
                        if v.p.0 == old.0 {
                            v.p.0 = q.0
                        } else {
                            v.p.1 = q.1
                        }
                    }
                }
            }
            5..=8 => {
                let i = rng.b(r.p.len());
                let o = r.n[r.p[i].o];
                r.p[i].p = if rng.f() < 0.5 {
                    (o.0, rng.b(12) as i32)
                } else {
                    (rng.b(19) as i32, o.1)
                }
            }
            9 => {
                let i = rng.b(r.p.len());
                let o = fr + rng.b(n - fr);
                let q = r.n[o];
                r.p[i] = Pv {
                    o,
                    p: if rng.f() < 0.5 {
                        (q.0, rng.b(12) as i32)
                    } else {
                        (rng.b(19) as i32, q.1)
                    },
                }
            }
            10..=12 => {
                let a = fr + rng.b(n - fr);
                let b = rng.b(n);
                if a == b || r.e.iter().any(|e| e.a == a && e.b == b) || r.e.iter().filter(|e| !e.lock).count() > 7 {
                    return None;
                }
                let k = if r.e.iter().any(|e| e.a == b && e.b == a) {
                    3 + rng.b(2) as u8
                } else {
                    [0, 0, 1, 2][rng.b(4)]
                };
                r.e.push(Ar { a, b, k, lock: false })
            }
            13..=14 => {
                let v: Vec<usize> = (0..r.e.len()).filter(|&i| !r.e[i].lock).collect();
                if v.is_empty() {
                    return None;
                }
                r.e.remove(v[rng.b(v.len())]);
            }
            15 => {
                if r.e.is_empty() {
                    return None;
                }
                let i = rng.b(r.e.len());
                if r.e[i].a < fr {
                    return None;
                }
                r.e[i].k = [0, 1, 2, 3, 4][rng.b(5)]
            }
            16 => {
                if n >= mx {
                    return None;
                }
                r.n.push((rng.b(19) as i32, rng.b(12) as i32))
            }
            17 => {
                if n <= mn {
                    return None;
                }
                let i = n - 1;
                if r.p.iter().any(|v| v.o == i)
                    || r.e.iter().any(|e| e.lock && (e.a == i || e.b == i))
                    || r.al.iter().any(|a| a.1.contains(&i))
                {
                    return None;
                }
                r.e.retain(|e| e.a != i && e.b != i);
                r.n.pop();
            }
            _ => {
                let i = rng.b(r.al.len());
                if r.fixal {
                    return None;
                }
                let q = (r.al[i].0 .0 + rng.b(5) as i32 - 2, r.al[i].0 .1 + rng.b(5) as i32 - 2);
                if q.0 < 1 || q.1 < 1 || q.0 >= W - 1 || q.1 >= H - 1 {
                    return None;
                }
                r.al[i].0 = q
            }
        }
    }
    for e in &r.e {
        let (a, b) = (r.n[e.a], r.n[e.b]);
        if (e.k == 1 || e.k == 2) && (a.0 == b.0 || a.1 == b.1)
            || e.k > 2 && a.0 != b.0 && a.1 != b.1
            || e.k > 2 && (a.0 - b.0).abs() + (a.1 - b.1).abs() < 3
        {
            return None;
        }
    }
    Some(r)
}
fn lua(r: &Rm, b: &Brd, note: &str) -> String {
    let nm = |i: usize| {
        [
            "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P",
        ][i]
    };
    let mut s = format!(
        "-- {}\nreturn {{\n    name = \"Try\",\n    tile = 16,\n    w = 19,\n    h = 12,\n    altars = {{ ",
        note
    );
    let al: Vec<String> =
        r.al.iter()
            .map(|a| {
                format!(
                    "{{ pos = {{ {}, {} }}, inputs = {{ {} }} }}",
                    a.0 .0,
                    a.0 .1,
                    a.1.iter()
                        .map(|&n| format!("\"{}\"", nm(n)))
                        .collect::<Vec<_>>()
                        .join(", ")
                )
            })
            .collect();
    write!(s, "{} }},\n    nodes = {{\n", al.join(", ")).unwrap();
    for (i, p) in r.n.iter().enumerate() {
        writeln!(s, "        {} = {{ {}, {} }},", nm(i), p.0, p.1).unwrap()
    }
    s += "    },\n    bridges = {\n";
    for e in &r.e {
        let v = via(r, e);
        let m = &v[1..v.len() - 1];
        writeln!(
            s,
            "        {{ \"{}\", \"{}\"{} }},",
            nm(e.a),
            nm(e.b),
            if m.is_empty() {
                String::new()
            } else {
                format!(
                    ", via = {{ {} }}",
                    m.iter()
                        .map(|p| format!("{{ {}, {} }}", p.0, p.1))
                        .collect::<Vec<_>>()
                        .join(", ")
                )
            }
        )
        .unwrap()
    }
    let t = targets(r).unwrap();
    let c = cyc(&adj(r, &t, &b.d).0, r.n.len());
    write!(
        s,
        "    }},\n    shapes = {{ {} }},\n    pivots = {{\n",
        (0..r.n.len())
            .filter(|i| c >> i & 1 > 0)
            .map(|i| format!("{} = {}", nm(i), b.v[i]))
            .collect::<Vec<_>>()
            .join(", ")
    )
    .unwrap();
    for (i, v) in r.p.iter().enumerate() {
        writeln!(
            s,
            "        {{ from = \"{}\", pos = {{ {}, {} }}, dir = {} }},",
            nm(v.o),
            v.p.0,
            v.p.1,
            b.d[i] + 1
        )
        .unwrap()
    }
    s += "    },\n}\n";
    s
}
fn main() {
    let a: Vec<String> = env::args().collect();
    if a.len() < 4 {
        eprintln!("find KIND SECONDS SEED [THREADS] [KEEP]");
        std::process::exit(1)
    }
    std::fs::create_dir_all("out").unwrap();
    let kind = a[1].clone();
    let secs: f64 = a[2].parse().unwrap();
    let seed: u64 = a[3].parse().unwrap();
    let th: usize = a.get(4).map_or(4, |x| x.parse().unwrap());
    let keep: usize = a.get(5).map_or(6, |x| x.parse().unwrap());
    let hs:Vec<_>=(0..th).map(|ti|{let kind=kind.clone();std::thread::spawn(move||{let mut rng=Rng(seed*1000003+ti as u64*7919+12345);for _ in 0..9{rng.n();}let(b0,k,np,free)=base(&kind);let t0=Instant::now();let mut good:Vec<(f64,String,String)>=vec![];let mut tries=0u64;let mut near=(1e9,String::new());
  let nb=if b0.p.is_empty(){b0.n.len()}else{b0.n.len()-free};while t0.elapsed().as_secs_f64()<secs{let mut r=b0.clone();let warm=!r.p.is_empty();for _ in 0..if warm{0}else{free.saturating_sub(1)}{r.n.push((rng.b(19)as i32,rng.b(12)as i32))}for _ in r.p.len()..np{let o=r.lock+rng.b(r.n.len()-r.lock);let q=r.n[o];r.p.push(Pv{o,p:if rng.f()<0.5{(q.0,rng.b(12)as i32)}else{(rng.b(19)as i32,q.1)}})}
   let mut cur=300.;let n=9000;for i in 0..n{if i%64==0&&t0.elapsed().as_secs_f64()>secs{break}let h=if warm{2.}else{5.}*(1.-i as f64/n as f64)+0.25;let Some(m)=mutate(&r,&mut rng,nb,(nb+free+1).min(15))else{continue};let Some((e,dy))=eval(&m,&k,&mut rng,3.)else{continue};tries+=1;if e.c>cur&&rng.f()>=((cur-e.c)/h).exp(){continue}cur=e.c;r=m;if e.c<near.0{near=(e.c,match &dy{Some(d)=>format!("cost {:.1} faults {:.2} turns {} thinker {:.2} wrong {} boards {} endless {}/{} goals {} lost {} longest {} last {} across {}",e.c,e.f,d.dist[e.s],e.th,e.wr,d.st.len(),d.endless,d.turns,(0..d.st.len()).filter(|&i|d.win[i]).map(|i|d.st[i].d).collect::<std::collections::HashSet<_>>().len(),d.dist.iter().filter(|x|**x<0).count(),d.longest,d.fin,d.sweep),None=>format!("cost {:.1} faults {:.2} no win",e.c,e.f)})}
    if let Some(d)=dy{if liar_free(&r,&d)&&e.f<=(if k.same{1.75}else{1.1})&&e.c<(if k.fin>0{7.}else{4.5})&&d.dist[e.s]>=k.turns-(k.fin>0)as i32&&e.th<0.34&&(!k.same||e.wr==0){let s=&d.st[e.s];let note=format!("cost {:.1} faults {:.2} turns {} thinker {:.2} wrong {} boards {} endless {}/{} longest {} last {} across {} luck {:.0}",e.c,e.f,d.dist[e.s],e.th,e.wr,d.st.len(),d.endless,d.turns,d.longest,d.fin,d.sweep,d.luck);let plan=format!("{:?}{}",d.st.iter().zip(&d.win).find(|x|*x.1).unwrap().0.d,r.p.iter().map(|v|v.o.to_string()).collect::<String>());
      if let Some(x)=good.iter_mut().find(|x|x.1==plan){if e.c<x.0{*x=(e.c,plan,lua(&r,s,&note))}}else{good.push((e.c,plan,lua(&r,s,&note)))}}}}}
  (tries,good,near)})}).collect();
    let mut all = vec![];
    let mut tr = 0;
    let mut ne = (1e9, String::new());
    for h in hs {
        let (t, g, x) = h.join().unwrap();
        if x.0 < ne.0 {
            ne = x
        }
        tr += t;
        all.extend(g)
    }
    all.sort_by(|x, y| x.0.total_cmp(&y.0));
    println!("{kind}: {tr} tried, {} kept; nearest {}", all.len(), ne.1);
    for (i, x) in all.iter().take(keep).enumerate() {
        println!("  {} {}", i + 1, x.2.lines().next().unwrap());
        std::fs::write(format!("out/{kind}_{}.lua", i + 1), &x.2).unwrap()
    }
}
