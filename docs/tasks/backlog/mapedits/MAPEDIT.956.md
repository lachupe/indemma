---
id: "MAPEDIT.956"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e573a7abe9979c554544ff1e73031c36"
requested_at: "2026-11-17T21:29:37Z"
closed: "2026-11-20"
---

# MAPEDIT.956 — override - there is no exit down. this most likely was also a troll hole, temporary

## Request and captured context

```json
{
  "context": {
    "current_room": "120214",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120214"
  },
  "created_at": "2026-11-17T21:29:37Z",
  "description": "override - there is no exit down. this most likely was also a troll hole, temporary",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e573a7abe9979c554544ff1e73031c36",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -114
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          248,
          -114,
          0
        ]
      },
      "key": "mume:3473277",
      "map_id": "120214",
      "mmapper_cell": [
        248,
        -114,
        0
      ],
      "name": "Outside the East Gate of Bree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:29:42.659Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_misc_hills.json (helper B, branch mapedit/pack-1119-b): 956 the unmapped way down of Outside the East Gate of Bree 120214 taken out (no_exits); 960 the Dim Hobbit Hole's three rooms an instance with the Shire hobbit-hole model kept; 962 Small Cavern 16157, Sleeping Chamber 16156 and the three Canyon Floor rooms 16158, 16154, 16155 one instance (space:small-cavern-canyon, the rules' small-cavern-3 rejected), entered by the climb from Near the Chasm 15963 and the hidden way down from The Cracked Plains 15943; 963 the tent an instance drawn as the black-hide tent model (Tent_Orc_Black). Found refresh needed. Undo: drop the ticket's lines from the spec and apply again. Visual acceptance: pending.
