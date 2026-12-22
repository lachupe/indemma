---
id: "MAPEDIT.528"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "22dc737bee706f23c1caab90062e2f57"
requested_at: "2026-11-09T22:36:21Z"
closed: "2026-12-12"
---

# MAPEDIT.528 — make this room an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "119686",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119686"
  },
  "created_at": "2026-11-09T22:36:21Z",
  "description": "make this room an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "22dc737bee706f23c1caab90062e2f57",
  "rooms": [
    {
      "authored": {
        "centre": [
          278.0,
          -170.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          278.0,
          -170.0,
          -1.43565213680267
        ]
      },
      "key": "mume:590292",
      "map_id": "119686",
      "mmapper_cell": [
        276,
        -169,
        -1
      ],
      "name": "A Dark Plunge"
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
Implemented: tools/place_by_hand/hand_20261109_tharbad_eregion.json: space:a-dark-plunge, one room 119686, display instance, front 95761 north (MAPEDIT.447: the room it is entered from); the room's old world position line (spec hand-20261107-greyflood) removed and dropped from that spec. Undo: drop the space and the room's local line (spec hand-20261109-tharbad-eregion); restore the greyflood line.
Validation: place_by_hand check; hand_edits_hold_smoke; see the hand-over
Next action: user looks at it in game
Blockers / unverified: which room is the way in is my pick (95761 north; 12189 south and 95761 south lead there too); the portal stays the layout's default size

Pulled from pkg-1110b (2026-11-10, follow-up session), for the same cause as MAPEDIT.530: as an instance, the room left its cell under the causeway (278,-170,-1), and The Great Causeway 12139's south hedge lost every piece ("emptied", test_side_listing). The room keeps its MAPEDIT.447 place for now. Redo once the cells an instance vacates get ground (MAPEDIT.530's note).

## Fable review note, 2026-11-11

The redo is blocked on FIX.442 (vacated cells become plain land); redo in one batch with the Sluice line of 531 after it lands.

Note (2026-11-10, P2.2 vacate worker): A Dark Plunge's emptied hedge is not the vacated-cells class (12139 south faces the river room 99343); the instance's door model at the debris pile under the causeway moves the land under the bridge. Redo with another front or wait for a water-bank FIX; see FIX.442's handoff.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already an instance on main (space:a-dark-plunge, hand_20261113_dark_plunge.json). Not staged.

Capture rooms: 119686

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: already on main per space:a-dark-plunge, hand_20261113_dark_plunge.json; pictures to confirm

## Picture check 2026-12-11

Room 119686, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b2/MAPEDIT.528/119686-play-north.png (one orbit view, laptop).

Verdict: pass. Room is a self-contained patch floating apart from the world with its exit icon: reads as an instance.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: pass (Room is a self-contained patch floating apart from the world with its exit icon: reads as an instance.)
