---
id: "MAPEDIT.140"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.140"
owner: "unassigned"
request_id: "c6a9f3ce5c5677e0ea3d321168879d27"
requested_at: "2026-10-26T16:23:48Z"
closed: "2026-11-02"
---

# MAPEDIT.140 — this room and all the rooms in this piece (like 2w, also 2n, ne rooms etc, all except for the instan

## Request and captured context

```json
{
  "context": {
    "current_room": "119153",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119153"
  },
  "created_at": "2026-10-26T16:23:48Z",
  "description": "this room and all the rooms in this piece  (like 2w, also 2n, ne rooms etc, all except for the instance in the exit down) All this rooms i think also fit next to the room to the south, without the yellow line!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c6a9f3ce5c5677e0ea3d321168879d27",
  "rooms": [
    {
      "authored": {
        "centre": [
          382.0,
          -140.0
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
          382.0,
          -140.0,
          27.105978012085
        ]
      },
      "key": "mume:10429876",
      "map_id": "119153",
      "mmapper_cell": [
        382,
        -140,
        0
      ],
      "name": "A Trail at the Slope"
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

## Outcome (Caradhras batch, 2026-10-27)

Done on branch claude/mapedit-138-141-caradhras: the nine rooms stand beside 15235 on Caradhras' west flank
(374-376,-145..-143), no line (tools/place_by_hand/mapedit138_141_caradhras.json). 119159 Slopes of Caradhras is a
one-room hand miniature, space:slopes-of-caradhras, in its own cell (376,-143), entered from 119157 north.

Why: drawn as a plain room there, 119159 alone raised Hollin and the western Redhorn road about 7 and dropped the
Ancient Broken Road's caves up to 35 (15269 over 15270, redhorn_pass_smoke). Bisect bakes A-J on arch (logs
~/mume/storage/caradhras/v*.log): every room but 119159 moves clean; 119159 anywhere near the trail fails. Cause
(FIX.303, branch claude/fix-warp-mmapper-cells): bake.json pinned the Arda warp's "Caradhras" point to 119159 and the
warp was fitted after the hand moves, so moving it moved the warp under the whole region. A local space's room does not
feed the warp, so the miniature keeps it out. Once FIX.303 lands (warp on MMapper's cells, Caradhras on the summit
LH.3), 119159 can be a plain room line again (the user: "in general I would object doing so, but in this case it
looks more of good deed"). Kept a hand miniature through the miniature rework (FEAT.119 hand list).

Tried and not the cure: a hand climb 15235-119153, a hand cut and a hand pair of 119155's way down into the Glacier
Ice Cave, a silent-room marker (FEAT.122, parked). Bake with the miniature: verify ok, redhorn_pass_smoke passes,
15269 124.9 under 15270 128.0, Hollin 15104 64.2, the caves 118959 91.1 (as main).

## Outcome (with FIX.303, 2026-10-28)

119159 Slopes of Caradhras is a plain room of the piece in its own cell (376,-143); space:slopes-of-caradhras is gone
(tools/place_by_hand/mapedit138_141_caradhras.json). The user, 2026-10-28: "slopes are still not finished - finish it
together with warp rooms", and on how to draw it: "Plain world room". Landed with FIX.303 (warp on MMapper's cells),
release bake 2026-10-28c: 119159 at 119.6, 15235 at 117.9, redhorn_pass_smoke passes. Left: the user's look.


## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
