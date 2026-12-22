---
id: "Y.10"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.10"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5590-5623"
closed: "2026-10-29"
---

# Y.10 New side kinds

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5590–5623

- **Y.10 New side kinds** (3.2; M; high): cliff, thorns, wood edge, fence, each a natural line inside the cell.
  Open questions: wanted, or cliffs from the heights only?
  **The user, 2026-10-04:** the hedge-and-gate kind approved: in open country a door the words call a gate, wicket or
  fence (Grazing Land 110579) is drawn as a hedge or fence side with a wooden gate, not a stone arch; town gates stay
  stone. Build it with Y.10's fence kind.
  **DONE on branch soil-y10 (2026-10-04, Map soil), for landing; unseen** (nothing rendered): tools/readings_sides.py
  writes `side_kinds` beside the coarse `boundaries` (cliff 320, wood_edge 450, thorns 396, brush 78, fence 66, scree 63,
  ruin_wall 8; height high 142, low 12; `along` supported, no quote names a part yet) and the hedge-and-gate on 59 door
  sides (fence 57, hedge 2, both rooms of each door); sea edges unchanged (58). A cliff only where the baked land steps
  by 2.4 (482 cliff rows on flat land and 254 on level hills left out) and, when drawn, only where the floors or the
  drawn ground rise 1.0 across it (else the rock band). Drawn by src/runtime/rooms/side_kind_bands.gd through RoomBands' band
  (MapPresentation.side_style() reads `side_kinds` first); the gate is RoomHedges.build_gate() (posts, a railed leaf
  that opens as a door). tests/side_kinds_smoke.gd. Rooms to look at: cliff 110495 W, 4311 S, 262 N; scree 7303 E,
  8774 S; thorns 102010 S, 7300 E; brush 110169 N, 117369 E; wood edge 636 N, 2989 W; fence 2528 N, 99027 E; ruin wall
  116893 S, 9014 W; gate Grazing Land 110579 S / Small Paddock 110582 N.
  - Open questions: the look of each kind (heights, density, the forest pack's fence piece as a rustic post-and-rail)
    waits for the user's eye; cliffs on level hills ("cliff" words, 254 sides) stay the plain rock band: should they
    be scree or a low crag instead? Slopes, banks and hills keep the plain rock band (no kind of their own): wanted?
    Fences in towns stay the town's (FIX.57).
  **The user, 2026-10-04 (after the landing, 5474b060):** the 254 cliffs on level land get a low crag or scree band (a
  broken rock band, scree at its foot, along a natural line, no fake drop); slopes and banks get a soft bank kind of
  their own (a grassy or earthen rise, no rock, height from the words; the land still decides the real drop).
  **DONE on branch soil-crag (2026-10-04, Map soil), for landing; unseen** (nothing rendered): `side_kinds` crag (rock)
  on all 254 cliff sides where the land is level and rock stands (a low band of the kit's outcrops and boulders, 0.7-1.4
  high before the words' height, gaps, tapered ends, scree at its foot; no face, no drop) and bank (hedge) on 76 sides
  whose words say slope, bank, incline, rise, mound, hillside, embankment, escarpment or an earthen wall, not rock, not in
  the mountains, a town or under rock (a mound strip on the drawn ground in the two rooms' ground colour, about 0.6-1.3
  high, uneven top, gaps, no rock, no shadow; left out over a step between the floors). The other kinds' entries are
  unchanged. Rooms to look at: crag 110495 S (Valley Bend), 111551 N (Rocky Plateau), 117849 S (Steep, Hilly Heath),
  112931 E (Hilly Nook); bank 20345 E (Under the Oaks), 122729 E/N (Brushy Dead-end), 117365 N (Depression of Rocks),
  118355 S (Gentle Stream, the bank on the land across). Also the sea cliffs (FIX.69(a) Q2): see FIX.69.
  - Open questions: the look of both (crag height and density; the bank's height, colour against the floor's shader);
    the 482 cliff rows on flat land outside rocky country stay unwritten: crags there too? Cliff words that are
    chasms or drops ("a deep trench", "a vertical drop") are crags on level land as well: fine?

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
