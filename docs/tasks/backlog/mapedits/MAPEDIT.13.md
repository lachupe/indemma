---
id: "MAPEDIT.13"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.13"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "587-610"
closed: "2026-10-16"
---

# MAPEDIT.13 The Great Gates (17903) out of the Moria instance, over Threshold of Moria in the world

## Current triage

2026-10-10 gate miniature and bake supersede old world-storey layout; current stair, Discovery and presentation acceptance remain.

Evidence: ["TODO.md:587 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 587–610

- **MAPEDIT.13 The Great Gates (17903) out of the Moria instance, over Threshold of Moria in the world** *the user,
  2026-10-05*: "the room 17903 should not be part of moria instance, its outside and should be visible in the terrain
  (The Great Gates' facts, exits, words and the wanted layout: docs/history/todo-done-2026-10.md.)
  **Done 2026-10-08 (worker "mountains"; captures-2026-10-08/mountains/mapedit13-*-before/-after.png).** By hand and by the area's own
  tool: `"also": ["mume:15422782"]` out of the Moria area's `place` (data/world/pandora_areas.json), its section of
  data/overlays/pandora.json written again by `tools/pandora_place.py --area=moria` (the space's rooms without it;
  nothing else of the section differs), and a hand entry there: position (389, -155, storey 1) in the world, over
  Threshold of Moria. Held: the room is the world's, the Threshold's way up meets it, its door west is the way into
  the instance (MapLayout.side_door(): member 34061), Moria keeps its 1,371 rooms (redhorn_pass_smoke;
  tests/pandora_case_moria.gd says so now, and pandora_areas_smoke knows the room as `released`). found.json wants
  its refresh (the space a room fewer). **Not done, seen:** from the Threshold and the dale the Gates is NOT drawn:
  in the world a storey over the body's is never drawn, so "visible in the terrain as upper room" holds only
  standing in it (U, FIX.114); the Threshold stands in a pit 13 deep (the bake's order, MAPEDIT.8 c); standing in
  the Gates a flat dark slab lies west of it (FIX.114).
  **2026-10-10, the East Gate as one miniature on the ledge (branch east-gate-miniature; docs/great-gates.md, "As built
  (2026-10-10)")**: the user, "I would create a miniature with the gate room and stair room, on the ledge" and "Raise
  16435 to ~79". The hand miniature gate:hand:great-gates (scale 1, `stands: anchor` on the road 16292) holds the
  Threshold (east 10 m, 61.6) and the Gates' terrace (west 6 m, 66.2, up the marble stair); 16435 owns its whole cell
  again; the gate model 11. **Open:** the land's bake (package 6) with the new inputs (16435 at least 17.5 over the road,
  16265 13; the old terrace's facts, climb and drops gone): until then 16435 stands at 69.7, under the gate's top (77.2).
  Not looked at: the walk on the stair (about 44 degrees: the Threshold's 10 m squeeze its run), Discovery, pictures.
  **Baked 2026-10-10 (package 6, p6-the-bake):** 16435 70.8 -> 79.3 (over the gate's top, 77.2), 16265 71.0 -> 74.8;
  the road 16292 61.8; 16350 and 17903 out of the bake's table (the miniature); elevation_smoke no longer raises 17903.
  Not looked at in the game.

## Handoff

### 2026-10-15 night-mapedits (batch night/mapedits: MAPEDIT.29, 23, 7, 18, 11, 6, 13, 19, 10)

Status then: needs-verification. Nothing left to edit: the gate miniature gate:hand:great-gates (stands: anchor on 16292) and the package-6 bake
(16435 79.3 over the gate's top 77.2) are on main. great_gates_smoke and redhorn_pass_smoke ran in this batch's gate.
For the user's eye: from Threshold of Moria (16350) walk up the marble stair west into The Great Gates (17903) and
back (the stair is about 44 degrees); look at 16435 standing over the gate; the Gates' door west into Moria; and the
same walk with Discovery on. Undo: none (no entry changed).

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.13.
Pictures: MAPEDIT.13-16350-play, -16350-low, -16350-wide, -16350-eyes, -17903-play, -17903-play-w, -17903-side, -17903-eyes-w, -17903-eyes-e, -16435-play.
Reading: mostly right: the gate and porch at the top of the marble stair in a niche of the ridge, the ridge over the gate. Looks wrong: 16435 is a flat-topped square block of rock with straight sheer sides beside the gate (-16350-low), the "kubrics monolith" look; the niche's sides are straight; first person west from 17903 shows dark rock slabs and a grey floor, no doors in sight (the eye may stand inside the porch). These are the bake's land and the gate model's placing (code/bake), not a data edit. Discovery mode not pictured (needs a profile).
Status then: needs-verification (the user decides whether the block of 16435 is acceptable). No edit; undo: none.

### 2026-10-16 bake-mapedits, round 2 (the user's answers of 2026-10-15; same branch, one combined bake)

After merging main (aaccd26c4) into the branch; the bake into data/world and tools/found_refresh.sh as the integrator's delegate (restamp: the same land). Pictures off-screen (xvfb-run, Forward+, shipped layers) in /home/aza/mume/captures-2026-10-15/bake/.

Asked with this bake: Atop a Lofty Peak (16352) stands as a square block about 13 over its land from the
raised-room step; the land should rise to it. Tried: a raise east of A Steeply Rising Ridge (16437) covering 16352's
cell (`through`), which stood the cell's land at 77-81 from 68; the block stayed the same (MAPEDIT.13-16352-play and
-from-east, -raise-tried): its straight faces stand against the rooms round it (16353 and 16363 at 61, 16437 at 73),
rooms, not land, so the bake cannot lay land up to it. Taken out again (no change shipped; -before/-after are the same);
left for the client (how a room raised over its neighbours draws its sides, FIX.115/FIX.121's kin).

### 2026-10-15 code-mapedits (batch code-mapedits: MAPEDIT.13, 25, 26; branch worktree-agent-a6bb10c2b0f258f05)

Correction of the eye reading: the flat-topped square block with sheer sides (-16350-low, -16351-s) is NOT 16435. It is Atop a Lofty Peak (16352, cell 389,-157, floor 81.5), south of 16351 (69.3), the cell south of the gate's. 16435 (79.25) is a rounded snowy top over the gate (-16435-play), joined by slopes to 16434, 16436 and 16265, as asked ("higher then the gate").
Change: the first-person eye. The body stood at 17903's middle, inside the gate's porch (the model, size 11, front 0.7, reaches about 1.7 m past the eye), so looking west it saw the porch's inside. Hand `place` `spot:player` at [6.2, 0.5] on mume:15422782 (17903) in data/overlays/spaces.json (with a note): the terrace's east part (the room is 0.375 of a cell, so about 2.3 m east of the middle), before the doorway between the porch's pillars. A first try at 3 m north stood behind the north pillar (a dark wall). The gate, its size and front are unchanged (a smaller front would bring it back to 16435's cliff foot).
Not changed, recorded:
- 16352's block is MapElevation's solve raising the peak 13.08 over its land (68.4) so that it stands over A Steeply Rising Ridge (16437, 76.9) it is up from; a raised room has no shoulders (may_ease()), and its north and east sides are cliff sides (a wandering cut) of 12.2 and 19.9. The honest fix is the land's: the bake should lift the land at 16352's cell to the peak (about 81.5; south 16353 61.5, east 16363 61.6, north 16351 69.3, west 16437 76.9), so that the land itself is the peak and not a raised plate. Turning on the tall-falls trial for one area was advised against (FIX.121: not to be enabled silently; seams at the area's edge).
- The niche's straight sides: the faces forced beside a `stands: anchor` space (MapRoomView.steps_across()) stand on the cell's lines; GroundEdges.cliff_side() does not see them (MapElevation.across() does not carry the forced face, and cliff_room() refuses the miniature's two-room cell), so they get no wandering cut or toe. A code follow-up: one helper for the anchor face used by both, cliff_room() accepting a room of a stands-anchor space, the toe's reach held clear of the gate. Ground code (ground_edges.gd, map_room_view.gd, terrain.gdshader's cut), its own scope.
Adviser (opus): move the body, not the gate; 16352 to the bake, not the tall-falls trial; the niche's fix is ground code, its own change.
Pictures (off screen, xvfb, Forward+ on the RTX 3060 Ti, noon, the user's overlay as committed) in /home/aza/mume/captures-2026-10-15/code/, each `-before`/`-after`: MAPEDIT.13-17903-eyes-w (the doors in sight between the pillars), -17903-play-w, -17903-eyes-e, -17903-play, -17903-side, -16350-play, -16350-low, -16350-wide, -16350-eyes, -16435-play, -16351-s (new view, orbit 180 0.3 45: 16352's block south of 16351, unchanged).
Checks: falls_hand_smoke gate() (17903's spot by hand; looking west from the eye the first thing met is the gate, more than 2 away), great_gates_smoke.
Undo: drop `place` and `note` from mume:15422782 in spaces.json.
Found refresh: not needed.
Gate (batch, once): tools/quick_gate.sh deck_level_smoke farm_house_smoke falls_hand_smoke waterfalls_smoke bridges_ground_smoke under_bridge_smoke props_smoke great_gates_smoke: FAILED, 10 of 11; the one red, bridges_ground_smoke (113774 stranded, 118068 hanging: two rope bridges), fails the same on the base 6c2398c13 with this change set back, so it is not this batch's.
Status then: needs-verification. For the user's eye: -17903-eyes-w; the walk up the stair and back in first person; Discovery mode still not pictured.

### 2026-10-16 great-gates-floor (branch great-gates-floor, off origin/main 41da9d355)

The user, 2026-10-15, in the game, two screenshots: "16350, east gate of moria. Looks gorgeous from afar. When you enter the gates room though, there is an issue. The stair also stands on a quadratic placement and hangs above the staircase leading downstairs. I guess the gate itself should just sit a little bit deeper, may be the amount of rock around should be reduced, gate deepened inside and down. And it should be part of the terrain, not fading away when you enter the room. The gate should be the floor of the room."
(The commit 7ffbbcda3 named for merging, 17903's hand spot:player, was already on origin/main.)
Found, measured in the live window (the standalone great_gates_smoke had passed throughout):
- The fade: LocalSpaceRoot.update_lids() faded the gate (a portal's outside) whenever PortalIcon.blocks() said it stood in the look from the camera to the body. blocks() tests that look against the model's whole bounding box, and in 17903 the body stands inside that box (the porch reaches over the terrace), so the whole gate went see-through whenever the body was in the room.
- The "quadratic placement": the model's lowest point stood on the terrace's floor, so its own platform, 0.76 high with steps, stood on the terrace as a square plinth. Its front reached 0.72 past the terrace's east edge, over the marble stair.
- The stair hung short: the Threshold (0.625 of a cell) is drawn at room scale 0.79. LocalSpaceRoot.unstretch_by() kept its ledge way "to its shape at the room's scale", in the turned frame of the way. The marble stair's top stood 0.96 under the terrace, it ran 3.7 instead of 4.7, and it was drawn 11.4 wide instead of 9. Under the terrace's lip there was a dark band.
- The rock: the cliff face of 16435 (Ground/Side2/Face/Rock) reached up to 2.3 m east of the cell line into the terrace, before the gate's doors. That is why `front` 0.7 had been chosen. 17903 also had rock boundary piles on its west and east sides, which stood through the porch, plus an archway prop and a column prop (the words' arch and pillars) in the porch.
Changed (adviser, opus, consulted on the plan; its points taken: the room test for the fade, a hand sink rather than a measured one, 0.05 above the floor, `front` by the road's rays, ledges out of unstretch_by, the face of 16435 held back where the gate stands):
- Fade (src/runtime/world/local_space_root.gd, architecture_of()): a hand-sized outside is never faded while the body stands in the room whose side it stands at. Elsewhere it fades as before.
- Gate (data/overlays/spaces.json, patch:mume:1399634's outside at 17903 west): `sink` 0.71, a new optional key (OverlaySchema, SpaceEntries, configure_side_door()): the model stands that far under the room's floor, so its paving is the terrace's floor, 0.05 over it. `front` changed from 0.7 to 0.58: the gate stands 1.3 deeper. Its front is now 0.6 inside the stair's head, so nothing of it is over the stair, and its doors are at the terrace's west side.
- Stair (local_space_root.gd, unstretch_by()): a ledge (RoomWays.is_ledge()) counts as ground. It is drawn stretched with the room and at the floors' heights, so the stair climbs the whole 4.6 to the terrace's edge, 9 wide. This is general: every room drawn stretched or small with a ledge.
- Rock (src/runtime/rooms/map_room_view.gd gate_against(), gate_hold(), held_back(); map_layout.gd sized_side_doors()): a face against a hand-sized gate is held back to the side's line across the gate's width and under its top, where the gate's own rock stands. Past its width and over its top the face eases back out as it was, so nothing the eye meets lies on the cell's line. 16435's face now reaches at most 1.0 east of the line, over the gate's top only.
- 17903 (data/overlays/readings.json, hand entry): boundaries west and east "none" (the gate on one side, the stair's head on the other); `suppress` archway and column (the model's own arch and porch). The sheer drops north and south keep their rock.
Pictures (off screen, xvfb, Forward+, noon, the user's overlay as committed), each `-before`/`-after`, in /home/aza/mume/captures-2026-10-15/great-gates/: MAPEDIT.13-17903-play, -17903-eyes-w (the doors between the pillars, not see-through), -17903-eyes-e, -17903-side, -17903-side-s (the stair meeting the porch), -16350-play, -16350-low and -16350-far (from afar: the dark façade, arch and dome as before). View definitions are in docs/visual-checks.md J-MAPEDIT.13.
Checks: great_gates_smoke has a new window section in_the_window(): the stair climbs to the terrace's floor at its edge and stands on the Threshold's floor, 9 wide; the gate's front is not over the stair; the porch's paving is the terrace's floor; the gate is not faded with the body in 17903. All of these failed before (top 65.42 under 66.38, 11.38 wide, front 0.72 over, paving 0.76 up). falls_hand_smoke gate(): 23 of 25 rays from 16292 meet the gate first, and the eye in 17903 meets the gate 4.0 west.
Undo: in spaces.json, `front` back to 0.7 and drop `sink`; drop readings.json's mume:15422782 entry; revert the code (architecture_of(), the ledge test in unstretch_by(), gate_hold()/held_back()).
Found refresh: NEEDED. The space entry patch:mume:1399634 (its outsides) changed, so found.json's layout_inputs no longer match the shipped layers. That is for the designated writer (tools/found_refresh.sh). No bake needed.
Not done, recorded:
- unstretch_by() also turns back a non-ledge way's frame in the wrong (turned) frame, which swaps width and depth for a way turned 90 degrees in a stretched room. Ordinary stairs in rooms drawn smaller are also squashed in height (adviser). This needs its own fix with a unit test.
- The terrace's own floor still shows 1.35 m before the porch and at its two ends. Its east face on either side of the stair is a plain, straight dark face (built, the miniature's).
- The stair is still about 44 degrees. A run of 12 units (31 degrees) would need 16350's spot:player moved east, because the body stands at the room's middle.
- Discovery mode and Compatibility were not pictured.
Status then: needs-verification. For the user's eye: stand in 17903 and turn round (no fade); look west in first person; walk the stair; look from 16292.

The user, 2026-10-16: "MAPEDIT.13, the Great Gates of Moria, Looks very good!" Done. Follow-up: FEAT.53 (a nightly visual check of it).
