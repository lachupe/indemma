---
id: "FIX.553"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified by shots 2026-11-27: 13709 shows a single N-S trail with no side-exit trail branches at the room."
---

# FIX.553 — Trail rooms draw a crossroads: every side exit of a trail room is painted as trail (13709 runs N-S)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: 2026-11-20 15:45 CET
Commit: b8f1ce9e0, 4647fd52e (Roads 3: _trail_ends() in bake/surface_paint.py)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: a trail room starts a trail only on its marked ways, trail neighbours, the T into a way, else its straightest pair of exits; other exits stay plain walks
Validation: coordinator looked at captures on main 8868f9093 (storage/fix553/13709-play.png, -wide.png, 115023-play.png): 13709 one N-S trail, no crossroads. Pass.
Next action: the user looks (acceptance page)
Blockers / unverified: no census of changed trail rooms

## The report (the user, 2026-11-17)

"Why are the trails, for example in room 13709, making a crossroad, an intersection? The trail actually goes N and S; there should be a straight line."

## Likely cause (land cover session, read from the code, not yet checked on the room)

`bake/surface_paint.py` paints every exit walk between two rooms as a path line (`paint_paths()`; an unmarked walk gets wear 0.075-0.25). Then, at line ~161: "a trail room's end of an unmarked walk is a trail's, fading to the walk at the other room's (115023's trail into the hills round it)": `ka = path_kind_of(ra, way or ("trail" if ta else ""), wear)`. So in a trail-named room (`bake/trail_rooms.py trail_room()`), its side exits to plain field rooms start as full trails too, and a N-S trail room with E and W exits draws a crossroads.

## Wanted (the rule, not a per-room fix)

- A trail runs where the trail goes:
  - between trail rooms (by name, FIX.500);
  - along ROAD-flagged exits;
  - and, where a trail room has only one such neighbour, on to the one exit that continues it (the straightest).
- A trail room's other exits are unmarked walks with no trail end, or faint, or nothing.
- Check 115023 (the case the current rule was made for) still reads right.
- Check how many trail rooms change (a census before and after). Capture 13709 and 3-4 other trail rooms with side exits.

## Stage

Queued behind the street stones work on the land cover track.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The trail is right: 13709 shows one N-S trail with no crossroads. But the whole room's ground is a checkerboard of light and dark grass squares (play-north, play-south, overview), a grid pattern the user would not accept.

Look at: 13709 play-north/overview: the square light/dark grass tiles around the trail

Pictures:
- <storage>/ticket-shots/2026-11-22-b1/FIX.553/13709-play-north.png
- <storage>/ticket-shots/2026-11-22-b1/FIX.553/13709-play-south.png
- <storage>/ticket-shots/2026-11-22-b1/FIX.553/13709-overview.png
- <storage>/ticket-shots/2026-11-22-b1/FIX.553/13709-close.png

Capture rooms: 13709
