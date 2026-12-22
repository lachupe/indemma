---
id: "FIX.652"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.652 — A house model from another layer shows through the Last Bridge Fortress's underground rooms; a house laid where no house is
## Goal and scope

The user, 2026-11-25, critical and important: standing in Storage Room 5591 (mume:14384935, under the Ruined Tower in space:the-last-bridge-fortress), a house model with a flat roof on a white pad stands in the view, beside and above the cave rock. "It is just added to fill the city. But this is not a city. And even if. It was added on the surface, one layer higher, but somehow it strikes through and manifests itself on this layer."

Two faults, both to fix by rule:

1. **A house where none belongs.** The Last Bridge Fortress is a ruined keep in one instance (courtyard, gatehouse, tower, tunnels, crypt), not a town. No house model belongs in it unless a room's own words name a house. Find which rule laid it (FEAT.271 step 1: houses by kind, step 1 (i) "dwellings by their words get a model where they stand", or a town filler) and why it fired here.
2. **A layer's model drawn on another layer.** A model placed on the layer above (the surface, or the instance's upper floor) is drawn while the player is on the lower layer. Models must belong to the layer of the room they stand for and hide with it, like the room's floor and walls.

## Acceptance

- No house model in space:the-last-bridge-fortress, and none in any place that is not a settlement unless its words name a house; the rule says why, no per-room exception.
- From 5591, 5599, 5592 and the crypt (5606-5613) no model of another layer is seen; a census counts models drawn off their room's layer (0).
- Houses in real villages unchanged (floors_check bar: no floor outside the houses moves more than 0.01).

## Validation

Pictures (CAPTURE_VIEWS=play,wide) at 5591, 5599, 5588 Ruined Tower, 5581 Old Courtyard, 5567 Before the Gate; a houses census before and after.

Capture rooms: 5591, 5588, 5581

## Decisions and evidence

User screenshot 2026-11-25 23:40, main a93e79f18 (houses step 1 landed in s1125p ba95a0e29). Same room as the cave-shell bug sent to Cave the same night (shell rock slabs through built rooms). Candidate rooms on the fortress's upper floors that name a building: 5579 Ruined Gatehouse, 5580 Guard Room, 5638 The Gatehouse's Armoury, 5639 The Second Floor, 5630 The Tower's Second Floor.

## Handoff / resume

Owner: Special Objects, after its current houses step 3 fix (s1125t). Code only on a branch from main, no bake; hand branch+SHA to the Coordinator.

2026-11-26 (worker, fix/batch-a, no bake needed for the look): the "house" was no house row and no model: it was a vacated-cell
mass (MapWindow.build_mass(), "VacatedMass_322_-72_-1"), the closed house with a lid the window stands in a cell a room of the
frame left on MMapper's grid (SpaceNesting.holes()). Rule R1 (2026-10-17) let it stand only inside a settlement, but only in the
world frame; in a space any hole flanked by two INDOORS/CITY rooms was a house. The fortress's tunnels are INDOORS, so the cell
(322,-72) on storey -1 among Damp Tunnel 5593, Tunnel 5598 and the Sloping Tunnel stood as a house whose lid rose through the
land over it, seen from the Storage Room 5591. Fix at the source (tools/found_gd/layout/space_nesting.gd holes()): R1 holds in every
frame (Settlement.settled()), and no hole under its frame's ground (under_ground(): under storey 0 in the world, under
`front_level` in a space) is a house. Census on the shipped layers: 44 holes of places no settlement go (forts, castles, caves, towers, dungeons, farms, lone houses)
(the fortress's 4, one under the land); the towns keep theirs (Bree 17, Tharbad 9, Fornost 7, the Grey Havens 7, the Blue
Mountains' halls 4, Lorien 2); the world's 2 unchanged; no floor moves (runtime only). Guard: tests/rules_build_smoke.gd R1
over every frame. Pictures: storage/tmp/batcha-before (5591) and batcha-652a (5591, 5599, 5588, 5581, 5567): the mass is gone,
the courtyard unchanged.

2026-11-26 (worker, fix/batch-b, the verifier's follow-up; runtime only, no bake stage):
- **The two roofed halls** were no house model and no town filler: they are the lids (MapRoof, WindowRoofs) of the fortress's two
  standing buildings by MapBuildings.key_of(), the tower (5587, 5588, 5630, 5631, 5632) and the gatehouse (5579, 5580, 5638, 5639): their
  INDOORS rooms read roofed, and every roofed group has its lid (2026-10-15); with the body on storey 0 the upper floors are not
  drawn, so each stood as one storey of stone under a whole pitched slate roof. Fix by rule (MapBuildings.ruined(), RUIN_NAMES): a
  building a room of which is NAMED a ruin ("ruin", "ruins", "ruined", "roofless", whole words of the name, not the description) gets
  no lid, in a town's streets as anywhere; its walls and skies stay (Settlements.roofless_building(), the kit), its rooms stand open
  on top as every lidless room. Census (tools/roof_census.gd over the whole map, before/after): 28 lids of 971 go, 83 rooms, every
  one in a ruin of the wild (the fortress's 2, the Ruined Inns 11099 and 118617, Ruins of a Keep 66712, Inside a Ruined Tower 75954,
  the Dunland ruined towers, Temple Ruins 2147, A Ruined Cottage 2227, the Ancient Broken Road ruins, the Fornost-road crypt 116938 by
  its Mouldering Ruins, the Rickety Residence 117589 by its Ruined Kitchen, the ancient temple 120745 by its Ruined Common Room); no
  lid changes key, no village or town house loses its lid. Guard: tests/buildings_smoke.gd (a ruin off a street has no lid, its
  neighbour has; no lid over a ruin on the whole map). Decided by the worker, needs a Fable/user look: the name rule, and the two
  group-wide reads (117589, 120745, where one ruined room of a bigger house takes the whole lid).
- **The brown shards east of the instance** (diagnosis, NOT fixed): a headless probe from 5588 found them to be the instance
  surround's "Rock" mesh (InstanceSurround/SurroundMesh), triangles at 3-10 cells east and south-east of the tower, round the
  ruined temple (5615 group) and the storey-0 tunnel 120210, plus single far skirt triangles. Cause: FIX.640/641 (8a5da0d7d) shows
  the surround in a cave-shell frame and drops a face only where all three corners are nearer a shell room than any other room
  (SurroundField.s_open); outside the frame land's cap what is left are the faces nearer a kept room (the temple, the fortress) and
  the faces straddling that border, cut into loose triangles over the void. Proposed fix at the source: in a frame the cave shell
  draws, the surround draws no rock at all (one owner of a shell place's rock: the shell; its ground is the frame land), or at
  least a face goes when ANY corner is nearer a shell room; either needs pictures of Goblin-town's entrance (the FIX.640/641 case)
  and of this place, which is why it is not landed blind.
- Pictures: none taken. The worker's preview capture (tools/preview_bake.sh --then=capture:5591,5588,5581,5567) was refused at the
  tool prompt; the next worker takes them (no bake: the lid change is runtime, `--no-bake`/the shipped world serves).

2026-11-26 (worker, fix/batch-b2, option C implemented; one sides-step preview bake):
- **Bake** (bake/frame_land.py, schema 3): shell_rock() = points nearer a shell room than any other room over every storey. Every frame of
  the shell's waves gets that plane as bits in the header's `shells` (land or none: 602 frames, 73 with a land, 479 all shell, 50 mixed);
  all-shell frames: the rooms' window only, mixed: SHELL_REACH (20) cells past the rooms. A land's points of it, less a room's own and the
  strip past a mouth (FIX.640), are the new kind SHELL (written ROCK before). The no-land frames were a gap in option C as written; decided by
  Fable, 2026-11-26 (option A: a shells section, has() stays false for shell-only frames, one bake rule, one runtime accessor).
- **Runtime**: FrameLandFile.shell_plane() is the one reader; SurroundField.shell_at() (off the plane = the shell's in a shell frame);
  SurroundMesh drops a face with ANY corner on the shell's rock and draws no skirt in a shell frame; the old partition (SurroundField
  shells/near_shell/near_kept, the hole's "shell" key) is gone; FrameLand draws SHELL as ROCK (FrameLandFile.as_rock()).
- **Guards**: test_frame_land ShellFrame (SHELL kind, planes, round trip); rules_build_smoke check_shell_surrounds() (surround vertices on
  the shell's rock = 0 over every mixed shell frame, every storey; header shell_reach covers MARGIN + TILE); architecture kind
  `surround_shell` (CaveShellFile or a "shell" key in instance_surround.gd / surround_*.gd), allowlist 0.
- **First try lesson**: excluding the mouth strip from the surround's plane drew a black slab in front of Goblin-town's 8438; the strip is
  only the land's exception, the surround's plane keeps it (its way out is its own hole).
- **Pictures** (storage/tmp/preview-mume3d-batchb2/capture, before: storage/tmp/before652, wide+far): 8438 as before (no slab, no raw
  edge); 5114 no floating slabs, the flat sheets top left gone; 5588/5581: the shard band east of the fortress is gone, BUT one flat dark
  T-shaped piece still floats east-south-east of the fortress (5588-wide at x~1090, 5581-wide at x~1090). Not diagnosed (time box): a probe
  shows the fortress's surround still draws ground/rock far out on storeys 0, -1, -2, -3 (kept rooms' surround over the void outside the
  land); the piece is likely the surround round the kept underground rooms of storey -2/-3 (the temple tunnels 120210 group) or a mouth's
  way-out hole. Next: probe which hole the T's vertices are nearest, then decide whether kept underground rooms of a shell frame get
  surround rock past the land at all.
- Fable's parity count (old partition vs plane per frame) was not run.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The user's room 5591 (Storage Room) was not captured, so the mass he saw cannot be checked from his spot. The shots of 5588/5581 show two intact long stone halls with dark pitched slate roofs inside the ruined keep, and loose brown shards float east of the instance in both overviews.

Look at: 5591 play view (the reported spot); the two roofed halls north/east of 5581 and 5588: do the rooms' words name them? The floating shards east of the fortress in 5588/5581 overview

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5588-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5588-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5588-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5588-close.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5581-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5581-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5581-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5581-close.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5567-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5567-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5567-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.652/5567-close.png

## Shards: design decision 2026-11-26

Decided by an Opus adviser (Fable unavailable), 2026-11-26: neither "no surround rock in shell frames" (would bring back
FIX.641's floating slabs by 5114 and a raw edge at Goblin-town's field 9340) nor "drop a face when any corner is nearer a
shell room" (both judges stay alive). Option C: the bake decides once per point who owns the rock. bake/frame_land.py gains
kind SHELL (points nearer a shell room over every storey, today written as ROCK); the runtime surround reads the frame land's
kinds and opens SHELL points (and points off the land's grid in a shell frame), its own shell partition (SurroundField
near_shell/near_kept, the "shell" hole key in instance_surround.gd) is deleted; surround_mesh drops a face with any open corner
and draws no skirt in a shell frame. Guards: test_frame_land ShellFrame; rules_build_smoke census of surround rock faces on
SHELL points = 0; an architecture check forbidding CaveShellFile.owns()/"shell" holes in surround_*.gd. Needs one bake
(frame_land.bin). Pictures before landing: 8438, 5114, 5588 and 5581 overviews. Not implemented yet.
