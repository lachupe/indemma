---
id: "PERF.143"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "The forest census counts at most the MaterialLibrary kinds plus a short named list of variants instead of 678 code materials (187 at Play, 498 Bree, 678 forest vs 79 kinds)", "scenario": "The same rooms look the same and no new pipeline compiles while walking"}
fast_check: "Contract check forbids a fresh runtime material per node outside MaterialLibrary (ratchet 0)"
deep_check: "The study probe census before and after; pictures of the same rooms"
topic_plan: "docs/plan/loading-track.md"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# PERF.143 — Share materials: 678 made in code against 79 shared kinds
## Goal and scope

Request: the user, 2026-12-17: "Are there any other parts, that we do not load, preload and fully draw on the main thread? What about all the proceduraly generated models? Can we also prepare them beforehand?" and the standing goal "I want everything to be loaded before we actually let player in"; then, on the study's list: "File all as tickets, go one by one, though start with the minimap!" (the minimap ticket is filed separately; this ticket is the next one on the list, one by one). Plan and earlier words: [the loading plan](../../../plan/loading-track.md). Study: indemma-knowledge `studies/loading-1216/runtime-built.md` (raw runs `<storage>/loading-1216/runtime-built/`; one cold and one warm run of the three-leg tour: halls from room 1, relocation to Bree 117089, relocation to forest 6321; Full preset, Forward+, test machine under a running bake, so main-thread times are a loaded desktop's and the laptop is 2-3 times slower).
Outcome: Materials made in code per node (`material_override` copies) are replaced by shared MaterialLibrary entries, and the variants that must exist are built in the Loading step with the shader warm-up, so a room's build never creates a material. The study counted 187 code materials at Play, 498 after Bree and 678 after the forest, against 79 kinds in MaterialLibrary; each new variant can need a pipeline (PERF.18).
Depends on: PERF.139 (prop prefabs fix much of the per-node material); PERF.18 and PERF.132 are the other session's (shader warm-up): coordinate the variant list with them, do not duplicate the warm-up.
Constraints: ADR 0404 (the Loading step, models and constructed-rooms caches); ADR 0328 (the game reads binary only); ADR 0242 (one start line, the warm-up gate stays); the frame budget's command and transcript priority stays. Forbidden: a hand list of models or kinds (the list comes from the release's asset list and the kind tables), a timing assertion in a test (timings are measured; tests guard counts and states), a raised slice or ratchet, a second cache beside KitLoad/ModelMeshes. Use `MaterialLibrary` as the one place; delete the per-node copy path (one API, contract test that forbids `material_override` with a fresh material in runtime code, ratchet to 0).

Fact and owner: materials: `MaterialLibrary` (79 kinds, shared); the per-node copies live in the prop, side, way-object and room builders. Add the fact row "material variants" owned by MaterialLibrary and have the others call it.

## Acceptance

- In the census at the end of the study's tour the code-material count is at most the number of MaterialLibrary kinds plus a short named list of variants (today 678 in the forest, 498 in Bree, 187 at Play, against 79 kinds), and the count does not grow while walking.
- Every variant the world needs is made when Play opens, with the shader warm-up (the warm-up's gate stays), so a first sight of a prop or room creates no material and starts no new pipeline compile (PERF.18's measure; the study did not time this, the first measurement of the branch does).
- Memory stays within the same size as today (materials are small; report the census).
- The pictures of the same rooms stay the same (colour, roughness, tint).
- Failure case to show: the forest walk with a cold shader cache: no frame names a material or pipeline creation for a room already shown once.

## Validation

- Fast: a contract check forbidding a fresh runtime material assigned per node outside MaterialLibrary (ratchet to 0) and a smoke that the library holds the variants after the Loading step.
- Deep: the study's probe census before and after; pictures of the same rooms; coordinate the shader side with PERF.132/PERF.18.

## Decisions and evidence

- Study inventory row 18: "678 code materials in the forest ... each new variant can need a pipeline (PERF.18)"; option (b) build the variants in Loading with the shader warm-up. Not measured as time; the first step is to measure what creation costs.
- Priority P2: serves goal 5 indirectly, size unmeasured; behind the measured items.
- Related: PERF.139, PERF.18, PERF.132.

## Handoff / resume

Updated: 2026-12-17 (CET)
Commit: ticket only (records/runtime-built-1217)
Implemented: nothing yet
Validation: none
Next action: list the variants by owner; measure the creation cost before choosing
Blockers / unverified: none

## Refresh 2026-12-22

Landed 2026-12-19: 96094b6479. Eight materials made per node are now shared. Sharing the floor's material is ruled out: its 43 values exceed the engine's limit of 16 (docs/plan/performance-track.md). The handoff above ("nothing yet") is older than the landing. Reviewed before landing (the record did not say so): PASS (status board, 2026-12-19). Open: the named check (tests/material_library_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
