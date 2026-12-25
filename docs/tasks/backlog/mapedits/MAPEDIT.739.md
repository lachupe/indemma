---
id: "MAPEDIT.739"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c24f1a4de2bcbb0d2bf48a0bed7ab48c"
requested_at: "2026-11-14T16:15:41Z"
landed: "0b5f16233bb8 2026-12-19"
asked_user: "2026-12-24 0b5f16233bb8 19c89c2075051d1b the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.739 — Hmm, room name suggests the hobbit settlement is down there, below. Place an icon of the hobbit vill

## Request and captured context

```json
{
  "context": {
    "current_room": "5409",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5409"
  },
  "created_at": "2026-11-14T16:15:41Z",
  "description": "Hmm, room name suggests the hobbit settlement is down there, below. Place an icon of the hobbit village for it, 2 west of me",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c24f1a4de2bcbb0d2bf48a0bed7ab48c",
  "rooms": [
    {
      "authored": {
        "centre": [
          295,
          -82
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          295,
          -82,
          1.07082200050354
        ]
      },
      "key": "mume:9190530",
      "map_id": "5409",
      "mmapper_cell": [
        297,
        -85,
        0
      ],
      "name": "Ledge Overlooking a Settlement"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:15:47.706Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Model request: `icon:stoor-village-valley` (new, P2) in docs/model-requests.md (2026-11-15)

Left 2026-11-19 (pack-1119): needs a model: the hobbit settlement below the ledge has a model request (icon:stoor-village-valley, docs/model-requests.md).

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Nope, no settlement placed. I know we even generated an icon!

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Model plan (2026-12-11)

- Thing: `icon:stoor-village-valley (installed 2026-11-15, 10,909 triangles, piece mapedit_models_stoor_village_valley, unplaced)`
- Classification: READY
- Place: map room 5409 Ledge Overlooking a Settlement (the Old East Road), the Stoor village below
- Culture: hobbit (Stoor hobbits of the Gladden/Anduin river valley, not the Shire)
- Tone: green, quiet, riverside, homely
- Existing models checked: request list row icon:stoor-village-valley; assets.py find hobbit: houses_hobbit_* installed; the user on 2026-11-20: "I know we even generated an icon!"
- Verdict: READY: place the generated icon below 5409; no new model.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1392 (A place that is only seen: a model in view of a room with no way to it), and this ticket waits for it.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
