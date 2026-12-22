---
id: "FIX.499"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
superseded_by: "FIX.798"
owner: "unassigned"
covered_by: "FIX.798"
closed: "2026-12-12"
---

# FIX.499 — A cliff, scarp or hill the room's words name is not drawn, while the panel claims it is (Drawn/Missing disagree)
## Goal and scope

Filed from the user's mapedit requests of 2026-11-13 (imported 2026-11-14) as one class instead of one fix per room.

Evidence: MAPEDIT.652 (3481: 'room desc literally states CLIFF NORTH. Drawn fact claims DRAWN CLIFF NORTH. Where is it?'), 653/655 (3480/3479 scarp north), 704 (5555 sheer cliff northern bank), 705 (5557 steep cliff west), 661 (4925 'where is the HILL the room name states'), 674 (104195 hills surround), 646 (4318 area misread). Also 117803 Foothills (east/south cliff drawn as flat, DISAGREE).

## Acceptance

A cliff/scarp/hill the words name is drawn (a face or a rise of the stated kind on that side), and the panel's Drawn line only claims what is drawn. Count of sides whose words name a cliff/scarp while the drawn side is flat, before -> 0 (the room-record census has the disagree keys); test for any map.

## Validation

quick_gate; the count on a preview world.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: none (filed by the ThinkPad lead from the mapedit intake)
Next action: count on main's world, find the cause, fix as a class; the listed MAPEDITs close with it

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 117803 Foothills: east and south are flat ground with boulders, no cliff; the record has no fix (Commit: none).

Look at: 117803-close

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/FIX.499/117803-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.499/117803-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.499/117803-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.499/117803-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Panel fix landed (ae3ecfe30: Drawn line claims only what is drawn) but the class acceptance (a named cliff/scarp/hill is drawn) is not met: verification 2026-11-15, 117803 east and south still flat ground with boulders. Owner: other: sides/heights (cliff drawn from words). Table: docs/tasks/triage-stale-1130.md.

## Covered by FIX.798 (2026-12-02)

This defect is one case of root-cause ticket FIX.798, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.798's proof must cover: when FIX.798 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it; covered by FIX.798); not re-verified by picture. Triage evidence: covered_by: FIX.798; verification 2026-11-15 failed at 117803; no fix commit
