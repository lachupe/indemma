---
id: "FEAT.231"
kind: "feature"
status: "done"
priority: "P2"
area: "bake/instances"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.231 — Instance land: every instance with storeys gets its own ground and water from the bake
## Goal and scope

The user, 2026-11-11, in Ost-in-Edhil (13326 "In the Shadow of the Citadel"):
- "Why is there a whole sea of water to the east/north of Ost-in-Edhil?"
- "Can we get terrain in an instance covering the layers? Right now the 3+ levels of Ost-in-Edhil float in the air."
- "Add the river waters down below at the piers."
The user: "The instance terrain - add it as a ticket." Order: after the sides/openings/exits block and the entrance topic.

- Every local frame with 2+ storeys gets its own land from the bake. Each column rises from under the lowest storey to the floor of the
  lowest room in it. Between rooms the land is terraced, with earth or rock faces (bake/face_kinds.py) at the drops. It never covers a room of a
  lower storey. Underground rooms stay in the surround's rock.
- A frame's water rooms get a water body at their floor, with a bed, running past the rooms to the land's edge. Its kind (river, lake, sea)
  comes from the world water it opens on; the words decide only where there is no world neighbour.
- Steps:
  - A: the frame_geometry.gd rows gain sky, terrain and water kind (edge bake).
  - B: bake/frame_land.py, in the side pass before side_frames, writes frame_land.bin. side_frames' ground past the rooms reads it.
  - C: src/runtime/world/frame_land.gd draws it, and InstanceSurround makes no ground or sea of its own for a frame with a land.
  - D: delete the old one-storey ground and the word-guessed sea, and add the ratchets.

## Acceptance

- In Ost-in-Edhil every storey stands on land or on the storey under it. There is no sea: the Estelin's water lies at the piers' storey, with
  earth or rock faces between the terraces.
- The same holds for Tharbad, Rivendell, Bree and the Grey Havens. The Grey Havens keeps its sea.
- No dark land stands over a lower storey (FIX.449 closes with this ticket).

## Validation

- Rule tests:
  - footing: every room stands on land or on a lower room;
  - nothing covered: the land is never above a lower room's floor;
  - faces at drops of 2.4 or more;
  - water level equals its rooms' floor, and its kind equals the world water's.
- A ratchet at 0 forbids surround ground or sea for frames with a land, and runtime sea-from-words for framed rooms.
- 2 preview bakes:
  - edges,sides, with a capture of 13326 and 99151;
  - sides, with the frame land smoke.
- Then one --verify, and one edges+sides release bake.
- FIX.449's views: world_capture.gd --view=ostorbfar:13351:orbit:30:0.7:70 and --view=thar0orb:11521:orbit:30:0.7:70.

## Decisions and evidence

- Plan: storage-notes/p22/instance-land-plan-2026-11-11.md (read-only study, 2026-11-11).
- Cause of the sea: not baked water.
  - The game draws ground round an instance for ONE storey: MapWindow.surround_storey() -> floor_storey() -> Storeys.town_base()
    (storeys.gd:175-184). From 13326 that is the piers' storey, -2.
  - There, Empty Harbour (99151) is read as sea, because SeaLevel.sea_words() (sea_level.gd:62-70) tests the sea words before the inland
    words, and "Harbour" wins over "river".
  - So InstanceSurround lays a dark sea bed and a deep-blue sea sheet out to SKIRT (instance_surround.gd:587-589, 673-686;
    surround_field.gd:645-646; surround_mesh.gd:214-215).
  - No other framed room is misread this way. The Estelin is already a river in the bake.
- The same single storey is why storeys -1..+3 float. It is also FIX.449 (dark land over lower storeys, recorded by Follow up on
  fix/city-lower-storey-land 78f253124):
  - SurroundField.sample() raises rock 4.45 plus up to 14 (skirt up to 60) round the under-rock rooms of that one storey, over the storeys
    above (one storey = 4.6).
  - Captures: storage/verify-shots-1111/dark-land/. A client cap there is reference only and not to be applied.
  - FIX.449 closes with this ticket.
- Reach: 263 frames have 2+ storeys (portal 176, miniature 51, legend home 30, hidden 6).
  - 56 have outdoor rooms on several storeys (Ost-in-Edhil, Tharbad, Rivendell, Bree, the Grey Havens, Fornost, Lorien, Emyn-nu-Fuin...).
  - 43 frames have water rooms (203 rooms).
  - Moria's halls are underground and stay in rock.
- Price: only the edge step and the side pass are touched, so there is no world land re-solve. 2 previews and 1 edges+sides release bake.
  4 short worker jobs on one branch, about 9-10 h: A Sonnet 1.5 h, B Opus 3-4 h, C Sonnet 3 h, D Sonnet 1 h.
- Line with others:
  - FEAT.228 R8 owns the layout: which room stands on which storey, and where. This ticket owns only the ground and water inside a frame,
    and re-bakes with any relayout.
  - The Mirdain instance map edit (13350 on, Follow up) owns membership; the land follows it.

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin), FEAT.231 worker 4
Branch: feat/instance-land (commit: see git log; this note is in the hand-over commit)
Implemented: steps A-D (frame rows gain sky, terrain, water; bake/frame_land.py writes frame_land.bin in the side pass; the client draws it
  in src/runtime/world/frame_land.gd; InstanceSurround makes no ground or sea for a frame with a land; FIX.449's rock cap). Worker 4:
  - a roofed room whose floor is sunk under its storey (a cellar) spreads at its storey's level, so the land round its building is not dug
    down to it (the Grey Havens stood on a plain a storey below the town because of one cellar, 17870);
  - the sea beyond a frame's sea fronts joins the frame's own rooms of the sea (one body, their floor's level); SEA_DROP only where it has none;
  - the client lays the open land in patches of the world's grounds round the instance and dry earth (soil_at(), as the surround's soil),
    quads half a cell long, instead of one flat colour.
Validation: preview edges,sides at 3096ba36b + client capture re-run (storage/tmp/preview-indemma-land/capture, capture2, orbit):
  - 13326/99151 Ost-in-Edhil: no sea; the Estelin a river at the piers' storey (-2) in a trench running south to the land's edge; the town
    on terraces with earth faces at the drops; the land past the rooms a storey under the town.
  - 1732 Grey Havens: the harbour sea at the quays' level all round the south and west, shaped by the world's sea mask.
  - 11521 Tharbad and thar0orb: no dark land over the town.
  - ostorbfar (13351): the room sits in its own pit between raised land blocks, the footing of storey-1 rooms beside it; none stands over it.
  - FrameLandFile (src/shared/map/frame_land_file.gd) is the reader, so MapTerrain's sea look asks it with no upward edge; FrameLand
    (world) draws. Its meshes carry a flat UV (the sea sheet's format is in data/render/warm_kinds.json).
Gate (586d21956): python 145/145; smokes 4 of 5: instance_sea_smoke is red on main's shipped data/world only (it has no frame_land.bin
  until the release bake) and green with MUME_WORLD_FINE=storage/tmp/preview-indemma-land (with architecture_smoke, frame_land_made_up).
  side_one_drawer, side_drawer_ratchet green. handover_check refuses only on that gate red.
Follow-ups (not done here):
  - GroundField (figure_walk.gd) still asks window.surround.waters.sea_at_world for open water; in a frame with a land it should ask the
    frame's bodies (FrameLand), so a figure wades the baked river/sea.
  - DONE (fix/land-cut-storey, 2026-11-11, the user: "the ground is adjusted to storeys"): the land is cut at the storey shown, as the
    rooms are. frame_land.bin schema 2 carries a storey plane (i8, bake/frame_land.py storey_plane(): the storey of the room each point took
    its height from, the frame's lowest where none); FrameLand.make(..., shown) caps a point of a storey over the shown one at
    shown * level_height + CUT_RISE (0.15: over the world's land under the instance, which lay flush with storey -1 at 13351), so its faces
    stop there too; a body of such a storey over the cut draws no sheet; the top storey shown draws the land whole. The shown storey is
    MapWindow.surround_storey() (the body's own in a frame with a land), passed by InstanceSurround; the mesh cache keys on it. Proof:
    preview sides + capture storage/tmp/preview-indemma-cut/capture-cut4 (ostorbfar: the ground level with 13351's floor, no blocks round
    it; 13326 play/wide as before). Needs the bake (schema 1 files are refused: no land drawn until frame_land.bin is rebaked).
    Not done: in a frame whose `below` is "shown" the eyes also draw the storeys over the body's (MapWindow.window_rooms()); the land
    there is still cut at the body's storey.
  - A few sea-mask holes leave square islands of land in the Havens' sea far out (the mask's own shape).
Next action: land with an edges+sides release bake (one --verify first, per Validation).

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

2026-11-13: floorless instance rooms (12815 and the room south) are FIX.480; check there whether instance land is the cause.

Related 2026-12-11: MAPEDIT.1395 (Under the Bridge 11595) asks to be reminded to work on the instance terrain, including the wall at an instance entrance that "looks silly".

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
