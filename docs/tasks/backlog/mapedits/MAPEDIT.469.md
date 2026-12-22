---
id: "MAPEDIT.469"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "76bc5f2ea9fd8efa89b72d9cfdda9b01"
requested_at: "2026-11-07T01:57:01Z"
closed: "2026-12-12"
---

# MAPEDIT.469 — also, the below the bridge type of room, the bridge has to get transparent

## Request and captured context

```json
{
  "context": {
    "current_room": "99350",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99350"
  },
  "created_at": "2026-11-07T01:57:01Z",
  "description": "also, the below the bridge type of room, the bridge has to get transparent",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "76bc5f2ea9fd8efa89b72d9cfdda9b01",
  "rooms": [
    {
      "authored": {
        "centre": [
          279.0,
          -171.0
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
          -171.0,
          0.351244062185287
        ]
      },
      "key": "mume:6634841",
      "map_id": "99350",
      "mmapper_cell": [
        277,
        -171,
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): height statement HS.164: On the Great Causeway (12132) at least 5 units over Under the Causeway (99350); with the deck more than a figure over the room, LayoutLand.deck_over() makes it fade while the body is under it. After the next bake. Undo: drop HS.164. Visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Picture check 2026-12-11

Room 99350, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b1/MAPEDIT.469/99350-play-north.png (one orbit view, laptop).

Verdict: retake. Night frame, nearly black; bridge deck looks opaque from above. Need a daytime under-bridge view to judge transparency.

Missing view: Night frame, nearly black; bridge deck looks opaque from above. Need a daytime under-bridge view to judge transparency.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Night frame, nearly black; bridge deck looks opaque from above. Need a daytime under-bridge view to judge transparency.)
