---
id: "FIX.218"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
legacy_id: "FIX.218"
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 14fbefd7f (2026-10-16) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.218 — Travel camera at an instance's edge: following the character it zooms out and swings away from the border
## Goal and scope

The user, 2026-10-15: "Another bug, the travel or movement camera has an error following a character at the edge of
an instance. It zooms in well, but when you move it zooms out like out and to the side away from the instance border."
Wanted: following the character at or near an instance's border, the camera keeps its zoom and stays centred on the
character while moving. Related: MAPEDIT.12 (the camera kept out of the land), the instance surroundings.

Owned paths: `src/runtime/world/travel_zoom.gd` (TravelZoom.framing(), pull()), `tests/camera_edge_smoke.gd`,
`tests/travel_zoom_smoke.gd`. The camera's lift out of the land (OrbitRig.keep_out(), MAPEDIT.12) is untouched.

## Acceptance

- Walking at or along the edge of a place drawn apart (an instance, a miniature drawn smaller) the pace looks where it
  would in the world: never sideways off the character, never more than MAX_SHIFT_ROOMS behind it.
- The size is unchanged: no further out than the world's framing, still capped at what frames the whole place, the
  rock cap and the room ahead only where the place has ground as before. A small house still frames on its middle.
- MAPEDIT.12's lift out of the land unchanged (camera_keep_out_smoke).

## Validation

`tests/camera_edge_smoke.gd` (map tier, new): the walks 3976 -> 4035 -> 3984 -> 3985 -> 3986 -> 3989 (Fornost's
miniature into the Old Castle), 3877 -> 3882 (the castle's east edge) and 4009 -> 4011 (the Dungeons' south-west corner),
0.45 s a step; per step the bounded framing against the same with the bounds cleared, and the rig's look against the
character across and along the way. `tests/travel_zoom_smoke.gd` bounds checks. One `tools/quick_gate.sh` with
camera_edge_smoke, travel_zoom_smoke, camera_keep_out_smoke.

## Decisions and evidence

Cause: TravelZoom.framing() clamped the view's middle so the view stayed inside the place plus half a room ("the view
kept on it", ab38aaaec, 2026-09-30), and did so after the one-room shift clamp. Near the edge of a place larger than the
view that pushed the middle inwards by up to half the view less the margin: sideways off the character, and behind it
past MAX_SHIFT_ROOMS. The 2026-09-30 changelog noted it ("only the view's middle is held near their edges"). The size
was the world's in every step measured, so the ease out on a walk is the pace as everywhere; the edge-specific fault
was the swing. Also the ground covered was cut to the place, which moved the middle inwards by up to a quarter room.

Fix (adviser, Opus, max effort, 2026-10-15): the ground covered is not cut; per axis the middle is drawn onto the place
only as far as the view takes the place whole (pull(): none where the place is PULL_ROOMS = 2 rooms longer than the
view, all of it where the view takes it whole, faded between, so nothing jumps); the one-room shift clamp is applied
again after it; the "needed" clamp (the character's room and the one ahead in view) last. The old smoke check "along an
instance's edge the view stays on its side of the margin" asserted the fault; it now asks for the world's look.

Headless, adra.xml, before -> after (look off the world's; the rig's look off the character across the way walked):
- 4035 -> 3984 (miniature, rooms of 1.455): look off (0.53, -0.71) -> 0; across 0.48 -> 0.00.
- 3879 -> 116913, 116913 -> 3881 (east edge): look off -5.85 sideways -> 0; across 5.41 / 5.83 -> 0.00.
- 4008 -> 4010: look off -3.52 sideways -> 0; across 3.18 -> 0.00. 4010 -> 4011: look off (8, -10.6) -> 0; across
  10.09 -> 0.00, along -20.8 -> -13.4 (MAX_SHIFT 16).
- Sizes unchanged (e.g. 68.6 / 68.6, 61.1 / 61.1 framed; with bounds = without).
Off-screen (xvfb, Forward+, 1280x800 with the HUD), before/after per step:
`/home/aza/mume/captures-2026-10-15/camera-edge/{before,after}-<walk>-<step>-<room>.png`. Seen: on the east edge
(3877-04-3881) the character stood right of the middle towards the border before, in the middle after; on the Sloping
Path (3976-02-3984) left of it before, in the middle after. Logs: /tmp/fix218-before.log, /tmp/fix218-after.log.

## Handoff / resume

Updated: 2026-10-16 (Europe/Paris)
Commit: branch `camera-edge`, fix 14fbefd7f (gated), this record in the commit after it
Implemented: TravelZoom.framing() keeps the world's middle along a place larger than the view (pull()), the shift clamp
last; tests/camera_edge_smoke.gd (map tier); travel_zoom_smoke's edge checks.
Validation: `tools/quick_gate.sh --map=adra.xml camera_edge_smoke travel_zoom_smoke camera_keep_out_smoke` on 14fbefd7f: "quick_gate: PASSED in 677 s" (tests 6 of 6 passed, none cached; python 2 modules); log /tmp/indemma-gate-955675. Focused: camera_edge_smoke 47 checks, travel_zoom_smoke 68, camera_keep_out_smoke 160, all ok.
Next action: the user's walk: Sloping Path #3976 to the Drawbridge #3986 and along the castle's edges (docs/revision.md).
Blockers / unverified: the user's walk; the ease out on any walk (the pace) is unchanged by design -- if "keeps its zoom"
meant no ease out at all at an edge, that is a separate decision.
Proposed TODO / changelog text: The travel camera stays on the character at an instance's edge: the pace no longer
holds the view inside the place, which swung it sideways away from the border (FIX.218). Remaining: the user's walk.
