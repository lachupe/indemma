---
id: "MAPEDIT.908"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8fc9c4d98febae48f4cbc7f7b9316a6d"
requested_at: "2026-11-17T13:44:09Z"
implementers: ["997e6c1d-8d96-4914-9164-2685af0e3db0", "mapedit-908"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.908 — west is not yet marked as exit? A door? A door archway? May be even add text stating where it leads?

## Request and captured context

```json
{
  "context": {
    "current_room": "2725",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2725"
  },
  "created_at": "2026-11-17T13:44:09Z",
  "description": "west is not yet marked as exit? A door? A door archway? May be even add text stating where it leads?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8fc9c4d98febae48f4cbc7f7b9316a6d",
  "rooms": [
    {
      "authored": {
        "centre": [
          187,
          -68
        ],
        "frame": "space:a-tunnel-in-the-hills",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:a-tunnel-in-the-hills",
        "position": [
          187,
          -68,
          1
        ]
      },
      "key": "mume:14913899",
      "map_id": "2725",
      "mmapper_cell": [
        195,
        -67,
        0
      ],
      "name": "A Tunnel in the Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T13:44:21.819Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): read: A Tunnel in the Hills 2725's way west to A Hidden Trail 17719 is the Tunnel in the Hills instance's way out since MAPEDIT.886 (the trail rooms in the world); the side has no door flag, so no door look applies. Left 2026-11-19: needs code: an instance's way out marked inside (an archway in the tunnel wall) and a small label naming where it leads; filed FEAT.p-ways-out-of-a-place-marked-inside (with MAPEDIT.487, 491 asking the same). Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Still empty opening in the wall

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.325 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Arch: in today's baked data 2725 west has kit walls and a cavekit/gate-rock arch (read in data, no picture yet). Text naming the destination: not built; that is FEAT.325 (every instance's way out), wording and look are the user's choice. Question: a small '→ A Hidden Trail' label on each way out, shown in the current room? Recommended yes. No code change (base 240a21927b). View: hidden-trail-exit:2725:eyes:270

## Status 2026-12-23

Waits on the user: a small label at each way out saying where it leads.

## Question for the user

- A small label at each way out, shown while you stand in the room, saying where it leads (such as A Hidden Trail)? Recommended: yes.

## Answer 2026-12-23

The user, 2026-12-23, on a small label at each way out saying where it leads, shown only while you stand in the room, in every instance: "2 Yes, please." FEAT.325 builds it.

## Outcome 2026-12-23: waits

FEAT.325 builds the label at each way out (the user's yes of 2026-12-23)

## User 2026-12-23: labels

Asked whether ways out of a place should carry a small '→ A Hidden Trail' label, the user answered: "Yes, add labels". Built under FEAT.325 by the session feat-325-way-labels (branch claude/feat-325-way-labels-466ed2), not in this ticket's branch.

## Outcome 2026-12-24: met

The label at a way out is FEAT.325, on main as 95d38da78b. On main since b0bf5cc589 or later (checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
