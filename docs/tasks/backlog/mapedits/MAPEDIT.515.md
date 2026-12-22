---
id: "MAPEDIT.515"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a6b6d0b9a293a1cf51116cf11a633291"
requested_at: "2026-11-07T17:48:01Z"
closed: "2026-12-12"
---

# MAPEDIT.515 — i doubt this room has saurons redeye murals. Pick something different or remake the mural for this r

## Request and captured context

```json
{
  "context": {
    "current_room": "17840",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17840"
  },
  "created_at": "2026-11-07T17:48:01Z",
  "description": "i doubt this room has saurons redeye murals. Pick something different or remake the mural for this room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a6b6d0b9a293a1cf51116cf11a633291",
  "rooms": [
    {
      "authored": {
        "centre": [
          189.0,
          -140.0
        ],
        "frame": "space:the-catacombs",
        "size": [
          1.0,
          1.0
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-catacombs",
        "position": [
          189.0,
          -140.0,
          -3.0
        ]
      },
      "key": "fp:a34275cbdcc5",
      "map_id": "17840",
      "mmapper_cell": [
        189,
        -142,
        0
      ],
      "name": "The Noble Room"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): the four Noble Rooms (17840-17843) get the forest fresco (`elven_wood`) by hand in data/props/rules.json mural facets, not the red-eye daub the place's culture gave; a remake with black stripes over a nature fresco is requested in docs/model-requests.md (mural:noble-room-striped-fresco, P3). Undo: drop the four facet entries. Visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): already on main: the four Noble Rooms' forest fresco (elven_wood) by hand in data/props/rules.json mural facets (fe01613d7, MAPEDIT.515 outcome); the striped remake is in docs/model-requests.md; no new edit.
Capture rooms: 17840 17841 17842 17843

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Close shot still shows red eye-like murals on the north wall of the Noble Room

Look at: 17840/17841/17842 close, north wall, to confirm the mural motif

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.515/17840-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.515/17840-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.515/17840-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Hand forest fresco in rules.json mural facets (fe01613d7, on main); verified 2026-11-27 failed: close shot still shows red eye-like murals on the north wall of the Noble Room. Owner: other: murals. Table: docs/tasks/triage-stale-1130.md.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
