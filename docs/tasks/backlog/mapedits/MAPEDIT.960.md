---
id: "MAPEDIT.960"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fa35090b621dbe6c5139685be0cc33f4"
requested_at: "2026-11-17T21:35:31Z"
closed: "2026-11-20"
---

# MAPEDIT.960 — make this 3 rooms an instance, this, n, d

## Request and captured context

```json
{
  "context": {
    "current_room": "103074",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103074"
  },
  "created_at": "2026-11-17T21:35:31Z",
  "description": "make this 3 rooms an instance, this, n, d",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fa35090b621dbe6c5139685be0cc33f4",
  "rooms": [
    {
      "authored": {
        "centre": [
          171,
          -73
        ],
        "frame": "space:inside-a-dim-hobbit-hole",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          171,
          -73,
          0.689108669757843
        ]
      },
      "key": "fp:894e14082c68",
      "map_id": "103074",
      "mmapper_cell": [
        171,
        -73,
        0
      ],
      "name": "Inside a Dim Hobbit Hole"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:35:36.767Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_misc_hills.json (helper B, branch mapedit/pack-1119-b): 956 the unmapped way down of Outside the East Gate of Bree 120214 taken out (no_exits); 960 the Dim Hobbit Hole's three rooms an instance with the Shire hobbit-hole model kept; 962 Small Cavern 16157, Sleeping Chamber 16156 and the three Canyon Floor rooms 16158, 16154, 16155 one instance (space:small-cavern-canyon, the rules' small-cavern-3 rejected), entered by the climb from Near the Chasm 15963 and the hidden way down from The Cracked Plains 15943; 963 the tent an instance drawn as the black-hide tent model (Tent_Orc_Black). Found refresh needed. Undo: drop the ticket's lines from the spec and apply again. Visual acceptance: pending.
