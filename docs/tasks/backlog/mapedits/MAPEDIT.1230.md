---
id: "MAPEDIT.1230"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "846b6a6412a57e477e8cdc15ce8f33d7"
requested_at: "2026-11-25T23:49:32Z"
landed: "65489570f3c4 2026-12-22"
asked_user: "2026-12-24 65489570f3c4 ac410b7d7d905236 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1230 — the house here is not proper thing, this are ruins. add some rubble and ruined walls or something li

## Request and captured context

```json
{
  "context": {
    "current_room": "7304",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7304"
  },
  "created_at": "2026-11-25T23:49:32Z",
  "description": "the house here is not proper thing, this are ruins. add some rubble and ruined walls or something like this. down is an exit to the cellar",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "846b6a6412a57e477e8cdc15ce8f33d7",
  "rooms": [
    {
      "authored": {
        "centre": [
          399,
          -81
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
          399,
          -81,
          4.8828125
        ]
      },
      "key": "mume:14890975",
      "map_id": "7304",
      "mmapper_cell": [
        399,
        -81,
        0
      ],
      "name": "Small Ruin"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:49:37.984Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/batch3-1130, the Trollshaws and the Ettenmoors rim): asks for a ruin look (rubble, ruined walls) for Small Ruin 7304 instead of the house, and its down way to the cellar (space:in-the-dark-cellar): a ruin model or kit and an up/down way, other tracks. Left open.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Model plan (2026-12-11)

- Thing: `houses_ruined_stone_cottage (pack houses-1123) with building:mannish-house-ruined and the ruin kit: module:ruin-wall-mannish-run/breach/corner, prop:rubble-heap-dressed`
- Classification: READY
- Place: map room 7304 Small Ruin (the Ettenmoors), with the cellar way down (space:in-the-dark-cellar)
- Culture: Men of the North / Eriador farm stone
- Tone: ruined, bare, broken floor over a cellar, muted
- Existing models checked: assets.py find ruin house: houses_ruined_stone_cottage (a roofless fieldstone cottage, walls broken), p1_house_ruined, mapedit_models_ruined_village_street; ruin-wall-mannish kit installed 2026-11-19 (unplaced); prop:rubble-heap-dressed installed
- Verdict: READY/FIT: no new model. Place the roofless ruined stone cottage plus rubble instead of the whole house; the down way is another track (FIX.797 hand row).
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
