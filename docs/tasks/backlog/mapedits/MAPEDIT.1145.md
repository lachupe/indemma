---
id: "MAPEDIT.1145"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d5755a077ad9636a2cf5e756f014871d"
requested_at: "2026-11-20T01:22:41Z"
superseded_by: "MAPEDIT.1144"
closed: "2026-12-21"
---

# MAPEDIT.1145 — north west (two rooms to the north) is still missing a wall

## Request and captured context

```json
{
  "context": {
    "current_room": "13233",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13233"
  },
  "created_at": "2026-11-20T01:22:41Z",
  "description": "north west (two rooms to the north) is still missing a wall",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d5755a077ad9636a2cf5e756f014871d",
  "rooms": [
    {
      "authored": {
        "centre": [
          341,
          -186
        ],
        "frame": "space:dunlending-hut",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dunlending-hut",
        "position": [
          341,
          -186,
          0
        ]
      },
      "key": "mume:6437595",
      "map_id": "13233",
      "mmapper_cell": [
        342,
        -186,
        0
      ],
      "name": "Chieftain's Quarters"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:22:56.115Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): a side or wall missing, a door or arch with no wall: the class is FIX.597; fixed with it.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o1145): 13233 is walled from inside; the side two rooms north is 13235's north (see MAPEDIT.1144). Pictures: ../storage/tmp/walls/before1..3 (arch).

## Batch D4 2026-11-26: not fixed (stays open)

Same side as MAPEDIT.1144 (13235 north, two rooms north-west of 13233): held `model` under the Dunland round house, which does not reach it. Pictures (side-step preview, off screen): <storage>/tmp/d4/shots-after (arch); before: <storage>/tmp/d4/shots-before.

## Batch D4b 2026-11-26 (fix/batch-d): not staged

Same side as MAPEDIT.1144 (13235 north): laid from its words now, the palisade; the picture is unchanged (see 1144).  Pictures (edges+sides preview, off screen, arch): <storage>/tmp/d4b/shots (9697: <storage>/tmp/d4b/shots2; 11492, 101802: <storage>/tmp/d4b/extra); D4's: <storage>/tmp/d4/shots-after.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: same side as MAPEDIT.1144 (13235 north), FIX.597.

Worker me-1201d, 2026-12-01: the same side as MAPEDIT.1144 (13235 north): block B5, left for the Caves session.

## Superseded 2026-12-21 by MAPEDIT.1144

The same side, 13235 north. Audit 2026-12-21, reviewed by Fable.

## Map-edit package 2026-12-21

One part belongs to FIX.793; see its note of 2026-12-21.
