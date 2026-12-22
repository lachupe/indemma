---
id: "FIX.628"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.628 — Black blocky models in the Grey Mountains (7645, 7642)
## Goal and scope

Black blocky models stand on the map at 7645 Grey Mountains and 7642 A Road through the Grey Mountains (captures 2026-11-24). Identify the node and source (an untextured gem, rock piece or prop) and fix the cause.

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

2026-11-25: the black blocky model at 7645/7642 is the icon of space:barracks (the Dark Tower, entered by 7642 north): the dark keep
(Entrance_Dark_Keep.glb, painted black, DoorLook.dark_keep() for a dark_tower icon on a wide footprint), set by a hand line of 2026-09-26
from the room's name. Its words say a fortress of Rhudaur in grey stone that orcs took (7874 Dark Tower, 7875 Watchful Tower), so the hand
row now draws the installed grey Stone_Watchtower (`model`, icon tower). The dark-keep rule itself stays (the user, 2026-10-07).
Branch capture of 7642: a grey round watchtower with its stair to the road.

## Handoff / resume

Updated: 2026-11-25 CET (Special Objects session)
Commit: fix/pictures-b
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: space:barracks drawn as Stone_Watchtower
Validation: branch capture of 7642 play
Next action: capture 7642 after the landing bake
Blockers / unverified: <explicit, or none>

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: e2bd3dae9 (2026-11-25) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Landed e2bd3dae9 (2026-11-25), nothing reopened it; a picture of the model choice per place is left.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: ticket note: landed e2bd3dae9 (2026-11-25), nothing reopened it (ticket cleanup 2026-12-01).
