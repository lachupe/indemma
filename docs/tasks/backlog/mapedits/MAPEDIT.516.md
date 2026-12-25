---
id: "MAPEDIT.516"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fea8234d7f89ca8432b94f3714e0275f"
requested_at: "2026-11-07T17:48:28Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.516 — this is not a legendhome! exit west is missing, there is a door

## Request and captured context

```json
{
  "context": {
    "current_room": "17847",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17847"
  },
  "created_at": "2026-11-07T17:48:28Z",
  "description": "this is not a legendhome! exit west is missing, there is a door",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fea8234d7f89ca8432b94f3714e0275f",
  "rooms": [
    {
      "authored": {
        "centre": [
          192.0,
          -139.0
        ],
        "frame": "space:the-catacombs",
        "size": [
          1.0,
          1.0
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-catacombs",
        "position": [
          192.0,
          -139.0,
          -3.0
        ]
      },
      "key": "fp:9fed4e5068bd",
      "map_id": "17847",
      "mmapper_cell": [
        192,
        -141,
        0
      ],
      "name": "The Treasure Chamber"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): not a legend's home: the follow-up's model entrance (e4343b533) makes the Catacombs an instance; the Treasure Chamber (17847) and the Wightlord's Chamber (17846, west) stand side by side and meet (check). Whether the door between them is drawn: in the captures. Visual acceptance: pending.


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Done already on main: the Catacombs became an instance (e4343b533, landed with mapedit/1107-b-followup-2, 7db2b6a91) and the Treasure Chamber 17847 and the Wightlord's Chamber 17846 stand side by side and meet. The door west is in the map as a DOOR (seen from 17846 it is HIDDEN): drawn as a wall-kit door once found or with Discovery off (FIX.512, 366df23ff). Staged shots: judge the door in the picture.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: done already on main (see the record's 2026-12-01 note)

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. No longer a legend home (space:the-catacombs, portal). West door is baked as a furniture leaf "statue" 0.6 wide x 2.6, no arch; wall pieces leave about 3.8 units open. Whether a statue in a gap reads as a door is not in the data. guard: none Owed: a picture after the next bake (MAPEDIT_516:17847:side:west).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
