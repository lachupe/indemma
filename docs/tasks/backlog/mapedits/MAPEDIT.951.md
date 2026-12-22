---
id: "MAPEDIT.951"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b89119e9a615ffd60542022a79fa67f6"
requested_at: "2026-11-17T21:11:40Z"
closed: "2026-11-27"
---

# MAPEDIT.951 — this dale or canyon may be lower. i mean all n and some east

## Request and captured context

```json
{
  "context": {
    "current_room": "98040",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "98040"
  },
  "created_at": "2026-11-17T21:11:40Z",
  "description": "this dale or canyon may be lower. i mean all n and some east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b89119e9a615ffd60542022a79fa67f6",
  "rooms": [
    {
      "authored": {
        "centre": [
          459,
          -174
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
          459,
          -174,
          1.01052987575531
        ]
      },
      "key": "mume:4154385",
      "map_id": "98040",
      "mmapper_cell": [
        459,
        -174,
        0
      ],
      "name": "Small Rocky Dale"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:11:46.079Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the dale is set into the land: heights_hand HS.685 (Rocky Dale 98041, Narrowing Dale 98042, Narrow Dale 98043: west and east, at least 3.0), HS.686 (Small Rocky Dale 98040: west and south, 3.0) and HS.687 (Small Dale 98039 and Dried-up Streambed 98038, the arm east: north and south, 2.0), each from the rooms' own "walls of earth". Undo: drop HS.685-687. Visual acceptance: pending (shows after a bake).

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> 98040 and all the way north should be a canyon

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Cause: the dale's set_in statements (HS.685-687, pack-1119) asked only 3.0 (2.0 east); the landed bake met them at that: 98040 4.0, 98041 2.7, 98042 5.2, 98043 5.5 against rims of about 8.5-9, a shallow trench, not the canyon the user asked for ("98040 and all the way north should be a canyon"). Fix (data, branch fix/ground-bumps): HS.685 (98041-98043 west and east) 3.0 -> 7.0, HS.686 (98040 west and south) 3.0 -> 8.0, HS.687 (east arm 98039/98038 north and south) 2.0 -> 4.0; set_in draws its sides as hand cliffs (bake/side_facts.py set_in_facts()), so the walls are faces of earth. 98043's walked way north up to Dried Sea of Grass 98110 (9.8) keeps its step, so the canyon is shallowest at the north mouth. Shows after the landing bake (solve + planes). Undo: the three by_at_least back. Status: at the gate, hand-over to the coordinator (not done).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 98040 itself is still open, flat ground with low slopes (side-east); only a short, shallow cut between two earth banks starts to the north. The room and all the way north is not a canyon.

Look at: 98040-side-east, 98040-side-north, 98040-overview

Pictures:
- <storage>/tmp/shots-ef78-b4/MAPEDIT.951/98040-play-east.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.951/98040-play-north.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.951/98040-side-east.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.951/98040-side-north.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.951/98040-overview.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.951/98040-close.png

## fix/bumps-2 2026-11-22 (after the verifier's fail on ef78fe98e)

Cause of the fail: the deepened set_in (HS.685 7.0, HS.686 8.0, HS.687 4.0 from fix/ground-bumps) was lost when heights_hand.json's conflict was resolved in the merge into fix/integrate-1122 (b847b11ea); main and the landed bake still had 3.0/3.0/2.0, so the dale stayed as it was (98040 4.0, 98041 2.7, rims 8.5-8.9). Fix: the three values set again on fix/bumps-2. Shows after the landing bake (planes). Status: at the gate, hand-over to the coordinator (not done).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint: 98040 is still open, nearly flat ground; only a short cut between two earth banks starts to the north; no canyon.

Look at: 98040-side-east, 98040-side-north

Pictures:
- <storage>/tmp/shots-4b17-b4/MAPEDIT.951/98040-play-east.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.951/98040-play-north.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.951/98040-side-east.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.951/98040-side-north.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.951/98040-overview.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.951/98040-close.png
## fix/bumps-3 2026-11-22 (after the verifier's fail on 4b17906d8)

Checked the 4b17 bake: HS.685-687 reached it at 7/8/4 (heights_hand.json, heights.json side_facts up 7/8 on the dale's sides) but the faces got 1.6-4.2 and every floor stayed (98040 3.97, 98041 2.68). Why: a set_in is read only by the planes stage, as hard orders room to room between the set-in room (held: every hand statement's rooms keep the story's floor) and the room across; the rims are tied to their own neighbours by walks, so the orders lose (offline room_planes.solve on the 4b17 release inputs reproduces the bake: 98105 8.28 where the order wants 9.68; 11 set_in orders map-wide). The story solve, where the floors are made, never sees a set_in. Fix (fix/bumps-3): HS.708-715, `above` statements in the story (as HS.707, which the 4b17 bake held): each rim at least 6 over 98041 and 98040, 5 over 98042, 3.5 over 98043 (its walked way north to 98110 keeps its step); HS.685-687 stay for the faces. Shows after the landing bake (solve). Not proven before it: the story is not run offline. Status: at the gate, hand-over to the coordinator (not done).
