---
id: "PERF.45"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-11-28 08:00 Europe/Berlin
Commit: none (measurement only)
Implemented: nothing
Validation: perf train, see the report
Next action: run 378205475's code on b969d08f1's world (or the reverse) once to split code from data; then find what draws palette_fade without tangents.
Blockers / unverified: the cause.

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. 
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."
