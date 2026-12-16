---
id: "FIX.1093"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
asked_user: "2026-12-16 8ea165195dbc c3b76e05f89bd073 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
landed: "d4307cc19c4f 2026-12-16"
stage: "shots"
stage_note: "landed 2026-12-16; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply"
---

# FIX.1093 — A cave mouth the bake calls water_rock for water before a land room's side floats at the room's floor with no foot (space:a-deep-valley, 8466 north)
## Goal and scope

placement_contract_smoke (map tier), red on fc4dbcdaed and 470966baa1: `space:a-deep-valley icon INTO_FACE: -0.81 over the lowest ground -8.07 and no foot down to it (foot inf)`. The space is a hand-made instance since 105785e430 (2026-12-09, MAPEDIT.1353/1377), entered north from Perilous Path 8466.

Fact and owner: wayin.drawn (the bake's mouth word, bake/planes/mouth_choice.py:mouth_word, record data/world/mouth_seats.json `drawn`); the knob's footing src/runtime/world/model_footing.gd:knob_on_land.

## Acceptance

- A cave mouth stands on the land or the water before its side, never in the air, and no model floats over a foot's worth of air with no foot (placement_contract_smoke at 0 off).

## Validation

placement_contract_smoke by name (about 8 min).

## Decisions and evidence

- Probe (scratch tests/zz_probe_relshape.gd, <storage>/jobs/rs-probe.log): the icon's seat() footing is SINK (drop 7.47), then knob_on_land() places it again INTO_FACE with level -0.81 and foot 7.26, and adds no foot because the icon carries CaveMouth.WATER.
- The bake chose `water_rock` for 8466:north (mouth_seats.json unlaid `water before the side`): water lies in the valley before the side, 8 below the path. BankMouth.build() marks a water_rock WATER, and knob_on_land()'s water branch stands it at the room's floor, "which is its water's surface": true for a room of water, not for a land room with water before its side. The rock hangs at the path's floor over the valley.
- Which owner fixes it is open: the bake gives the water's level for a water_rock before a land room's side (its seat), or the client reads the water before the side (GroundHeight.water_near()) instead of the room's floor. The bake owns the land and the choice, so its seat is the likelier owner (needs a bake).
- Probe 2026-12-11 (scratch, <storage>/jobs/rs2-probe.log): 8466's floor 79.94; the baked water under the rock's middle 75.00, the
  land there 75.29, at its front (the side line) 80.02. The rock's front stands on the path, its body over the valley.
- Owner decided: the bake (wayin.seat / wayin.drawn). Of the six "water before the side" ways only 928 W and 8466 N are dry rooms; the
  rock at the water (tools/entrance_report.py: "a dry room ... the rock with its hole at the bank, at the water") stands at its room's
  floor as its waterline, which holds only where the shore meets the floor. A game reading of the water level would stand 8466's rock
  5 under the path facing the cliff, and still over the river bed with no foot.
- Fix: bake/planes/mouth_land.py: a dry room whose pocket is blocked only by water and whose shore under the first seat lies wholly
  more than OPEN_LOW under the floor (shore_under_floor()) is unlaid "the threshold lies below the floor" (dip), not "water before
  the side"; mouth_choice.mouth_word() then draws the land knob, which ModelFooting.knob_on_land() stands at the floor with a foot of
  rock down to the lowest land. tests/test_mouth_land.py holds it on a made-up valley.

## The user, 2026-12-16: still floating

Request 3a9d2a8173d8ec12105d3e2426206bd7 (install 86c4c606, Perilous Path 8466), verbatim:

> The cave mount is levitating off the northern side of the room

Picture: <keep>/finds/request-pictures/3a9d2a8173d8ec12105d3e2426206bd7.webp (the rock mouth stands over the water on the north side
of the room, with no foot under it). The landing of 2026-12-12 did not hold it; back to open.
## Why the 2026-12-11 fix did not hold (2026-12-16)

The release world of 2026-12-16 still reads 8466:north unlaid "water before the side", drawn `water_rock`. shore_under_floor() asked the
shore strip (the water and SHORE_DRY points of bank round it) for its highest point, and at 8466 the strip reaches the steep bank at the
side line, at the path's floor (80.02 against 79.94), so the water never read as under the floor. The made-up valley had a low bank all
the way, so its test passed.

Fixed in fix/1093-water-under-floor: water_under_floor() compares the stored level of the water's reach (water.json on water.bin's
runs, walked_surface.water_levels(); NaN where the bake wrote no water) over the seat's regions with the door's floor: the highest such
level under the floor by more than OPEN_LOW makes the side a dip, and mouth_word() draws the land knob with its foot of rock. A first
version guessed the level from the lowest dry bank touching the water; the branch review (<storage>/branch-review-1216/fix-1093.md)
showed a dry hollow beside the run, or a sea-mask edge, would make a false dip, so the bake's own level is read instead. The levels
reach lay_once() as `level` through lay_all(); the piece digest includes them. Only dry rooms already unlaid "water before the side"
can change. tests/test_mouth_land.py: a valley's water under the floor (low and steep banks) is a dip; water at the floor stays the
rock at the water; a dry hollow beside water at the floor makes no dip.

Checked on the real land without a bake (2026-12-16, the kept bake of 17:42, step 7's output, lay_all on the two mouths only):
8466:north now reads "the threshold lies below the floor" (dip; reach level 74.0, floor 79.95, 8 water points in its regions);
928:west stays "water before the side" (no stored reach in its regions). Probe and its output: <storage>/branch-review-1216/fix-1093-probe/.
The join passes its own reach levels (`level`, from the same water labels as `wet`) into mouth_land.apply(); water_levels() reads them
from disk only for a standalone run (re-review R1).

## Handoff / resume

Updated: 2026-12-16 CET
Commit: branch fix/1093-water-under-floor
Implemented: mouth_land.water_under_floor() on the reaches' stored levels, walked_surface.water_levels(), the dip reason; unit tests.
Validation: the mouth Python tests (157) pass; the two real mouths checked on the kept 12-16 step-7 world (above). NEEDS BAKE:
placement_contract_smoke stays red until mouth_seats.json is rebaked (8466:north then reads the dip and is drawn `knob`).
Next action: the package's bake; then mouth_seats.json 8466:north reads the dip, and placement_contract_smoke by name.
Blockers / unverified: the drawn knob at 8466 north not seen yet.
