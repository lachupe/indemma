---
id: "MAPEDIT.710"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0e683d913ad132e004b99b3532a98c53"
requested_at: "2026-11-13T22:03:49Z"
implementers: ["2e41063a-4e31-462d-821c-c668be47cf7c", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-710"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.710 — character sinks in the ground when coming from above

## Request and captured context

```json
{
  "context": {
    "current_room": "16350",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "16350"
  },
  "created_at": "2026-11-13T22:03:49Z",
  "description": "character sinks in the ground when coming from above",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0e683d913ad132e004b99b3532a98c53",
  "rooms": [
    {
      "authored": {
        "centre": [
          389.18798828125,
          -155.0
        ],
        "frame": "space:the-east-gate-of-moria",
        "size": [
          0.625,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          389.0,
          -155.0,
          13.3554782867432
        ]
      },
      "key": "mume:11552335",
      "map_id": "16350",
      "mmapper_cell": [
        389,
        -155,
        0
      ],
      "name": "Threshold of Moria"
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

Triage 2026-11-14 (arch): put back, game code: the body sinking into the ground on the Threshold of Moria 16350 when it comes down the marble stair from The Great Gates 17903 is the footing of the miniature's rooms against the land, FIX.366 (miniature rooms stand off the land; the east gate of Moria is one of its five spaces); no hand data sets where a body stands on arrival. Status open.

## Session 2026-12-23

Cause: not the footing (FIX.366 is fine here: 16350 floor 60.35, marble stair foot 60.34 in the baked data). The baked way end of 16350 up carries no arriving spot, so the game took a built stair's spot, which for a way over the ground's lower end lies ON the stair: 0.74 under the treads. StandClear (12-01) probably shoves the body aside since, not seen. Changed: WayRecords.decode() puts the spot past the route's end; client only, no bake. 647 of 1356 ground way ends move (624 lower ends turned round). Branch claude/mapedit-710-585493 @ 69aba54695. Not run in Godot. MAPEDIT.924 (17756) and MAPEDIT.772 (12353): their own way ends move too, but neither is shown to be this cause. Views: walk down 17903 to 16350; 10167, 102050, 110598 arriving from above.

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit f018c5d04e, a way over the ground is stepped off past its end. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
