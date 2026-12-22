---
id: "MAPEDIT.635"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4a1ae95b39ceb5028adc68432930e2fd"
requested_at: "2026-11-13T20:05:13Z"
closed: "2026-11-28"
---

# MAPEDIT.635 — again, same story. The mill is not an object in this room It's the room to the west. West is THE mil

## Request and captured context

```json
{
  "context": {
    "current_room": "117336",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117336"
  },
  "created_at": "2026-11-13T20:05:13Z",
  "description": "again, same story. The mill is not an object in this room It's the room to the west. West is THE mill.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4a1ae95b39ceb5028adc68432930e2fd",
  "rooms": [
    {
      "authored": {
        "centre": [
          210.0,
          -60.0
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
          210.0,
          -60.0,
          0.87105131149292
        ]
      },
      "key": "mume:3725128",
      "map_id": "117336",
      "mmapper_cell": [
        210,
        -60,
        0
      ],
      "name": "Before a Large Mill"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

The run-down mill is an instance drawn west of Before a Large Mill 117336 with the installed broken post-mill model (as MAPEDIT.522), in the east half of the cell of Burned Field behind a Mill 117330 (209.25,-60), which keeps the west half ("A mill looms in the eastern distance"); the windmill prop in 117336 is taken out (kind windmill suppressed). Undo: drop the space entry space:inside-a-run-down-mill and the 117330 and 117336 lines from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> I think this mill is functioning. Check the descriptions. If it is functioning and not ruined, we need a proper modes for normal mill. Also, the mill is placed JUST outside of the room it belongs in. It is west of the western border of the room.
> Please, run fable adviser to find out why icons are often placed incorrectly.

## Outcome (redo) 2026-11-14 (branch mapedit/accept-redo-arch)

The mill is a working, run-down stone tower mill (117345: "stone walls", "this tower"; 117336: rot only "begun", sails whole): the broken post-mill model is dropped and the mill's outside is the white round stone tower (space:inside-a-run-down-mill icon tower, no model), standing in the west half of Before a Large Mill 117336's own cell (portal at 209.75,-60, 0.5 by 0.5, door east into the room); 117336 is drawn in the east half of its cell, and Burned Field behind a Mill 117330 has its whole cell again (its line dropped). A working tower-mill model is requested: docs/model-requests.md `building:windmill-tower-mill-rundown` (no generation). Decided by Fable, 2026-11-14: a working run-down stone tower mill, for now the white round stone tower icon in the west half of 117336's own cell, door east; a tower-mill model requested. On the user's question why icons are often placed wrong (Fable, 2026-11-14): the rule's footprint is by design the free cell beyond the front room's side, and nothing checks that a hand's portal `at` touches its front room or keeps off another world room's cell (this one stood in 117330's cell); proposed class fix for a ticket: an instance entered across a side stands against that side (its footprint shares an edge with the front room's rectangle and lies on no other world room's cell), refused by place_by_hand check/apply, with a map-tier contract test over the shipped hand layer. Drawing and layout only: no land, heights or water change. Undo: in tools/place_by_hand/hand_20261114_fornost_road.json put back the space's model/footing/portal of the first outcome, the 117330 line, drop 117336's at/size, and apply it again (--force). Visual acceptance: pending (the package bake).

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 117336: the stone mill tower still stands beyond the room's west border, and the room's floor is a flat dark slate plate.

Look at: 117336-play-west, 117336-close

Pictures:
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.635/117336-play-west.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.635/117336-side-west.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.635/117336-overview.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.635/117336-close.png

Left 2026-11-19 (pack-1119): needs code: the mill tower's portal stands in the west half of Before a Large Mill 117336's cell while the room is drawn in the east half, so the model stands outside the room (FIX.531's class); the slate-plate floor is a rendering matter. Not changed here.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> no mill

Capture rooms: 117336

## Acceptance 2026-11-28: done

The user's words (tools/accept.py, 2026-11-28-1321.json):

> Sooo good!
