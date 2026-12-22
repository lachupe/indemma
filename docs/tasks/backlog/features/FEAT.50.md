---
id: "FEAT.50"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.50"
owner: "unassigned"
closed: "2026-10-16"
---

# FEAT.50 — Unqalome's icy chasm: everything ice or iced over, more ice the deeper, slippery ground
## Goal and scope

The user, 2026-10-16, about the chasm of Unqalome (Dunland; Ice Mound 60221 and the rooms down to the Crypt
Entrance 60222 and below; FEAT.16, the map edits of 2026-10-15 the user called "glorious"): "it is icy space.
Everything should be either ice, or covered in ice. Ground is slippery etc. If needed double check descs. We probably
need some sort of special coating / shader running here. The deeper the more ice there is."
Wanted: in the chasm's rooms the rock faces, the floors, the props and the ways are ice or iced over: a frost/ice
coating (a shader layer or material over the existing rock and props: pale blue-white, glossy, some translucency
on thick ice, rime on edges), its amount growing with depth (more ice lower down), the ground reading as slippery
(glossy, smooth). Read the rooms' descriptions first and follow what they say (ice, frost, snow, frozen water);
let the words win where they name something else.

## Acceptance

- From Ice Mound down, every surface of the chasm reads as ice or iced over, the coverage growing with depth,
  in line with each room's words; no other area changes.
- Forward+ and Compatibility both draw the coating; readability is kept (no darkening of the view).
- The user's look.

## Validation

A smoke over the chasm's rooms (the coating present, its amount rising with depth, rooms outside unchanged);
tools/quick_gate.sh with the touched smokes; shader checked in Forward+ and Compatibility; the user's look.

## Decisions and evidence

Requested by the user 2026-10-16 after checking FIX.217 there. The chasm's look (FEAT.16 and the map edits of
2026-10-15) was accepted; this adds ice over it and keeps its shapes. FEAT.29's census marks these rooms "treated
elsewhere: FEAT.16".

The user's look, 2026-10-16 (after the first coat landed): "Not all rooms get the treatment with the shader and the
shader makes everything always completelly icy. Is this desired? I though the items will be a bit covered by ice, not
fully glaciar styled." Answer to which rooms: "whole space, but gradually. lower rooms most icy, upper rooms only a
bit". So: every room of the Unqalome space, graded by depth; the coat covers (frost on tops and edges, thin streaks,
glossy floor patches, the rock and props showing through), never a sheet that replaces them.

## Words of the rooms (adra.xml, read 2026-10-16)

The trail is cold, iced where its words say so, and the floor is ice: "covered with ice making movement very
difficult" (Chasm Trail 60819), "stalactites of ice ... the icy floor" (Frozen Waterfall 60235), "From this point on the
remainder of the trail is coated with ice" (Dry Stream 60236), "packed in a crust of ice ... turned into ice"
(Silhouettes 60220), "a mound of ice" (Ice Mound 60221). The Crypt Entrance (60222) is "preserved from the flow of ice",
only "A frosty mist forms": a frost alone. Off the trail, in the same space: Cavern 60203 ("making the floor very
slippery"), 60204 ("slick"), Tight Cavern Pit 60205 ("walls coated with ice"), Rounded Tunnel 60206 and its Opening
60207 (slick ice floors), Circular Tunnel 60209 ("frozen"), Icy Chamber 60811 ("composed of solid ice"): in. Left out
by their words: the warm caverns (60202, 60810, 60828), the Dark Caverns, the underwater rooms and the rest of the space.
The rooms with no ice words whose curtains hang into the chasm (the pits 60820, 60844, Pathway 60191, Rounded Tunnel 60851): frost by depth.

## Handoff / resume

Updated: 2026-10-16 (Europe/Riga), second coat after the user's look
Commit: branch `claude/feat-50-ice-light` from origin/main 4e7be6ddd (the first coat landed there)
Implemented: IceCoat now coats every room of the chasm's space (that of Top of the Chasm), by depth from the space's
highest floor (0.10) to the Ice Mound (1.00); WORDS keeps only the exceptions: iced (at least 0.70), solid (1.00),
the Crypt Entrance spared (at most 0.25), three warm caverns (60202, 60810, 60828: at most 0.10). The shader covers
instead of replacing: frost grain on tops, glossy clear-ice patches on floors that spread with depth, thin streaks on
faces only from about a third of the way down, rime on edges; at most about half opaque (frost 0.32, ice 0.48), so
the rock's and the props' own colours show; no glow.
Validation: tests/ice_coat_smoke.gd green (every room of the space coated, amounts never thinning down the space,
words both ways, none outside the space, every drawn piece coated from the rim and the floor, curtains included).
Next action: the user's look again (docs/revision.md row FEAT.50), Forward+ and Compatibility.
Blockers / unverified: the look on screen; the two renderers side by side.
Proposed TODO / changelog text: FEAT.50 the chasm of Unqalome's ice, second coat after the user's look ("a bit covered
by ice, not fully glaciar styled"; "whole space, but gradually"): every room of the chasm's space is touched, from a
light frost at the top to the most ice at the floor; frost on tops and edges, thin icy streaks lower down and glossy
patches of ice on the floors, the rock and props keeping their own colours under it; the crypt and the warm caverns
only frosted. Remaining: the user's look in both renderers.

### 2026-10-16 the user's look

The user: "feat 50 works". Done.
