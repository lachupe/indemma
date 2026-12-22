---
id: "FIX.442"
kind: "fix"
status: "done"
priority: "P1"
area: "bake/land"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.442 — Instances vacate cells and the bake leaves hollows and emptied sides
## Goal and scope

When a room leaves the world frame for a local space (an instance), the bake keeps its cell as a hollow and the hedge facing it as `emptied`. Seen: Alkarambar's two cells became a closed hollow 7.2 m deep (release verify "1 unsaid hollow (286.5,-172)"); A Dark Plunge left The Great Causeway 12139's south hedge with no piece; the Underground Sluice 12340 stays a lone rapids room beside the hidden village it belongs to. MAPEDIT.528, 530 and the Sluice line of 531 were pulled for this. The user says instances "will be a very common case".
Rule (bake): a vacated cell is plain land (the neighbours' course, or the entrance model's footprint when the hand gives one); a side facing a vacated cell is a side onto land (laid, never `emptied`). Phase 1 of docs/current/plan-landscape-2026-11.md.

## Acceptance

- A room moved into a space leaves no hollow and no emptied side (contract test on a made-up map).
- MAPEDIT.528, 530 and the Sluice line of 531 are redone in one batch afterwards (Follow up) and verify clean.

## Validation

Contract test on a made-up map; release verify shows no unsaid hollow at Alkarambar; side census row of 12139 south.

## Decisions and evidence

Source: storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md finding 1 (high); fable-reading-v2-application-2026-11-11.md R6 (the vacated cell is the same footprint pass as a plinth). Owner: P2.2 for the rule, then Follow up for the redo. Phase: 1 (bug fixes now), ahead of FEAT.210.

## Handoff / resume

Updated: 2026-11-10 (Europe/Berlin), P2.2 FIX.442 worker
Commit: branch fix/vacated-cells (ready to land; not landed)
Implemented: one rule, `bake/spaces.py vacated_cells()`: a storey-0 cell a room of a space (not realised) left, that no room of the
land takes and that has a land room among its eight neighbours (a footprint over it included). The land reads it in world_bake laid()
(`spaces.lay_vacated()`, `vacated_levels()`: the neighbours' mean floor, seated on the land past SEAT_LIMIT as a footprint is; a room's rect, a gap's ramp or
a footprint laid first wins); write_stage names the cells in heights.json `vacated`; the planes stage (PlanesContext.vacated_cells,
`spaces.cells_mask()`, the footprints' hold) keeps every neighbour's side-fact strip out of them and holds them at the laid land where nothing else holds; the
side pass (`faces_vacated()`) lays a one-room course whose pieces all fell again from 1 unit into the vacated cell, never `emptied`.
The Small Farmhouse regression is fixed at its source, for any pass: the planes join (tools/planes_join.py) runs `pits.fill()` again
after the banks and the side land (the last passes that raise land), so a pit whose rim any pass closed is filled whatever dug it.
That late fill holds the decks, the open sides and the doors' thresholds only where whole (`doors.whole_mask()`, what `doors.faults()`
reads): the banks' coarse door rect took the farmhouse door's eased edge, which reached into the pit, as an outlet. Chosen over "a
drop's tail enters a vacated cell only where it drains lower": that is one case of one pass; the late fill covers any closed rim.
Contract tests: tests/test_vacated_cells.py (made-up map, 8 tests; `Pits`: a drop beside a held cell, its rim closed later, leaves no
unsaid hollow). Docs: bake-pipeline.md stage 3 and the bake map's `planes` row.
Validation (preview from the write stage on the kept trial, MAPEDIT.528+530 applied temporarily in a scratch worktree, reverted and
removed): `bake/pits.py` on the output: 0 unsaid (before: 1, (47,-50.75) 5.1 deep); the late fill filled that one hollow only
(32 points, the most 4.26) and nothing else on the map. Captures storage/tmp/vacate-capture-2/{648,649,12343}-{play,wide}.png: the
farmhouse and the temple stand on level land. Tests: test_vacated_cells, test_side_pieces, test_world_bake, test_side_listing,
test_side_compose, test_bake_rules, test_banks, test_pits_reach, test_river_banks, test_mountain_banks, test_inside_doors: OK.
- MAPEDIT.528 is not this class: 12139:south| faces the world river room 99343, no vacated cell. On main it kept one cover piece over
  open water; the instance's door model (front "95761 north", at 278,-169.72 in the river under the causeway) changes the land under
  the bridge and that piece falls (`emptied`, still in the preview). Its redo should pick another front, or a FIX for water-bank
  sides with no dry land (outside this ticket).
Next action: the coordinator lands it in a package (needs bake: land stage 1 and 2 from solve, planes, sides); then Follow up redoes
MAPEDIT.530 and the Sluice line of 531 (528 waits for its own fix above).
Blockers / unverified: 531 (the Sluice) not previewed; no full trial bake (the package's).

Capture rooms: 12139, 12340
Wide round 2026-12-03 (Fable review): NOT closed. Two facts to reconcile: (a) tools/world_bake.py:721 calls lay_vacated() inside laid() (land_stage), and data/world/world.json reports vacated_cells_laid: 550 of heights.json's 857 vacated cells; (b) Cities (12-03, the exits3 T10 chase) found side_pieces' world["vacated"] was only set by the standalone main() path, never by the bake's extras(), so the side pieces never saw the vacated cells. Status stays open until the owner shows which pass lays what.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): main commit 3654e2ccf: FIX.442: the planes join fills pits again after the banks and the side

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: vacated_cells in bake/land/land_lay.py; 404e139b18 FIX.860 side stage reads vacated cells
