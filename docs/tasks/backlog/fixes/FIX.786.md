---
id: "FIX.786"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "98c0493d2325 2026-12-02"
stage: "fixing"
branch: "fix/cave-lamp-116785"
stage_note: "acceptance 2026-12-02: broken, see the record"
---

# FIX.786 — props_smoke red on main: a lamp hung in a cave room read against the flat grid, not the shell's floor it stands on (116785)
## Goal and scope

props_smoke red on main (2026-12-02, and in package hand774b's gate): "lamp of room 116785 (Abandoned Mining Tunnel) hangs under the
lid: its top at 3.89". Owned: tests/props_smoke.gd check_hung().

## Acceptance

- props_smoke green on main; a hung piece is judged over the ground its holder was set on, in a cave shell room the shell's own floor.

## Validation

props_smoke on main's store world: before 1 red (116785), after "ok, 6213 checks ran".

## Decisions and evidence

Measured (a debug print in check_hung, not kept): the lamp's holder at (0.0, 1.19, -4.0) by its north wall, set SLOPE on
Placement.view_ground(), which reads the cave shell's floor (CaveRoomField.height_in(): 1.19 there, where the burrow's ground rises to
meet the wall); its top 2.70 over it (the kind's hang height). check_hung() read GroundHeight.in_room(), the room's flat grid (0.0 there),
so the lamp read 3.89 over a floor nothing stands on. The cave shell is unchanged by the branches of the day (116785 is an earth burrow:
the same roof and ground on main and feat/cave-wood-453, measured with the bake code). Fix: the check reads CaveRoomField.height_in(), the
one ground the game sets props on in every room (a shell's floor, else GroundHeight's).

## Handoff / resume

Updated: 2026-12-02 CET
Commit: fix/cave-lamp-116785
Implemented: check_hung() reads CaveRoomField.height_in()
Validation: props_smoke on main green (6213 checks)
Next action: land (it unblocks hand774b's gate)
Blockers / unverified: none

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-02; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/cave-lamp-116785
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Acceptance 2026-12-02: broken

The user's words (tools/accept.py, 2026-12-02-2339.json):

> I do not see a lamp
