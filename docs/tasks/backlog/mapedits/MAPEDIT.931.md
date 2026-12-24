---
id: "MAPEDIT.931"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3f77d698838706ccd1702e5a2a6dde1a"
requested_at: "2026-11-17T14:42:13Z"
closed: "2026-11-20"
---

# MAPEDIT.931 — this is a watchtower, actual watchtower, though no way up is possible. Make it an instance and place

## Request and captured context

```json
{
  "context": {
    "current_room": "4655",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4655"
  },
  "created_at": "2026-11-17T14:42:13Z",
  "description": "this is a watchtower, actual watchtower, though no way up is possible. Make it an instance and place this broken numenorean watchtower icon here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3f77d698838706ccd1702e5a2a6dde1a",
  "rooms": [
    {
      "authored": {
        "centre": [
          240,
          -76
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
          240,
          -76,
          1.48012912273407
        ]
      },
      "key": "mume:16206727",
      "map_id": "4655",
      "mmapper_cell": [
        240,
        -76,
        0
      ],
      "name": "Old Watchtower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:42:18.944Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Moved out of the pack: done 2026-11-17 on main (f7187fe1e, hand_20261117_icons.json): An Abandoned Watchtower 17759 and Old Fortress Ruins 17758 one instance drawn as the roofless watchtower model in the south part of 17758's cell (portal 248.9,-65.2), ways in from 17760 south and 17757 west; Old Watchtower 4655 an instance with the ruined tower shell. The storey lines (17759 over 17758) wait for the next found refresh. Waits for the user's look.

## Whole tower instead of the broken one, 2026-12-24

The user on 2026-11-17: "this is a watchtower, actual watchtower, though no way up is possible. Make it an instance and place this broken numenorean watchtower icon here". Asked on 2026-12-24 which holds, with the words of 4655, "Five yards tall it is still intact", and the condition that ours looks good, the user answered "Mmm, ok" (relayed by the coordinator). The whole tower is commit e26356da8a on feat/outside-forts-1224, not landed; reverting it alone brings the broken model back.

## House kit, 2026-12-24: ready for review

feat/outside-forts-1224 @ 32043ffa9c: watchtower, ranger outpost, Old Castle of the Lone-lands and the Last Bridge fortress, seen in game pictures and accepted by House kit. Left: merge after feat/outer-homes-1224 lands, frame time of the castle, review, gate, bake.
