---
id: "FEAT.151"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.151"
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.151 — Ruins and architecture kits: one RuinBuilder (damage profiles, cell-crossing runs, broken kit variants), generated first, a short Meshy list (K1-K11)

## Goal and scope

The user, 2026-10-28: "check what is missing and may be doable: for example, ruins geometry and architecture kits".

The study is in indemma-knowledge/proposals/kits-2026-10-28/: INVENTORY.md, NEEDS.md (22 need families), PLAN.md, and
needs.json with tools/needs_census.py.

Findings:
- Every ruin and architecture piece today is room-scale: a 4-unit wall module, or a prop in a room slot. Nothing runs
  across cells.
- Only the dwarven kit has a ruined variant. About 1,000 rooms the readings mark as ruined or abandoned in other
  cultures draw whole walls: mannish 653, Númenórean 226, elven 158, orcish 109.
- Arnor (Fornost, Tharbad, Weathertop) has no stone of its own.
- The `ruin` look holds only arches and stairs. Every ruined tower is the same Overgrown_Watchtower.
- A damage mechanism already exists in small form: SideKindBands.ruin(), and WallPieces.build_courses() lays stone by
  stone.

Plan: one RuinBuilder reads a spec (shape, height, build, state, damage profile, seed). Its pieces stand segment by
segment on the land. It also cuts kit meshes for broken variants.

| Item | What | Size | Depends on |
|---|---|---|---|
| K1 | RuinBuilder core: spec, damage profile, build_courses() with a top line, line and ring shapes, rubble MultiMesh, rule tests | M | none |
| K2 | Registry `piece` facts drawn through the builder; first Amon Sûl's ring, Fornost's wall with its breach, Ost-in-Edhil's wall | M | K1, FEAT.137 P1 |
| K3 | Tower shell (round or square, storeys, door, slits, stair stub), whole and ruined | M | K1 |
| K4 | Ruined variants of the mannish, elven, orcish and timber kits by cutting (STATE_KITS); the `ruin` side band as a builder run | M | K1 |
| K5 | Rubble fields over a region's cells, out of the walks | S | K1, K2 |
| K6 | Ruined building shell; the `ruin` look for house and hut icons (shared with exits "front wall with one opening") | M | K1 |
| K7 | Ruin, gate and trellis arch looks from the builder (a step of FEAT.143) | S-M | K1 |
| K8 | Palisade and stockade line placer, with a gate gap and a broken state | S | none |
| K9 | Fortress composition and a ruined TownModel state (with FIX.308 step c's hill flank) | M | K3 |
| K10 | Small generated pieces: mound dome, obelisk, dais, basin on pedestal, floor grate, dry well | S | K1 for the well |
| K11 | The Meshy batch after ~2026-11-06 and the user's look at K2 and K3 (NEEDS.md §3) | M | K2, K3, credits |

Meshy list, in order: the White Tower (one model for three places), Orthanc with its ring gate, Dol Guldur, the Iron
Gates of Angmar, the natural rock arch, the grown tree arch, Durin's Stone, the Mirror of Galadriel, and Moria's
statue arch with the Stone Hall statue. Several items from the exits study come off the list, because the builder
makes them.

## Acceptance

- Each rule has a synthetic test: damage profile, line and ring shapes, segment placement with no hang, kit cutting.
- The user looks at K2 and K3 (generated) before K11.

## Validation

Per step, as PLAN.md says; captures off screen only with the user's OK.

## Decisions and evidence

Questions for the user (PLAN.md):
- Q1: should Arnor get a stone kit of its own?
- Q2: one generated shell per ruined tower?
- Q3: moss and ivy by climate?

Not checked: cutting the Meshy kit meshes; their caps may show.

Links: FEAT.137 (landmarks, P6), FEAT.143 (archway looks), FEAT.141 (exits, models), FIX.308 (the Bree icon). The
lore study (indemma-knowledge/proposals/lore-2026-10-28/LORE.md) gives shapes for the icons and set pieces.

## Handoff / resume

Updated: 2026-10-29 CET
Next action: K1, then K2's first three generated ruins for the user's look.

## Refresh 2026-12-22

The list above is older than FEAT.682 (ruin walls and rubble as models, landed 2026-12-20) and ADR 0384 (city houses). K1 as a builder of ruins from code is no longer the first step. Left: which pieces with damage the models do not cover.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
