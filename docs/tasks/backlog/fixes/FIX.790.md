---
id: "FIX.790"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/790-refix-1224"
worktree: "mume3d-refix-c"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-c", "branch": "fix/790-refix-1224", "started": "2026-12-24T18:27:18Z"}
track: "House kit track"
---

# FIX.790 — Sides across a frame border know no room across: a frame's side facing another frame's room draws its own course blind (Fornost ruins 3933-3935 east: a fence where the town's wall stands)
## Goal and scope

The class (the Coordinator, 2026-12-02): a side of a room in one frame (an instance, a miniature) whose map neighbour across it is a room of
another frame knows no room across in the edge table. EdgeWays fills a one-face side's `beside` from layout.beside() (rooms of the same drawn
frame) only, so the side bake composes such a side blind: its own words or closure, nothing of what stands across.

Found at Fornost (FIX.765 slice 2, decided by Fable 2026-12-02 from the user's words at 3933: "there should be a city wall, not a fence"):
the ruins (space:a-space-in-fornost-1, an instance since MAPEDIT.1107) stand their palisade-word fence on 3933-3935 east, across from
Fornost's town (3902 Gate in the Palisade, 3903 Guardhouse, 18841 Abandoned Building), whose stone ring stands on the town's side. The ruins
are drawn apart from the town, so the ring is not seen from inside them: the ruins' side must draw the wall itself.

WIP: fix/fornost-wall-765 @ d6423e2e3 (city_ring.yield_to_rings(): a side across a stone ring's town room drops its own course; it catches
0 sides, for the reason above, and a yield alone would leave the ruins' side empty).

Design (priced 2-3 h): (1) the map's neighbour across a frame border, from MMapper's grid cells (the catalogue's own positions, not the drawn
layout), as the edge's `across_map` (or `beside` where no drawn room touches); (2) in the side stage, a side whose map neighbour across is a
room of a stone-ring town (city_ring.towns() `kind`, the one source) takes the stone wall course (the town wall's look) in place of its own
fence or palisade course; (3) a rule test, and a census of every side that changes before landing (the Coordinator: nothing beyond Fornost
moves unnoticed).

## Acceptance

- From 3933, 3934 and 3935 looking east: the city wall (stone), the gate in it at 3933; no fence. Seen also from the town side (FIX.765 slice 1).
- Every one-face side across a frame border names its map neighbour; the census of changed sides is in the hand-over.

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation
Named checks: a new test: test_cross_frame_beside.py (to be written by the fix: every one-face side across a frame border names its map neighbour).

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Capture

Capture rooms: 3933, 3934, 3935
Look from the west at the east side: the city wall, and the gate at 3933.
State 2026-12-17 (old-bugs batch 14, main c52e8a20d8): still open. In the world of 2026-12-17 (edges.json.gz) `3934:east|` and
`3935:east|` are one-face closed sides with no room across, no `beside`, closure kind none, while 3903 and 18841 stand across on
MMapper's grid (their `3903:west|` and `18841:west|` are stone, one-face too); the way `3902:west|3933:east` is closure kind
"fence" on both faces against Fable's decision of 2026-12-02 (FIX.765: the town's stone wall, one timber gate). Main has no
`across_map` and no city_ring.yield_to_rings() (fix/fornost-wall-765 @ d6423e2e3 never landed); FIX.765 is closed but its
slice 2 never landed. The beside of a closed pair comes from bake/edges/records.py make_closed() through layout.beside(), the
same drawn frame only: step (1) goes there. The census of changed sides needs a coordinator-scoped trial of the edge and side
stages (workers do not bake).

## Note 2026-12-24

2026-12-24 branch fix/790-refix-1224 pushed. Changed: stage 4 edges writes across_map (the map-cell neighbour in another drawn frame) on one-face sides; city_ring.across_stone() gives a fence/palisade side (composed record, closure, ring kind or palisade_gate leaf) facing a STONE/RUINED town of another frame the stone course; a walled gate keeps STONE; plan() takes the composed side records; facts row edge.across_map. UNRUN: tests (test_cross_frame_beside new, test_city_ring, test_edges_records), gate, bake, screenshots, census of changed sides (needs coordinator; required before landing). Bake hand-over: run once: edge step 3 onward, then 7s. Equal: edges records other than across_map; sides with no stone-ring neighbour across a frame. Change: across_map on one-face frame-border sides; ring pieces on fence/palisade sides facing a stone town (expected: Fornost ruins 3933-3935 east), because the ring now reads it. Unchanged and to check: the town face 3902 west still takes the old palisade rule for its palisade_gate; way 3902:west|3933:east is secret, so no timber gate model is chosen for it.

## House kit check 2026-12-30

Stays open: 3933, 3934 and 3935 east have no wall pieces in tonight's world.
