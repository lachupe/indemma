---
id: "MAPEDIT.942"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1298b0807941f75979287321142a2182"
requested_at: "2026-11-17T20:24:35Z"
closed: "2026-12-12"
---

# MAPEDIT.942 — this fissure became a way too deep canyon and the bridge over it disappeared. Also the trail from no

## Request and captured context

```json
{
  "context": {
    "current_room": "13812",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13812"
  },
  "created_at": "2026-11-17T20:24:35Z",
  "description": "this fissure became a way too deep canyon and the bridge over it disappeared. Also the trail from north to south goes over the bottom of the canyon instead of the bridge",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1298b0807941f75979287321142a2182",
  "rooms": [
    {
      "authored": {
        "centre": [
          319,
          -200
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
          319,
          -200,
          -1.05171537399292
        ]
      },
      "key": "mume:1620702",
      "map_id": "13812",
      "mmapper_cell": [
        319,
        -200,
        0
      ],
      "name": "Dark Depths of the Fissure"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T20:24:41.032Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): partly done on main: the natural bridge is back, A Natural Bridge over a Fissure 17898 baked as a bridge deck at 13.0 over Dark Depths of the Fissure 13812 (heights.json kind bridge, river 13812; hand line `over` of MAPEDIT.26), so the trail Worn Trail 13823 to Three Way Crossing 13783 crosses on it. The depth is FEAT.227's canyon rule (the fissure floors 13812/13813 at about -4.6, some 18 under the plains at 13-14, near the class cap of 19). (The question is under `## Question for the user`.)

## Answer 2026-12-08

The question: How deep should the fissure lie under the plains (now about 18; the words say "well below the level of the plains" and "towering rock walls")?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> The bridge is indeed there, just transparent when i am below. It is ok. The fissure feels like too deep, but the description indeed states it is hundred feets deep. So, lkets keep iut that way. Close the ticket

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
