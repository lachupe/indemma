---
id: "MAPEDIT.1243"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f103ec0a424679bad3811bc9ea748261"
requested_at: "2026-11-26T21:50:50Z"
implementers: ["17 orphaned map edits from Mapedits", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedits", "e9966fd5-5c66-404e-ac2e-473a8f1d8e77"]
landed: "c2202612c5db 2026-12-28"
landed_work: "291312e8e367"
review: {"reviewer": "Fresh Opus review of orphan batch", "model": "opus", "day": "2026-12-27", "sha": "9b8c5f559c", "verdict": "land", "check": ["prop_amounts_smoke"], "remaining": "Apply mapedit_20261223_1243.json with the package; two captures at 17755, zoomed in and out.", "source": "Opus re-review at 9b8c5f559c, 2026-12-27", "topic": {}, "recorded_by": "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "landed": "c2202612c5db 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1243 — the skulls and bones here do not seem to react on zooming in and out. Shouldn't they?

## Request and captured context

```json
{
  "context": {
    "current_room": "17755",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17755"
  },
  "created_at": "2026-11-26T21:50:50Z",
  "description": "the skulls and bones here do not seem to react on zooming in and out. Shouldn't they?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "f103ec0a424679bad3811bc9ea748261",
  "rooms": [
    {
      "authored": {
        "centre": [
          233,
          -63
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
          233,
          -63,
          0.871263563632965
        ]
      },
      "key": "mume:3787268",
      "map_id": "17755",
      "mmapper_cell": [
        233,
        -63,
        0
      ],
      "name": "A Scorched Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T21:51:00.930Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Left open, cause filed as FIX.754. The room's words: "you see the charred bones and armour scattered on the ground" (amount many). By the user's amount rule (2026-11-17, FEAT.306) scattered pieces rise when zooming in, but `bones` is drawn by the props builder (data/props/registry.json) and props are not on the dial, so they stand the same at every zoom. Closes with FIX.754.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 17755 "A Scorched Trail" (the Midgewaters, FIELD, data/map/rooms/017.txt): "charred bones and armour scattered on the ground".
- data/overlays/layout_hand.json (mume:3787268, MAPEDIT.657/658) places bones, bones:heap, corpse:skeleton and an orcish chest by hand; the entries have no amount field.
- The rule: "when zooming in the amount should go up" (src/runtime/rooms/piece_placer.gd thinning(), FIX.754); scattered or littered installations thin out with the zoom, but "counted and few never thin"; small props such as a skull also fade by distance (src/runtime/rooms/prop_detail.gd).
- Reply: they should react; here they do not because a hand prop without an amount is counted. No picture checked by me.

### Remaining task

Give the bones and skeleton props of 3787268 an amount of scattered/many (layout_hand.json hand lines) so the zoom amount rule thins and thickens them; confirm by two captures, zoomed in and out.

## Status 2026-12-23

Looked into today; it waits on FIX.1599 (hand prop lines without an amount). two hand 'bones' lines n=12 are counted, never thin; a hand prop line cannot carry 'amount' (OverlaySchema.PLACED_KEYS). Reading bones are 'many'

## Independent review 2026-12-27 · 9b8c5f559c · Fresh Opus review of orphan batch

- reviewer: Fresh Opus review of orphan batch
- model: opus
- day: 2026-12-27
- sha: 9b8c5f559c
- verdict: land
- check: prop_amounts_smoke
- remaining: Apply mapedit_20261223_1243.json with the package; two captures at 17755, zoomed in and out.
- source: Opus re-review at 9b8c5f559c, 2026-12-27
- recorded_by: 5ca783d7-c4f8-40ba-9cc1-e11b40cb304e

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
