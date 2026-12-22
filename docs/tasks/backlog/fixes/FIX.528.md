---
id: "FIX.528"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
superseded_by: "FIX.797"
owner: "unassigned"
covered_by: "FIX.797"
closed: "2026-12-12"
---

# FIX.528 — Legend home outside a town drawn as a giant cell-sized house on a hilltop (1878 Road to the Grey Havens: the words say a large tower)
## Goal and scope

The user, 2026-11-15, on Road to the Grey Havens 1878, with a picture: "Why is this legendhome rendered like this? I mean, wtf?"
Picture: `keep/finds/user-pictures/2026-11-15-road-grey-havens-1878-legendhome.webp` (in keep/, beside the repo).

1878's words: "The road is made out of brown and grey cobblestone ... Just off the road to the north stands a large tower."
Exits: [north], east, west. Panel: "Drawn: large tower · tower entrance north"; "Missing: west gentle slope drawn as flat
(DISAGREE) · hillside (sides flat)".

What the picture shows: north of the road, on top of a hill, stands a huge squat box the size of a whole cell. It has grey stone
posts and panels with gaps between them, a hipped brown roof, and the bare rock of the hilltop showing under its floor. It is no
tower, it is not off the road at its side, and it is far bigger than any house near it.

Why (read in code, not measured): a legend's home is drawn by LegendHouse (src/runtime/rooms/legend_house.gd,
LayoutPlacement.legend_house()). That is "the town's own ordinary roofed house standing in the free cell across the side of the
room it is entered from". It fills the cell as a town room does, in the street's wall kit, under the area's roof. The rule was
made for legend homes in towns (the user, 2026-10-25, on cottages vs the town's roofed houses). Here it is applied on an open
road outside any town. So it takes the road room's kit (posts and panels) and the area's roof, fills the whole free cell, and
stands at the hill's top height. The room's words ("a large tower") lose to the legend-home rule.

Class (AGENTS.md principle 1): the legend-home look must follow the words and the setting. In a town it is the town's roofed
house; outside one, the building the words name (here a tower, "tower entrance north" is already read) at a building's size,
standing on the ground at its door, not a cell-filling box. Count the legend homes outside towns and how each is drawn, before
and after.

## Acceptance

- 1878's legend home is drawn as a large tower just north of the road, its door toward the road, standing on the ground (no
  rock showing under its floor), at a tower's footprint, not the whole cell.
- No legend home outside a town is a cell-filling LegendHouse box. A rule test over the shipped legend homes: in a town, the
  town's house; elsewhere, the building the words name.
- Count of legend homes outside towns, before and after, in the ticket.

## Validation

The rule test and count; quick_gate. After landing, tools/verify_tickets.py capture of 1878 and two other legend homes outside
towns.

## Decisions and evidence

Cause read from legend_house.gd's header; not measured on 1878's record. The overlap with the entrances work (FIX.515, FIX.527:
an instance's way in in the kind its words name) is for the coordinator to arrange.

## Handoff / resume

Updated: 2026-11-15
Commit: none
Implemented: nothing
Validation: none
Next action: list legend homes outside towns and what each draws
Blockers / unverified: the measured cause at 1878

## Covered by FIX.797 (2026-12-02)

This defect is one case of root-cause ticket FIX.797, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.797's proof must cover: when FIX.797 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it; covered by FIX.797); not re-verified by picture. Triage evidence: covered_by: FIX.797 (record 2026-12-02); FIX.797 slices landed 00c62e4654
