---
id: "FIX.972"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.972 — Possible stale-input hole: bake/mouth_water.py opens three data files no input key carries
## Goal and scope

From the Bake reshaping coordinator, 2026-12-07 (edges port findings), verbatim:

"Possible stale-input hole on main: bake/mouth_water.py:31 opens three files itself: data/overlays/readings_water.json,
data/overlays/readings.json, data/world_overlay.json ("later wins"). No other file under bake/, tools/world_bake.py or
tools/planes_faces_stage.py names them, so no input list or piece key may carry their bytes: an edit to a water reading
or to the overlay may not wake the stage that reads them (planes, by the port worker's reading) = "small map edit, wrong
bake". YOURS after shell-joined-floor, Python only: show where mouth_water's result is keyed and whether those three
files' bytes are in that key; if not, they become hashed inputs of the stage that reads them, with a rule test ("a stage
whose code opens a data file lists it"). data/world_overlay.json has one designated writer, never written from a
worktree: this is only about READING it into a key."

Fact and owner: <to read: the stage that keys mouth_water's result>

## Acceptance

- Where mouth_water's result is keyed is shown, and whether the three files' bytes are in that key.
- If not: they are hashed inputs of the stage that reads them; a rule test holds that a stage whose code opens a data
  file lists it.

## Validation

Python tests; quick_gate.

## Decisions and evidence

- data/world_overlay.json is only READ into a key, never written from a worktree.

## Handoff / resume

Updated: 2026-12-07
Commit: fix/bake-input-reads 33b1996a4b, landed in 9c186b2af7 (package nb1207e)
Implemented: every data file a bake stage reads is an input of the bake's key; a part-summed file is read only through its key's
selector; the readings' light and materials layers remade for bake/sky.py's read
Validation: the branch gate (184 s); package nb1207e's preflight and bake on 9c186b2af7
Next action: verify on the next package: a changed data file a stage reads wakes that stage
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: landed 9c186b2af7: 567bf0d1f0, a6f900bb11, 33b1996a4b; needs-verification only.
