use std::{env, fs, time::Instant};
fn part<'a>(d: &mut &'a [u8]) -> &'a [u8] { let n = u32::from_le_bytes(d[..4].try_into().unwrap()) as usize; let p = &d[4..4 + n]; *d = &d[4 + n..]; p }
fn ints(p: &[u8]) -> Vec<i32> { p.chunks_exact(4).map(|c| i32::from_le_bytes(c.try_into().unwrap())).collect() }
fn run(w: &str, ops: usize, mut job: impl FnMut() -> i64) { let mut best = f64::MAX; let mut s = 0; for _ in 0..301 { let t = Instant::now(); s = job(); best = best.min(t.elapsed().as_nanos() as f64); } println!("Rust {:<12} {:8.2} ns an op  answer {}", w, best / ops as f64, s); }
fn main() {
    let all = fs::read(env::args().nth(1).unwrap()).unwrap(); let mut d = &all[..];
    let (x, y, z) = (ints(part(&mut d)), ints(part(&mut d)), ints(part(&mut d))); let te = part(&mut d).to_vec(); let ef = ints(part(&mut d)); let dir = part(&mut d).to_vec(); let b = part(&mut d).to_vec(); let (tf, t, ns) = (ints(part(&mut d)), ints(part(&mut d)), ints(part(&mut d)));
    run("room", ns.len(), || { let mut s = 0i64; for &n in &ns { let n = n as usize; s += (x[n] + 3 * y[n] + 7 * z[n]) as i64; for k in ef[n] as usize..ef[n + 1] as usize { s += (dir[k] + (b[k] & 1)) as i64; for &g in &t[tf[k] as usize..tf[k + 1] as usize] { if g >= 0 { s += (te[g as usize] == te[n]) as i64; } } } } s });
    run("flood", 3000, || { let mut seen = vec![0u8; te.len()]; let mut q = vec![ns[0]]; seen[ns[0] as usize] = 1; let mut h = 0; while h < q.len() && q.len() < 3000 { let n = q[h] as usize; for k in ef[n] as usize..ef[n + 1] as usize { for &g in &t[tf[k] as usize..tf[k + 1] as usize] { if g >= 0 && seen[g as usize] == 0 && q.len() < 3000 { seen[g as usize] = 1; q.push(g); } } } h += 1; } q.iter().map(|&g| g as i64).sum() });
    run("scan", te.len(), || te.iter().zip(&z).filter(|(&a, &l)| a == te[0] && l == 0).count() as i64);
}
