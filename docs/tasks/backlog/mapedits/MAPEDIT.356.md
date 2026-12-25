---
id: "MAPEDIT.356"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c1c8b023806f8a74e271ac87757d0b79"
requested_at: "2026-11-07T00:33:06Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.356 — this seems to be a massive nest, not a watchtower

## Request and captured context

```json
{
  "context": {
    "current_room": "121787",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "121787"
  },
  "created_at": "2026-11-07T00:33:06Z",
  "description": "this seems to be a massive nest, not a watchtower",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c1c8b023806f8a74e271ac87757d0b79",
  "rooms": [
    {
      "authored": {
        "centre": [
          207,
          -100
        ],
        "frame": "space:within-a-massive-hornet-nest",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:within-a-massive-hornet-nest",
        "position": [
          207,
          -100,
          0
        ]
      },
      "key": "fp:25b32922b0c6",
      "map_id": "121787",
      "mmapper_cell": [
        207,
        -100,
        0
      ],
      "name": "Within a Massive Hornet Nest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:33:12.239Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Hornet nest drawn as an instance with a hut icon instead of a watchtower stair; a hornet nest model is wanted (model request). Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> Still a watchtower

## Worker me1115b 2026-11-15 (branch mapedit/me1115b)

The way up the tree is a vertical way: it draws a stair head (here a stone stub with a timber lid, seen at Massive Hornet Nest 120492) and erases the space model (local_space_root.gd configure(): shown.erase("model")), so the `model` of the 11-07 fix never showed; the user saw the watchtower stub. The entry now carries the hand field `stairwell_model` (Hornet_Nest_Massive.glb), as the catacomb entrance does over a way down: the massive nest stands in the tree at the way up. Spec hand_20261107_greenway.json + layout_hand.json (applied with --force: the entry differed from the spec). Undo: drop stairwell_model from the entry. The inside (121787) is not changed.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: mapedit/me1115b@79d20237a
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Model plan (2026-12-11)

- Thing: `prop:hornet-nest-massive (installed, pack meshy-mapedits, looked at in stills: good)`
- Classification: READY
- Place: map room 121787 Within a Massive Hornet Nest (the Road to Tharbad), outside the instance
- Culture: neutral (a giant natural nest)
- Tone: grim, papery, buzzing, menacing
- Existing models checked: request list row prop:hornet-nest-massive (installed, waiting for the coordinator to place it)
- Verdict: READY: replace the hut icon by the nest model at the hand site; no new model.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. layout_hand has stairwell_model Hornet_Nest_Massive.glb on space:within-a-massive-hornet-nest (way up from 120492); baked edge still says piece stairwell, icon hut. Only code says the nest replaces the stub; no picture since the rejection. guard: none Owed: a picture after the next bake (Capture from outside, not 121787 (inside the instance): MAPEDIT_356:120492:orbit:0:0.6:40).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
