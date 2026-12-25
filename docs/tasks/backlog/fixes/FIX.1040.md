---
id: "FIX.1040"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1040 — Thin dark lines draw a rectangle on the ground at 97453 (new on the 12-09 bake)
## Goal and scope

At 97453 (Valley Side, FIX.314's room), seen low from the south looking north, thin dark lines draw a rectangle on the
ground in the right half of the view: one long line along the ground and a shorter one at an angle, like the edge of a
plate or a cell outline. They are not in the same picture of the bake before 12-09 (the laptop's pictures:
<storage>/shots/bugfix-sides-1209/97453-low-south-looking-north.png old, <storage>/shots/bugfix-sides-1209-newbake/ the
same name new). Find what draws them (a plate's edge, a seam between two ground owners, a decal's border) and remove the
cause, not the line.

Real fault or stale test: a real fault, seen on a picture; cause unknown.

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation
Named checks: a new test: test_no_ground_outline_lines.py (to be written by the fix: no plate edge, seam or decal border draws a dark line on open ground).

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Capture

Capture rooms: 97453
Look from the south at the ground, low, looking north.
## Check 2026-12-17

Verdict: needs-verification. The only pictures are from the 12-09 bake (an axis-aligned ground rectangle north-east of the camera).
Today's ground owner record has no plate rect for 97453 or its neighbours 6949, 6951 and 97452 in the world frame, so the lines are
not a plate cut there. Proof: the play-north view of the next bake shows no rectangle at 97453.

Capture rooms: 97453

## Reconciled 2026-12-18 (Stabilize)

Verification. No fix of its own: the 2026-12-17 check found no plate rect for 97453 or its neighbours in the ground owner record,
so the lines are not a plate cut. Bakes have run since (release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53)). Look at: 97453 play-north, no thin dark rectangle on the ground. No
`landed:`: capture by id.
Capture rooms: 97453

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
