---
id: "MAPEDIT.911"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dabbf0ac3e654ab343f79a9ac9782453"
requested_at: "2026-11-17T14:01:13Z"
verification: {"visual": "The rampart west of Ruined Park 3851 stays outside buildings and leaves the Tranquil Garden door to 119733 usable. Preserve the existing exterior at 3373."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check the split west gate and south return against the occupied footprints and west aperture at 3851."
deep_check: "Orbit from 3851 and 3853, approach the west threshold and return. Check neighbouring roof edges and compare the exterior from 3373."
track: "House kit track"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "b067bc51a2d0 2026-12-26"
landed_work: "61ae6e8aa71c"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.911 — west of here the city wall goes through the buildings

## Request and captured context

```json
{
  "context": {
    "current_room": "3851",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3851"
  },
  "created_at": "2026-11-17T14:01:13Z",
  "description": "west of here the city wall goes through the buildings",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dabbf0ac3e654ab343f79a9ac9782453",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -12
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          215,
          -12,
          0
        ]
      },
      "key": "mume:5623456",
      "map_id": "3851",
      "mmapper_cell": [
        215,
        -12,
        0
      ],
      "name": "Ruined Park under the High Cliff"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:01:19.412Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance

- The rampart west of Ruined Park 3851 stays outside buildings and leaves the Tranquil Garden door to 119733 usable. Preserve the existing exterior at 3373. See [House Kit acceptance](../../../plan/house-kit-track.md#topic-acceptance).

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the split city wall footing in 31244c7133. Verify from the reported room and the adjoining walls. The local follow-up 9ea4415e26 covers nonstandard plots separately.

## Outcome pending visual review, 2026-12-21

Local 1cd2c7a5eb joins the two halves of the measured garden threshold across a tile seam. Inspect 3851 west and 119733 on return. Do not count as part of the landed release.

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: test_city_ring.py
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Note 2026-12-24

The user to the verification session, 2026-12-24, asked whether to reopen it: "Actually send it to the house kit session, this is important to fix. The house should be within the city walls, likely squeezed in. It is actually a legendhome, but let it take its 1/3 of the room within the city or something".

## House kit, 24 December: what tonight's bake should change

The home west of 3851 is the Tranquil Garden 119733, a legend home, cell (214,-12). Tonight's bake (package land/housekit-1224, FIX.1614) sets the High Cliff as the town's west edge at x 213.5 from y -13.5 to -10.5, WEST of the garden's cell: by the plan (storage/topics/feat-633/review-43/claude-1221/fornost-cliff-1224.md) the garden then lies inside the town, between park and cliff, and no city wall crosses it. Not seen yet. First thing after the bake: pictures from 3851 west, 3851 from above, 119733 inside, 3373 outside. If wall or cliff still cuts the home, or it stands outside, it moves into the western third of 3851's room, inside the wall (the user: 'let it take its 1/3 of the room within the city or something').

## Before and after, 2026-12-25 (House kit; written before the apply)

The user: "this is important to fix. The house should be within the city walls, likely squeezed in. It is actually a legendhome, but let it take its 1/3 of the room within the city or something". Capture rooms: 119733, 3851, 3852, 3853, 4018, 4019, 4020.

Cause: the cliff's foot follows the nearest ground room's edge (frame_land.course_cliffs). The garden is an instance in its own frame, so its old cell (214,-12) was cut out of the 91 m hill: a tall shaft with the default clay face, and the garden's four kit walls (LegendHouse.garden_house) standing in it as the thin lines.

Cells in the town frame (middle, size in cells; ways as the map has them):

| room | before | after | ways |
|---|---|---|---|
| 3851 Ruined Park | 215,-12 size 1x1 | 215.1875,-12 size 0.625x1 (east 5/8: 214.875 to 215.5) | north 3852, east 3853, west 119733: unchanged |
| 119733 Tranquil Garden | instance space:tranquil-garden, own frame, a door look on 3851 west, no cell in the town | 214.6875,-12 size 0.375x1 (west 3/8, 6 m: 214.5 to 214.875), a room of the town, low wall north and south | east 3851 only: unchanged |
| 3852 pond | 215,-11 | unchanged | unchanged |
| 3853 | unchanged | unchanged | unchanged |
| 4018 | 213,-12 storey 1 | unchanged | north 4019: unchanged |
| 4019 | 213,-11 storey 1 | unchanged | east 4020, south 4018: unchanged |
| 4020 | 214,-11 storey 1 | unchanged | west 4019 and its other way: unchanged |

3/8 and 5/8 fill the cell with no gap or overlap (0.375 + 0.625 = 1). The exact third (5.33 m) is off the 2 m lattice; 3/8 (6 m) is the smallest change (decided by the coordinator, 2026-12-25). The cliff foot stays at 214.5, the garden's west edge, so the cliff runs whole behind it.

House: the plot designs (data/house_kit/plots/*-50x100-*) need a half cell (8 m) and a town room under 0.5 wide is a sliver (plot_house.footing: FITTED, whole cells only for plans), so none stands on 6 m; no lean-to piece exists as a plain hand row. The garden keeps its words (a garden, no building): its own low wall on the north and south sides (side_kinds low_wall), the way east from the park, the planting from its reading. The pond's stream (3852) is its water.

## Spec split, 2026-12-25 (House kit)

The first apply stopped: room 119733 was still read in space:tranquil-garden when the room line was checked, because the rejection was in the same spec. The rejection is now its own spec (hand-20261225-fornost-home-911-space) applied first; the rooms follow.

## Applied, 2026-12-25 (House kit; NOT SEEN, needs the bake)

Applied on the rented machine (specs hand-20261225-fornost-home-911-space, then hand-20261225-fornost-home-911; the space entry needed --force: its evidence belonged to the old legend-homes spec). Result in the layer: 119733 a town room at 214.6875,-12 size 0.375 x 1; 3851 at 215.1875,-12 size 0.625 x 1; space:tranquil-garden rejected; ways unchanged; check lists the same 3 unmet exits as before (3852 north and up, 4020 down), none new. The garden's old cell was the shaft; the cliff foot now stays at x 214.5 (course_cliffs takes the nearest ground room's edge: the garden's own west edge). House: none fits a 6 m strip (plot designs need a half cell, 8 m); no lean-to exists as a plain hand row; so the garden keeps low walls north and south and its words, no building. Pond (FIX.1652): not a plain hand row, left. The bake must show: the cliff unbroken behind the garden, no brown shaft, no floating lines, the gate/way from 3851 west still walkable both ways, the garden's inside seeing cliff and town.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
