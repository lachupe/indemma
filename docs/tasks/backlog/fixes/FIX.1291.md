---
id: "FIX.1291"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "House Kit"
verification: {"visual": "The same wall encloses each room before and after entry. Its inner lining uses the intended material at consistent scale. A real opening keeps its reveal, clear passage and single leaf where applicable."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Exercise both normals and room order, an unowned neighbour, a partial wall and a cut wall in the lining fixture."
deep_check: "Orbit the Small House, Pony and stable from both sides, enter, leave and return. Check bare arches, door targets, lintels and opacity."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit"]
stage: "in-progress"
branch: "fix/house-release-1221"
worktree: "mume3d-fornost-tharbad"
stage_note: "Main a6577f6e0f includes measured footings, threshold alignment, shared partition visibility, sealed plot slabs and validated roof grouping. Verify against post-bake data and original room views. Full coverage and legacy fallback checks remain open."
assignment: {"session": "01a290a3-bbc2-75e1-8f13-df40e1108778", "name": "House Kit", "machine": "archalpha", "worktree": "mume3d-fornost-tharbad", "branch": "fix/house-release-1221", "started": "2026-12-21T01:26:06Z"}
track: "House kit track"
---

# FIX.1291 — Bree shared walls carry both room finishes across openings and cutaways
## Goal and scope

House Kit chat, 2026-12-20. “Make a proper plan, create the tickets and start working on the root causes in Bree.”
Bree shared walls carry both room finishes across openings and cutaways. See [goal 9 and its verification order](../../../plan/house-kit-track.md#prototype-roadmap).
Depends on FEAT.633. Cases include MAPEDIT.1479–1481, 1484–1485 and 1489.
Capture rooms: 117690, 117078, 117081

Fact and owner: side_pieces.kit_batches in bake/side_pieces/kit_batches.py and side.stretch_owner in bake/side_pieces/side_stretches.py.

## Acceptance

- The same wall encloses each room before and after entry. Its inner lining uses the intended material at consistent scale. A real opening keeps its reveal, clear passage and single leaf where applicable.
- Preserve other cities and the Fornost entrance. No rollout or release from this work.

## Validation

Fast check — Exercise both normals and room order, an unowned neighbour, a partial wall and a cut wall in the lining fixture.

Deep check — Orbit the Small House, Pony and stable from both sides, enter, leave and return. Check bare arches, door targets, lintels and opacity.

## Decisions and evidence

[ADR 0439](../../../adr/0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) applies.
The prototype at 204b121891 separates roofs and restores ground openings. It still shows coarse rear surfaces and uncovered special plots.
Each linked player report needs separate evidence. A passing fixture alone leaves visual acceptance pending.

2026-12-20 local prototype. 801140e38c carries the lining onto continuous closed retaining faces. a20ad56494 removes the second model door 2.5 m behind Sapo’s working leaf. 066c4e4c51 distinguishes timber frames from plaster and street paint. 113 structure checks passed. The Pony has an open way, the stable has two arches. Inspect both directions and the rear wall in pictures.

2026-12-20 engine work, local prototype. 51dd0658c8 and 43d4ab2f58 join matching wall and lining panels and restore framing. 88920287b6 returns window entrances that have only an unused model suggestion to the wall stage. 72 way and 216 seat, wall and fit tests passed. Grand Hall 117667 north requires fresh side data before scene acceptance.

2026-12-20 local engine prototype. f5b71e7e77 checks both openings against the actual working leaf, rejects a stale width and rejects an open arch retaining its old door. The default four offline round trips also test the leaf triangles at calf, torso and head height across 0.60 m of passage. Separate checks for furniture and the rest of the swing arc remain.

2026-12-20 local prototype. 413cc564dd keeps the active area before the room drops its side facts. A real offline check originally found no way in the indoor furniture area even though travel worked. Reserve indoor plank swing depth by leaf count. Seven round trips at 66bf3f9443 pass 435 checks, including 33 sampled swing poses against the available prop bounds. See storage/house-seven.log. Room and model meshes use separate tests. Draw-only terrain and instanced meshes still need image review.

2026-12-20 local prototype, pending review. 1b17b8ce82 shares the exit flag between leaf selection and allowed states. Four arch readings and three hedge gaps in the installed map currently suppress closable leaves. Six synthetic cases reproduced that conflict. d105efdcd4 seats paired openings on shared fractional frontages. Replaying the inn plots removed the 5.32 m discrepancy. The two Hummock Lane doors and inn passed 258 offline checks on the existing data. The remote courtyard route failed ten physical checks, logged at <storage>/house-lane.log. Regenerate and recheck both fixes before acceptance. Keep the courtyard layout issue separate.

2026-12-20, local prototype a7ed1c322c. Planned wall runs now use one geometry for the two faces, independent of legacy panel transforms. Two different floor elevations split the support into two half-depth faces. A controlled test at the Pony caught a lateral displacement of one metre. The 45 current plans still specify plaster for every lining. Per-room finish variation needs further work.

## Handoff / resume

Keep open for visual verification, independent review and the user’s prototype check. See the [walkthrough](../../../plan/house-kit-track.md#bree-overnight-work-2026-12-20).

### First local repair, 2026-12-20

Prototype 801140e38c. All 49 plans specified plaster inside. Exterior material had been reused on 60 room interiors, 31 of which differ. The refreshed export changes only the lining field. Mixed ground linings in one future design require per-room mapping before export.

At 117690 north, the neighbour ground is 3.4 m higher. The existing face reaches from −0.25 to 3.4 m above the room floor. Four 4 m wall spans close the side. The loaded frame now shows one bank with the planned plaster layer. It keeps its original geometry. A possible recess where it meets the upper wall still requires a matched visual comparison.

Focused checks passed in tests/test_bree_crowns.py (4), structure_dial_smoke (94), side_kit_lining_smoke (24), doorway_openings_smoke (174), and the loaded Small House probe (3). See storage/house-face.log and storage/house-pos.log. No bake or broad test run. Keep open. Check the original camera, return visit, partial walls, the Pony and stable before visual acceptance.

## Check 2026-12-22 (House kit)

Checked at f2ebdd82b3: fixed in code and baked data, nothing seen in the game yet. Closes after one look on the landed build (view in the House kit capture list).

## House kit check 2026-12-30

Stays open: the fix c2274ff553 is on main, but the ticket asks for the user's own prototype check and a look on the landed build. Neither is recorded.

## Note 2027-01-01

Closing review 1 Jan on main b23d4ebf76: code and data hold, tests green. Missing: one wall seen before and after entry and from both sides, and the user's check of the prototype the ticket asks for.
