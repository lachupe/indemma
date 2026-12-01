---
id: "FIX.341"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 97f7b2473 (2026-11-02) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.341 — Release bake: stage 2 re-solved the surface because the resume key missed
## Goal and scope

Stage 2 of the release/trial bake solved the whole surface again (about 70 s) instead of reading stage 1's kept state. Cause: every surface input hashed equal in both stages except `miniatures` (tools/world_bake.py), built by walking `spaces`, whose order differs after a snapshot restore; surface_resume.canonical() keeps dict order on purpose, so an equal dict in another order gave another key. The surface key also logged no parts on a miss. Fix: `miniatures_of()` builds the dict sorted by room; the surface key is now made of parts (surface_resume.parts_of) and a miss logs which parts changed, like the stamp and mountain keys. canonical() is unchanged.

## Acceptance

- A restored (reordered) `spaces` gives the same surface key.
- A surface-key miss names the parts that changed.
- A release bake's stage 2 reads the surface state back.

## Validation

python3 -m unittest tests.test_bake_speedups.SurfaceResume; one release trial bake, stage 2 log says the state was read back, world files identical to a base bake.

## Decisions and evidence

Finding A in storage/bake-speed-2026-11-01/PLAN.md. Keys seen: 92c9506f487c vs 88c495e6616e.

## Handoff / resume

Updated: 2026-11-01
Commit: branch fix/surface-resume-key
Implemented: yes
Validation: see commit/report
Next action: land
Blockers / unverified: none
