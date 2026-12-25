---
id: "MAPEDIT.743"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d82a163f5111c31a6175cc68c6092764"
requested_at: "2026-11-14T16:18:19Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.743 — the entrance to the instance west is stonegate. Also the current entrance is placed like 2 storey to

## Request and captured context

```json
{
  "context": {
    "current_room": "5426",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5426"
  },
  "created_at": "2026-11-14T16:18:19Z",
  "description": "the entrance to the instance west is stonegate. Also the current entrance is placed like 2 storey too high, for some reason. Research WHY",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d82a163f5111c31a6175cc68c6092764",
  "rooms": [
    {
      "authored": {
        "centre": [
          293,
          -81
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-hollow-ridge",
        "position": [
          293,
          -81,
          -1.95652174949646
        ]
      },
      "key": "mume:14611768",
      "map_id": "5426",
      "mmapper_cell": [
        296,
        -88,
        0
      ],
      "name": "A Stone Staircase"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:18:24.801Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_stone_staircase.json: the way west from A Stone Staircase 5426 into the Stoor village is drawn as a stone slab (door_looks west stone: "a massive slab of rock blocking travel to the west"). Why the entrance stands two storeys high: 5426 is lowered by its hand `elevation` -9.0 (the hollow-ridge stair of MAPEDIT.698), while the Stoor village's front portal (292.625,-81) is placed at the frame's storey, not at the room's lowered floor. Left 2026-11-19: needs code: a portal (way into a nested instance) must stand on its room's floor including `elevation` (FEAT.272 epic). Undo: drop the spec's line and apply again. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Its still flying up there on the "ground" level, not in the room. RESEARCH DAMMIT

Capture rooms: 5426

## Root cause (2026-12-02)

Covered by FIX.792, FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261119_stone_staircase.json; BUT stage_note: acceptance 2026-11-20: broken, see the r
- the branch field was: mapedit/pack-1119

## Map-edit audit 2026-12-22

Current data: the floor of 5426 and the gate both stand at -9.0, so the gate should no longer float. Close after its picture (`mapedit743:5426:side:west`).

## Status 2026-12-23

Checked in the baked data of today: it looks met. 5426 west side pieces at z -9.0 = room floor level -9; stone leaf in the arch. Guard: verify.py doors.faults() Owed: a picture after the next bake (picture mapedit743:5426:side:west).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
