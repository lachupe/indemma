---
id: "FIX.569"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-28"
---

# FIX.569 — A village's field gate drawn as a big stone triumph arch: Birch Gate 10332 east (trellised white-birch gate)
## Goal and scope

The user, 2026-11-20, at Birch Gate 10332 (a village farmstead, Northern Anduin Vale), picture
`keep/finds/user-pictures/2026-11-20-birch-gate-10332-arch.webp`: "Pleaaaase. Get this entrance in order. It takes like 4
times more space than it should. At least in this form, not as city triumph arc. This place is some village".

The words: "A simple trellised gate, constructed solely of white peeling-birch branches ... Glossy green vines with small
white berries encircle the sturdy gateposts, intertwine through the trellis overhead ... A worn path leads east through
this small gateway." The panel: "e: door", "Drawn: ... trellised gate · field_gate east: trellised white birch".
Drawn instead: a tall square stone arch (the Mannish stone arch module, about 4x the gate's size) standing alone on open
grass, no fence or hedge either side.

Find the class first (AGENTS.md principle 1): why a `field_gate` leaf of a village side gets a stone arch frame
(bake/side_frame.py frame choice, the openings models, strong-origin kits) and how many other village/field gates do too.

## Acceptance

- 10332 east: a small wooden/birch trellised gate between two posts, at a field gate's size, in the line of the
  grounds' fence or hedge; no stone arch.
- A rule: a field gate in a village, farm or open country never takes a city/stone arch frame; count before/after.

## Validation

preview_bake.sh on the needed steps with --then=capture of 10332 and two other village gates; quick gate.

## Cause and fix (2026-11-20)

Cause: the place behind 10332 E (space:country-courtyard) is drawn as a gate only because its entrance is a gate (found rule "drawn
as a gate (its entrance)", kind gate). DoorLook.piece_of() gave its front way the `gate` piece, the piece of a fort's gate; the land
bake (bake/building_fronts.py) then stood the city's gate pick on it (GATE_PICKS: urgent_stone_arch_mannish, a 12x6 footprint) and,
the front being "beyond" the side, cut the hedge either side of it (side_compose: free, no run). 13935 S (a Dunland encampment) and
18170 E (a Dobac hold) had the same: a field gate under a city arch.

Rule: a way into a place drawn as a gate whose door is a gate of the land's course (field_gate, palisade_gate) and that is no keep,
has no look of its own and no hand icon is DoorLook.PIECE_COURSE (EdgeTable.course(), once both looks are laid): no building front,
no model (BuildingFront.in_course()), the side's hedge or fence runs to it and hangs the gate. Tests: tests/gate_not_towers_smoke.gd
course_gates(), tests/test_gate_not_towers.py test_course_gate_is_no_building_front.

Count (shipped vs preview bake): gate fronts 13 -> 10, stone arches on gate fronts 8 -> 5 (10332 E, 13935 S, 18170 E). The 5 left:
5049 S (castle), 10969 N (a keep), 21270 W (timber gate into a stone place), 115237 S (a rock heap), 117802 E (a camp with no door):
other classes, not field gates.

## Handoff / resume

Updated: 2026-11-27 (round 2, R2a)
Next action: package with fix/round-2; shots of 10332 (eyes east, play, wide); in play, check the gate stands before it is found and
the way opens only once found
Blockers / unverified: the unfound state in a live session (the capture console cannot hold a session's Discovery); see "Round 2" below

## Acceptance 2026-11-27: broken

The user's words (tools/accept.py, 2026-11-27-0018.json):

> Now there is nothing drawn, no gate at all, no model for the village

## Second fix (round 1, 2026-11-27, after the acceptance "nothing drawn")

Cause of "nothing drawn": the first fix gave the way the piece DoorLook.PIECE_COURSE (no model) and meant the side's hedge to hang the gate,
but the side 10332:east| lies on the outline of the place's footprint (507,-40), so the side pass held it for the miniature
(side_miniature.held_keys(): `held miniature`): no hedge, no gate, and no model of the place at all.

Rule (decided by the worker, Fable unavailable, 2026-11-27): a course gate's way is the land's side with its gate (side_miniature.course_gate():
never held for the miniature; its own face is no mouth and not cleared off the hut's terrace, side_small.course_faces_of()/own_rows()); the
place behind stands as its own small building, a hut COURSE_GAP (5) units past the line (bake/building_fronts.py: front `course`, never inside
the room, beyond() None so the course runs either side); the game stands that row's hut (BuildingFront.course_shown()), never the gate icon.
Tests: tests/test_gate_not_towers.py test_course_gate_is_a_hut_behind_its_course.

Pictures (preview bake): storage/tmp/round1/R1a/final/10332-eyes90.png, 10332-near.png: the hedgerow along 10332 E with its gap and the
hut behind. Open points: (1) the gate's leaf does not show in the gap: the door is HIDDEN (secret), and the side lays a secret's gate with no
frame and the client hangs it only once found (D4/FIX.475: "drawn as itself once found"); whether a gate the words describe openly should
show its posts and leaf before it is found is a design call for the user (it would change D4 for every SEEN_FAMILIES secret). (2) The hut is
the built hut icon, with a grey heap of rock beside it (PortalIcon's outside look); a farmstead model would read better.

## The user's decision, 2026-11-27
Asked whether the hidden Birch Gate should show before it is found: "Show, but exit works only after discovery." Recorded as ADR 0145
(amends 0039): a hidden door its room's words describe openly is drawn as itself from the start; the way opens only once found.
The hut behind it: the user's answer on models (FEAT.116, same day) applies: use newly generated models or generate new ones.

## Round 2 (R2a, 2026-11-27): ADR 0145 implemented

Cause of "no gate at all" (two faults, both found with discovery OFF, so not the secret alone): (1) the side's entrance row was typed
"model" (side_bodies.entrances_of(): found.json's portal at 10332 east is look "model") although the course gate's hut stands behind, so
the client hung no leaf there whether found or not; (2) MapPresentation.local_boundary() opened the side to the "model" across
(SpaceNesting.outer_portal()) with no door. And under Discovery the HIDDEN door was never built before it was found (door_entry {} ).

Fix, one rule: DoorLook.described_openly(facts) (src/shared/rooms/door_look.gd) is the only decider of "described openly": a secret on a
side whose OWN room's reading states (`said` "stated", the words quoted) a door, gate, gate in a fence, wicket, grate or portcullis there
(DoorLook.OPEN_KINDS), or a gate a hand calls seen (`side_kinds` gate+seen, MAPEDIT.24: that older hand path is folded into the same rule).
The edge bake writes it as the face record's `described`; tools/readings_exits.py now writes the reading's evidence tag as the 4th cell of
data/door_reads.json (and the plain "door" rows). Readers: EdgeWays.described_on() (baked table only) in local_boundary() (the side is
built with its door while the secret is unfound), RoomDoors.build_doorway() (drawn as found: the found look, no cover), FaceCover
secret_wall()/model_cover() (no cover); the side pass (bake/side_portals.described(): the shared side is laid as the door, frame and leaf,
where every face that hides it is described; side_compose lays it as no secret). Passability unchanged: DiscoveryPolicy still filters
the way (no exit hint, no label, no path) until found. Course gates: their entrance row keeps its own type and frame (side_pieces,
side_bodies `courses`), and local_boundary() never opens a course gate's side to the model across (EdgeWays.in_course()).

Decided by the worker (Fable unavailable), 2026-11-27: (a) only the face's own room's words count (a door the room across describes
from inside stays concealed outside: 0039/FIX.434); (b) the kinds are the reading's door-like kinds, archways and gaps excluded, only
"stated" (not context/implied/guess); (c) ways up and down keep their lid rule (not in scope).

Count (preview bake of edges+sides on 2e96f680b): 294 of 2944 secret faces are described openly (227 a door, 65 a gate, 1 a portcullis,
1 the hand's seen gate). Examples (face, room, the words):
- 10332 east, Birch Gate: "A simple trellised gate, constructed solely ..." (field gate)
- 4682 east, Village Entrance: "old battered gate still hangs on ..." (field gate)
- 14145 north, In a Small Encampment: "large, reinforced wooden gate" (field gate)
- 11507 south, Inside the South Gate of Tharbad: "A huge wooden gate looms up" (iron gate)
- 7298 north, The Hunter's Lodge: "the wooden door to the north" (kit door)
- 37358 east, Wide, Dark Tunnel: "well-crafted, heavy stonedoor" (kit door)
- 9752 west, A Fenced Field: "a rickety door" (field gate)

Tests: tests/door_look_smoke.gd (described_openly() rows), tests/test_gate_not_towers.py (course row hangs its gate; the shared side's
`described`). Against the preview: 300 python tests (side_small, world_bake_found, house_walls_baked, open_world_kits, side_portals,
side_frame, preflight, doors_census, side_compose, side_pieces, gate_not_towers) and 21 smokes (door_look, gate_not_towers,
door_leaf_dispatch, face_cover(_made_up), discovery, discovery_city_edges, doors, door_row, door_state, edge_ways, edge_owner, entrances,
side_draw, rules_build, doorways, door_words, architecture, side_drawer_ratchet, edge_pieces_once, edge_kinds, door_rebake) green.

Pictures (preview): storage/tmp/round2/R2a/final/10332-eyes90.png (eyes east: the gate on two posts in the hedgerow's gap, the hut
behind), 10332-play.png, 10332-wide.png. Open: the capture console's "#discovery on" without a session showed the same picture, so the
unfound-in-play state is proven by the code path, not a picture; the gate's posts are the land's plain timber field-gate posts (no birch
trellis model); the hut is still the built hut icon (FEAT.116 generated models).
Capture rooms: 10332

## Cases to check

The user, 2026-11-27: off-screen captures cannot show that the way stays shut until found; check it live (acceptance list).

| room | name | case |
|---|---|---|
| 10332 | Birch Gate | Discovery on, gate east NOT yet found: the gate is drawn in the hedge gap, but there is no exit hint, label or path east, and walking east is refused. After finding it (search), the way east opens. |
| 4682 | Village Entrance | Same check on another described gate (east): drawn before found, way shut until found. |
