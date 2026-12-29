---
id: "FIX.639"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a"
landed: "a3a89605d117 2026-12-27"
implementers: ["Caves check", "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a"]
stage: "in-progress"
branch: "fix/639-chasm-edges-1228"
worktree: "mume3d-chasm-edges"
assignment: {"session": "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a", "name": "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a", "machine": "archalpha", "worktree": "mume3d-chasm-edges", "branch": "fix/639-chasm-edges-1228", "started": "2026-12-29T06:40:43Z"}
---

# FIX.639 — Chasm of Unqalome: see the spiral down the shaft (cave shell)
## Goal and scope

The Chasm Trail above Unqalome in Dunland (rooms 60190-60221, 60814-60844; Unqalome at the Ice Mound 60221) does not read as a trail spiralling down an open shaft. The user's hand layout of 2026-10-07/08 ("third design", space:dunland note "a counter clockwise downward spiral") is right and stays: the turns stand one over the other around a two-cell void on storeys -1, -5 and -9, each step 1.53 lower. Design: `git show d3b09aa8f^:docs/tasks/place-readings/unqalome/DESIGN.md`. This is drawing, owned by the cave shell (the space, rock surround, ShaftLiner, void light). Props (Ice Mound, frozen silhouettes, the web, FEAT.193) stay with special objects.

1. Restore tests/chasm_smoke.gd. On main 95c658c1a it fails 2 of 23 checks, both sightlines down the shaft: from the rim (60816) the turn below (60842) is 40% seen (needs 60%); along the void at pitch 1.1 the floor (60220/60221) is 0% and 4% seen (needs 20%). Bisect from 2026-10-08 to find what now stands in the shaft (a roof, ceiling, cave shell or curtain) and fix that rule, not this place.
2. Light the floor as the words say: 60196 "the bottom of the chasm ... seems to be the source of the light", 60842/60843 "the floor of the chasm is plainly visible", 60220 "A bright light ... glowing beneath the ice". Today each level down grows darker (VOID_FOG), so depth reads as black. A glow at the floor (60220, 60221, 60842) lets each level read against a lit bottom; keep the dark between levels.

## Acceptance

- Pictures from 60190 (rim, play and eyes views), 60819 and 60837 show the trail's lower turns and the lit floor down the open shaft.
- tests/chasm_smoke.gd passes. Its sight-share checks (60842 seen >= 60% from 60816 at pitch 0.8; 60220/60221 >= 10% at 1.35 and >= 20% along the void at 1.1) were one camera view of one place, map state by AGENTS.md principle 2, and left the gate on 2026-12-09 (hunt lane ground): they are this ticket's acceptance pictures now, judged by the verifier, not a test.
- The void rooms (60814, 60835, 60836, 60831, 60840, 60845) stay undrawn.

## Validation

tests/chasm_smoke.gd; captures with tools/verify_capture.sh orbit on 60190, 60819, 60837; quick gate. The cave shell bake decides, so a package bake is needed.

## Decisions and evidence

Study by the Emyn-nu-Fuin session, 2026-11-24: 12 views and the smoke log in ~/mume/storage/tmp/chasm-study/ (sheet.png). The "4 storeys down" label is expected: the levels are four storeys apart by number, so ways between them are cuts (design section 2, fact 4). 60814 is likely a mapper's duplicate of 60220 (same description, no exits) where the FALL exits land (inferred). The coordinator's showcase captures (same day) showed flat icy slabs and an empty grey shaft from above.

## Handoff / resume

Updated: 2026-11-24 CET (Cave systems session)
Commit: fix/chasm-shaft
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented:
- The regression was the cave shell (Dunland joined it in wave 3): its floor and rock top lidded every level of the shaft. Leaving
  Dunland out is worse (InstanceSurround rock and the trail rooms' TerrainSurface block 3 checks), so it stays in the shell.
- A void (DEATHTRAP, drawn by nobody) opens its column down to the room it falls onto (rooms.Place.open_over(), field hollow,
  mesh.open_voids()). Where a ledge meets the shaft the rock stops upright at the edge (mesh.by_void(): no lean, no rim); the wall
  side keeps its overhang (the coordinator's design call, 2026-11-24).
- chasm_smoke samples a shell room's own floor: the hollow's points, at its height (the shell's trail rooms are narrow passages).
- The floor glows: lamp kind `glow` (RoomLamps, OverlaySchema.LAMP_KINDS), hand lamps on 60220, 60221, 60842 (place_by_hand spec
  fix639-chasm-glow).
Validation: chasm_smoke 23 of 23 on the trial bake; quick gate passed. Pictures: storage/tmp/cave-all/chasm/sheet2.png (60190, 60819,
  60837, 60221; before, play, wide, eyes).
Next action: the package bake; then pictures. Open: from the rim (60190) the shaft still reads dark in the play view (the void fog
  darkens each level by design, VOID_FOG_*); the glow shows at the floor (60221) and from 60819. If the user wants the lower turns
  readable from the rim, the void fog is the next knob, not the shell.
Blockers / unverified: the void rule applies to every shell cave with a deathtrap (Dunland has 11 voids; other caves unchecked in pictures).

Capture rooms: 60221, 60816, 60842
Closed/marked by the wide round 2026-12-03: landed dd5718f8d (2026-11-24 hand-off, old history); tests/chasm_smoke.gd on main; pictures still to see. Status needs-verification.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): main commit dd5718f8d: FIX.639 hand-off: done, validation, what is open

## Question for the user

Landed and never pictured: is it right when you look at room 60221 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2319-answers.json):

> No, it is not. Cave system applied here broke it, becaise there must be a huge cavern in the middle - the chasm. Right now its a tunnel with rare windows. Added a ticket as well (board answer d38dbff825fb, 23:19)

## MAPEDIT.1470 (2026-12-17) is this ticket's class

The user at Chasm Trail 60842: "this is broken now :(( This is a chasm trail, trail going down like on the ledge. Right now it looks like a path in the cave with rare windows into the chasm. Chasm should be a side all the time". With the acceptance answer above ("there must be a huge cavern in the middle - the chasm"), the ask is one rule of the cave shell, not a map edit: along a trail room whose side faces the shaft's void rooms (60835, 60836, 60814, 60840, 60845, 60831; the FALL exits are where the words say the drop is), the shell's hollow stays open to the void column the whole length of the side, and the rock stands only on the far (wall) side; today the shell walls each trail room as a narrow passage and opens only where a FALL exit crosses (the "windows"). Found by the MAPEDIT 1471/1470/1465 worker, 2026-12-19; left for a cave-shell worker (bake work: needs a package bake to see). Capture: 60842 looking south-east, 60819, 60190.

## Independent review 2026-12-27 · 7cc508573843 · indemma-reviewer afada5921e99b2b09

- reviewer: indemma-reviewer afada5921e99b2b09
- model: opus
- day: 2026-12-27
- sha: 7cc508573843
- verdict: land
- check: chasm_smoke, storeys_below_smoke
- remaining: from the rim 60190 the lower turns and the lit floor are not seen; the drop there is the separate pit 60840, off to one side
- source: <storage>/topics/chasm-639/review.md
- recorded_by: ecfab2e5-2453-5c19-84f4-d6d3b7ae532a

## Rim view checked 2026-12-27

Correction: the drop at the rim (60190) is NOT a separate pit. The layout joins 60840 (cells 352-353, -189) to 60836 (352, -190/-191) and 60835, and the picture from straight above (branch commit 199b8adfb0, rim-down) shows it open and running on south at its west half. Why the lower turns are still not seen: (1) the play camera looks north and the first turn lies 3 to 5 rooms south of the rim, out of the picture; (2) the open shaft is drawn black there, nothing in it is lit; (3) from the eyes the figure stands back from the edge, so the floor's lip hides the drop and only the rock across is seen. Not checked: whether a light down the shaft is enough at the play camera.

## Independent review 2026-12-28 · 5f1c6f177183 · indemma-reviewer a67db36d686f3145b

- reviewer: indemma-reviewer a67db36d686f3145b
- model: opus
- day: 2026-12-28
- sha: 5f1c6f177183
- verdict: land
- check: chasm_smoke, storeys_below_smoke
- remaining: the shaft's straight edges (the user, 2026-12-28); pictures from 60819 and 60837
- source: <storage>/topics/chasm-light/bottom-review.md
- recorded_by: ecfab2e5-2453-5c19-84f4-d6d3b7ae532a

## The user's look at the lit bottom 2026-12-28

The user, on the before/after pictures of fix/639-chasm-bottom-1228: "The bottom looks great. The very straight lines of all edge is off. But merge this look first, then move on". Next, the straight edges. Cause read in the code, not yet proven by a change: the shell cuts the shaft along the rooms rectangles (rooms.Place.open_over(), mesh.open_voids(), field.void_ledges()), and shaft_bottom.gd stands its walls and ice on the same cells. One wandering outline for all of them, which needs a world bake (ADR 0003). From the review, with that work (none blocks this landing): storey_read.gd falls_and_floors() and floor_height() ask deathtrap where FIX.2046 moved the file to undrawn; shaft_floor() (ShaftLiner) should use joined_bottoms(); shaft_bottom.gd _key lacks layout.version; joined_bottoms() ignores storeys; chasm_smoke counts exactly 3 cells, which is map state; shaft_side_top and hiding at the bottom have no test.

## Straight edges: plan 2026-12-28

Plan (worktree mume3d-chasm-edges, no code yet). Where the ruler lines come from, read in the code: mesh.open_voids() drops the rock by the exact rectangles of Place.open_over(); field.Shapes.over opens the hollow by the same sharp rectangles; mesh.by_void() then stands the wall upright there without a rim. In the game ShaftLiner hangs its curtains on the cell line (0.5 behind it, wander 0.8) and ShaftBottom its walls (0.6 in, wander 0.5): too little wander to hide the line, and square corners. Rule proposed: one shaft outline, made once in the bake: the union of the void rectangles, corners rounded, wandering by low noise plus a fine one. It moves only INTO the void, never into a ledge, so no trail floor gets narrower and walking is unchanged; it fades to nothing where a way crosses the edge. Field, cut, by_void() and declared() read it; the baked rock carries it, and the curtains, the walls and the ice in the game stand on the same outline, not on a second noise. To check: loose_edges() stays 0; test_shaft_cells rows (whole cells) still hold; bake/tools/cave_shell_census.py reads open_over() in three places; Dunland is the only place with `below: shown`. Needs a world bake after nb5-1228.

## The user's answer on the edge 2026-12-28

Asked: "which way should the ragged edge go? 1. Rock juts out into the drop (recommended) ... 2. The drop bites into the trail ... the path gets narrower in places". The user: "1 add / 2 ok". Read as: both ways. This replaces "only INTO the void" in the plan above; walking lines, stand points and ways keep whole rock under them.

## Straight edges: state 2026-12-28

Bake half done on fix/639-chasm-edges-1228: bake/cave_shell/shaft_edge.py is the one edge (juts up to 2.4 into the drop, bites up to 1.4 into the ledge), read by the field, the cut, by_void() and declared(). The six cave shell test modules pass (183 tests). Dunland built in memory: loose_edges 0 on all seven storeys; stand points at least 3.2 from the edge, no walking line nearer than 3, the way down at 60833 touches it (0.01, still on rock). Pictures: <storage>/topics/chasm-light/edges/. Left: the game half. ShaftLiner and ShaftBottom still stand on the cell line; they need the same outline from the bake (proposed: the loops a storey in the cave_shell.bin header), never a second noise. Then the review points of 5f1c6f1771, the facts row, bake/tools/cave_shell_census.py (three reads of open_over()), one review, a world bake.

## Independent review 2026-12-29 · a9919a00ef9d · indemma-reviewer a2e75f54f2e3b4b71

- reviewer: indemma-reviewer a2e75f54f2e3b4b71
- model: opus
- day: 2026-12-29
- sha: a9919a00ef9d
- verdict: land
- check: test_shaft_edge.py, shaft_edge_smoke
- remaining: the user's look at the edge in a baked release; an eyes view from 60190 that shows the lower turns and the lit floor; the hole of 60833 ends 0.01 from the drop
- source: <storage>/topics/chasm-light/edges/review.md
- recorded_by: ecfab2e5-2453-5c19-84f4-d6d3b7ae532a

## Straight edges: handed over 2026-12-29

fix/639-chasm-edges-1228 @ 051c8b64de, needs the cave shell bake (6c, 7k). The landed commit is the reviewed a9919a00ef rebased, with its two baked-data checks moved to shaft_edge_smoke; no bake or game file differs. shaft_edge_smoke is red until the bake; with a trial bake it passes (storage/topics/chasm-light/edges/trial-6.log, pictures-6). The bake must bring cave_shell.bin and play_zones.json together: the drop bites into the trail and the play zones keep 0.6 off it. Left: the user's look; the eyes view of the acceptance; the hole of 60833, 0.01 from the drop. The black opening north of 60819 is no fault: it is the way to 60843, four storeys down, drawn as a cleft.
