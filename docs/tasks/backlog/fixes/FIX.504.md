---
id: "FIX.504"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.504 — Instance rooms under a higher storey: the frame land's cut covers their floor with flat soil (116948, 116951); the land never stands over a drawn room's floor
## Goal and scope

The user, 2026-11-14, testing on arch at main: "The ground in rooms in instances is still broken, right? At least in room 116948 and room north of it it is still broken". 116948 Beneath the Ruins and 116951 Cold Cellar are underground TUNNEL rooms of storey -1 of the ruined castle's instance (space:dark-entryway, Road to Fornost), standing under 116946 Mouldering Ruins and 116944 Base of a Decrepit Tower.

Not FIX.480's class (that one was the floor terrain: every instance room has one, 0 floorless). Here the floor plate is built, but the frame's baked land (FrameLand, FEAT.231) is drawn over it: with storey -1 shown, the land of storey 0 is cut to CUT_RISE (0.15) over storey -1's floor, and the underground rooms under storey 0 rooms (no footing in the bake, bake/frame_land.py) get the land's flat untextured soil 0.12 to 0.15 over their own floor. Off-screen captures: ~/mume/storage/instance-ground-2026-11-14/before-banner/ and before/ (e-116948-n, e-116951-s: a flat olive sheet instead of the tunnel's floor).

Owned paths: src/runtime/world/frame_land.gd (floors_of(), drawn_heights(), under_floors()), src/runtime/world/instance_surround.gd (the job's `floors`).

## Acceptance

- 116948 and 116951 show their own floor, no flat soil over it.
- Rule: the frame land drawn with a storey shown never stands over the floor of a room drawn at that storey (FrameLand.under_floors()).
- Census over every frame with a land and every storey (tests/instance_floors_smoke.gd, map tier): rooms covered before -> 0.

## Validation

tests/frame_land_made_up_smoke.gd (fast, synthetic: any storey shown, any floor), tests/instance_floors_smoke.gd (map tier census over the shipped bake), tools/quick_gate.sh, tools/handover_check.sh. Client-only: no bake needed.

## Decisions and evidence

Census (tests/instance_floors_smoke.gd on the shipped bake, every frame with a land and every storey shown, the rooms as InstanceSurround gathers them): 165 frames, 5034 rooms; 109 have the land over their floor without the fix, 0 with it. A rougher count straight from data/world/frame_land.bin and the edge rows (python, rectangles to their rims) gave 790 of 3795, mostly 0.12 to 0.15 slivers at the rims of underground rooms; the in-engine count is the contract's. Causes: the cut at the shown storey (underground rooms under a higher room) and some rooms whose column's land the bake solved a storey over their floor (Bree 117689, Angmar 102809). One rule in the client, where the land is drawn, covers both.

Related: FIX.480 (floor terrain census), FEAT.231 (frame land), FIX.449 (rock cap), MAPEDIT.621 (117114, a world room, reported with it).

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: 77697f00b (gated; a docs-only record commit on top)
Implemented: FrameLand.drawn_heights() = the cut + under_floors(); InstanceSurround passes the drawn rooms' floors (FrameLand.floors_of() of its holes) to FrameLand.build_into().
Validation: tools/quick_gate.sh (plain) PASSED on 77697f00b on arch (5 Godot tests: frame_land_made_up_smoke 36 checks; instance_floors_smoke: 165 frames, 5034 rooms, 109 covered without the fix, 0 with it, and 0 floorless; 40 python modules), test_file_sizes OK; handover_check refused only because origin/main moved 37 commits during the 1.5 h slot wait (and the store check that follows). After captures on the branch, headless, no bake: ~/mume/storage/instance-ground-2026-11-14/after/ (arch): 116948 and 116951 show their own dark tunnel floor with its rubble rim.
Next action: the coordinator packages fix/instance-ground (client-only, no bake)
Blockers / unverified: the user's look in the game

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/instance-ground@77697f00b
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 116948, 116951.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: record: landed 12-01 fix/instance-ground; d9075d8a25 FIX.796 surface registry ranks surfaces
