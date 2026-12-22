---
id: "MAPEDIT.123"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.123"
owner: "unassigned"
request_id: "1116cea4a9cc2493c9abef33e668da3d"
requested_at: "2026-10-25T21:37:28Z"
closed: "2026-11-02"
---

# MAPEDIT.123 — Why is this instance (once down) so huge and takes like 2x2 rooms literal cave rendered to the north

## Request and captured context

```json
{
  "context": {
    "current_room": "8099",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8099"
  },
  "created_at": "2026-10-25T21:37:28Z",
  "description": "Why is this instance (once down) so huge and takes like 2x2 rooms literal cave rendered to the north? It is ugly and take place where not needed",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1116cea4a9cc2493c9abef33e668da3d",
  "rooms": [
    {
      "authored": {
        "centre": [
          439.0,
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
          439.0,
          -60.0,
          28.4782600402832
        ]
      },
      "key": "mume:5097184",
      "map_id": "8099",
      "mmapper_cell": [
        439,
        -60,
        0
      ],
      "name": "Circle of Stones"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: see below.

## Result and handoff (2026-10-26, branch claude/instance-size-aa4152, with MAPEDIT.125)

What it was: not the way down from 8099 (Crumbling Passage, an instance drawn outside as a shaft rim 0.31 of a cell
in the room), but the **Mine Entrance** instance next to it: its hand front Portal from Rocky Hills 8100 east
(mapedit8-extras, 2026-10-18) stated a footprint of 2 by 2 cells at (439.5,-58.5), the cells north of 8099, so its
cave mouth stood as a rock heap two rooms wide and two deep where no room is. One odd place, not a rule: the rule
already cuts a mouth to MODEL_CELLS for a fitted footprint; only a hand's stated size makes it this big (the other
hand footprints over a cell are miniatures or towns: Hobbiton, Corridor, A Steep Slope).

Doubtful choice (the user asleep): "(once down)" read as the place seen from 8099, the 2x2 heap north of it. If the
user meant the passage below 8099 itself (4 rooms on 2x2 cells, drawn alone from inside at full size), that is not
changed here.

Edit / owned layer entries: `data/overlays/layout_hand.json` space:mine-entrance, portal "mume:6255226 east":
at [438.375, -59.0], size [0.25, 0.375] (a mouth 4 deep by 6 across, inside 8100 against its east side, facing
into the room, on the room's ground); the spec `tools/place_by_hand/mapedit8_extras.json` says the same. The mouth
still reads "a cave mouth in the rock" (icon cave; at under 6.4 units across the whole mouth is drawn smaller).
Undo: set at [439.5, -58.5], size [2.0, 2.0] in both (the portal's evidence says so).
Focused checks / batch quick gate: `tests/hand_edits_hold_smoke.gd` now checks that every hand front footprint
stands where and as big as stated; `tools/quick_gate.sh --map=... hand_edits_hold_smoke` PASSED on arch (4 of 4).
Found / bake: the bake flattened the four cells the old footprint claimed (439..440, -59..-58: a level pad shows
there in the after capture); a bake brings their land back. found.json's bake.spaces portal line for it refreshes then.
Visual acceptance: off-screen captures on arch, `~/mume/storage/tmp/instance-size/{before,after}/cs-top.png,
cs-wide.png` (after: `mine-near.png`); the user's look pending.


## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
