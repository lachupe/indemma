---
id: "MAPEDIT.1116"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4fdaec51358ddae6fba0a26d9bf13410"
requested_at: "2026-11-20T00:19:14Z"
covered_by: "FIX.797"
landed: "0b5f16233bb8 2026-12-19"
user_word: {"quote": "Yes, but send this to house kit to replace with something better. For now, close the ticket", "day": "2026-12-24", "source": "the user to the verification session, shown 12112-play-south and asked whether the icon reads as a village", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1116 — its a village not a cottage, replace the icon

## Request and captured context

```json
{
  "context": {
    "current_room": "12112",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12112"
  },
  "created_at": "2026-11-20T00:19:14Z",
  "description": "its a village not a cottage, replace the icon",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4fdaec51358ddae6fba0a26d9bf13410",
  "rooms": [
    {
      "authored": {
        "centre": [
          281,
          -166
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
          281,
          -166,
          1.2525475025177
        ]
      },
      "key": "mume:13841772",
      "map_id": "12112",
      "mmapper_cell": [
        281,
        -166,
        0
      ],
      "name": "Entrance to a Hidden Village"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:19:23.454Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): icon wrong kind or size (special objects): the class is FEAT.287; fixed with it.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Same issue. It is still a cottage

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed by the user, 2026-12-24

> Yes, but send this to house kit to replace with something better. For now, close the ticket

Source: the user to the verification session, shown 12112-play-south and asked whether the icon reads as a village. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
