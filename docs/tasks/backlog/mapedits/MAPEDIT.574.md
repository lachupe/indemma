---
id: "MAPEDIT.574"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "152a2eed47bbddc47ba28208dfed3f7b"
requested_at: "2026-11-13T16:10:17Z"
closed: "2026-11-20"
---

# MAPEDIT.574 — there should be an entrance to the south! Some cave, little at least.

## Request and captured context

```json
{
  "context": {
    "current_room": "12836",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12836"
  },
  "created_at": "2026-11-13T16:10:17Z",
  "description": "there should be an entrance to the south! Some cave, little at least.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "152a2eed47bbddc47ba28208dfed3f7b",
  "rooms": [
    {
      "authored": {
        "centre": [
          313.0,
          -182.0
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
          313.0,
          -182.0,
          1.4453125
        ]
      },
      "key": "mume:16580498",
      "map_id": "12836",
      "mmapper_cell": [
        313,
        -182,
        0
      ],
      "name": "Deep in the Mist"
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

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

Package with FIX.484; siblings MAPEDIT.572, MAPEDIT.573.

## Outcome 2026-11-13 (batch 1113)

Skipped 2026-11-13 (batch 1113, no edit made).

## Open questions

- 12836 Deep in the Mist already has the way south: space:large-cave-in-a-hillside (rule cave) has a portal `12836 south` (look model, size 0.4375, at (313.0,-182.28)), and the bake's sites.json holds a `lair_mouth` entrance for it (way 12836:south|96163:north, set_into hillside, facing north, "a cave mouth in a hillside hardly noticed through the deep mist, bones near the entrance"). So the data says an entrance exists; what the user sees does not show it. The cell south of 12836 is Cultivated Valley 12837, flat field, so there is no hillside to set a mouth into (the cave room 96163 is drawn one cell west at (312,-182)). Fixing it by hand would be inventing a land shape or a rule (the entrance-epic class, branch feat/224-entrances-joint not landed). Question for the lead/user: should the cell south of 12836 get a small hand hill (a land hand line, LH) with the mouth in it, or wait for the entrance epic? A capture of 12836 south (when captures are allowed) would show whether the mouth is drawn but hidden by the mist/flat land.

## Acceptance 2026-11-16: broken

The user's words (tools/accept.py, 2026-11-16-2236.json):

> The cave 1s states this is a HIllside cave. There got to be a hill, at least small one in the northern room i guess.
> Also current entrance is not supposed tro be used without something behind it. Its full transparent. Do not use it like this

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/land_hand.json LH.65: a small hill (1.5 high, 0.7 across) on the south edge of Deep in the Mist 12836, where its way into Large Cave in a Hillside 96163 is drawn. Left 2026-11-19: needs code: the cave mouth itself ("not supposed to be used without something behind it. Its full transparent") is the entrance piece the code picks (FEAT.224, a cave mouth set into a raised hill). Undo: drop LH.65. Visual acceptance: pending.

## Acceptance 2026-11-20: done

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Aint perfect, but it works!
