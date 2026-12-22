---
id: "MAPEDIT.622"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2c5f8ee0723d36a0fccedd063fd94ab9"
requested_at: "2026-11-13T19:35:42Z"
closed: "2026-11-15"
---

# MAPEDIT.622 — exit south appears to be approachable. there is an opening

## Request and captured context

```json
{
  "context": {
    "current_room": "117122",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117122"
  },
  "created_at": "2026-11-13T19:35:42Z",
  "description": "exit south appears to be approachable. there is an opening",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2c5f8ee0723d36a0fccedd063fd94ab9",
  "rooms": [
    {
      "authored": {
        "centre": [
          220.0,
          -43.0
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
          220.0,
          -43.0,
          1.04407274723053
        ]
      },
      "key": "mume:750427",
      "map_id": "117122",
      "mmapper_cell": [
        220,
        -43,
        0
      ],
      "name": "Soggy Brush"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-14, FIX.496): looked at with FIX.496's census, not proven in its class. 117122 south (117122:south|117128:north): a dry-stone wall with a stretch of reeds and cliff rocks measures closed on the bake's own pieces in the release land of 2026-11-14, before the fix and after it (no gap of 0.9 units where nothing 1.0 tall stands, counting a wall's stacked courses). The FIX.496 rule (taller fillers, ruin heaps over 1.0) also applies here. Look again after the next release bake: if it still reads open, say what is seen there (a missing wall piece in the client, a stretch that reads low), and it gets its own ticket.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, acc1127.json):

> It seems REEDS were added as a side, which is supposed to block the way. The reeds are way too sparse for that. Just use the wall

## Fix 2026-11-14 (FIX.496b)

117122 south (117122:south|117128:north): the dry-stone wall stopped and the south side went on as a stretch of reeds and a few rocks; measured with the new census, a walkable gap of 5.85 units. Now the wall runs the whole side, reeds at its foot.

Cause (both): FIX.496's census measured a side's closing pieces by their shadow on the side's line and counted every piece of 1.0 or more,
whatever it was. Reeds (a stand-in of 9-14 thin stalks), tufts and tree trunks counted as closing although the eye goes through them, and
pieces staggered across the band (a boulder two units in front of the next) closed the shadow while open grass ran between them. Fix (bake/side_sparse.py,
bake/side_census.py; the look rule decided by Fable, 2026-11-14): see-through growth never closes a side; a sparse course (reed_bed,
marsh_pool, tussock) is closed by low wet-brush scrub (marsh_scrub, 1.15-1.5) with its reeds thinned to dressing in front of and behind it;
a sparse stretch on a side whose main kind closes is that main kind with the reeds at its foot ("Just use the wall"); fillers are always
a closing kind; and a side counts as closed only where its closing pieces make one barrier end to end (no 0.9 of open ground between two
footprints; deep water and an exit's way end a barrier), T0 filling the course line or bridging the break where it does not. Count
(the census over the side pieces pass on main bfa93ef0c's release land, the same new measure both ways): closed sides with no exit
drawn walkable 1447 before, 0 after (T0, T1 failures 0); the old shadow measure said 0 before. Captures before (off screen, main
bfa93ef0c): arch storage/fix496b/before/ (117122-*, 117226-*; a "Data collection program" dialog covers the middle of each). Branch
fix/496-sides-really-closed. WAITS FOR THE NEXT RELEASE BAKE (side pieces).
