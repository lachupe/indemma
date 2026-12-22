---
id: "FIX.952"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/sides"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.952 — Wooden gate panels drawn as the closed sides of stone walls (105224 Rivendell court, 107263 upper storey)
## Goal and scope

Development pictures new-1205c (<storage>/verify/new-1205c, wide16bake 046365b4b, not judged by a verifier), judged by Cities on 2026-12-06 while checking FIX.922 and FIX.934; the Coordinator asked these be filed.

Seen: 105224 (Winding Building court, Rivendell, an elven stone wall with arch and window posts): the sides beside the north
arch are tall X-braced wooden gate panels set into the stone wall. 107263 (upper storey): every side is the same wooden gate
panels, over a grass floor. A gate or door panel is drawn as a closed side where the wall kit should give stone (or the
room's own wall). Find why a closing piece picks a gate panel (the side kit's choice or the way-side drawer filling a closed
side with a leaf piece) and remove that path; FIX.793's one owner per stretch of side is the place it belongs.

Fact and owner: to look up first (tools/facts.py who); a new row if none

## Acceptance

- No closed side is drawn with a gate or door panel unless the room's words name a gate or fence there; a rule test over the
  side kits' choice, never a room list.
- 105224's court shows stone wall beside the arch; 107263's sides match its building.

## Validation

The rule test; quick_gate; pictures of the named views after the bake.

## Decisions and evidence

Pictures: <storage>/verify/new-1205c/sheets/FIX_922.png and FIX_934.png.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the owner of the fact and fix the cause
Blockers / unverified: the pictures predate nb1206a (bc898b161); recheck on a retake first

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 105224, 107263.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: a233975447 FIX.951-953: gate panels as stone walls
