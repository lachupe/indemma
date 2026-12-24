---
id: "MAPEDIT.911"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "dabbf0ac3e654ab343f79a9ac9782453"
requested_at: "2026-11-17T14:01:13Z"
verification: {"visual": "The rampart west of Ruined Park 3851 stays outside buildings and leaves the Tranquil Garden door to 119733 usable. Preserve the existing exterior at 3373."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check the split west gate and south return against the occupied footprints and west aperture at 3851."
deep_check: "Orbit from 3851 and 3853, approach the west threshold and return. Check neighbouring roof edges and compare the exterior from 3373."
landed: "89cca6448a11 2026-12-22"
track: "House kit track"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
stage: "in-progress"
branch: "merge/bake-night-1224"
worktree: "indemma-landing"
stage_note: "Assigned to House kit on the user's word (2026-12-24: 'assign them to yourself'); not started unless a branch is named"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "indemma-landing", "branch": "merge/bake-night-1224", "started": "2026-12-24T21:47:38Z"}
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
