---
id: "MAPEDIT.901"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9897e89cd7d9875ef1d159f93253dfa0"
requested_at: "2026-11-16T21:34:44Z"
closed: "2026-12-12"
---

# MAPEDIT.901 — well. TO the north there is a 30cm high fence, then 2m high iron gate and then again 30cm high fence

## Request and captured context

```json
{
  "context": {
    "current_room": "12972",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12972"
  },
  "created_at": "2026-11-16T21:34:44Z",
  "description": "well. TO the north there is a 30cm high fence, then 2m high iron gate and then again 30cm high fence. First of all, make the fucking fence higher. like 1m high at least. and thicker. And irongate is correct!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9897e89cd7d9875ef1d159f93253dfa0",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -170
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
          328,
          -170,
          1.39775812625885
        ]
      },
      "key": "mume:8369891",
      "map_id": "12972",
      "mmapper_cell": [
        328,
        -170,
        0
      ],
      "name": "A Track in a Clear Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:34:50.194Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): The baked fence (bake/side_pieces.py SPEC fence, field_fence) stood 1.1 tall; now 2.0. The post-and-rail stand-in's posts and rails are thicker (src/runtime/rooms/stand_ins.gd). General: every baked fence. The iron gate is unchanged. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> I think we still need a much better, higher, solid fence. Sometimes to be used. Request a new model?

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/batch-875 gone (2026-12-01); back to the open pool.

## Picture check 2026-12-11

Room 12972, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b5/MAPEDIT.901/12972-play-north.png (one orbit view, laptop).

Verdict: fail. North boundary is still a low rail fence with a small wooden gate; no tall (2m) iron gate and the fence is not 1m high or thicker.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: fail (North boundary is still a low rail fence with a small wooden gate; no tall (2m) iron gate and the fence is not 1m high or thicker.)
