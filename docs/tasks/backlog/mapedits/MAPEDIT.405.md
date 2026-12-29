---
id: "MAPEDIT.405"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2ff19b5f1b4bb7ec6b297712c26298c5"
requested_at: "2026-11-07T01:12:21Z"
covered_by: "FIX.379"
landed: "75eaca60e239 2026-12-25"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227", "db4100ef-af00-4bec-9d3f-636144b5ce6f", "mapedit-405"]
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.405 — this and eastern rooms are somehow up / down. I guess this is a bridge and below the bridge relastio

## Request and captured context

```json
{
  "context": {
    "current_room": "11251",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11251"
  },
  "created_at": "2026-11-07T01:12:21Z",
  "description": "this and eastern rooms are somehow up / down. I guess this is a bridge and below the bridge relastionship. THis room here is a DAM and west leads into the water, but down leads also to the water. Which probably tells us that the water direction and heights are wrong. This room and western are on one height, eastern room (down one) is below and this is the dam",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2ff19b5f1b4bb7ec6b297712c26298c5",
  "rooms": [
    {
      "authored": {
        "centre": [
          241,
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
          241,
          -170,
          0.0570000000298023
        ]
      },
      "key": "mume:5229585",
      "map_id": "11251",
      "mmapper_cell": [
        241,
        -170,
        0
      ],
      "name": "On Top of a Dam"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:16:47.108Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.379.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.379 (open); stays open until that fix lands.

Epic: FEAT.272 (exits down and up), 2026-11-17

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Cause found, not coded here (a rule of the height story, too big for this batch): the water's level holds the dam's floors, so the down exit 11251 -> 11252 is unmet (heights.json `unmet`: need 3.6, got 0.0, why `water`; 11251 and 11252 both 0.35, the pool 11250 at -3.6). 11 such `water` rows map-wide (bake/story.py story_finish(): rooms held by the water solve win over up/down exits). Recorded on FIX.379; stays open for that rule.

## Audit 2026-12-20

Moved misfiled `owner: FIX.379` (status `open`) to `covered_by` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.379 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Not met, needs code (FIX.379). No bridge: 11252 is the cell east of the dam. Baked today: pool 11250 -2.68, dam 11251 0.35, 11252 0.35 (unmet down, need 3.6, got 0, why water); 11251+11252 are one river reach, and the stretch 11244-11250 sits sunk at -2.68 (source not found). A hand fall 11251->11252 is no fix: it would let the Greyflood below (11253.., 23 rooms) down to -3.25 and leave the pool 3 under the dam. No commit; branch claude/mapedit-405-ca8e5e @ 240a21927b. Views: dam:11251:orbit:270:0.5:50, dam-below:11252:eyes:270.

## Status 2026-12-23

Looked into today; it waits on FIX.379 (the dam on the Greyflood).

## Pictures 2026-12-28

Seen on main da3e28cd31: the pool 11250 and the dam 11251 stand at one height, the river east of the dam (11252) lies a step lower, with the drop between them. As the user asked. From below, the falling water reads as a clear blue sheet over reeds, not as a dam of its own. Pictures: <storage>/rented/results/main-1227-232832-3419598/pics/dam.png, dam-side.png, dam-below.png.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
