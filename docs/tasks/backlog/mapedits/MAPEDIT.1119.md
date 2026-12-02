---
id: "MAPEDIT.1119"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "97d97b452f14a6eac7a10a0b2ffa7655"
requested_at: "2026-11-20T00:21:14Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1119 — move this room 1 more south and the eastern room next to it ON THIS SIDE

## Request and captured context

```json
{
  "context": {
    "current_room": "8470",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8470"
  },
  "created_at": "2026-11-20T00:21:14Z",
  "description": "move this room 1 more south and the eastern room next to it ON THIS SIDE",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "97d97b452f14a6eac7a10a0b2ffa7655",
  "rooms": [
    {
      "authored": {
        "centre": [
          456,
          -52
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
          456,
          -52,
          19.4021739959717
        ]
      },
      "key": "mume:12902546",
      "map_id": "8470",
      "mmapper_cell": [
        454,
        -53,
        0
      ],
      "name": "A Sparkling Spring"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:21:31.871Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: 'ON THIS SIDE' for the eastern room is unclear and its cell (457,-53) is taken by the Bottom of the Waterfall; needs the user. Not staged.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> NOPE. FABLE THIS PROBLEM. The room 8469 is STILL ONE THE NORTHERN SIDE. Literally MOVE IT one WEST OF 8467. I don't get what is so complicated. FABLE THIS

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.
