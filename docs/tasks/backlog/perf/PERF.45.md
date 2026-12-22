---
id: "PERF.45"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "fd44b902fb67 2026-12-05"
proven: "cfadf43da9c4 2026-12-05 test_measured_land.py"
closed: "2026-12-05"
---

# PERF.45 — Frame time +55 % since s1127p (dev tools + FEAT.364): 48 to 75 ms median on Full, always on
## Goal and scope

The perf train of 2026-11-27/28 (arch, `tools/perf_tour.sh --mode=gpu --preset=full`, 1 cold + 3 warm per point) found one always-on
regression: main after package s1127p (378205475: dev tools, Tracy zones, gdlint; FEAT.364 geometry editor retired) runs the tour at a
median frame of 74.8 ms against 48.4 ms on b969d08f1 just before it (+55 %); walk 20.6 → 13.7 fps, p99 194 → 340 ms, frames over 50 ms
1056 → 1264. Every later landing moves Full by under 1 ms; switching every new Graphics row off does not bring it back (≈ 60-70 ms).
Find the cause and bring the tour back to about 48 ms (with the sky).

## Acceptance

- perf_tour Full median frame on main within 5 % of b969d08f1's (48 ms, same machine, same method), or the remaining cost named and accepted by the user.
- End-of-tour draws/primitives back near 187 / 28 k, or the new geometry explained.

## Validation

perf_tour.sh `--mode=gpu --preset=full`, 3 warm runs, before and after; same method on both sides (default Mobile was used for these numbers).

## Decisions and evidence

- Report: `~/mume/storage/perf/train-2026-11-27/report.md` (tables, commands); logs commits.log and presets_foliage.log there; raw runs ~/mume/storage/perf/tour/runs/*cm-*.
- Bisect points (Full median ms): 7b4085032 41.1 · 8a809f9d6 40.4 · b969d08f1 48.4 (sky, FEAT.375) · **378205475 74.8** · f5ac0b121 73.8 ·
  67841b234 74.5 · 27b29af54 75.0 · bd96e36ff 75.7 · e1b3fb820 75.0. Between b969d08f1 and 378205475 only s1127p landed.
- With it: end-of-tour draws 187 → 749 and primitives 28 k → 830 k in all 15 Full runs from 378205475 on, never before; and a new
  godot.log warning: palette_fade.gdshader used on a mesh without tangents (palette.gd faded walls, map_roof lids).
- Not Tracy: no checkout that ran lists mume_tracy in .godot/extension_list.cfg; Prof is one static-int check per call when off.
- The Laptop preset on main draws normally (187 / 33 k at the end) and runs 64 ms: the extra geometry depends on a Full setting.
- Not yet split: s1127p's code or its release bake's world data (63a9f38e9: world.json, manifest.json).

### 2026-12-05: the cause — the "before" commits ran without land (measurement artifact)

- Every bisect run at 7b4085032, 8a809f9d6 and b969d08f1 (12 runs) logs `Cannot read res://data/world/height.bin, or it
  does not inflate to the 6578272 bytes world.json says` (LayoutPipeline's land stage, a warning only): those worktrees held a
  world pack that did not match their world.json, so the world surface never loaded and the game ran with no land. Every run
  from 378205475 on (and e1b3fb820, run between them) read it. s1127p's code touches no render path.
- Per leg, b969d08f1 → 378205475: Bree road draws 526 → 770, prims 507 k → 836 k; Trollshaws 184 → 181 (unchanged);
  Mirkwood 566 → 752, 2.50 M → 2.92 M. The `total` line's 187 → 749 is an artifact of its median over the pooled frames of
  three legs (Trollshaws was the middle before, Bree after); the Laptop preset's "187 / 33 k" is the same artifact.
- So the +55 % is the land's own cost, not a regression. The 48 ms target was measured on a world without land.
- Fix of the class (branch perf/45-full-draws): `HeadlessWorld.require_land()` stops a measuring tool whose load has no fitting
  land (perf_tour.gd through long_frames_probe.gd, perf_probe.gd for perf_quick --room); tests/test_measured_land.py with a
  ratchet (tests/measured_land_ratchet.json, 11 tools still unguarded, only falls).
- What Full costs over Laptop today (main caa14ee00, Mirkwood leg, Mobile, off screen; draws / prims, median of the leg):
  Full 745 / 3.05 M; Laptop 500 / 0.44 M; Full with sun shadows off 523 / 1.35 M; tree shadows off 656 / 1.62 M; small props
  near 711 / 2.82 M; land low 742 / 3.03 M. The sun's shadow pass is most of it, tree shadows "all" ~1.4 M prims of that.
  Frame times of these runs are not usable (the test machine was busy); a quiet-window run is needed for ms.
  Raw: `<storage>/perf/perf45-1205/` (notes.md, runs/).

## Handoff / resume

Updated: 2026-12-05 Europe/Berlin
Commit: branch perf/45-full-draws
Implemented: the cause found (no land in the "before" runs); measuring tools refuse a world without land, with a ratchet test.
Validation: per-leg reading of the 2026-11-28 runs; draw/prim reads on today's main per Graphics row; tests/test_measured_land.py.
Next action: the user accepts the land's cost as the reason (acceptance's second branch) and the ticket closes; the Full
preset's shadow cost (tree shadows "all") belongs to PERF.50's frame budget, measured in a quiet window.
Blockers / unverified: frame times in ms of the row runs (machine busy).

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. 
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."
