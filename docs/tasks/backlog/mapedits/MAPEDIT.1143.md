---
id: "MAPEDIT.1143"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d328558d39be6a29a1026b852799834d"
requested_at: "2026-11-20T01:22:15Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1143 — north is still missing a wall

## Request and captured context

```json
{
  "context": {
    "current_room": "13236",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13236"
  },
  "created_at": "2026-11-20T01:22:15Z",
  "description": "north is still missing a wall",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d328558d39be6a29a1026b852799834d",
  "rooms": [
    {
      "authored": {
        "centre": [
          340,
          -185
        ],
        "frame": "space:dunlending-hut",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dunlending-hut",
        "position": [
          340,
          -185,
          0
        ]
      },
      "key": "mume:3715097",
      "map_id": "13236",
      "mmapper_cell": [
        340,
        -185,
        0
      ],
      "name": "Animal Pen"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:22:17.653Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): a side or wall missing, a door or arch with no wall: the class is FIX.597; fixed with it.

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: 13236's north is the village palisade (o1143). Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.

## Acceptance 2026-11-27: broken

The user's words (tools/accept.py, 2026-11-27-0018.json):

> the room still misses buildings wall, north is still open, same for the room 1e and also room 2e, plus there is flickering in the rooms east

## Fix 2026-11-27 (round 1 R1b worker, fix/round-1)

Rooms: the Animal Pen 13236 (FIELD, under the sky), the Private Corral 13235 east of it (INDOORS, SUNDEATH), the Storage Hut 13234 (indoors).
Cause (mechanism): the edge bake's `MapPresentation.local_boundary()` opened every side of a room under the sky of a palisaded settlement
that lies on the settlement's ring (`Settlements.palisade_inner()`: closure kind "none", `open_by: palisade`), so the pen's and the corral's
north stood open onto the palisade beyond while their other sides were fenced. It contradicted city_ring.py's own design (a building keeps
its wall, the ring stands behind it). The Storage Hut, indoors, always kept its kit wall north.
Rule (decided by the worker, Fable unavailable, 2026-11-27): only open ground of the settlement is opened by the ring.
`Settlements.ring_own_side()`: a walled building keeps its wall, an enclosure for animals (ENCLOSURE_NAMES: pen, corral, stall, sty,
kennel; not "by a pen") keeps a fence; FIX.616's roofless building also counts those names (an INDOORS corral under the sky is a building).
bake/city_ring.py: on a palisaded settlement's outline a side whose closure states a kind keeps its own pieces and the ring is laid
behind it under ring_key() (`own_closure()`, `ringed()`), as behind a roofed building. Test: tests/test_city_ring.py OwnSideBehindTheRing.
Preview (edges,sides, --rooms): 13236 north is now a dry-stone wall course (its words: "the northern wall") with the palisade behind;
13235 north is closed by a course (low stones, rocks and a tree as the course's secondary stretch), palisade behind.
Pictures: ../storage/tmp/round1/R1b/before (main), ../storage/tmp/round1/R1b/after (preview).
Open: the corral's north course reads as a field edge (rocks, a tree), not a stall's built wall: the course's secondaries in a built
enclosure (a follow-up for side_compose); the pen's north is stone while its south and west are wattle fences; "flickering in the rooms
east": the Dunlending round-house model over 13233/13234 seen from outside versus their kit walls inside (not touched here). Stage left
at fixing: the user's "buildings wall" is only partly met.

## Triage 2026-11-30

Verdict c (failed verification, still open): R1b landed (ccf77b149: the ring no longer opens a pen's or corral's own side); record: corral north course reads as a field edge, the pen's north is stone against wattle, east flicker untouched; 'buildings wall' only partly met. Owner: cities (settlement walls, FIX.597). Table: docs/tasks/triage-stale-1130.md.
