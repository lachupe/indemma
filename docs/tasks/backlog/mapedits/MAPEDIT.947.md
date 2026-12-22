---
id: "MAPEDIT.947"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6e0b53f07e77d11920e10820aa0de18a"
requested_at: "2026-11-17T20:31:56Z"
closed: "2026-11-28"
---

# MAPEDIT.947 — place a proper vilalge icon to the north, if needed move the "mansion" stone dwelling in the next ro

## Request and captured context

```json
{
  "context": {
    "current_room": "12862",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12862"
  },
  "created_at": "2026-11-17T20:31:56Z",
  "description": "place a proper vilalge icon to the north, if needed move the \"mansion\" stone dwelling in the next room to the north and generate a palisade icon",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6e0b53f07e77d11920e10820aa0de18a",
  "rooms": [
    {
      "authored": {
        "centre": [
          317,
          -181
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
          317,
          -181,
          1.65463650226593
        ]
      },
      "key": "mume:4570974",
      "map_id": "12862",
      "mmapper_cell": [
        317,
        -181,
        0
      ],
      "name": "Track Leading to a Camp"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T20:32:01.767Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): space:a-small-encampment is an instance drawn as a village icon (0.8 a side) in the free cell north of Track Leading to a Camp 12862 (317,-180), facing it; the stone dwelling's hut moved into the cell north of that (12861's own cell, MAPEDIT.944). Spec tools/place_by_hand/hand_20261119_dunland_track.json. Undo: drop the space entry, apply again (--force). Left 2026-11-19: needs a model: the palisade icon (none exists; a row for docs/model-requests.md, not written by this pack). Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Better, but we'd better still get a Wuda village icon

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> North is a generic hamlet (small thatched houses behind a row of round bushes and a short fence), not the Wuda village the user asked for, and no palisade; white blob objects stand east of the track.

Look at: 12862-side-north, 12862-play-north (white objects right)

Pictures:
- <storage>/tmp/shots-4b17-b4/MAPEDIT.947/12862-play-north.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.947/12862-side-north.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.947/12862-overview.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.947/12862-close.png

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> North of 12862 is now a loose Dunland camp (round house, tents, byre, fences) with no palisade, not the village icon with a palisade the user asked for; its west way (12864) runs into a post-rail fence between two tents.

Look at: 12862-side-north; gem small-encampment in-12864

Pictures:
- <storage>/ticket-shots/s1122i-b/MAPEDIT.947/12862-play-north.png
- <storage>/ticket-shots/s1122i-b/MAPEDIT.947/12862-side-north.png
- <storage>/ticket-shots/s1122i-b/MAPEDIT.947/12862-overview.png
- <storage>/ticket-shots/s1122i-b/MAPEDIT.947/12862-close.png

Capture rooms: 12862
