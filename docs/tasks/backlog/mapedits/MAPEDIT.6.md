---
id: "MAPEDIT.6"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.6"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "403-412"
closed: "2026-10-16"
---

# MAPEDIT.6 Two underwater rooms under the sea

## Current triage

Stack implemented and seen off-screen; straight water rim remains and links MAPEDIT.5/FIX.112.

Evidence: ["TODO.md:403 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 403–412

- **MAPEDIT.6 Two underwater rooms under the sea** *the user, 2026-10-04*: "110719 and 110720 should be an underwater
  rooms UNDER the sea, below 110683": stacked under 110683 (up is up), drawn under the water's surface. Hand data in
  spaces.json, after FIX.78's Grey Havens pass (same file).
  Done on branch fix78-havens-block (tools/place_by_hand/gulf_wreck.json): a hand stack of the Shallow Gulf (110683)
  in its own cell, the Sunken Wreck (110719) and Inside a Sunken Ship (110720) a storey under it in its north and
  south halves; every exit meets. Unseen: how the stack draws a water room and the rooms under the water.
  Seen 2026-10-08 off screen (/home/aza/mume/captures-2026-10-08/havens/MAPEDIT6-110683-before.png, MAPEDIT6-110719-before.png): from the Shallow
  Gulf only the water's surface shows; in the Sunken Wreck a sea-bed floor with caustics, rocks round it, a boat. Two
  thin straight brown lines lie on the water at 110683 (one more at 110690): with the sea's rim (MAPEDIT.5).

## Handoff

### 2026-10-15 night-mapedits (batch night/mapedits: MAPEDIT.29, 23, 7, 18, 11, 6, 13, 19, 10)

State: open. Skipped in this batch: the stack itself (110683 Shallow Gulf over 110719 Sunken Wreck and 110720 Inside a Sunken
Ship, tools/place_by_hand/gulf_wreck.json) is on main and was seen off screen 2026-10-08; what remains is the two thin
straight brown lines on the water at 110683 (one more at 110690), which is the sea's rim (MAPEDIT.5 / FIX.112) in the
Grey Havens waters, mume-da's area tonight. Next: the sea-rim owner; then the user looks at 110683/110719/110720.

### 2026-10-15 sea-mapedits (batch sea-mapedits: MAPEDIT.2, 5, 6, 3; FIX.112, FIX.69, FIX.113)

State: open (a fault remains). Branch: worktree-agent-ac3229b7ae080eb6c (worktree .claude/worktrees/agent-ac3229b7ae080eb6c); pictures off screen
(xvfb, the shipped layers, noon), Forward+ `-after.png` and, for the shader, Compatibility `-after-compat.png`, in
/home/aza/mume/captures-2026-10-15/sea/. No found.json refresh is needed (nothing of the layout or the layers changed).
Seen: the stack is as on main: from the Shallow Gulf (110683) the water's surface, below it the Sunken Wreck (110719)
and Inside a Sunken Ship (110720) in their cut with the sea-bed and rocks (MAPEDIT6-110719-orbit-before/after.png,
MAPEDIT6-110720-orbit-before/after.png). The sea round 110683 is now one water with the world's sea (FIX.112;
MAPEDIT6-110683-orbit-before.png against -after.png / -after-compat.png).
Left: thin straight dark lines on the water, fewer and fainter: one along 110683's south side
(MAPEDIT6-110683-top-after.png, at the bottom of the water) and a short dash in 110683. Cause, measured
(tools/skirt_probe.gd): 110683 is the hand stack's room drawn in its own cell (realised), so its floor is held level at
its baked land -0.30 and the rooms round meet it at its edge; 110684 stands at -0.13, 110698 at -0.60, and the soil
skirt closes each step. The rooms of the sea at one level (FIX.69 item 1) removes them; not done here (a layout or
bake change: FIX.69's sea-mapedits note has the adviser's recommendation).
For the user's eye once that lands: 110683 from above, 110719/110720 from their orbit.

The user, 2026-10-16, at the Shallow Gulf (110683) after FIX.217: the arrow down is there, "However the ship is still not there". The Sunken Wreck (110719) and Inside a Sunken Ship (110720) under it are not seen.

### 2026-10-16 mapedits-1016 (batch FIX.227, MAPEDIT.6, 38, 39, 40)

State: open (part done). Branch claude/mapedits-1016-gulf-tharbad (worktree <mume>/mume3d-mapedits-1016);
shared handoff /home/db/.config/Claude/side-session-notes/local_c4a5e84c-09bb-4ee5-9e9b-8673c05f7e45/mapedits-1016-handoff-2026-10-16.md.
Cause, read from the code: (1) the stack stack:mume:11113991 is a miniature, and a miniature draws only its entrance's
storey while the body is on it or outside (Storeys.shown_storeys() gives 0..0; LocalSpaceRoot.follow()), so from the
Shallow Gulf the wreck's storey (-1) is never built; and even built, the gulf room's own floor (the sea at its baked land
-0.30) stands opaque over it. (2) In the wreck itself the only vessel was the reading's `boat`, a 2.6 m canoe at the
room's edge (data/props/rules.json), no ship.
Done (when you go down): a `shipwreck` prop kind (data/props/rules.json: the community kit's sailing boat as a stand-in,
7.5 long, bow down, sunk 0.8 into the sea bed, tinted by weed) placed by hand in the middle of the Sunken Wreck
(data/overlays/readings.json fp:ee19d9eaa61f `hand`, the reading's `boat` suppressed). Undo: delete that readings.json
entry and the `shipwreck` kind.
Not done (from the surface): seeing the wreck through the water at 110683 needs drawing the stack's lower storey from
the entrance storey and a see-through sea over it (the gulf room's floor cut away, a water sheet as
water_surface.gdshader draws over rooms under water). That is a rendering/contract change, not a hand entry, so it
needs its own scope (a FEAT), with a hand flag on the one stack rather than a rule for every miniature. Proposed to the
coordinator.
Validation: tests/gulf_tharbad_mapedits_smoke.gd (the kind exists, the wreck holds it, the boat suppressed), props_smoke
and havens_block_smoke in the batch gate. Not seen: the stand-in's size, attitude and mast against the water sheet
(the mast top may reach the surface sheet); a wreck model of its own (a generation job) is a later choice.

### 2026-10-16 gulf-wreck-see-through (from the surface)

State: open (needs-verification once landed). Branch claude/gulf-wreck-see-through (worktree
/home/db/mume/mume3d-gulf-wreck), cut from origin/main 7f7f01277 with claude/mapedits-1016-gulf-tharbad merged in.
Done: a hand flag on the one space, `below: "seen"` on stack:mume:11113991 (data/overlays/spaces.json and its spec
tools/place_by_hand/gulf_wreck.json; OverlaySchema.BELOW). Storeys.seen_below()/lowest_seen(): shown_storeys() draws
the miniature's storeys from its lowest (-1, the wreck and the hold) to the entrance's while the body is outside or on
the gulf; in the wreck it stays the cellar alone. Storeys.see_through(): the gulf room (entrance storey, a lower member
under its rectangle, that member drawn -- in Discovery an unentered wreck leaves the sea as it was) gets
MapTerrain.see_through_floor() from MapRoomView after MapTerrain.build(): its TerrainSurface hidden and a
water_surface.gdshader sheet (MapTerrain.build_water_sheet(), "WaterSeen") at the floor's height; the soil skirt stays as
the opening's sides. The `shipwreck` stand-in is now 6.5 long and sunk 1.0 (at 7.5/0.8 its mast top stood at 0.37, 0.67
over the sheet at -0.30; now -0.55). No other miniature is affected (853 checked).
Undo: remove `below` from the stack's entry (spaces.json and the spec); the code is inert without it.
Validation: tests/gulf_wreck_seen_smoke.gd (17 checks, real map, scene built headless at 110683);
tests/shader_compile_smoke.gd headless, xvfb Forward+ and xvfb Compatibility all ok (no shader changed: the sheet reuses
water_surface.gdshader); tools/quick_gate.sh PASSED, 8 of 8 (local_spaces, props, gulf_wreck_seen, havens_block, gulf_tharbad_mapedits ...), log /home/db/mume/storage/gate-gulf-wreck-2026-10-16.log (a first run failed only on the worktree's stale import cache: Hanged_Corpse/Ice_Mound.glb).
Not seen (nothing rendered): how faint the ship reads; the wreck rooms' own WaterOver sheets (at -0.95, their surface from
inside) also lie 0.65 under the gulf's sheet, so from above the ship is seen through two sheets, and the mast top (-0.55)
pokes through the lower one; if it reads too dark, hide those sheets while the body is over the wreck. Revision row added
in docs/revision.md.

### 2026-10-16 sunken-ship-instance (the hold an instance, the ship along the south side)

The user, 2026-10-16, after the see-through landing: "The ship is sort of there, but the south room should then be an
instance, this one 110720. With some underwater and ship internal alike surrounding. The south room is IN the ship. So
place the ship on the southern border, make it much bigger and let me enter it."

State: open (needs the user's look once landed). Branch claude/sunken-ship-instance (worktree <mume>/mume3d-ship),
cut from origin/main 22933ca79.
Done:
- Inside a Sunken Ship (110720, fp:309c03dcb49e) is its own instance, `ship:hand:sunken-wreck` (data/overlays/spaces.json
  and its spec tools/place_by_hand/gulf_wreck.json): display portal, icon ship, a new space kind `wreck`
  (OverlaySchema.SPACE_KINDS), anchored south from the Sunken Wreck (110719), nested in the gulf's stack, with a hand
  footprint inside the wreck's room along its south side (at [0,-4.25], 16 x 7.5). The stack keeps the gulf and the
  wreck; the wreck takes the whole cell under the gulf (was its north half). South and north are the ship's main door:
  a crossing between two frames, no arrow (ExitLines draws none across frames).
- Outside: ShipModel.wreck_pieces() draws the space's model: Quaternius' Ship_Large (CC0) without sails and rigging,
  its masts cut off a little over the deck (WRECK_CUT), weed-dark colours, listing away from the room and a little bow
  down, its lowest point 0.5 into the sea bed, and a dark unshaded oval hole (Ship_hole) in its side facing the room at
  the hull's middle, where the way in is. 15.3 long (the stand-in was 6.5), 5.3 tall, its top 0.59 under the gulf's
  sheet. LocalSpaceRoot.ship_seat(): a wreck lies on its footprint's ground and does not float; SeaLevel.ship_children()
  leaves wrecks out, so the stack's sea level is not set by it. The `shipwreck` prop kind and the readings.json hand prop
  are gone (the `boat` stays suppressed).
- Inside: the hold's hand entry (readings.json fp:309c03dcb49e): sky roofed, materials planks/timber/ruined, hand
  barrels (two) and a rope coil beside the reading's crates. RoomMaterials.dress_floor() lets a roofed UNDERWATER floor
  take its floor kind, and terrain_body.gdshaderinc draws it as the built floor under silt and weed (a shader change).
  The surround: SeaLevel.sea_level() gives a wreck's storey the surface UNDER_SURFACE (= MapTerrain.WATER_OVER, 3.96)
  over the hold's floor; InstanceSurround seeds no floating sea round a wreck, lays the sea bed (the wreck room's
  ground, stones not grass) and adds one water_surface sheet over it (add_under_sea(), "UnderSea"), seen from below.
Undo: re-apply the spec without `ship:hand:sunken-wreck` and with 110720 back in the stack (its earlier lines in git
history, 22933ca79); drop the readings.json fp:309c03dcb49e entry; the code is inert without a `wreck` space.
Validation: tests/gulf_wreck_seen_smoke.gd (38 checks: the instance, nesting, footprint, door, the ship's size, place,
top under the sheet, hole; in the hold the frame, planks, props, the surface 3.96 up and no rock or floating sea);
tools/quick_gate.sh, see the hand-over message for the result.
Not seen (nothing rendered): how the cut masts and the hole read (the hole is a dark disc on an unbroken side: no
broken planks); whether the hull's dark side reads against the dark sea bed; the hold's floor (planks under silt) and
its own WaterOver sheet under its roof; the sea surface overhead past the way north. found.json: the shipped layers now
state a sky for 110720 (roofed) and a new space: the designated writer's refresh is needed (tools/found.gd run).
No model fits a broken hull: a Meshy prompt is proposed as docs/meshy-generation-list.md entry 23 (30 credits, 35 with a
remesh; not spent, the user's yes first).

### 2026-10-16 the user's look

The user: "WORKS, the ship, the underground instance and the gulf." Done.
