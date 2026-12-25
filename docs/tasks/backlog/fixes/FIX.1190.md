---
id: "FIX.1190"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Entering an instance draws its walls with its floor, never a bare floor"}
topic_plan: "self"
fast_check: "Enter 102596 headless and read the wall views drawn on the first settled frame"
deep_check: "Enter two other instances cold and warm and check the walls are drawn on arrival"
implementers: ["60a59fa4-9e14-4e7b-9232-08bcdf18b42f"]
landed: "f3768fcbd35d 2026-12-19"
requests: ["6fcf809765c418fcd728598e81e095dd"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1190 — An instance's walls are not drawn for 15 seconds or more after entering (A Nice Garden 102596)
## Goal and scope

Request: the user, 2026-12-16, their install 86c4c606, request 6fcf809765c418fcd728598e81e095dd, room A Nice Garden (102596), verbatim:

> no walls in an instance for like 15 seconds at least. may be not at all

Request picture: <keep>/finds/request-pictures/6fcf809765c418fcd728598e81e095dd.webp (the garden's paved L-shaped floor with its props
on bare grass, no wall on any side).
Outcome: an instance's walls draw with its floor on arrival, every time.
Depends on: none
Constraints: ADR 0234 (one owner a stretch of side; an instance behind a stretch owns it).

Fact and owner: to find (`tools/facts.py who` on the instance's side drawer once the cause is known).

## Acceptance

- Entering A Nice Garden (102596) draws its walls on the first settled frame, cold and warm.
- Two other instances behave the same.

## Validation

Fast: a headless probe entering 102596 that reads the wall views drawn when the window first settles. Deep: two other instances
entered cold and warm.

Named checks: a new test: instance_walls_on_arrival_smoke.gd (to be written by the fix: entering an instance draws its walls on the first settled frame, cold and warm).

## Decisions and evidence

- 2026-12-19 cause (probe on the stored bake, room 102596, frame space:utgbald-s-home): the instance's walls are SideDraw tiles
  from side_chunks.bin, not the room views (their wall shells hold no geometry). SideFill made all 6,477 tiles of the map
  before SideDraw drew any (follow_ring() waited for READY); the instance's 4 tiles were posed and waited 2 s on the test
  machine for the rest of the map (the user's 15 s on the laptop). Walls came late, never on a fill restart until it ended.
- Fix at the owner (src/runtime/world/side_fill.gd, side_draw.gd): the fill runs in waves (16 tiles nearest the body in its
  frame, then twice as many up to 256, each chosen from where the body is then), each wave drawable when made; a dial
  change refills over the tiles shown. The tiles under the body's room upload at once, as the body's room is built at once.
  Probe after the waves: walls 0.6 s after arrival, paced by the stream slice behind the room build; the under-body upload
  removes that wait.
- ADR 0234 not touched: who owns a stretch is unchanged; only when the owner's pieces are drawn.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: fix/1190-instance-walls-1219 @ 1a9b0772fa (split off claude/fix-1190-1097-walls-ways-191e22)
Implemented: SideFill in waves aimed at the body's frame; SideDraw draws any filled tile and the tiles under the body at once;
tests/instance_walls_on_arrival_smoke.gd (fast); docs/current/performance.md paragraph.
Validation: instance_walls_on_arrival_smoke ok (9 checks), side_dial_smoke, side_kinds_smoke, variance_smoke, side_draw_smoke ok
on the test machine; quick_gate on the final SHA: see PLEASE LAND.
Next action: land; then look at 102596 from the south on arrival (capture).
Blockers / unverified: no capture taken; the under-body upload's frame cost on the laptop not measured (one to four tiles).

## Capture

Capture rooms: 102596
Look from the south at the garden's walls on arrival.

## Left open by the review 2026-12-22

The code and the smoke are right by reading. Missing: the picture of 102596 on arrival from the camera stored in request 6fcf8097. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 6fcf809765c418fcd728598e81e095dd)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
