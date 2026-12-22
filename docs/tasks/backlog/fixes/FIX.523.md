---
id: "FIX.523"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.523 — Rivendell exits drawn wrong: Stairway 8050's stairs, archway and terrace
## Goal and scope

The user, 2026-11-15, on Stairway 8050 (Rivendell, the Last Homely Home), with a picture: "file a ticket about the exits in
rivendell." Picture: `keep/finds/user-pictures/2026-11-15-rivendell-8050-stairway.webp` (beside the repo, in keep/).

8050's words: "The stairs continue up to the third floor and down to the ground floor. A carpeted hallway extends east from
here, while a wide terrace of white stone, probably marble, opens to the south. A white, graceful archway leads towards
another section of the Last Homely Home in the north." Exits: north, east, south, up, down.

What the picture shows:
- **Up:** a bare grey wedge with steps on one face, standing free in the middle of the floor. It is not a stair in the white
  stone house, and it leads to nothing.
- **Down:** a hole in the paved floor beside the wedge, showing green ground under it. There is no stairwell, walls or rail.
- **North:** the white archway stands in the north wall, as its words say. But a flat tan slab floats in front of it, not on
  the floor and not part of the arch.
- **Between rooms:** low panels of rough white stone (triangle patterns) cross the floor at an angle. They do not line up with
  any wall or exit. They may be FIX.516's mirrored kit pieces (landed 2026-11-14); check on a bake with it before anything else.
- **South:** the panel reports "Missing: wide white terrace south". The south exit leads onto the same grey paving as
  everything else.
- **East:** the carpeted hallway is not visible as a way east.

Scope: how Rivendell's (an indoor/outdoor house of white stone) exits are drawn. That covers stair ways up and down inside a
building storey, the archway's threshold, and the terrace. Check other Rivendell rooms (the hallway 5091 the user went to
first is in another area) for the same kinds before fixing one room. By AGENTS.md principle 1, fix the drawer, not 8050.

## Acceptance

- 8050's up and down are drawn as one stair inside the house, rising from and dropping to its floor, matching the house's
  stone. No free wedge and no bare hole.
- Nothing floats before the north archway; the way north passes through the arch.
- The south exit opens onto a white terrace; east shows a hallway with carpet.
- No panels cross the room off any wall line.
- The same holds in the other Rivendell rooms with stairs and archways (a rule test over the class, not over 8050).

## Validation

Rule tests for the drawer that is fixed. Then a quick_gate. After landing, tools/verify_tickets.py capture of 8050 and two
other Rivendell stair rooms, judged against the words above.

## Decisions and evidence

Filed from the user's picture only; no diagnosis yet. First step: check which of the five oddities remain after FIX.516's
landing (the panels), then find which drawer makes each way (stair, archway threshold, terrace).

## Handoff / resume

Updated: 2026-11-15
Commit: none
Implemented: nothing
Validation: none
Next action: diagnose with an off-screen capture of 8050 on current main
Blockers / unverified: whether the panels are FIX.516's kit pieces

Epic: FEAT.272 (exits down and up), 2026-11-17

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 8050.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: FEAT.272 epic; feat/rivendell-house-kit landed 11-29; check vs FIX.516 panels; none found direct
