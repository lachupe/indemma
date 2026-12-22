---
id: "MAPEDIT.110"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.110"
owner: "unassigned"
request_id: "3040e3e9e689719c49bab67428ace674"
requested_at: "2026-10-25T21:21:57Z"
closed: "2026-11-02"
---

# MAPEDIT.110 — Exits n here and one east are not marked as death. Instead there are some yellow arrows somewhere.

## Request and captured context

```json
{
  "context": {
    "current_room": "6572",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6572"
  },
  "created_at": "2026-10-25T21:21:57Z",
  "description": "Exits n here and one east are not marked as death. Instead there are some yellow arrows somewhere.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3040e3e9e689719c49bab67428ace674",
  "rooms": [
    {
      "authored": {
        "centre": [
          373.0,
          -64.0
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
          373.0,
          -64.0,
          3.08254075050354
        ]
      },
      "key": "mume:11340596",
      "map_id": "6572",
      "mmapper_cell": [
        373,
        -64,
        0
      ],
      "name": "Canyon Trail"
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

## Status

2026-10-26, branch claude/mapedit-110-deathtrap-lines-5b9450 (client only, no bake). Waits on the user's eye.
- Cause: 6572 north and 6573 north (the "one east") both lead to the deathtrap 6587 Canyon, which MMapper put three cells
  east at (376,-64); ExitLines.jumps_of() drew a line for each, the two ochre "yellow arrows".
- Fix: jumps_of() (src/runtime/world/exit_lines.gd) skips a way whose room is a deathtrap. The way keeps what every deathtrap
  way has at the room's side: the "⚠ DEATH" label and the skull death post (RoomExits.build_exit_marker()). No new mark.
- Test: tests/exit_lines_smoke.gd, two rooms side by side whose ways north lead to one deathtrap three cells east: no
  line, warning "DEATH", death post built. With --map it prints how many deathtrap ways over the map no longer draw a line (that run was not done).
- Gate: tools/quick_gate.sh exit_lines_smoke on arch, PASSED (4 of 4).
- Captures (arch): storage/tmp/mapedit110/{before,after}/m110-657{2,3}-{orbit,north}.png. The lines are gone after the fix.
  The labels and posts stand at both north sides. At 6573 a shrub of the cliff lip's dressing partly hides the post and
  label from above, and the eyes view from 6573 facing north does not show it. That is left for a follow-up.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
