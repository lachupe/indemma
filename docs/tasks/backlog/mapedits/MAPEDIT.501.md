---
id: "MAPEDIT.501"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "48d9a0d0609c186996a8a33aa35445c7"
requested_at: "2026-11-07T17:36:49Z"
closed: "2026-12-12"
---

# MAPEDIT.501 — this and northern room should be both part of the city instance. The city may keep 2x2 icon space.

## Request and captured context

```json
{
  "context": {
    "current_room": "11603",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11603"
  },
  "created_at": "2026-11-07T17:36:49Z",
  "description": "this and northern room should be both part of the city instance. The city may keep 2x2 icon space.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "48d9a0d0609c186996a8a33aa35445c7",
  "rooms": [
    {
      "authored": {
        "centre": [
          248.0,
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
          248.0,
          -174.0,
          0.718834936618805
        ]
      },
      "key": "mume:15428556",
      "map_id": "11603",
      "mmapper_cell": [
        248,
        -174,
        0
      ],
      "name": "The North-South Road"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds as read on 2026-11-07, no edit: Outside the South Gate 11602 is in the city instance; the North-South Road 11603 stays a world room because heights_hand HS.49 holds it over the Greyflood 11845 as an embankment, its way north is the city's south way in; the city's icon is 2 x 1 (tharbad.json). Undo: drop those lines. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Lets return to this idea when we get special objects session and sockets for cities.

Capture rooms: 11603

## Tharbad's outside icon (2026-11-28, Cities Icons, branch feat/tharbad-icon)

The user, 2026-11-28, answering the Cities Icons session: "i thought about making it bigger, but none of ither cities is so
big. Keep the size as is" (2 x 1 cells); the river gates "should be like openings in the hillsides. But keep it as is for
now unless you see a very good solution". The icon is now a composed gem, gem.tharbad, on the 2 x 1 cells:
- grey granite walls with four corner towers;
- the city's gate tower over the north and south gates;
- iron-barred river arches in the west and east walls;
- inside: the Old Tower, the Chief's house, the fountain, a ruined street, houses and a jetty.

It replaces the procedural town symbol. The 2 x 2 wish of this ticket is answered by the user's "keep the size".

## Verdict on the s1128l pictures (2026-11-29, Cities Icons; storage/tmp/shots-s1128l)

PASS, to the user. Tharbad from outside is a walled granite town: from Approaching the North Gate 11214 (gates/11214-eyes180)
the gate tower with its arched passage and the dark crenellated wall; from the North-South Road 11603 (gates/11603-eyes0) the
south gate tower; from above (gates/11214-wide) the walled icon by the river. Notes for the user's look: the walls left and
right of the south gate stand taller and plainer than the gate tower in 11603-eyes0, and a bare orange bank shows on the
icon's west rim by the water in 11214-wide.

## Closing note (2026-11-29, Cities Icons)

Waiting on the user's look. Two small things seen in the s1128l pictures, not fixed, for the user to weigh: the curtain walls next to the south gate stand tall against the gate, and an orange earth bank shows on the west rim. Fix only if the user asks.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `user` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: (none)
- the branch field was: feat/tharbad-icon

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
