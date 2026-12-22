---
id: "MAPEDIT.658"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "754db204abb8d1060a10f8b51723e9d1"
requested_at: "2026-11-13T20:48:25Z"
closed: "2026-11-14"
---

# MAPEDIT.658 — HUNDREDS of decayed bones and scarred armor

## Request and captured context

```json
{
  "context": {
    "current_room": "17754",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17754"
  },
  "created_at": "2026-11-13T20:48:25Z",
  "description": "HUNDREDS of decayed bones and scarred armor",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "754db204abb8d1060a10f8b51723e9d1",
  "rooms": [
    {
      "authored": {
        "centre": [
          233.0,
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
          233.0,
          -64.0,
          1.24702787399292
        ]
      },
      "key": "fp:a2c1ed217d8c",
      "map_id": "17754",
      "mmapper_cell": [
        233,
        -64,
        0
      ],
      "name": "The Lost Trail"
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

Outcome 2026-11-14 (batch 7-9, branch mapedit/batch7-9): each of the four rooms carries hand props beside its baked bones (spec tools/place_by_hand/hand_20261114_lost_trail.json, `hand`): 17754 three scatters of bones (12 each), three bone heaps, three lying skeletons and two heaps of orkish armour (the orc junk heap: mail shirt, cracked helm, split shield, bones); 17752 and 17755 two scatters, heaps, two skeletons, one armour heap; 17753 ("Fewer bones") one scatter, one heap, two skeletons, one armour heap and two shields on spears ("Spears lay along the ground"). The lying skeleton is the installed Meshy piece skeleton_lying_humanoid, reached by a new data appearance `corpse:skeleton` (and `corpse:body`, corpse_lying_human) in data/props/rules.json, named only by a hand. Decided by Fable, 2026-11-14: bones, heaps, lying skeletons, the armour heap, a shield on a spear in 17753. Left: 17754's "skeleton stands here in full warrior armour with one hand reaching up" is still the reading's corpse shape; a standing armoured skeleton would be a new model. Undo: drop the four room lines of the spec (and the two appearances). Visual acceptance: pending.
