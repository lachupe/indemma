---
id: "MAPEDIT.164"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.164"
owner: "unassigned"
request_id: "9376120576a6fe880319ada9d1a95dad"
requested_at: "2026-10-28T21:51:27Z"
closed: "2026-11-02"
---

# MAPEDIT.164 — this should be part of the city instance

## Request and captured context

```json
{
  "context": {
    "current_room": "84",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "84"
  },
  "created_at": "2026-10-28T21:51:27Z",
  "description": "this should be part of the city instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9376120576a6fe880319ada9d1a95dad",
  "rooms": [
    {
      "authored": {
        "centre": [
          29.0,
          -48.0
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
          29.0,
          -48.0,
          6.79347848892212
        ]
      },
      "key": "mume:12080617",
      "map_id": "84",
      "mmapper_cell": [
        29,
        -47,
        0
      ],
      "name": "A Big Pond"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

## Triage (2026-10-28)

Rooms: A Big Pond, map id 84, key mume:12080617, cell (29,-47,0) displayed at (29,-48) (arrow census A037 shift). It is the front room of space:a-space-in-the-wild-2 (instance, base (29,-49,0), front "mume:12080617 south", 9 rooms, hand number 1281).
Legend home check: not a legend home (not in LEGEND_HOMES nor the census list). Request reading: "the city instance" is the Dwarven Halls of the Blue Mountains instance (space:the-dwarven-halls-of-the-blue-mountains, front Marble Staircase 86), so the pond, and with it its small wild-2 instance, should join that instance rather than stand as its own instance; confirm that is meant (the pond sits at the gate, outside the 124-room instance's front) before editing. Entrance involved: FEAT.141. Related: MAPEDIT.162 (the gate and the ridge), same spot.

Batch: MAPEDIT.160, 161, 163, 164 and 162 are one place (the Blue Mountains gate, cells x 23..32, y -48..-44), one worktree/spec if processed; MAPEDIT.159 is a look and goes with FEAT.144/145.

Batch worker (2026-10-29): SKIPPED, not a small edit, status stays open. Joining the pond to the halls instance is a membership edit plus the nested wild-2 instance (parent), but: (1) arrow-census lines A037 (the pond and its south hallway shifted by [0,-1,0]) and A079 (wild-2 an instance entered from the pond) in tools/place_by_hand/arrows.json depend on the pond standing in the world, and would be dropped or restated; (2) 97413 Ippo's Barrack (a legend home, MAPEDIT.163) is entered from the pond, so the pond's place decides its door; (3) the triage asks to confirm the reading first (the pond and its park sit at the gate, 17652 A Small Park beside it is already in the halls). The words ("the city instance" = the Dwarven Halls) look right, so with the user's yes it is one membership line plus a nested wild-2 and the arrow lines taken out; do it with MAPEDIT.162, 163 and 160 as one Blue Mountains gate piece.

Outcome (2026-10-29): the user's "city instance" read as the Dwarven Halls of the Blue Mountains. The pond 84 is now a member of space:the-dwarven-halls-of-the-blue-mountains in its MMapper cell (29,-47) of the instance frame (east of A Small Park, free), and space:a-space-in-the-wild-2 (9 rooms) is nested in the halls (parent), its door on the pond's south side (the city's one nested space). arrows.json lines A037 (84, 97413 shifts) and A079 (the wild-2 space) were taken out and the nested instance restated in mapedit160_164_blue_mountains.json; Ippo's Barrack (MAPEDIT.163) stays behind the pond as a legend door. Census: 292 arrows before and after, no arrow in the place; entrances 1847 -> 1850 (Ippo and the obsidian block doors, the nested instance). Neighbouring halls rooms (80, 83, 74, 17652) change only their side-building flags beside the pond. Undo: drop mume:12080617 from the halls spec's rooms and the parent of wild-2, and put arrow:A037/A079 back into arrows.json from git. Look at: the pond standing inside the halls, the door south. Batch: branch mapedit/batch-160-164 (one Blue Mountains batch, 2026-10-29, the user's choice "one batch, my read"; specs tools/place_by_hand/mapedit160_164_blue_mountains.json and mapedit161_halls_passage.json; land_hand.json LH.4). Visual acceptance: pending.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
