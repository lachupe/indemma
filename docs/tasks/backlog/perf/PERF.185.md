---
id: "PERF.185"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Shaders track"
topic_plan: "docs/plan/shader-track.md"
verification: {"measurement": "ns per pixel before and after on the weak stand-in and the RTX (the audit's glbench); pixel difference 0 at the water views the worker names; instruction counts by count_ref.py"}
fast_check: "shader_compile_smoke on the three renderers; count_ref.py --compare"
deep_check: "the pixel-difference views and glbench"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
stage: "in-progress"
branch: "perf/185-waves-faded-1222"
worktree: "mume3d-water-185"
assignment: {"session": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-water-185", "branch": "perf/185-waves-faded-1222", "started": "2026-12-22T03:10:01Z"}
---

# PERF.185 — Water works out its waves where they are faded to nothing: far water and the shore's broken line
## Goal and scope

Request: The user, 2026-12-22, verbatim, relayed by the session "Shader": "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops." Found by the session "Shader code audit" (<storage>/topics/shader-audit-1222/findings.md, items 8 and 12); filed by the Shaders track.
Outcome: water draws its waves only where they reach the picture: no ripples where `near_fade` is 0 (beyond about 70 m), and the
shore's `broken` noise only inside the 0.2 m shore band. The same pictures.
Evidence (audit, weak = arch's small AMD chip, ns per pixel; RTX 3060 Ti): S/water.gdshaderinc:25-46 flowing() = 2 x ripples() = 6
noises with slopes; water_reach_body:94-95 calls it twice at any distance although `near_fade` (line 93) multiplies all of it by 0
beyond 70 m; water_surface_body:33-34 the same in every wet room, on Minimum too. Without the waves: river 9.56 -> 3.59, from map
height 7.66 -> 2.01, room water 4.42 -> 0.70, open sea 5.69 -> 2.12 weak; RTX river 0.27 -> 0.13. The last lines of
water_reach_body work out `broken` (1 noise) for every pixel, used only in the shore band.
Excluded: waves from one prepared tiling picture (the audit's 8b): a look change, a later ticket with the user's look.
Constraints: no look change; one noise and hash; no new variant; no implicit derivative moved into a branch that changes its value.

Fact and owner: the water shaders' owner (`tools/facts.py who water`).

## Acceptance

- Waves and `broken` are skipped where their weight is 0, by a branch on a value that is uniform enough not to cost more than it saves
  (measured).
- The same pictures: a river near and far, open sea, room water, a shore, before and after, pixel difference 0.
- Weak-chip and RTX ns per pixel before and after (the audit's glbench), and the water pipelines' compile time.

## Validation

Fast: shader_compile_smoke; the audit's samepic.py on its water scenes. Deep: the pixel diffs above in the track's picture batch.

## Decisions and evidence

- 2026-12-22: filed from the audit by the Shaders track; same picture by construction, to be proven.

## Handoff / resume

Updated: 2026-12-22
Next action: a worker of the Shaders track.
Blockers / unverified: none
