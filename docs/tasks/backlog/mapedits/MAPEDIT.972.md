---
id: "MAPEDIT.972"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f5a219763a7113c61f230754d98a8473"
requested_at: "2026-11-17T22:17:14Z"
closed: "2026-12-12"
---

# MAPEDIT.972 — also no walls in this room

## Request and captured context

```json
{
  "context": {
    "current_room": "13963",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13963"
  },
  "created_at": "2026-11-17T22:17:14Z",
  "description": "also no walls in this room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f5a219763a7113c61f230754d98a8473",
  "rooms": [
    {
      "authored": {
        "centre": [
          329,
          -213
        ],
        "frame": "space:in-a-small-village",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:in-a-small-village",
        "position": [
          329,
          -213,
          0
        ]
      },
      "key": "mume:12813073",
      "map_id": "13963",
      "mmapper_cell": [
        329,
        -213,
        0
      ],
      "name": "A Wooden House"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T22:17:19.378Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Related

Likely the same cause as the red flag MAPEDIT.953 (rooms drawn small behind a way-in look that no builder stands, so no walls; fix/outpost-walls-953, package m1118a). Check this room after that lands; if walls are still missing, it is a second cause.

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: 13963 walled from inside (o972). Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): already on main: 13963 walled from inside (7793f3940); no new edit.
Capture rooms: 13963

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> room 13963 clearly still has stone walls all round

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.972/13963-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.972/13963-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.972/13963-close.png

## Triage 2026-11-30

Verdict a (fixed by another branch): The request was 'no walls in this room': 7793f3940 (Huts: a building model room keeps its kit walls, shown from inside only; MAPEDIT.971/972/974/975) walls 13963; walls worker look 2026-11-22 confirms 'walled from inside'. The 2026-11-27 verifier's fail ('still has stone walls all round') reads the request backwards. Table: docs/tasks/triage-stale-1130.md.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-11-30: The request was 'no walls in this room': 7793f3940 (Huts: a building model room keeps its kit walls, shown from inside only; MAPEDIT.971/972/974/975)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
