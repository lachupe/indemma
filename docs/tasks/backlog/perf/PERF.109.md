---
id: "PERF.109"
kind: "perf"
status: "superseded"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.664"
closed: "2026-12-21"
---

# PERF.109 — The first place built at full speed while the start view still shows: the fill takes whole frames until the body's place is drawn
## Goal and scope

At start the first place's rooms fill at the in-game pace (7-10 ms a frame at 60 Hz) while the player waits anyway. Until the body's place is drawn for the first time, let the fill take whole frames (frames may drop to 20-30 fps behind the start view), then go back to the slice.

Track: docs/plan/room-build-track.md (order, recipe, the bake split rule). Measured in PERF.100.

Fact and owner: none (performance only)

## Acceptance

- The start place drawn in about the fill's work time (about 1.2 s on the test machine at the Halls) instead of 3.5 s.
- No long frame over the long-frame threshold (FrameBudget.LONG_FRAME_USEC) caused by it; after the first place the slice is the normal one.

## Validation

perf_quick at room 85 (loaded_to_settled), the Halls loop, quick_gate.

## Decisions and evidence

The user, 2026-12-12: "write down the plan, performance track. Pass it to the laptop to implement, one by one, in alignment with bake split, after the split is finished." Evidence: PERF.100's measurements, <storage>/perf/quick/2026-12-12-perf100-halls-*.

## Handoff / resume

Updated: 2026-12-12 (Europe/Riga)
Commit: none
Implemented: nothing yet
Validation: none
Next action: wait for the bake split to finish, then take it in the track's order
Blockers / unverified: the bake split (docs/plan/bake-track.md)

## Superseded 2026-12-21 by FEAT.664

Play now waits for the prepared world, so the start place is not filled behind the view. Audit 2026-12-21, reviewed by Fable.
