---
id: "MAPEDIT.1046"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9381e139968e1a2f09dcb0086b90d504"
requested_at: "2026-11-19T00:10:37Z"
landed: "c808784a56b8 2026-12-15"
asked_user: "2026-12-16 c808784a56b8 2aeec11bdbfb4548 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1046 — only the icon is not clear, may be this tunnel like cave? with two entrances? A tunnel?

## Request and captured context

```json
{
  "context": {
    "current_room": "104784",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104784"
  },
  "created_at": "2026-11-19T00:10:37Z",
  "description": "only the icon is not clear, may be this tunnel like cave? with two entrances? A tunnel?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9381e139968e1a2f09dcb0086b90d504",
  "rooms": [
    {
      "authored": {
        "centre": [
          513,
          -88
        ],
        "frame": "space:hidden-path-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          511,
          -80,
          2.09841299057007
        ]
      },
      "key": "mume:16691569",
      "map_id": "104784",
      "mmapper_cell": [
        513,
        -88,
        0
      ],
      "name": "Hidden Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:10:43.096Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Done with MAPEDIT.1045: the path's icon is a cave mouth (icon cave) on the side between the two rooms that lead in, and the second way (from 104782) is drawn by the same icon. Spec hand_20261119_mirkwood_west.json. Undo: drop the hidden-path-2 line.

Left 2026-11-19: needs a model: a two-mouthed tunnel icon (one opening toward each room) does not exist; the cave icon is the stand-in. FEAT.178 (models wanted) is its home, and the coordinator adds the docs/model-requests.md row. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> We have this pipe like tunnel, use it? render new?

Capture rooms: 104784, 1046

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 104784 is a shrub-ringed clearing with no tunnel-like cave or two entrances.

Look at: 104784 icon close from outside

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1046/104784-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1046/104784-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1046/104784-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.
