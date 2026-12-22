---
id: "FIX.298"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.298"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.298 — The Gulf of Lhun again: rocks in the open sea north of Harlond, the sea's colour line a room too far west
## Goal and scope

The user, 2026-10-26 (relayed by the coordinator): "the gulf of lhun was again broken. There are some rocky formations in the sea north of Harlond. and also the line where water colour differs and divides accessable area from non accessable is somehow at least one room to the west then it should be."

The place: the Gulf of Lhun's two columns of rooms of the sea, 104383-104392 (x 61) and 104370-104382 (x 62), y -75 to -63, north of
Harlond East Gate 1122 (62,-76); their west sides are open sea (sea_sides_hand.json open_sea); west of them no room stands (the deep
sea, FEAT.54).

## Acceptance

- The water that can be entered (the rooms of the sea, calm SEA_COLOUR) and the deep sea where no room stands (DEEP_SEA_COLOUR, strong
  waves) part on the rooms' side: the sea reach's sheet past an open side is drawn as the deep sea (WaterReaches.sea_beyond()).
- No land stands over the sea past an open side of the sea's water (the bake: no point more than SEA_CHECK_OVER over the sea in the
  side's apron, SEA_APRON out and SEA_APRON_END past its ends, other rooms' ground aside; verify and water.json's checks read it).
- instance_sea_smoke green on the shipped data.

## Validation

- tests/sea_beyond_smoke.gd (fast, mapless): the client rule.
- tools/quick_gate.sh sea_beyond_smoke borders_smoke rim_rule_smoke instance_sea_smoke on the Arch desktop.
- Captures (off screen): storage/tmp/lhun-sea/before/, after-client/ (and the trial bake's, below).

## Decisions and evidence

Both symptoms came with FIX.271 (fix/lhun-river-sea), landed in the FEAT.91 combined trial and shipped by the release bake 7574f6012
(2026-10-25 19:02). The fine grids in the store (world/height_fine-*.bin): 2d9ef5aa (e27829914, 12:39) has no land over the sea west of
the gulf; b9fb06fa (7574f6012) and c83e7a1e (df1a60108) have it. The closed-sides landing (8774452b6, lead 1) is not the cause: its rock
masses border a water room's sides toward land only, and the shapes stay with the rooms hidden (captures attrib-rooms, attrib-surround).

- Rocks. bake/open_sides.py: the sea's water runs SEA_REACH + SEA_REACH_NOISE * wander (up to 14 units) past an open side, and no bank
  rises within OPEN_APRON (14) of it. Where the wander is near its top the water reached the apron's end, and the first dry point past it
  took the water stage's bank (water_bake.water_reaches(), "the banks"): its rise reads the signed distance of the river line through
  the gulf's rooms (about 13 units off, SHORE_K 0.2), not the zone's own water beside it, so it stood 2.7 to 3.3 over the sea (the open
  sea lies at the sea's level, -0.2 to 0, within LEVEE_MOST of the water: a bank's land). One point wide, three rows, under every other
  room of the column: the "rocky formations". Located by a probe of the surface sub-stages on the trial's snapshot
  (storage/tmp/lhun-sea/probe/: solve, borders, rivers, drained clean; water has them). On the shipped bake, 11 open sides of the sea
  have land over the sea within 20 units of the side: 65 points, the most 5.96 (104356, the Lhun mouth), 3.33 (104388).
- Why the guards missed it: verify's open-sides check (open_side_faults()) reads 4 units past the side (CHECK_OUT); the spikes stood
  15 out. test_water_bake.py's TheSea lays its land 1.5 under the sea, out of a bank's reach (ok needs land within LEVEE_MOST of the
  level), so the bank never rose there; and its check read one row.
- Colour line. The rooms of the sea are calm SEA_COLOUR, the water where no room stands is the deep sea (FEAT.54). FIX.271 drew the sea
  reach's sheet (water_reach.gdshader) in SEA_COLOUR wherever it runs, and it runs 10-14 units (most of a cell) past the open sides:
  the deep sea began about 0.8 of a cell west of the gulf's west side (captures before/top-lines vs before/water-off/top-lines,
  MUME_WATER=off: without the sheets the deep sea starts at the rooms' side).
- instance_sea_smoke, red on main: (1) its watery-cave check held FIX.70's arrangement (the mouth in the south half of 104383's cell,
  the gulf in the north half), which MAPEDIT.125 replaced on purpose (the mouth small inside 104383, the gulf its whole cell); the
  check now holds MAPEDIT.125's. (2) the sea surround's shader kind (sea_surround.gdshader, format 31) left the shipped warm-up list
  when it was recorded again on the combined trial (9401cabfd); put back.

Rules (by rule, no room hidden):
- bake/open_sides.py SEA_APRON = SEA_REACH + SEA_REACH_NOISE + 6 (20): a side of the sea's water keeps its apron that far, and
  SEA_APRON_END (6) past its ends, out past the side (the same bank stood in the first dry row past a column's end: 104383's south end
  by Harlond, 1.3-2.5 over the sea). The water stage's no-bank apron and zone box, and the planes stage's protection of the apron
  (planes_faces._aprons(), a plate whose water is at the sea's level; never over another room's rect), read it (apron(), apron_box()).
  The check OS.sea_faults(): over the apron from CHECK_OUT past the side, no point more than SEA_CHECK_OVER (0.5) over the sea, other
  rooms' rects and OTHER_RIM (8) round them aside (878's shore by the Lhun mouth, 0.55-0.88, is that room's); in water.json's
  open_sides_over_water and verify's open-water sides. water.json `checks.sea_apron` marks a bake made with the rule (the Shipped test
  reads the apron only then).
- WaterReaches.sea_beyond(): a sea reach's vertex in a cell where no room of the world stands (storeys -1 to 1) is drawn as the deep sea
  (UV.y: DEEP_SEA_COLOUR, the strong waves, opacity 0.98); the line falls on the rooms' side, blended over one lattice quad (2 units).
  The closed-sides rule (RoomBorders) is untouched: no census.

Trial bakes on the Arch desktop (bake/release.sh --run --out, storage/tmp/lhun-sea/): trial-main (df1a60108 as is: verify's
new check flags 18 sides; the spikes at 59.56 reproduced) and trial-fix2 (this branch: verify exit 0, the open-water check 0 sides; 207
fine points in 22 cells differ from trial-main, all round the gulf, the Lhun mouth and the southern gulf 110xxx; the rest of the map
identical). Census of land more than 0.5 over the sea in the sea sides' aprons (the final check): trial-main 18 of 30 sides (the shipped bake
the same land), trial-fix2 0; out past the sides alone (ends left out), shipped 10 sides, 53 points, the most 5.96 (104356).

## Handoff / resume

Updated: 2026-10-26 (CET)
Commit: claude/lhun-sea-1d643d (see the branch head)
Implemented: the sea's apron (bake/open_sides.py SEA_APRON, SEA_APRON_END, apron(), apron_box(), sea_faults(), in_rects(); water_bake,
planes_faces read it); WaterReaches.sea_beyond() and water_reach.gdshader's UV.y (the sheet left out where no room stands);
instance_sea_smoke's watery-cave check to MAPEDIT.125; the sea surround's warm-up kind back.
Validation: tests/test_water_bake.py TheSeaAtItsLevel (the bank reproduced on the old code: 2.58 and 3.5 over the sea; passes with the
rule), 32 pass with test_bridges_under.py; sea_beyond_smoke (fast); instance_sea_smoke and shader_warmup_smoke pass on the shipped
data; quick gate on the Arch desktop (below). Captures (off screen, Arch, ~/mume/storage/tmp/lhun-sea/): before/ (shipped, main),
before/water-off/ (the sheets off: attribution), attrib-*/ (rooms, surround hidden: the shapes stay), after-client/ (the client rule on
the shipped bake), before-trialmain/ (trial of main, the client rule), after/ (trial-fix2 world, MUME_WORLD_FINE, the client rule).
Next action: a release bake (the coordinator's) ships the rocks' half; the colour line needs none.
Blockers / unverified: the user's look; Compatibility/web rendering of the sheet's fade not captured; faint sandy smudges of the
terrain's coast band stay along the rooms' side (the land's own shore blend, as before FIX.271).
Proposed TODO / changelog text: FIX.298: the Gulf of Lhun again: no banks of land in the open sea past the gulf's open sides (a side
of the sea's water keeps its no-bank apron past where its water runs; verify reads it), and the deep sea starts at the rooms' side,
not most of a cell past them; needs a release bake for the land.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
