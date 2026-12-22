---
id: "FIX.753"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-01"
---

# FIX.753 — Ways flagged NO_MATCH with no room at their end are drawn as real ways (the user overrode four)
## Goal and scope

The user overrode the same thing four times: a way down that MUME does not have, on a room whose map exit is flagged
NO_MATCH and UNMAPPED with no room at its end: MAPEDIT.888 (97501 East of the Bridge: "This is a result of broken mapping"),
MAPEDIT.956 (120214 Outside the East Gate of Bree: "most likely was also a troll hole, temporary"), MAPEDIT.1183 (103155 The
Guardroom), MAPEDIT.1253 (15690 Hidden Camp: "there is not exit down, override, remove"). Each got a hand `no_exits` line.

MMapper's NO_MATCH marks an exit the mapper told it not to match against MUME's exits line (temporary troll holes, broken
mapping); the bake already counts such an exit as none for sides (bake/side_record.py), but the layout and the ways still draw
it (MapPresentation.visible_exit() reads only EXIT; "NOT MAPPED" hole).

Map nazgum-faine-2026-11-25 has 31 such exits (NO_MATCH, no `<to>`): besides the four above, e.g. 4000 Behind the Gate down,
7870 Littered Room down, 7876 Filthy Pen down, 9179 Musty Room down, 66715 An Old Cellar down, 117057 Forsaken Inn down,
95286 The Catacombs by the Huge Portal north, 112622/113368 the Column Hall landings (three each), 123174-123187 the
collapsed Moria tunnels.

Proposed fix: LayoutPipeline drops a NO_MATCH exit with no target as it drops a hand's `no_exits` (one path), then the
four hand lines go. Needs the user's yes first: some (the Column Hall landings, the collapsed tunnels) may be real ways
nobody mapped.

## Acceptance

- (Superseded by the user's answer, 2026-12-01: such ways stay drawn as open exits; a hand `no_exits` line removes one.)

## Validation

The list above before and after; pictures of 4000 and 112622.

## Decisions and evidence

Found by map-edit worker mapedit/place-exits-1201 (2026-12-01). It asked the user: may every exit flagged NO_MATCH
with no room at its end be dropped as not a real way?

## Answer

The user, 2026-12-01 ~08:10 (to the coordinator): "open exit".

Decided, no change: a NO_MATCH way with no room at its end stays drawn as an open exit; no rule drops it (the proposed
LayoutPipeline rule is not built). The four earlier hand `no_exits` lines (MAPEDIT.888, MAPEDIT.956, MAPEDIT.1183,
MAPEDIT.1253) stay as the user made them; any other such way the user wants gone gets its own hand line.

## Handoff / resume

Updated: 2026-12-01
Next action: none (decided 2026-12-01: open exit, no change)
Blockers / unverified: none
