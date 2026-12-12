---
id: "MAPEDIT.1120"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4c556d1d9cd0948e391e19b7cd47d83f"
requested_at: "2026-11-20T00:21:50Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1120 — archway west needs walls or shall be gone

## Request and captured context

```json
{
  "context": {
    "current_room": "97368",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "97368"
  },
  "created_at": "2026-11-20T00:21:50Z",
  "description": "archway west needs walls or shall be gone",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4c556d1d9cd0948e391e19b7cd47d83f",
  "rooms": [
    {
      "authored": {
        "centre": [
          21,
          -41
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          21,
          -41,
          -1
        ]
      },
      "key": "fp:02fbd58971fc",
      "map_id": "97368",
      "mmapper_cell": [
        20,
        -38,
        0
      ],
      "name": "Dum Khazdul"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:21:55.330Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): a side or wall missing, a door or arch with no wall: the class is FIX.597; fixed with it.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: a door or arch with no wall is the class FIX.597.

## Outcome 2026-12-01

Checked on main 2026-12-01 (Blue Mountains session): 97368's west side is open with no lone archway left (pictures storage/bm-halls/cap-me1/me1120-97368-w.png, -orbit.png): the arch is gone, as the user allowed ("or shall be gone"). Done.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> It is literally still at exact same position with no walls whatsoever. Fable the problem - why can't you just ADD walls to a PROPER dwarven archway or doorway. This one is generic, basic and all over the map

## Root cause (2026-12-02)

Covered by FIX.794 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
