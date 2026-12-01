---
id: "MAPEDIT.1141"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "39cc8afbd33043a4eb18d6adc618a059"
requested_at: "2026-11-20T01:19:59Z"
stage: "shots"
branch: "mapedit/misty-west-1129@219116b24"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1141 — this room is broken, it got to be about as high as N and S rooms.

## Request and captured context

```json
{
  "context": {
    "current_room": "15248",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15248"
  },
  "created_at": "2026-11-20T01:19:59Z",
  "description": "this room is broken, it got to be about as high as N and S rooms.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "39cc8afbd33043a4eb18d6adc618a059",
  "rooms": [
    {
      "authored": {
        "centre": [
          374,
          -151
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          374,
          -151,
          21.0597820281982
        ]
      },
      "key": "mume:1707470",
      "map_id": "15248",
      "mmapper_cell": [
        374,
        -151,
        0
      ],
      "name": "Crevice in the Pass"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:20:04.874Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/misty-west-1129, spec tools/place_by_hand/mapedit_1129_misty_west.json (applied; one spec for the batch). No bake: shows after the coordinator's landing bake. Done. HS.783: Crevice in the Pass 15248 at most 1.5 under The Redhorn Pass 15247 north (HS.695 allowed 4.2; baked 109.4 vs 113.4 N, 112.6 S); HS.120 keeps it 0.3 under 116223 south, so about 111.9-112.3. Undo: drop HS.783. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/misty-west-1129@219116b24, spec tools/place_by_hand/mapedit_1129_misty_west.json (+ HS.781-783, sides line mapedit-1278-shadowy-lake-west); space_dump --against shows only the batch rooms and spaces; tests/test_specs_apply.py OK; waits for the coordinator's landing bake.
