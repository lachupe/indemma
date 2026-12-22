---
id: "MAPEDIT.199"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7b3d6ed0ca1ef5cba10f130b089e2bc1"
requested_at: "2026-10-31T12:24:19Z"
closed: "2026-11-28"
---

# MAPEDIT.199 — now that the bridge is narrower some UP and DOWN exits do not match anymore. This plank exit needs t

## Request and captured context

```json
{
  "context": {
    "current_room": "667",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "667"
  },
  "created_at": "2026-10-31T12:24:19Z",
  "description": "now that the bridge is narrower some UP and DOWN exits do not match anymore. This plank exit needs to be on the bridge body.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7b3d6ed0ca1ef5cba10f130b089e2bc1",
  "rooms": [
    {
      "authored": {
        "centre": [
          47.0,
          -47.0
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
          47.0,
          -47.0,
          1.89539134502411
        ]
      },
      "key": "mume:8058646",
      "map_id": "667",
      "mmapper_cell": [
        47,
        -47,
        0
      ],
      "name": "On a Bridge"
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

Not done in the 2026-10-31 batch: the down way's mark on On a Bridge 667 is placed by the way builder, not by a hand line; it needs a look in the game against the narrowed deck (FEAT.124). Open.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): On a Bridge 667's way down (the hidden door plank) stands on the deck body (hand place exit:down at 1.5 east, 4 south of the room's middle, spec tools/place_by_hand/hand_20261107_e1_blue_mountains.json); the after capture shows the ladder on the planks. Undo: drop the 667 line from that spec. Visual acceptance: pending.

Outcome 2026-11-07 round 2 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains, after the verifier): 764's way up (the ladder) is placed at the same spot as 667's way down (spec line map:764, place only; the trial's capture shows the west-bank ladder gone and both ends on the deck; 764 stays on its storey, because a storey -1 broke its water sides and drew an ochre line); the check still lists 667/764 as not meeting, as before (the river cell and the deck share the cell). The 764 line is untested alone after dropping its storey. Undo: drop the 764 line of hand_20261107_e1_blue_mountains.json. Visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17

Capture rooms: 667

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.
