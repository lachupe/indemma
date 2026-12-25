---
id: "MAPEDIT.1186"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "22325971e99c2d7cee2cc281eb15369b"
requested_at: "2026-11-25T22:34:16Z"
landed: "369596246582 2026-12-21"
asked_user: "2026-12-24 369596246582 c4dcadf708c2cd21 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1186 — i guess the hills may be a bit lower. like twice lower.

## Request and captured context

```json
{
  "context": {
    "current_room": "5703",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5703"
  },
  "created_at": "2026-11-25T22:34:16Z",
  "description": "i guess the hills may be a bit lower. like twice lower.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "22325971e99c2d7cee2cc281eb15369b",
  "rooms": [
    {
      "authored": {
        "centre": [
          325,
          -73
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
          325,
          -73,
          1.10861074924469
        ]
      },
      "key": "mume:1864853",
      "map_id": "5703",
      "mmapper_cell": [
        325,
        -73,
        0
      ],
      "name": "Withered Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:34:22.074Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/ridges-hills-1130): which hills are meant is not clear from the room or a look. Around Withered Forest 5703 the land lies at about 4-8 (the baked floors: 5703 5.1, 5719 5.5, 5720 7.3); the taller shapes in view are the High Ridge 5716 (12.5) and Under the High Ridge 5721 (8.1) to the south-east and the temple's roofs south of it (5703: "To the south an almost vertical side of a hill rises before you", the hill the temple stands in). Halving the High Ridge would go against its own words, and the temple's side is a model, not land. A question for the user: which hills (the ridge east of the temple, the temple's hill, or the ones north over the tunnels)? Off-screen look: orbit of 5703, 2026-11-30. Left open.

## Cases to check

The user's request ("the hills may be a bit lower, like twice lower", at Withered Forest 5703) does not say which hills;
the user asked (2026-11-30) to see the place again on the acceptance page. Say in each row's comment whether those hills
are the ones meant and how low ("half", "level with the forest", "leave").

| room | name | question |
|---|---|---|
| 5703 | Withered Forest | Stand here and look round: which hills did you mean? (floor about 5) |
| 5716 | The High Ridge | The ridge south-east (about 12.5 high): lower it? Its own words call it high |
| 5721 | Under the High Ridge | The slope under the ridge (about 8): lower it? |
| 5719 | (beside 5703) | The land north, over the tunnels: lower these? |

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): left open as before, waiting on the user's answer on the acceptance page: which hills (the High Ridge 5716, the slope 5721, or the land north over the tunnels 5719) and how low.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Answer 2026-12-11

The question (asked in the session, not on the acceptance page): which hills, the High Ridge 5716, the slope 5721, the land north over the tunnels 5719, or the temple's hill?
The user's words:

> The hills currently north and north east and east of the temple model (the one i saw before the bake)
>
> right now (before your changes) the temple is sitting in a valley and the hills around are at least too high. I think they are actuall the hills the temple stands on

So: the hills round the temple's cell (325,-74) to its north (Withered Forest 5703, whose south side the bake raises 10 as "an almost vertical side of a hill rises before you"), north-east (Edge of the Forest 5719) and east (On the Ridge of Hills 5718) are the temple's own hill, not a ridge over it. The temple now stands on the hill of Among the Ruins 5705 at 8.4 (branch mapedit/east-temple-1210, a hand's ground room); the land round it must come down to that hill, never rise over the temple. Next: after that branch's bake, look from 5703 and 5718 and cap what still stands over the temple's level (the 5703 south face's rise of 10, LH.67).

### Answer addendum 2026-12-11

- An Answer dated 2026-12-11 above gives the user's reply: the hills north, north-east and east of the temple are the hills it stands on, not a ridge over it. This note adds only the next step.

### Remaining task

After the mapedit/east-temple-1210 bake, look from Withered Forest 5703 and On the Ridge of Hills 5718 and cap what still stands over the temple level (the 5703 south face's rise of 10, LH.67); confirm by picture.

## Decision 2026-12-11 (mapedit-decide-1211)

No question needed (2026-12-11): the user already answered today (Answer 2026-12-11 above): lower the hills north, north-east and east of the temple model, which are the hills it stands on; the temple sits in a valley now. Stays open with that direction.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows what the user's answer of 2026-12-11 names: the temple standing on its own hill with the land north, north-east and east of it lower. The views are high overheads from 5703 only, and 'twice lower' cannot be measured in them
Missing view: eye height from Withered Forest 5703 looking south at the temple, and from On the Ridge of Hills 5718 looking west at the temple (also Edge of the Forest 5719 looking south-west)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
