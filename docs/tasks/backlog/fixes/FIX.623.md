---
id: "FIX.623"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.623 — Death-trap skull post buried under the floor at Canyon Trail 6573
## Goal and scope

The death-trap post at Canyon Trail 6573 stands about 13 units below the room's floor (post y -0.86, floor 12.2), so it cannot be seen. Cause unknown: the post's height is not taken from the room's final floor (raised rooms / canyon floors). Fix by rule: every exit and danger post stands on its room's final drawn floor; add a map-wide check that no post is more than a small margin under its floor.

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

2026-11-25 (Special Objects session): 6573 Canyon Trail lies on the canyon's rim: its land runs from -0.7 (the canyon floor) to 12.45, the
figure stands at 12.2 (world_capture --dump-near, now with heights). The north way is the death drop; its post (RoomExits.stand_death_post())
stood at the land under its own spot, past the rim on the canyon floor (post at -0.2). Rule: RoomExits.on_floor() moves a post in towards
the room's middle until the land under it is within POST_DROP (1.0) of the floor the figure stands on (GroundHeight.stand_height()).
After (branch capture): the post at 12.9, standing on the rim in the eyes view. death_post_smoke and exit_marks_smoke pass.
Not done: the map-wide check of every post against its floor (needs a map-tier test that builds every deathtrap's room); a ticket if wanted.

## Handoff / resume

Updated: 2026-11-25 CET (Special Objects session)
Commit: fix/post-floor-623
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: a death post stands on the room's floor (RoomExits.on_floor())
Validation: branch capture of 6573 (post 12.9 against -0.2); death_post_smoke, exit_marks_smoke
Next action: capture 6573 after landing
Blockers / unverified: <explicit, or none>

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 5aa9bcaa1 (2026-11-25) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

RoomExits.on_floor() puts posts on the final floor and death_post_smoke passes per record; only the map-wide look at ways down and secret exits is left.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: RoomExits.on_floor() on main (room_exits.gd:233) puts posts on the final floor; death_post_smoke passes; only map-wide check not done.
