---
id: "MAPEDIT.529"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fb7fee0feb7833c84a0484a03de14231"
requested_at: "2026-11-09T22:38:10Z"
closed: "2026-12-16"
---

# MAPEDIT.529 — this room and western room lack exits. For example this room lacks exits west and south. They might 

## Request and captured context

```json
{
  "context": {
    "current_room": "95760",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "95760"
  },
  "created_at": "2026-11-09T22:38:10Z",
  "description": "this room and western room lack exits. For example this room lacks exits west and south. They might be just openings under the bridge, as the description suggests - this is a corridor of columns under the bridge",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fb7fee0feb7833c84a0484a03de14231",
  "rooms": [
    {
      "authored": {
        "centre": [
          279.0,
          -170.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          279.0,
          -170.0,
          -0.43552565574646
        ]
      },
      "key": "mume:2181386",
      "map_id": "95760",
      "mmapper_cell": [
        277,
        -170,
        -1
      ],
      "name": "Under the Causeway"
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

## Handoff / resume

Updated: 2026-11-10 CET
Commit: branch mapedit/tharbad-eregion-1109 (see the hand-over)
Implemented: nothing written: see Blockers
Validation: place_by_hand check; hand_edits_hold_smoke; see the hand-over
Next action: user looks at it in game
Blockers / unverified: MMapper already has all four exits of 95760 (north 12130, south 99350, east 12118, west 95761) and 95761 has four, and the layout places them side by side; the overlay schema has no field that adds an exit. So the wish is a look (open sides under the bridge?), not a missing exit; needs the user to say what he sees or a capture, then maybe `boundaries` none on those sides

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 95760 "Under the Causeway" (Eregion, INDOORS, coord 277 -170 -1): "a dark, moist corridor of columns under the old Smiths' Road". Exits in the map: north 12130, south 99350, east 12118, west 95761 (95761 has four too).
- So no exit is missing; the overlay has no field that adds an exit. The player means the west and south sides should read as open between columns, not walls.
- Handoff 2026-11-10 (this ticket) says the same and names the fix if a capture shows walls: `boundaries` none on those sides.
- Not established: what the current bake draws on those sides (no picture checked).

### Remaining task

Take a capture of 95760 and 95761; if their west/south sides are walls, set `boundaries: none` on those sides (hand line, layout_hand.json) so the columns read open.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: closed. MMapper already holds all four exits of 95760; a missing drawn exit is a draw bug and comes as a fresh report with a picture.
