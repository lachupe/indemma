---
id: "MAPEDIT.652"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "df2bad1b1ed00cbbb836051147ebd9f9"
requested_at: "2026-11-13T20:43:33Z"
closed: "2026-12-12"
---

# MAPEDIT.652 — room desck literally state - CLIFF NORTH. Drawn fact claims - DRAWN CLIFF NORTH. Where the FUCK IS I

## Request and captured context

```json
{
  "context": {
    "current_room": "3481",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3481"
  },
  "created_at": "2026-11-13T20:43:33Z",
  "description": "room desck literally state - CLIFF NORTH. Drawn fact claims - DRAWN CLIFF NORTH. Where the FUCK IS IT?? Create a ticket, start HUGE investigation. HOW THIS FACT GOT IGNORED",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "df2bad1b1ed00cbbb836051147ebd9f9",
  "rooms": [
    {
      "authored": {
        "centre": [
          231.0,
          -67.0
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
          231.0,
          -67.0,
          0.788468062877655
        ]
      },
      "key": "mume:12622108",
      "map_id": "3481",
      "mmapper_cell": [
        231,
        -67,
        0
      ],
      "name": "Narrow Trail"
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

## Outcome 2026-11-14 (batch 3 Midgewaters, branch mapedit/batch3-midgewater)

Partly fixed (heights); the rest put back. HS.658: Top of Scarp 4312, north of Narrow Trail 3481, at least 6 over it ("Just to the north, a small but steep cliff rises"; 4312 "around twenty feet"), today 7.4 over 3.6. Left open: the investigation the user asked for, why the words' cliff north is listed Drawn while no face is drawn, is FIX.499 (filed for this class from this request), not hand data. Undo: drop HS.658 from data/overlays/heights_hand.json and bake again. Visual acceptance: pending (no captures taken; heights show after the next bake).

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
