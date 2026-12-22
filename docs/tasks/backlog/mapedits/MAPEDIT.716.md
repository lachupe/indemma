---
id: "MAPEDIT.716"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fa7bf163e44c4b51b1d4afa175962738"
requested_at: "2026-11-14T10:20:57Z"
closed: "2026-12-12"
---

# MAPEDIT.716 — the arch is likely the entrance to the building

## Request and captured context

```json
{
  "context": {
    "current_room": "116674",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116674"
  },
  "created_at": "2026-11-14T10:20:57Z",
  "description": "the arch is likely the entrance to the building",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fa7bf163e44c4b51b1d4afa175962738",
  "rooms": [
    {
      "authored": {
        "centre": [
          225,
          -29
        ],
        "frame": "space:entrance-hall-of-a-small-tower",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:entrance-hall-of-a-small-tower",
        "position": [
          225,
          -29,
          0
        ]
      },
      "key": "mume:10708311",
      "map_id": "116674",
      "mmapper_cell": [
        225,
        -29,
        0
      ],
      "name": "At a Black Tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T10:21:03.144Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114): the stone arch north of At a Black Tower 116674 ("the entrance, a wide arch of chiselled stone ... A dark doorway leads into the tower") is now the entrance of the small black tower: a hand site row for space:entrance-hall-of-a-small-tower (data/overlays/instances_hand.json) names the inner way 116674 north as an archway of stone set into the building, the map's door leaf kept in it, beside the existing hidden blackthorn door 116672 east (copied unchanged). Needs the next bake to show. Decided by worker, 2026-11-14, from the room words (no adviser was asked). Undo: drop the row of space:entrance-hall-of-a-small-tower in instances_hand.json. Visual acceptance: pending.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 116674: the stone arch still stands alone in the yard south of the building; the building has its own door.

Look at: 116674-close

Pictures:
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.716/116674-play-north.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.716/116674-play-south.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.716/116674-overview.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.716/116674-close.png

Left 2026-11-19 (pack-1119): needs code: the hand site row (data/overlays/instances_hand.json) already names the arch 116674 north as the tower's way in; the arch still stands loose in the yard: FIX.68's class (an archway the words say leads somewhere stands loose).

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> The archeway is still in the room. Entrance to the NORTH is the wide arch of chissled stone

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
