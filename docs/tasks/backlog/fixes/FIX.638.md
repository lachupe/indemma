---
id: "FIX.638"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Fix 637 twilight"
implementers: ["Fix 637 twilight", "fd712138-7c73-4c6f-90d3-3db67da0901c"]
stage: "in-progress"
branch: "fix/637-twilight-1223"
worktree: "hungry-cray-27da40"
assignment: {"session": "fd712138-7c73-4c6f-90d3-3db67da0901c", "name": "Fix 637 twilight", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "hungry-cray-27da40", "branch": "fix/637-twilight-1223", "started": "2026-12-23T16:23:14Z"}
---

# FIX.638 — Stray bright lines in the night, dawn and sunrise sky
## Goal and scope

Seen in the showcase mood captures (2026-11-24): thin bright straight lines cross the sky at night, dawn and sunrise (rooms 2434, 3373, 7646; best seen in images 01-04 of keep/showcase/images/moods). They are not stars or clouds. Owned paths: the sky drawing under src/runtime.

## Acceptance

- No straight bright lines in the sky at any hour, weather or season.
- Stars, moon and clouds are kept.

## Validation

Captures at hours 0.0, 5.2, 6.5 at 2434 and 3373, looked at full size. Quick gate.

Named checks: a new test: test_sky_no_straight_lines.py (to be written by the fix: the sky shader draws no straight bright line at any hour, weather or season).

## Decisions and evidence

Found by the coordinator while taking the showcase pictures; not yet traced to code.

## Handoff / resume

Updated: 2026-11-24 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: reproduce with the captures above
Blockers / unverified: none

## Capture

Capture rooms: 2434, 3373
Capture views: far
Capture set-up: #hour 0
Capture set-up: #hour 5.2
Capture set-up: #hour 6.5
Look from the south at the sky at night, dawn and sunrise.
## State 2026-12-17 (old-bugs batch 10): needs a picture of today's main

The four showcase pictures named (keep/showcase/images/moods/01-04) are top-down play views with no sky in frame. The only straight
bright lines in them are in 03-sunrise-greymtn.jpg (7646), top right: four thin gold strokes with arrowheads crossing at one point,
lying over the land north-east of the player, not in the sky. 01, 02 and 04 show none. Not traced to code; the sky files
(sky_dome.gd, sky_model.gd) are unchanged since 2026-12-01 apart from moves.

Wanted: today's main at 7646, hour 6.5, the showcase's play view (the strokes north-east of the room), and at 2434 a low view with
the sky in frame at hours 0.0, 5.2 and 6.5. If the strokes at 7646 remain, dump what stands there (world_capture --dump-near) to
name the node; if the sky views show no lines, close as gone.

## Note 2026-12-23

Traced from the original picture (keep/showcase/images/moods/03-sunrise-greymtn.jpg, 7646): the bright strokes are ExitLines (src/runtime/world/exit_lines.gd), the wanted map lines for exits that jump (docs/current/map-layout.md, 'Exits that jump across the map'; the user in FEAT.501 speaks of the yellow lines used in the normal view). They match in form (short level stub at each end, arrowhead) and colour (brightest pixel 224,184,123; token map_exit_line #dbba78 is 219,186,120). They lie over the land; no sky is in frame, and no such line was seen in 01, 02 and 04. Reading sky_dome.gdshaderinc found no term that draws a straight line; that was not checked in a drawn picture. They stand out at night because exit_line.gdshader is unshaded and takes nothing from the hour. No code changed. Proposal: close as not a sky bug; dimming the lines at night would be a new wish.

## Note 2026-12-23

Independent review (opus, 2026-12-23, code read at bb212dadbf): HOLD, for missing evidence; no sky bug found. Agrees that pictures 01-04 have no sky in frame and that the only long bright strokes (03, 7646) are very likely exit lines (form, colour, code; not a node dump). The sky shader has no term that draws a thin straight line, by reading; it changed on 2026-12-22 (eccca6616d, 0fd64ccbf5, bb7a0d51a7), so older pictures do not cover it. To close: pictures of today's sky, a low view at 2434 with the sky in frame at hours 0.0, 5.2 and 6.5, and the showcase's play view at 7646 at 6.5. No lines in the sky: close. Pictures are asked of the coordinator together with FIX.637's.
