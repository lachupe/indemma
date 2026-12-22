---
id: "MAPEDIT.316"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7a8211c95435a1237cf1b0e9f7d77827"
requested_at: "2026-11-01T00:10:09Z"
closed: "2026-11-15"
---

# MAPEDIT.316 — we can actually move a block of rooms to the north here. this room, room 3443 and all rooms to the s

## Request and captured context

```json
{
  "context": {
    "current_room": "3443",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3443"
  },
  "created_at": "2026-11-01T00:10:09Z",
  "description": "we can actually move a block of rooms to the north here. this room, room 3443 and all rooms to the south west of it. up to rooms 3433, and 4602. All this rooms may just be shifted 1n to close the gap with jumps between rooms.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7a8211c95435a1237cf1b0e9f7d77827",
  "rooms": [
    {
      "authored": {
        "centre": [
          252.0,
          -79.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          252.0,
          -79.0,
          1.01987087726593
        ]
      },
      "key": "mume:5361491",
      "map_id": "3443",
      "mmapper_cell": [
        252,
        -79,
        0
      ],
      "name": "Old East Road"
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

## Batch 2026-11-01

Group D, same spec. 49 rooms shifted one north: every room of x 243-252, y -83..-79 except 3431/3432 (3433-3437, 4602-4609, 4611-4618, 4620-4625 ... 3441-3443, 4626/4627, 4631-4635, 114790, 114797, 116520, 116536, 116550, 99414, 110149), plus those that would otherwise share a cell with them: High Forest 4636, 5376, 5377, the Small Waterfall 4637 above 4636, and The Small Trail 3449 above 3443. The jumps 3432-3433, 3431-4602 and 3449-3450 are steps now; no cell is shared. Costs: 3443 east to 3444 is a diagonal (3444 and the road east of it are not in the block): not a step; 4637's way down to the Dark Hall 4638 (its own space) is a 2-cell jump. Undo: drop the lines.

Batch 2026-11-01, second pass (D2): The Old East Road 3444 and 3445 are squeezed into the south halves of the cells of 4974 and 3446 (which keep the north halves), so 3443 east meets 3444 and the road goes on east with no jump; 3444 one full cell north was not possible (4974 and 3490-3492 stand over it). The Small Waterfall 4637 is back in its cell (247,-77), the north half, with The High Forest 4636 in the south half, so its way down meets A Dirty Cavern 4638 again (space untouched). No new jump in the block; the 1-cell jumps 4603/4604, 4614/4615 were there before. Undo: drop the spec's lines.

Batch 2026-11-01, third pass (D3): not done, stopped on the user's condition ("if this is the exit into the evil priest zone ... make the 3 rooms down an instance"). The way down from the Small Waterfall 4637 leads into the Dark Chapel, the evil priest zone, but not into 3 rooms reached only through it: 4638 (Dirty Cavern) - 4639 - 109850 (Small Tunnels, snakes) - up to 4666 (Praying Room) - 4665/4664/4642 (Dark Hall) - 4663 (Small Library), 4643 (Hidden Room, a priest's corpse), 4641 (Entrance to the Dark Chapel) and more: 10 or more rooms, and 4641 north opens on the Broken Hills 4668 (outdoors), so 4637 is the second way in, not the only one. That zone already is `space:the-dark-hall` (front: 4668 south). Nothing written: 4637 stays as in D2 (north half of (247,-77), 4636 south half, down way to 4638 meets). Open question for the user: should 4638-4639-109850 (the secret back door) become their own instance (front "map:4637 down"), leaving the rest of the Dark Hall as is; or leave 4637 squeezed. Block checked with geo box 241 -86 256 -74: only the 1-cell jumps 4603/4604, 4614/4615 (there before) and 4951/4959 (not ours).

- Fourth pass (2026-11-01): done already. 4638, 4639 and 109850 are members of space:the-dark-hall at storey -1, and found.json lists "4637 down" as a side door. geo: 4637 down to 4638 has jump 0. No edit was needed.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
