# 0042 — The bake decides how a door looks; the game decides only its state
Status: superseded by 0493
Date: 2026-11-09   Decided by: the user
Tags: doors, bake, architecture   Tickets: FIX.443, FIX.448

## The user's words
> Bake should decide how the door looks, which frame etc it is, which material. This might be part of the study data etc. Game and runtime decide the STATE of the door. open, closed, locked, bashed, broken whatever

## Decision
Door kind, frame, material and size are decided by the bake and stored in its entrance record. Client code only builds the
recorded leaf and changes its state (open, closed, locked, bashed, broken). No door-look decisions in client code.

## Why
"The bake decides once" ([0041](../0041-bake-decides-every-side.md)); door leaves were still chosen from room words at runtime.

## Consequences
`tests/test_no_client_door_look.py` forbids client door-look deciders (ratchet to 0).

## Sources
The coordinator's notes, 2026-11-09 and 2026-11-11.
