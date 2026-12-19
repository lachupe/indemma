---
id: "MAPEDIT.1111"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "98d6e7064f291f0676fbcf1f36325341"
requested_at: "2026-11-20T00:12:12Z"
covered_by: "FIX.797"
landed: "0b5f16233bb8 2026-12-19"
stage: "shots"
stage_note: "landed 2026-12-19: its rooms changed in the package of FIX.797 (tied feed); next: tools/verify_tickets.py capture --queue, a verifier's verdicts, apply"
---

# MAPEDIT.1111 — i bet all of this is a ruined numenor style. Is it?

## Request and captured context

```json
{
  "context": {
    "current_room": "5047",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5047"
  },
  "created_at": "2026-11-20T00:12:12Z",
  "description": "i bet all of this is a ruined numenor style. Is it?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "98d6e7064f291f0676fbcf1f36325341",
  "rooms": [
    {
      "authored": {
        "centre": [
          265,
          -82
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          265,
          -82,
          0
        ]
      },
      "key": "mume:15499915",
      "map_id": "5047",
      "mmapper_cell": [
        265,
        -82,
        0
      ],
      "name": "Castle Yard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:12:33.757Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still not numenorean

## Root cause (2026-12-02)

Covered by FIX.791, FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.
