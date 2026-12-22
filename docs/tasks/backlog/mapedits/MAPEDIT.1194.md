---
id: "MAPEDIT.1194"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "540f82017c794e3826cfb2cf814b3a83"
requested_at: "2026-11-25T22:42:35Z"
closed: "2026-12-02"
---

# MAPEDIT.1194 — bald hill, it says

## Request and captured context

```json
{
  "context": {
    "current_room": "5911",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5911"
  },
  "created_at": "2026-11-25T22:42:35Z",
  "description": "bald hill, it says",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "540f82017c794e3826cfb2cf814b3a83",
  "rooms": [
    {
      "authored": {
        "centre": [
          341,
          -80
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
          341,
          -80,
          2.56283974647522
        ]
      },
      "key": "mume:11894563",
      "map_id": "5911",
      "mmapper_cell": [
        341,
        -80,
        0
      ],
      "name": "Bald Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:42:40.507Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/ridges-hills-1130): Bald Hills 5911 already stands as a hill (11.8, a crown over the road at about 5; off-screen look 2026-11-30, orbit of 5911), but trees stand on and round its green top. "Bald" means no trees on the top; there is no hand layer for trees on a room, so it needs the vegetation track (a bald-top rule from the name or words). Left open.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still not bald. there is grass

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Answer 2026-12-02

Question: Bald Hills' name says bald; its description says its sides are "clad in grass, moss and young conifers". Should
the name outrank the description?

> keep the grass etc, note it down, close the ticket

Closed with no change: the words outrank the name for land and growth (ADR 0211). The hill already stands as its words say.
