---
id: "FIX.834"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.834 — Layout draws a way across another room's closed side (88 walls stand over another room's exit)
## Goal and scope

The layout draws 88 ways of one room across another room's closed side: a side whose own face has no exit, on the line the way crosses.
The bake keeps the wall whole (FIX.532; Fable's call A, 2026-12-03) and lists each pair in side_pieces.bin's header `over_ways`
(side_kits.lay()); T3 skips the listed pairs and the bake prints their count. The player meets a wall where the map has an exit: the way is
walked through the wall. The fault is the layout's (where the rooms are drawn), never the side stage's: the side stage does not fix layouts.

Owned paths: the layout (rooms' positions and sizes: hand specs `tools/place_by_hand/`, the layout pipeline), not the side stage.

Fact and owner: the rooms' drawn rectangles (layout); the wall's owner stays `bake/side_kits.py lay()` (FIX.532), the crossing way's record
`exit.record` (FIX.833: its own one-face record, `over_wall: <wall key>`, the arrow naming the far room, no opening, no leaf).

## Acceptance

- Each listed pair is gone from the header's `over_ways` after its layout change: the crossing way no longer runs across the wall's line
  (the rooms moved or sized so the way's room meets its far room without another room's closed face between), or the wall's room is the same
  place (a twin, the way opened as its own).
- No count in a test: the bake prints the number; T3 keeps skipping the listed pairs.

## Validation

Per pair: the room's layout change by a hand spec (skill indemma-map-edits), `place_by_hand.py check`, the side stage's header without the
pair after the package bake; the whole room judged in pictures.

## Decisions and evidence

- Fable, 2026-12-03, night decisions call A ("THE WALL STAYS"; `<storage>/fable-1203-night/PLAN.md` "Night decisions"): the wall stays whole
  wherever its own face has no exit (86 of the 88; the user on 93651 east: "there is NO exit leading east. Walls are completelly broken"; FIX.532
  holds). FIX.793's stretch sentence is narrowed: a way's opening counts for its own key and the same exit's mirror face, for another key on
  that line only where that key's face has an exit there; never opens a face with no exit. The other 2 open from their own record.
- Measured on the FIX.793 S4a side trial (Cities, 2026-12-03, edges of the S3 trial, over_ways.txt in the storage scratch of the S4a trial): 88 pairs, the 20
  where the crossing way is an edge of two rooms first (the way's both rooms agree, so the wall is the one out of place), then the 68 lone
  ways.
- The coordinator, 2026-12-03 04:25, Bear Market 113272 (pair `113265:west` over `113272:east|113276:west`): KEEP the hand placement under
  General 113256 (a hand line wins; the trapdoor way up is the deliberate link); its four circle ways are bent exits that get the
  exit.record 'bent' marker from FIX.833; no layout change.
- The coordinator, 2026-12-03: pairs `101441:west` and `102847:east` are the storey class (an upper storey's wall counted against a way
  below it), handed to the side stage (Cities); no layout change.
- `112399:south|` over `112397:north|`: unmapped exit, FIX.833 (112397's north is a hidden door flagged UNMAPPED, no far room: its void
  record); no layout line.
- Batch 3 (Fix.834 worker, 2026-12-04, `tools/place_by_hand/fix834_layout_3.json`): the release bake's header on main lists 14 pairs, not
  the S4a trial's 56 (the 32 storey-apart pairs and 36 other one-face rows of the table are no longer listed). Of the 14: 113265 kept (above);
  9 pairs fixed by 8 rooms drawn half a cell (or a quarter: 36324) off the way's face: 11537, 115782, 121065, 123178, 1621, 36324 (both
  faces), 37267, 37921. Left: 5584 south (the user's own MAPEDIT.16 line, the courtyard two cells deep, question below), 17846 north (the
  user's MAPEDIT.340 instance line; a forced apply would overwrite it), 93651 east (the MAPEDIT.1320 sentry-box model sits on the cell, and
  halving the river room 11846 instead would hole the river), 17487 south (the hatch and well stack of 17496, 110064 and 110062 leaves no
  free half cell).

### The 20 crossings by a way of two rooms (first)

| Wall (no exit on its face) | Way drawn across it |
|---|---|
| `101441:west|` | `1637:east|101440:west` |
| `102847:east|` | `102807:east|102808:west` |
| `110147:south|` | `2456:north|110145:south` |
| `113265:west|` | `113272:east|113276:west` |
| `116579:west|` | `2018:east|2025:west` |
| `120176:east|` | `120172:west|120173:east` |
| `120176:north|120177:south` | `120173:north|120174:south` |
| `120176:south|` | `120173:south|120175:north` |
| `1601:south|` | `1591:north|1602:south` |
| `17767:east|` | `5994:east|5995:west` |
| `17768:east|` | `5994:east|5995:west` |
| `17769:east|` | `5994:east|5995:west` |
| `17770:east|` | `5994:east|5995:west` |
| `21428:north|` | `21424:south|21429:north` |
| `6169:north|` | `6166:south|6168:north` |
| `7298:south|` | `7285:north|99911:south` |
| `96169:east|` | `96168:east|96170:west` |
| `96169:south|` | `18450:north|96168:south` |
| `9758:east|` | `9757:east|9759:west` |
| `9758:south|` | `9723:north|9757:south` |

### The 68 crossings by a one-face way

| Wall (no exit on its face) | Way drawn across it |
|---|---|
| `108248:south|` | `108249:north|` |
| `108515:east|` | `3879:west|` |
| `110154:east|` | `105226:west|` |
| `112185:west|` | `112162:east|` |
| `112399:south|` | `112397:north|` |
| `113253:south|` | `113238:north|` |
| `11537:north|` | `11541:south|` |
| `115621:south|` | `114395:north|` |
| `115782:east|` | `123141:west|` |
| `117702:north|` | `117699:south|` |
| `118708:south|` | `118688:north|` |
| `121065:west|` | `122730:east|` |
| `122731:east|` | `121064:west|` |
| `123178:south|` | `123180:north|` |
| `123179:east|` | `123177:west|` |
| `12591:east|` | `12590:east|` |
| `13424:east|` | `13417:west|` |
| `13759:east|` | `13756:west|` |
| `14410:south|` | `14409:south|` |
| `1621:north|` | `108329:south|` |
| `17487:south|` | `17496:north|` |
| `17846:north|` | `95233:south|` |
| `18841:east|` | `102569:west|` |
| `2093:west|` | `2091:east|` |
| `34380:north|` | `102725:south|` |
| `34412:north|` | `34381:south|` |
| `36324:north|` | `37347:south|` |
| `36324:south|` | `37342:north|` |
| `37267:west|` | `37308:east|` |
| `37371:north|` | `37396:south|` |
| `37852:south|` | `37854:north|` |
| `37889:north|` | `37906:south|` |
| `37909:north|` | `37914:south|` |
| `37921:north|` | `37926:south|` |
| `37927:south|` | `37879:north|` |
| `38092:east|` | `38249:west|` |
| `38092:west|` | `38089:east|` |
| `38123:north|` | `38120:south|` |
| `38123:south|` | `38055:north|` |
| `38241:north|` | `119969:south|` |
| `38541:south|` | `37881:north|` |
| `3883:north|` | `3893:south|` |
| `3914:west|` | `3910:east|` |
| `5584:south|` | `5587:north|` |
| `744:north|` | `543:south|` |
| `7910:north|` | `7906:south|` |
| `7991:east|` | `7990:west|` |
| `79983:north|` | `79982:south|` |
| `8011:north|` | `101333:south|` |
| `8012:north|` | `101332:south|` |
| `8015:north|` | `101331:south|` |
| `8015:west|` | `96845:east|` |
| `8046:south|` | `104123:north|` |
| `8054:south|` | `101332:north|` |
| `8057:east|` | `8056:west|` |
| `8057:west|` | `105212:east|` |
| `8060:south|` | `8056:north|` |
| `8063:south|` | `101333:north|` |
| `8064:south|` | `101334:north|` |
| `93651:east|` | `11846:west|` |
| `95287:east|` | `95286:west|` |
| `95287:south|` | `95212:north|` |
| `95355:north|` | `95210:south|` |
| `9557:north|` | `9559:south|` |
| `95936:north|` | `95843:south|` |
| `99009:south|` | `17840:north|` |
| `99010:north|` | `123146:south|` |
| `rest:south/37325#0` | `37392:north|` |

## Handoff / resume

Updated: 2026-12-03 (Cities, filed for the coordinator from Fable's call A)
Commit: none
Implemented: nothing yet
Validation: none
Next action: the coordinator assigns the map-edit session; start with the 20 two-room crossings.
Blockers / unverified: the list is the S4a trial's; re-read the header of the next package bake before editing.

## Answer 2026-12-08

The question: 5584 south: your MAPEDIT.16 line draws the Old Courtyard two cells deep, down to the Tower Stairwell (5587), whose way north climbs to the Tower's Second Floor (5630) across the courtyard's south wall. Keep the courtyard two deep (the wall stands over the stair, the pair stays listed), or draw it one cell deep so the stair climbs over the free cell under 5630?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> I guess its fixed

## Note 2026-12-11 (Track C triage)

FIX.503 (superseded here): its four kit sides with a gap for another room's way (5400 west under 5426's way to 5427, 2217 west, 7298 south, 118094 north) are cases of this class; check them when the listed pairs are done.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: batches b759d174a4 e223f4f506 hand layouts; user 12-08 "I guess its fixed"
