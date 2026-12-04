---
id: "FIX.889"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "f5ba7603ee01 2026-12-04"
stage: "shots"
branch: "fix/fidget-walk-889"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.889 on a main checkout with a Godot slot"
prove_by: "animation_people_smoke,spammed_moves_gait_smoke,stairs_smoke"
---

# FIX.889 — A fidget playing when a walk starts is not cut: after the walk, Walk loops on the spot until the fidget's timer ends
## Goal and scope

Found while fixing FIX.888 (2026-12-04, stairs_smoke output "... then Walk"): a fidget that is playing when a walk
starts is not cut. When the walk ends, EntityView.stop_moving() -> BodyActions.resume() returns early because `acting`
is "fidget", so the Walk clip keeps looping on the spot until the fidget's own timer ends. The same class as FIX.867
(a gait left running after the walk ends) and a likely cause of what the user saw live, 2026-12-04: "If i spam east,
east, east the char moves to the last room within some 300ms in the city and then stands in the last room "running" on
the same spot (on the horsie)" — FIX.867's fix did not reproduce that gallop headless.

Fact and owner: figure.gait (docs/contracts/facts.json): EntityView.move_path() starts a walk, stop_moving() is its only
end; the fidget is BodyActions' (`acting`).

## Acceptance

- A walk starting cuts a running fidget (or any one-shot that is not a hit, a fall or a transition), so the walk's end
  always resumes the pose; no gait clip plays after a walk ends, whatever was acting when it began.
- A test: a fidget playing, a walk (also on a mount), the walk ends: no gait clip, the rest pose shows.

## Validation

spammed_moves_gait_smoke (extend it), animation_people_smoke; the user's look live (riding, spammed moves).

## Handoff / resume

Updated: 2026-12-04 CET

2026-12-04 (fix/fidget-walk-889): cause confirmed in code -- move_path() played the gait over the fidget without
ending it, so stop_moving() -> BodyActions.resume() returned on `acting == "fidget"`. Fix: BodyActions.yield_to_walk(),
called by EntityView.move_path() as the gait starts (on the mount too: a rider's move_path() is its mount's). Rule: a
walk cuts every one-shot except a transition (move_path() waits for it), "knockdown"/"die" (down, not walked) and a
blow (SWINGS, REACTIONS: the fight's timing and queued swings). Reverse checked: fidgets start only in _process(),
which skips a moving figure; a seated rider's target() is "ride", so it never fidgets. Test:
spammed_moves_gait_smoke fidget_walk_checks() (on foot, mounted with 4 quick moves, no fidget while the mount walks).
Left: a blow's clip is still overplayed by a gait while its timer runs (the walk's end then waits for the blow, under
a second); a one-shot started during a walk does not return to the gait at its end (resume() returns while moving()).
