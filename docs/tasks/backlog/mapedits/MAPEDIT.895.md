---
id: "MAPEDIT.895"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6e057b352c1f87e44e4f5b13dd990fcf"
requested_at: "2026-11-16T21:23:45Z"
closed: "2026-12-12"
---

# MAPEDIT.895 — it turns out this is also a tree and this two rooms are tree insides

## Request and captured context

```json
{
  "context": {
    "current_room": "12495",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12495"
  },
  "created_at": "2026-11-16T21:23:45Z",
  "description": "it turns out this is also a tree and this two rooms are tree insides",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6e057b352c1f87e44e4f5b13dd990fcf",
  "rooms": [
    {
      "authored": {
        "centre": [
          271,
          -177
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
          271,
          -177,
          0.72244393825531
        ]
      },
      "key": "mume:8673328",
      "map_id": "12495",
      "mmapper_cell": [
        271,
        -177,
        0
      ],
      "name": "Hollow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:23:50.891Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): Hollow 12495 and Lair of the Termite 12536 are one instance (space:lair-of-the-termite, named Hollow), entered from Flat Land 12400 south, its icon the big hollow tree Tree_Trunk_Giant_Chamber.glb in 12495's old cell (spec hand_20261116_hollow_tree.json). Undo: drop the spec. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> no tree yet

Capture rooms: 12495

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Dome is rock-textured with a 'tree' label; does not read as a tree, still no tree

Look at: 12495 low/side from outside: trunk and bark

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.895/12495-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.895/12495-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.895/12495-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/batch-875 gone (2026-12-01); back to the open pool.

## Picture check 2026-12-11

Room 12495, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b4/MAPEDIT.895/12495-play-north.png (one orbit view, laptop).

Verdict: retake. Dark rock-textured hollow blob; cannot tell if it reads as tree insides. Need a lit interior view.

Missing view: Dark rock-textured hollow blob; cannot tell if it reads as tree insides. Need a lit interior view.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Dark rock-textured hollow blob; cannot tell if it reads as tree insides. Need a lit interior view.)
