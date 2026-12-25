---
id: "MAPEDIT.193"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8522854ac32a58d2deec3c4d06b85ef7"
requested_at: "2026-10-31T12:09:03Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.193 — where is the sarcophagus? It is mentioned in the description. It's an important piece of room and us

## Request and captured context

```json
{
  "context": {
    "current_room": "798",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "798"
  },
  "created_at": "2026-10-31T12:09:03Z",
  "description": "where is the sarcophagus? It is mentioned in the description. It's an important piece of room and usually also lootable. Add a ticket to make sure chests, sarcophagus and things like that - they might also pop up twice. Once in description, once as content of the room. Description provides more information about the placement, so it should be placed. content should provide information that it is actionable - examiner, open, get all sarcophagus etc",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8522854ac32a58d2deec3c4d06b85ef7",
  "rooms": [
    {
      "authored": {
        "centre": [
          34.0,
          -61.0
        ],
        "frame": "space:end-of-a-corridor-halls",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:end-of-a-corridor-halls",
        "position": [
          34.0,
          -61.0,
          -2.0
        ]
      },
      "key": "mume:6981772",
      "map_id": "798",
      "mmapper_cell": [
        34,
        -65,
        0
      ],
      "name": "Burial Chamber"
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

## Batch 2026-10-31

The container rule is FEAT.166; this room's sarcophagus is its first acceptance.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.166.

## Model plan (2026-12-11)

- Thing: `prop:dwarven-tomb-sarcophagus (installed, piece m3_dwarven_sarcophagus, 3,676 triangles, 1.7 m long; the `sarcophagus` kind has no appearance rule yet)`
- Classification: READY
- Place: map room 798 Burial Chamber (the Lhun Valley)
- Culture: dwarven (black stone burial chamber, dwarven statues with axe and hammer)
- Tone: grim, sacred, black velvet, silent
- Existing models checked: request list row prop:dwarven-tomb-sarcophagus (installed, unplaced); the container rule is FEAT.166; the two dwarven statues: creature pack has Dwarven_Statue_Visored_Helm_Meshy.glb and data/things/mob/dwarven-statue is briefed with no model
- Verdict: READY: place the installed dwarven sarcophagus on the south wall (object_view still builds a procedural one). The two statues (axe, hammer) are a possible later request; not asked here.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Status 2026-12-23

Checked in the baked data of today: it looks met. rooms.json 798 baked_props sarcophagus@south plus 2 statue@south; rules.json draws m3_dwarven_sarcophagus for dwarven. guard: none Owed: a picture after the next bake (container actions and the double listing stay with FEAT.166 (open)).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
