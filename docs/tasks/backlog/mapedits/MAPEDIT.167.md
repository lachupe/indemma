---
id: "MAPEDIT.167"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.167"
owner: "unassigned"
request_id: "9473524ab236eca0461830494cede28c"
requested_at: "2026-10-28T22:05:05Z"
closed: "2026-12-12"
---

# MAPEDIT.167 — the bridge has to be placed where it belongs

## Request and captured context

```json
{
  "context": {
    "current_room": "118837",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118837"
  },
  "created_at": "2026-10-28T22:05:05Z",
  "description": "the bridge has to be placed where it belongs",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/indemma-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9473524ab236eca0461830494cede28c",
  "rooms": [
    {
      "authored": {
        "centre": [
          362.0,
          -127.0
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
          362.0,
          -127.0,
          2.13060450553894
        ]
      },
      "key": "mume:13920729",
      "map_id": "118837",
      "mmapper_cell": [
        362,
        -127,
        0
      ],
      "name": "Hilly Bank of a River"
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

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e4-redhorn, branch mapedit/1107-e4-redhorn): partly. The rule's house miniature of the Covered Bridge 118836 and the Guardroom 119163 (squeezed into the north bank's cell) is rejected, so the bridge rooms 118835/118836 stand in the world at MMapper's cells (363,-129 and 363,-128), one column east of the banks. Left: moving them to the banks' column (362: 118836 at 362,-127.75, 118835 at 362,-128.25, size 1x0.5) was written and trialled but any hand move of 118835 makes found_refresh.sh refuse ('moves are not read back from the stored form (refused: under)', its bank fact on 118834, found.json banks) and the arrows at 118835/118836/118837 stay (4 before, 4 after). Track: found refresh tolerating a hand-moved deck (code), then the 2 lines. Undo: drop the entry space:covered-bridge-over-loseithel from spec hand-20261107-e4-redhorn. Visual acceptance: pending.
Follow-up 2026-11-08: found_refresh refusing any hand move of 118835 ('refused: under') is filed as FIX.390.

Capture rooms: 118837

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_e4_redhorn.json

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
