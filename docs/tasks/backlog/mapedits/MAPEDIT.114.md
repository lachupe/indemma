---
id: "MAPEDIT.114"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.114"
owner: "Mapedits"
request_id: "59ea549ec1eff5dd4b22e3fd8b65e6e9"
requested_at: "2026-10-25T21:24:21Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:57:27Z"}
---

# MAPEDIT.114 — east seems available

## Request and captured context

```json
{
  "context": {
    "current_room": "6981",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6981"
  },
  "created_at": "2026-10-25T21:24:21Z",
  "description": "east seems available",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/indemma-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "59ea549ec1eff5dd4b22e3fd8b65e6e9",
  "rooms": [
    {
      "authored": {
        "centre": [
          384.0,
          -72.0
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
          384.0,
          -72.0,
          2.12465214729309
        ]
      },
      "key": "mume:11753726",
      "map_id": "6981",
      "mmapper_cell": [
        384,
        -72,
        0
      ],
      "name": "North Bruinen"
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

## Status 2026-10-26 (coordinator, from FIX.296's census)

Fixed by the closed-sides fix (FIX.296, 2026-10-26): 6981 east (a 4.3-4.6 step over a slope under 45 degrees) now stands a rock line. Waits for the user's look.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): reject. Still looks quite available

Triage 2026-11-07 (map-edit coordinator): another track's: sides FIX.296.

## Water sides 2026-11-22 (walls worker)

The user, 2026-11-22, on closed sides across open water: "If i requested the rooms to connect, then leave this connection as is - i asked for several rivers to flow under the bridges, where the room was missing." No class rule: water to water stays open unless a ticket asks for a barrier there.
6981 east: a closed side with reeds, thicket and stones laid (55 pieces, 2026-11-22 bake); not water on both sides, so not this class; the reeds close nothing (FIX.496b). Needs a picture of its own; stays open.
