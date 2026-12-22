---
id: "MAPEDIT.565"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "663b799d9588c8a231c6d0b1efd35736"
requested_at: "2026-11-10T23:51:29Z"
closed: "2026-11-14"
---

# MAPEDIT.565 — remove all buildings here

## Request and captured context

```json
{
  "context": {
    "current_room": "13054",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13054"
  },
  "created_at": "2026-11-10T23:51:29Z",
  "description": "remove all buildings here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "663b799d9588c8a231c6d0b1efd35736",
  "rooms": [
    {
      "authored": {
        "centre": [
          320.0,
          -181.0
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
          320.0,
          -181.0,
          1.97944974899292
        ]
      },
      "key": "mume:15905936",
      "map_id": "13054",
      "mmapper_cell": [
        320,
        -181,
        0
      ],
      "name": "Entering the Dark Dell"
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

Outcome (2026-11-11, branch mapedit/mirdain-darkdell): cause found and removed at the room. Entering the Dark Dell 13054 (HILLS, world 320,-181) has no building of its own. Its words say "the person who inhabits one of the dwellings to the north"; the reading (rr-6) kept that as the implied row built.structures "dwellings to the north", the props reread (rr-7) said house, several, north, and the props bake's frontage builder stood two timber houses against the dell's north side (data/overlays/props.json.gz, `house:timber_cozy@north` twice, origin reading). The rule behind it (frontage houses from a reading row) is not wrong in general: 64 rooms of the map have a frontage house, hut or barn and this is the only one whose words are a remote mention of this kind (the dwellings are elsewhere: Moorland by a Dark Dell 13040 describes a small stone building up the track). So the fix is a hand entry, not a rule: data/overlays/readings.json room mume:15905936 `suppress: ["house"]` (props bake: a hand layer owns the kind); props.json.gz is rebaked for it. The Small Hut 17271 (321,-182) and the small cave 322,-182 beside it are other rooms' own spaces, untouched.
Undo: drop the `mume:15905936` entry from data/overlays/readings.json.
Visual acceptance: pending (the user's look after the landing).
