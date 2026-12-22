---
id: "MAPEDIT.1128"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3b9b2516b83f96802e89191732a3eba6"
requested_at: "2026-11-20T00:47:52Z"
closed: "2026-11-27"
---

# MAPEDIT.1128 — again, there is just a door, without walls around the door

## Request and captured context

```json
{
  "context": {
    "current_room": "9697",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9697"
  },
  "created_at": "2026-11-20T00:47:52Z",
  "description": "again, there is just a door, without walls around the door",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3b9b2516b83f96802e89191732a3eba6",
  "rooms": [
    {
      "authored": {
        "centre": [
          508,
          -63
        ],
        "frame": "space:beorns-farmstead",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:beorns-farmstead",
        "position": [
          508,
          -63,
          0
        ]
      },
      "key": "mume:2706771",
      "map_id": "9697",
      "mmapper_cell": [
        508,
        -63,
        0
      ],
      "name": "Inside the Farmstead"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:47:57.741Z"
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

## Batch D4 2026-11-26: not fixed (stays open)

9697 west is a way out of Beorn's farmstead frame laid on its face alone: Beorn's hedge (words) runs to both corners, the gate leaf
(timber_gate) hangs in a gap with no posts because the way is HIDDEN (D4: a secret is never framed). The census finds no bare course there.
The D4 fix keeps the gate's gap clear of the hedge's fillers, but the picture is unchanged: a tall gate leaf in a sparse hedge. What the
user wants (stone walls round it: the face's closure is stone, kit mannish) against the words' hedge is a design call left open. Pictures (side-step preview, off screen): <storage>/tmp/d4/shots-after (arch); before: <storage>/tmp/d4/shots-before.

## Batch D4b 2026-11-26 (fix/batch-d): fixed, staged at gate

Decision 8: the hidden gate keeps the hedge; its leaf is the plain wooden field gate in the hedge line, no posts, no stone or mannish kit face.
bake/side_frame.py leaf_of(): a timber gate standing with no frame in a hedge, fence or wood hangs the field gate (secret or not); the client
(DoorLeafDispatch.hang()) now takes that course gate from the bake's row over the door record's timber gate. Picture (9697-close, shots2): a low
wooden gate in the hedge's gap, hedge either side, no wall.  Pictures (edges+sides preview, off screen, arch): <storage>/tmp/d4b/shots (9697: <storage>/tmp/d4b/shots2; 11492, 101802: <storage>/tmp/d4b/extra); D4's: <storage>/tmp/d4/shots-after.
