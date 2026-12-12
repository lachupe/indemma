---
id: "MAPEDIT.1155"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "87dcaa9205b39b121b12d15b58479741"
requested_at: "2026-11-22T13:10:41Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1155 — the desc states, that most trees were cut or ripped out here

## Request and captured context

```json
{
  "context": {
    "current_room": "115499",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115499"
  },
  "created_at": "2026-11-22T13:10:41Z",
  "description": "the desc states, that most trees were cut or ripped out here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "87dcaa9205b39b121b12d15b58479741",
  "rooms": [
    {
      "authored": {
        "centre": [
          513,
          -167
        ],
        "frame": "space:trail-in-the-camp",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:trail-in-the-camp",
        "position": [
          513,
          -167,
          0
        ]
      },
      "key": "mume:15909493",
      "map_id": "115499",
      "mmapper_cell": [
        513,
        -167,
        0
      ],
      "name": "Muddy Path in the Camp"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-22T13:10:46.720Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: D. Objects that contradict the room text (route: map-edit batch, camp at 115499)
Note: the text says most trees were cut down or ripped up

Not staged (2026-11-30 laptop batch, mapedit/ridges-hills-1130): "most of the trees have been cut down or ripped up" needs fewer trees around the camp path; there is no hand layer for trees on a room (props/cover are read, world_overlay.json is not ours to write), so it needs the cover/vegetation track (felled ground or stumps from the words). Left open.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still full of trees, like in the forest

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Retake 2026-12-11

The verifier could not answer from the pictures (tools/verify_tickets.py apply): unsure: camp ground is open with felled logs at right, but about a dozen dark conifers still stand along the path and roofs dither over the view; cannot tell cut-down from original
Missing view: room 115499, wide overview from above-south, over the whole camp

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (unsure: camp ground is open with felled logs at right, but about a dozen dark conifers still stand along the path and roofs dither over the view; cannot tell cut-down from original)
