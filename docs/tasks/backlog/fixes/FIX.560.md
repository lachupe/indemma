---
id: "FIX.560"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
branch: "main@8aab442da"
stage_note: "no room to photograph; tests/code on main, nothing to look at: tick Done (shots-no-room-verdicts-1201)"
proven: "2ee3a12a30ec 2026-12-02 test_place_by_hand.py"
---

# FIX.560 — A package's forced spec apply lets an older spec overwrite newer hand lines (castle keep, tent camp, small elven tower lost)
## Goal and scope

Found 2026-11-19 (model census). `tools/land_package.sh` step 4 applied every hand spec the package changed with
`tools/place_by_hand.py apply --force`, and `--force` took every line the spec names, whoever wrote it and when. An older
spec re-applied in a package (re-touched on 11-17 by 28298faf2, which moved front-portal models onto spaces) gave newer
lines back their old form and dropped their models. Owned: `tools/place_by_hand.py` (the rule), `tools/land_package.sh`
step 4, `data/overlays/layout_hand.json` (the restored lines).

## Acceptance

- A forced apply never lets an older spec's line replace a newer one: `--force` takes a line only from foreign work
  (another spec's line, a hand note, at any depth) older than the spec's `who` date or undated; foreign work of the same
  day or later stays and is listed `refused ... (newer: DATE, the spec's DATE)`. `tests/test_place_by_hand.py`
  (`test_an_older_spec_never_takes_a_newer_line_even_forced`, `test_a_newer_hand_note_on_a_specs_own_line_stays_forced`,
  `test_only_foreign_work_of_the_specs_day_or_later_is_kept`).
- A package applies only specs whose content changed (parsed JSON against the package's base: a merge re-touch or a
  89 -> 89.0 reformat is not applied), and names the kept lines in its step log.
- The lost lines below are back as their tickets meant.

## Validation

`python3 -m unittest tests/test_place_by_hand.py`; the rule replayed on the layers before 377468b6c and 6f29ae094 keeps
every line below; `place_by_hand.py check --drift` of castle-gate, tree-trunk, hollow-tree: no drift; `check` of the owner
specs: counts as on main but hollow-tree 2 -> 1 and the glacier's instance crossings (layout_batch 44 -> 46, arrows 66 -> 67:
the exits into the restored glacier instance). Needs the package's bake (hand layer).

## Decisions and evidence

Lines lost in the package applies since 2026-11-10 (each restored from the commit before the apply; each was unchanged on
main since):

| Package (apply commit) | Space | Newer line (owner, date) | Overwritten by (older) | Lost |
|---|---|---|---|---|
| m1118e (377468b6c) | the-entrance-hall-3 | hand-20261116-castle-gate, MAPEDIT.894, 11-16 | hand-20261107-greyflood (MAPEDIT.409), 11-07 | castle instance from the outer gate, model Entrance_Castle_Keep.glb (not restored: retired by the user; replacement pending), front 16421366 east, portal 5x5 at 233,-174, kind keep, 9 added rooms |
| m1118s (6f29ae094) | inside-the-tree-trunk | hand-20261115-tree-trunk, 11-14 | hand-20261107-greyflood, 11-07 | portals (the way in at 247.5,-165), icon door |
| m1118s (6f29ae094) | lair-of-the-termite | hand-20261116-hollow-tree, 11-16 | hand-20261107-greyflood, 11-07 | model Tree_Trunk_Giant_Chamber.glb, front 10215668 south, portal, room 8673328 |
| m1118s (6f29ae094) | stone-walled-corridor-2 | hand note MAPEDIT.231, 11-15 (mapedit/wire-models-1115) | hand-20261031-tower-hills, 10-31 | model Tower_Small_Elven.glb (ks2_tower_small_elven) |
| m1118s (6f29ae094) | a-space-in-eregion-1 | hand note MAPEDIT.904, 11-17 (icons session) on a line of arrows | arrows, 10-10 | model Tent_Camp_Eregion.glb (icons_tent_camp_eregion), icon village, footing draped, portal at 16395797 east, stored frame |
| m1118s (6f29ae094) | the-glacier | layout-batch, 10-17 | arrows, 10-10 | display instance (became miniature), icon path, stored frame |
| m1117j (b036b9bf5) | dwarven-council | mapedit854-rivendell-legend-homes, 11-16 | mapedit8-legend-homes, 10-18 | the owner (evidence) only |
| m1117b (4afb886b8) | abandoned-dwarven-mine-deep | hand-20261031-west-lhun, 10-31 | feat92-hand-round, 10-23 | portal note at 8998838 south (MAPEDIT.194) |
| m1115z (f8a674ce6) | cluttered-tomb | hand note MAPEDIT.524 (relayed 11-07, made 11-15) | hand-20261107-greenway, 11-07 | footing draped |

Not a loss of this class: m1114p4c's hand-20261114-ruined-castles (11-13) took older lines (castle-lonelands 10-09, hand
notes 09-30/10-10), as meant. Seen beside it, not fixed here: same-spec re-applies (arrows, mapedit8-legend-homes,
mapedit28-decaying-tower, ~75 spaces) drop a space's stored `frame`/`parent` that no evidence dates (a forced apply takes
undated fields, as before).

Rule chosen: date order by the spec's `who` (every one of the 179 specs names a date there), not git order or a failing
package: a line's foreign evidence dates it (a spec's line by its owner spec's `who`, a hand note by the newest date it
names); `--force` takes only strictly older or undated work, and a same-day tie stays (cluttered-tomb's hand note was
dated the spec's own day). One path: `newer()` in `tools/place_by_hand.py`; a drift check still compares the full force.

## Handoff / resume

Updated: 2026-11-19
Commit: fix/spec-overwrite (see the branch head)
Implemented: the rule, the package's unchanged-spec skip, nine lines restored.
Validation: unit tests, replay of the two packages, drift and check of the owner specs (above); quick gate on the branch.
Next action: the castle's model: Entrance_Castle_Keep.glb was retired by the user (coordinator, 2026-11-19), so the restored
line has rooms, front, kind and portal but no `model`; the replacement the user picks goes in its line and in
hand_20261116_castle_gate.json. Then the coordinator bakes it in the next package; captures of the castle keep, the Eregion camp, the White Tower.
Blockers / unverified: no bake, no pictures.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Not sure, see my complaints about wrong picks. But may be?

## Check on main 2026-12-01 (goal 3, Stabilize)

The fix landed (1351aa3fa, 9c55b6296; pipeline 03f4b4e14) and holds on main 8aab442da:
- `python3 -m unittest tests/test_place_by_hand.py`: 35 tests OK, the three named ones among them.
- `tools/land_package.sh` step 4 still applies only specs whose parsed content changed ("unchanged in content: not
  applied") and `apply --force` goes through `newer()`.
- `place_by_hand.py check --drift` of castle-gate, tree-trunk and hollow-tree: no drift.
- `data/overlays/layout_hand.json`: every line of the table is there (tree trunk portals; termite chamber, White Tower
  and Eregion tent camp models; the camp's village icon, draped footing and frame; the glacier's instance and path
  icon; the mine's portal; the tomb's draped footing). The castle at the outer gate was moved since by MAPEDIT.816/999
  and MAPEDIT.1298 (front 12314225), which is later hand work, not a loss.

The user's "broken" (2026-11-20) named wrong model picks ("see my complaints about wrong picks"), not lost lines: the
picks are their map edits' tickets. Nothing to bake for this record; set to needs-verification, stage shots, for the
coordinator's look at the rooms above.
(The ticket clean-up of 2026-12-01 had put it back to the open pool when its branch was gone; this check supersedes that.)
