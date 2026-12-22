---
id: "MAPEDIT.627"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d9ae9ce5d6af670517be442f8a592628"
requested_at: "2026-11-13T19:38:53Z"
closed: "2026-12-18"
---

# MAPEDIT.627 — north looks like an opening, should be solid side, with no opening

## Request and captured context

```json
{
  "context": {
    "current_room": "117223",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117223"
  },
  "created_at": "2026-11-13T19:38:53Z",
  "description": "north looks like an opening, should be solid side, with no opening",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d9ae9ce5d6af670517be442f8a592628",
  "rooms": [
    {
      "authored": {
        "centre": [
          214.0,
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
          214.0,
          -43.0,
          1.20032274723053
        ]
      },
      "key": "fp:3593a7155037",
      "map_id": "117223",
      "mmapper_cell": [
        214,
        -43,
        0
      ],
      "name": "Abandoned Ranch"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-14, FIX.496): looked at with FIX.496's census, not proven in its class. 117223 north (116925:south|117223:north): a dry-stone wall with a stretch of cliff rocks measures closed on the bake's own pieces in the release land of 2026-11-14, before the fix and after it (no gap of 0.9 units where nothing 1.0 tall stands, counting a wall's stacked courses). The FIX.496 rule (taller fillers, ruin heaps over 1.0) also applies here. Look again after the next release bake: if it still reads open, say what is seen there (a missing wall piece in the client, a stretch that reads low), and it gets its own ticket.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, acc1249.json):

> more rocks or better wall is needed

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> Same shit - the stones to the west are ONLY rendered, when you are like max zoomed in. Otherwise they are FULLY invisivle. Not transparend, fully gone

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o627): 117223 north is a continuous low dry-stone wall with rocks; reads closed. For the user's look. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Triage 2026-11-30

Verdict c (failed verification, still open): No commit; acceptance 2026-11-14 twice broken (stones render only at max zoom); walls worker look 2026-11-22: 117223 N is a low dry-stone wall that reads closed, never re-accepted (FIX.505 related). Owner: other: walls (miniature sides). Table: docs/tasks/triage-stale-1130.md.

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Done on main as far as the words go: both broken acceptances (2026-11-14: "more rocks or better wall is needed"; "the stones to the west are ONLY rendered, when you are like max zoomed in") came before FIX.505 (landed 2026-11-15, 3a54f5570: every piece that closes a side is drawn at every distance the sides are drawn at), and the walls look of 2026-11-22 found 117223 north a continuous dry-stone wall with rocks that reads closed. Abandoned Ranch 117223 has ways south and east only. Staged shots: look at 117223 north (and the stones west) near and zoomed out.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: done on main, evidence in the record (worker 2026-12-01)

## Needs verification 2026-12-11 (mapedit close pass)

Room 117223 Abandoned Ranch, north side: FIX.505 (landed 2026-11-15, every closing piece drawn at every distance) came after the two broken acceptances; the walls look of 2026-11-22 found a continuous dry-stone wall that reads closed. Take a picture of 117223 north, near and zoomed out.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you look at room 117223 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

The user's words (status board answer 726c9f1fbd00, 2026-12-17 23:04):

> Its okay
