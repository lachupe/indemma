---
id: "MAPEDIT.535"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "db99fecfaae6284b3861facbd8636ff4"
requested_at: "2026-11-09T22:44:18Z"
closed: "2026-12-12"
---

# MAPEDIT.535 — place this room storey below. It may be north of the previous, but keep it one level lower

## Request and captured context

```json
{
  "context": {
    "current_room": "12892",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12892"
  },
  "created_at": "2026-11-09T22:44:18Z",
  "description": "place this room storey below. It may be north of the previous, but keep it one level lower",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "db99fecfaae6284b3861facbd8636ff4",
  "rooms": [
    {
      "authored": {
        "centre": [
          303.0,
          -174.0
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
          303.0,
          -174.0,
          0.95193612575531
        ]
      },
      "key": "mume:8178697",
      "map_id": "12892",
      "mmapper_cell": [
        303,
        -174,
        0
      ],
      "name": "The Chief's Cache"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B1 2026-11-10, spec `tools/place_by_hand/hand_20261110_eregion_village.json`, branch mapedit/eregion-village-b1): The Chief's Cache 12892 stands one storey under the Chief's Tent 12893, in MMapper's cell one north of the tent (303,-174), in the tent's house (`space:the-chief-s-tent`); the tent's way down to it is a diagonal connector (one north, one down), as the request allows ("it may be north of the previous"). The house's own layout (the rules' house of the tent with its cellar) already stacked the cache straight under the tent; the line moves it one cell north of that, back over MMapper's cell.
Undo: drop the mume:8178697 line from the spec and apply again (or from data/overlays/layout_hand.json).
Visual acceptance: pending (the user's look after the landing).

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> When in upper room, the north down room is a blue square, flickering a bit

## Round 2 2026-11-15 (worker me1115a, branch mapedit/me1115a)

The user: "When in upper room, the north down room is a blue square, flickering a bit". The cache stood one storey down AND one cell north of the tent (a diagonal way down), so from the tent its cell showed an unfloored hole into the lower storey. The ask was "place this room storey below. It may be north of the previous" (north optional): the hand place (mume:8178697 local, spec hand-20261110-eregion-village) is dropped, the house's own layout stacks the cache straight under the tent again (303,-175,-1), a plain cellar below. The line is removed from the spec and from layout_hand. Undo: put the room line back from git history of the spec and apply.

Epic: FEAT.272 (exits down and up), 2026-11-17

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: mapedit/me1115a@5d6522a92
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Picture check 2026-12-11

Room 12892, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b2/MAPEDIT.535/12892-play-north.png (one orbit view, laptop).

Verdict: retake. Walled room alone in the dark; its storey relation to the previous room cannot be seen. Need a side view with the room above.

Missing view: Walled room alone in the dark; its storey relation to the previous room cannot be seen. Need a side view with the room above.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Walled room alone in the dark; its storey relation to the previous room cannot be seen. Need a side view with the room above.)
