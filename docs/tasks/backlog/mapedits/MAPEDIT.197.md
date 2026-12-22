---
id: "MAPEDIT.197"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "320ee4680ede62a106a10ecb737b4601"
requested_at: "2026-10-31T12:22:04Z"
closed: "2026-12-12"
---

# MAPEDIT.197 — add waterfalls N and W. THis is maps start or beginning of the river. It should flow from above. Als

## Request and captured context

```json
{
  "context": {
    "current_room": "258",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "258"
  },
  "created_at": "2026-10-31T12:22:04Z",
  "description": "add waterfalls N and W. THis is maps start or beginning of the river. It should flow from above. Also, please remove the valley to the west. Actually place nice mountains to the west going north and south and west, which accomodate the blue mountains entrance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "320ee4680ede62a106a10ecb737b4601",
  "rooms": [
    {
      "authored": {
        "centre": [
          31.0,
          -43.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          31.0,
          -43.0,
          9.55843448638916
        ]
      },
      "key": "fp:7ffcf9ecd7da",
      "map_id": "258",
      "mmapper_cell": [
        31,
        -43,
        0
      ],
      "name": "The Nan Duin"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-10-31

The waterfalls are routed to the water track (BAKE.5). The mountains west instead of the valley are a terrain change (land layer and a bake), not done in the 2026-10-31 batch: open.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): mountains west instead of the valley: LH.40-44 and RH.10-12 as MAPEDIT.162/177 (shown after the next release bake). Left: the waterfalls on the north and west of The Nan Duin 258 (water track BAKE.5: a waterfall needs a drawn drop and a course upstream; readings_water.json has only the east one with 259) and whether the valley to the west is gone (needs the bake). Visual acceptance: pending.

Outcome 2026-11-07 round 2 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains, after the verifier): Undo: drop LH.40-44 from data/overlays/land_hand.json and RH.10-12 from rock_hand.json (the mountains west). The waterfalls N and W of 258 are Left (water track BAKE.5). Visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
