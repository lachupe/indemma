---
id: "MAPEDIT.91"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.91"
owner: "unassigned"
request_id: "b94ded7810afc7f1be99c36e498ebdcf"
requested_at: "2026-10-23T23:25:33Z"
closed: "2026-11-02"
---

# MAPEDIT.91 — this room breaks the terrain somehow. I will paste a screenshot, but we need can try making it an in

## The user's screenshot (2026-10-24)

The coordinator's notes folder, user-8343-animal-pen.webp. 8343 is drawn as a raised square plate (paved floor, a fence
along its north edge) on a tall rock column, with a dark wedge of a chasm under it, cut out of the slope beside the
homestead north of it. The room's words: "This small enclosed yard lies adjacent to a crude homestead ... The only fencing
is along the northern edge of the pen - in every other direction natural granite forms the sides." Exits: north only.
So: a yard sunk among granite on three sides, fenced to the north toward the cabin, at the homestead's level, not a
plate over a chasm. The user: "we need can try making it an instance". Read both rooms' words (the homestead north)
before choosing the way in.

## Request and captured context

```json
{
  "context": {
    "current_room": "8343",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8343"
  },
  "created_at": "2026-10-23T23:25:33Z",
  "description": "this room breaks the terrain somehow. I will paste a screenshot, but we need can try making it an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b94ded7810afc7f1be99c36e498ebdcf",
  "rooms": [
    {
      "authored": {
        "centre": [
          462.0,
          -57.75
        ],
        "frame": "",
        "size": [
          1.0,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          462.0,
          -58.0,
          9.2391300201416
        ]
      },
      "key": "mume:2297987",
      "map_id": "8343",
      "mmapper_cell": [
        462,
        -60,
        0
      ],
      "name": "Animal Pen"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

## Outcome (2026-10-24, branch mapedit/91-animal-pen)

Made an instance, entered by its one way: the north DOOR (the gate in the fence) of End of the Path 8344, the garden before the
hut; 8344 has the way south, so the hand Portal is `mume:11187317 south`, look `door`.
- Spec: `tools/place_by_hand/mapedit91_animal_pen.json` (space `space:animal-pen`, display instance, rooms `mume:2297987`).
  It wrote one space entry into `data/overlays/layout_hand.json`; the room's old hand lines (`position` 462,-57.75 and
  `size` 1 x 0.5 of MAPEDIT.35) were removed from the same file, being stale in the new space
  (`hand_edits_hold_smoke`: room_not_in_frame).
- Sides (`data/overlays/readings.json`, hand entry `mume:2297987`): `boundaries` east/south/west rock with `side_kinds` cliff (the
  words: "in every other direction natural granite forms the sides"), north hedge with `side_kinds` fence, `gate` true ("the only
  fencing is along the northern edge"). Without them the INDOORS room drew stone walls all round (the batch's first capture).
  The floor is still drawn paved although the reading says earth: not changed here.
- Proof (`tools/space_dump.gd --all/--nodes/--walker/--discovery --against`, `tools/room_fingerprint.gd --around=8344,8343
  --against`, base taken before the edit): space_dump --all, 4 differences, all the new space: `portals space:animal-pen`,
  `rooms 8343` (into the space, size 1 x 1), `spaces space:animal-pen` (display legendhome: what the door look draws),
  `stale differs`. Fingerprints: 5 of 2885 rooms differ: 8343 (sides rock/hedge/rock/rock, was rock/stone/rock/rock), 8344 (its south
  side now a door), and land_spans of 8288, 8289 and 8300 (the vacated cell's land, which the plate held at 42.5, is the land's
  again). Walker and discovery: one difference each, the new crossing.
- Captures (off-screen, Xvfb, same views before and after): `storage/tmp/mapedit91/batch/captures/{before,after}/` as 8343-{play,wide}.png
  and 8344-{play,wide}.png; review page `storage/tmp/mapedit91/batch/review.html` (its numbers are from the first run, before the
  sides entry and the removal of the stale lines; the after captures in captures/after are the final state).
- Found refresh: needed (found status: the layers' positions, sizes and spaces the rule's moves read changed); not run here
  (designated writer). The instance shows without a bake; the baked land still holds the old plate and column at the old cell
  (heights.json, surface.json plates 8343) until the next bake.
- Undo: revert the commit, or by hand remove `space:animal-pen` from `data/overlays/layout_hand.json`, put back the two lines of
  `mume:2297987` (`position` at [462, -57.75, 0.0], was [462.0, -60.0, 0.0]; `size` cells [1.0, 0.5]; their text is in the file on
  origin/main) and drop `boundaries` and `side_kinds` from `mume:2297987` in `data/overlays/readings.json`.
- Not verified: the user's look; the instance in a play window; the baked land beside the hut.

## Cause of the terrain break (the user's question: why the ground broke under a squeezed-in room)

This room and MAPEDIT.92 (7658) are one class: a room's floor or water level is a number from the room graph (the story, `heights.json`
floor) and the land is solved around it separately; where the real ground beside the room is far from that number, the room stands as
a plate or a sheet over a drop, and the planes stage cuts a rock face (a straight wall on the cell's line) between them.

8343 Animal Pen, evidence. Stage snapshots (`storage/bake-runs/20261023-221933-release-world`, the fine grid at the pen's core): 42.5
at `04-fine_field.stamped` and every later stage (the plate is held), while the land east of it is 23.1, 25.7, 24.5, 25.1 at the
same stages: an 18 unit drop; `heights.json` sides `FCCS` (east and south cliffs); the land west is 43-46. The plate is held because
1. `bake/fine.py:349` (`natural_places()`): an INDOORS room is a natural place (the land's own floor) unless its name hits
   `PLACE_BUILT` (fine.py:328), which lists `pens?` (also `yards?`, `corrals?`, `gardens?`, `homestead`): the Animal Pen counts
   as built although its words and the hand reading (`readings.json` sky open, MAPEDIT.45) say an open yard in granite.
2. `bake/surface_plates.py:178`: INDOORS is in `PLATE_TERRAINS` (surface_plates.py:191), so a room not natural gets `kind "floor"`
   (surface.json plates 8343: class city, kind floor, f 42.5) and `plate_sd()` (surface_plates.py:230) holds the land at that floor over
   its whole rect plus FLOOR_OVER 0.5, flat. A house floor is meant to stand in a terrace cut into a slope; the pen sits on the
   lip of a valley (the stream's source east), nothing to cut into: a table top.
3. The planes stage makes the east and south sides cliffs (`heights.json` sides C) with faces: the dark wedge under the plate.
The hand move of MAPEDIT.35 (0.75 cell north, a 1 x 0.5 rect) only chose where on the lip it stands.

Other rooms: a sample census of the 157 `floor` plates (land 6 units out from each side minus the floor): 8343 (-11.7 east) is the only
open-sky one with a large drop; The Stables 760 (-11.2), Small Hut 7730 (-10.0), Small Wooden Shack 11905 (-4.8) are roofed built
places (a cut terrace is right for them); A Deep Hole 103784 (sky open, -5.3). A sample, not exhaustive. For the water-sheet half of
the class see MAPEDIT.92 (7658; 8197 River and 8198 River look similar, unchecked).

Proposed fix at the source (one rule; bake is the mountain session's): (a) `natural_places()` treats a room whose sky is read
open (readings skies or readings.json `sky: open`, or "under the sky" in its words) as natural whatever `PLACE_BUILT` says of its
name (the name rule is for roofed buildings); (b) a contract in `height_invariants` that no `floor` plate stands more than a few units
over the land on two or more sides (it is reported for the hand, or the surface cuts a terrace/ramp: what a house floor assumes).
With 8343 an instance this branch needs neither to look right; the rule stops the next squeezed-in yard.

Fix at the source: FIX.266 (a built name under the open sky stands on the land; --verify fails on a floor plate a cell over the land), branch fix/bake-plates-reaches.

## Second pass: the pen squeezed into End of the Path's cell (2026-10-25, branch mapedit/91-pen-squeeze)

The user, 2026-10-25, verbatim: "mapedit 91 - errors are gone. The animal pen right now looks like just a door though. It may be very well worth making a small special icon for it, or may be retrying placing it in the world. Actually. lets give a try to squeezing this room into the room north."

Done the way MAPEDIT.45 item 6 squeezed rooms: two hand `position` + `size` lines in the world frame (spec `tools/place_by_hand/mapedit91_animal_pen.json`, rewritten; the
instance `space:animal-pen` of the first pass is `state: rejected`, which also overrides the stale found.json entry until a found refresh).
The sides (readings.json: granite east/south/west, hedge/fence with gate north) and the open sky (sky open) are unchanged, so the yard is unroofed.

| cell (MMapper) | before | after | the words |
|---|---|---|---|
| (462,-60) 8343 Animal Pen | instance `space:animal-pen`, drawn as a door on 8344's south side | no cell of its own: south half of the cell (462,-57 in the world frame; MMapper -59 for 8344), rect 1 x 0.5 at (462,-57.25) | small yard; granite on east, south, west |
| (462,-59) 8344 End of the Path | whole cell at (462,-57) | north half, rect 1 x 0.5 at (462,-56.75); exits N 8297, W 17788 (hut portal) unchanged | the garden before the hut |
| line between them | a door in 8344's south side | the fence with the gate; the walk 8344 south -> 8343 crosses it | "The only fencing is along the northern edge of the pen" |

Captures (off-screen, storage/tmp/mapedit-91/{before,after}/8344-{south,top,play}.png): after, 8344 looking south shows a wall with a gate arch across the cell's middle
and the yard behind; before, a box with a door. The fence reads as a stone wall with an arch, not wood; not changed here.
Found refresh: needed for the baked land (the pen's old plate/column sit at the old cell until a bake, as before) and to drop the found.json `space:animal-pen`
entry; the squeeze itself shows without either. Undo: revert the commit.

Follow-up (coordinator, same day): the north line drew as a stone wall with an arched gate. Cause: the wall was 8344's own south side (a MOUNTAINS room's door side), which had no reading; the
pen's own north side already said fence + gate. Fix through the project's reading, no new model: `data/overlays/readings.json` entry `mume:11187317` (`boundaries` south hedge, `side_kinds`
south fence, `gate` true), so the line is the low wooden fence with the wooden gate (RoomHedges.build_gate). Recapture: `storage/tmp/mapedit-91/after2/8344-{south,top,play}.png`.
The MAPEDIT.36 / MAPEDIT.75 evidence of 8344's position, replaced by the --force apply, is appended to the new evidence in layout_hand.json. Undo: drop the readings entry.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
