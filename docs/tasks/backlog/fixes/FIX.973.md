---
id: "FIX.973"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.973 — The split only: the edges port's hidden closure equals the found one on all 149 secret faces
## Goal and scope

From the Bake reshaping coordinator, 2026-12-07 (edges port findings), verbatim:

"Game fault candidate, secret doors: in the edge table the closure a character sees who has NOT found a secret door
("*".hidden on a face's runs) equals the found closure on all 149 faces with a secret exit across the six proof cuts.
Cause as read in the Godot step: the boundary is asked again with secrets hidden, but each door's record is kept from
before, so the second answer never differs; if the game draws `hidden` for an unfound door, an unfound secret door is
drawn as found. NOT yours to fix yet: needs ONE LOOK in the game at an unfound secret door (a picture; the laptop's
shots session does it when sessions restart); the Python port writes what Godot writes today; a fix goes into the
Python owner after the switch."

Fact and owner: the hidden closure of the edge table (`"*".hidden`), the split's Python edges owner; on main the game decides it
(WayObject.is_found, DiscoveryPolicy.secret_found on ways.json.gz secret/cover).

NOT a fault of main (the laptop coordinator, 2026-12-07 10:27, from the bake coordinator's development pictures, sheets in the edit
machine's <storage>/secret-doors-1207/): "on MAIN an unfound secret door looks different from a found one in 4 of 5 rooms (11497 W,
109768 S, 10236 E, 11448 S); main decides it in the game (WayObject.is_found / DiscoveryPolicy.secret_found on ways.json.gz
secret/cover). It is a fault of the SPLIT only (the game reads the baked `hidden` closure and it equals the found one)". The split's
owner fixes it in the edges port before the switch.

## Acceptance

- On the split, the edges port writes the hidden closure from the door records as hidden: an unfound secret door differs from a found
  one in the edge table, before the switch.
- Comparison views: the same rooms on main and on the split, unfound and found (11497 W, 109768 S, 10236 E, 11448 S and the fifth room
  of the sheets).

## Validation

The edges tests of the split's Python owner; the comparison views against main.

## Decisions and evidence

- Not to fix before the look; the Python port writes what Godot writes today.
- 2026-12-07 10:27: the look is done (the bake coordinator's pictures): main draws an unfound secret door apart from a found one; the
  fault is the split's edges port alone. Owner: the split's owner.

## Handoff / resume

Updated: 2026-12-07 Europe/Riga
Commit: none yet
Implemented: nothing
Validation: none
Next action: the split's owner fixes the edges port before the switch
Blockers / unverified: none on main

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: Split-only fault; the new bake is now main (2bc4da5203); commits 8eb332c91d, db21e98aef touch it
