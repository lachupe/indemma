---
id: "FEAT.920"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "High Worker"
verification: {"visual": "Rough and tool-cut cave walls show flat squarish faces of different sizes; natural caves are water-worn rock with broken slabs; smooth caves and every opening look as before"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_blocks"
deep_check: "all tests.test_cave* modules and the before and after check of every cave with tool-cut rooms"
stage: "in-progress"
branch: "feat/920-cave-relief-high"
worktree: "mume3d-920-relief"
assignment: {"session": "4b239d31-938c-5f4c-97ec-74f75b0fed03", "name": "High Worker", "machine": "archalpha", "worktree": "mume3d-920-relief", "branch": "feat/920-cave-relief-high", "started": "2026-12-31T18:41:42Z"}
implementers: ["4b239d31-938c-5f4c-97ec-74f75b0fed03", "High Worker"]
review: {"reviewer": "Fable review of the review round 0102 (fresh read-only agent)", "model": "Fable 5.2", "day": "2027-01-02", "sha": "bfe452644c8a", "verdict": "hold", "check": ["test_cave_worn.py", "test_cave_blocks.py"], "remaining": "six largest caves have no passing run at the tip; drawn dripstones unseen by play zones, depth maps and formations; cost unmeasured and not agreed (cave step 270 s to about 21,700 s of one process, cave_shell.bin 76 to about 200 MB, up to 4.3 GB a worker, no level of detail); seam artefacts; bake rules part 8 hand-over; one pilot place and the user's look before the rollout", "source": "<storage>/topics/reviews-0102/fable-920.md", "holders": ["Fable review of the review round 0102 (fresh read-only agent)"], "topic": {}, "recorded_by": "152358c2-323a-54a0-9d6f-df15eb9a95ad"}
---

# FEAT.920 — One rock surface for the whole cave system: squarish but irregular cut faces
## Goal and scope

Request: the user, 2026-12-30: "This is nit only about hewn walls. Goal of the house kit was to replace city kit. All types of it. Cave system is supposed to replace caves, caverns and similar." "We need the same surface for the cave system. Swuarish, but still irregular. With walls, but may be big or smaller."
Outcome: the walls of tool-cut and rough cave rooms are broken into flat, squarish, irregular faces, large and small, on one continuous shell. Natural caves are carved by water instead (the user's choice, 2027-01-01).
Not in it: Moria, new uses of a wall kit, ceilings, the rooms whose words make their walls smooth.
Constraints: bake-rules (cave shell), fact.shell.surface; no way narrows, no hole or fold, raised openings and jambs stay as they are.

Fact and owner: shell.faces (new), bake/cave_shell/blocks.py:strength

## Acceptance

- A rough and a tool-cut cave room show flat, squarish faces of different sizes, and their edge steps against the light; no courses, panels, stripes or repeated widths.
- A natural cave room is rock carved by water with broken slabs, as on the accepted picture natural-cavern-edges.jpg; a cave its words call round or smooth keeps its form.
- Every opening, door, stair and raised gallery stays open and walkable; rooms with smooth walls by their words look as before.
- The user has chosen the natural form (2027-01-01: "Go for the recomended. And please, roll this out for all natural caves, where this applies or fits") and has agreed to the added download size before the bake.

## Validation

Fast: tests.test_cave_blocks. Deep: all tests.test_cave* modules, and a check of every cave with tool-cut rooms (holes, folds, points in built rooms, triangles, bytes, time) before and after.
Capture rooms: 18093 8118 8148
Visual: the same eye, bearing and light before and after for 18093 (tool-cut passage), 8118 (rough) and 8148 (natural), after the shared bake.

## Decisions and evidence

- The prototype (feat/cave-cut-surface-1230 @ 36864a3bba) pushed the wall's grid points, about 1 unit apart: its faces followed the grid and hardly showed. Replaced by a step on the finished mesh that splits edges where two faces meet (High Worker, 2026-12-31). mesh.py stays as on main.
- Measurements and pictures: storage ered1228/release1230/claude-920.md.

## Handoff / resume

Updated: 2026-12-31
Implemented: the faces on tool-cut and rough walls
Next action: the review, then the user's choice on natural caves

## Note 2026-12-30

The user, 2026-12-30 (to the dwarven architect): 'This is nit only about hewn walls. Goal of the house kit was to replace city kit. All types of it. Cave system is supposed to replace caves, caverns and similar.' 'We need the same surface for the cave system. Swuarish, but still irregular. With walls, but may be big or smaller.' Outcome: the rock of the cave shell itself carries a relief of squarish, irregular blocks and faces, large and small, in one continuous surface: no panels, no repeated width, no evenly spaced ledges (today a shelf every 1.9 m, bake/cave_shell/mesh.py SHELF_HEIGHT, reads as stacked slabs). Source of the look: tools/house_lab/hewn_parts.py cleft() and the hewn wall of dwarven_parts.py. First pictures: a small cut passage and a big cavern. Branch feat/cave-cut-surface-1230, worktree mume3d-hk-cavecut. Goes with a planned bake.

## The user on the previews, 2026-12-31

The user, 2026-12-31, on the plain previews of the tool-cut passage and the orc cave (branch at 546055ed7d): 'The hewn walls look great'. The look of rough and tool-cut walls is accepted. Still open: whether natural caves take the softer larger faces or stay as today.

## The user's answer on natural caves, 2027-01-01

Asked whether natural caves get the new large, uneven faces or keep today's rounded ledges, the user said: "YES, Large and uneven! We want those too! Some round caves happen, i bet as well. Can we have both? And apply where needed?" So natural rock gets large uneven faces, and caves that are round stay round. A census of the room texts (1,907 natural cave rooms): 158 read round or smooth, 102 both, 532 uneven, 1,115 say neither. Smooth or circular in a text often speaks of a floor or a path, so the words pick candidates and the reading decides. The user asked for a trial first: "Do a poc? Show me how it might look like?" Trial pictures, no bake, from the High Worker session.

## Note 2027-01-01

Trial 2027-01-01 (game pictures sent to the user, no bake): storage/topics/uneven-poc, settings in caves/export_form.py. Natural caves uneven: blocks about 6.5 by 6.5 by 5 units, 1.7 deep, sides over 0.35, lean 10-20 degrees, shelf rings off. Shape alone was not enough: natural rock's baked mottling (soft 1.0 against 0.3 for hewn) hid it, and the carried lamp casts no shadow. What made it readable: mottling at the hewn level, and baked shade by form (cracks darker, edges lighter). A calmer stone texture changed little, so no texture work is needed. Round caves: rings off, smooth walls. Rule as before: uneven unless the room's text describes round walls. Waits for the user's look.

## Note 2027-01-01

1 Jan 2027, the user on the trial pictures of mountains and caves: 'The results for nigher - mountains or caves - does not feel like a working solution.' Both trials rejected: faces shaded onto the smooth mountain slopes, and the uneven and round cave variants with shading by form. Do not build or land them.

## Note 2027-01-01

1 Jan 2027, the user on real modelled rock pieces from free cliff scans, one cave room and one mountain first: 'Download. I thought we already did multiple times?' Earlier downloads (keep/downloads/cc0-*) are flat pictures, no 3D shapes. Trial of scanned pieces starts; source Poly Haven, CC0.

## Note 2027-01-01

The user, 2027-01-01, on the scanned rock in a cavern: "This looks like a proper hewn rock, for sure save the way you do that or you plan to do that. BUT this is a natural cavern!" So scanned cliff rock is the way for HEWN rock (method: indemma-knowledge proposals/hewn-rock-from-scans-2027-01-01). Natural caverns need a look of their own, trial first.

## Note 2027-01-01

Natural cavern trial (2027-01-01), shown to the user, no verdict yet: the baked cavern turned into a volume, carved by 3D noise, rounded hollows and dripstone, meshed again. 646,100 triangles for a 68 m block at 0.2 m, frame cost not measured; way openings widen; floor unchanged. Scratch: storage/topics/uneven-poc/caves5 (volume.py, carve.py, worn.gdshader, worn_view.gd).

## Note 2027-01-01

Natural cavern verdict, the user, 2027-01-01, asked whether to finish it this way: "Yes. May be a bit of sharp edges here and there, but sure looks much better!" Open: whether the edges are to be added or taken off. Method saved in the knowledge repository, proposals/natural-caverns-carved-2027-01-01.

## Note 2027-01-01

Decision, the user, 2027-01-01, on natural-cavern-edges.jpg (left rounded, right with broken slabs, recommended): "Go for the recomended. And please, roll this out for all natural caves, where this applies or fits". So: carved water-worn rock with broken slabs (carve.py mode crisp) for every natural cave it fits; rounded rock stays where the words say smooth or round. Needs the cave part of a planned bake.

## Note 2027-01-01

Natural caves, 2027-01-01, branch feat/920-natural-rock-0101 @ 89b2508d0b (on integration/hewn-chimney-0101 @ 01bf8854d2, so it rides with Durin s Chimney and the hewn rooms of the Blue Mountains). worn.py (form, which rooms), worn_mesh.py (cut into the finished mesh), bake rule, fact shell.worn, tests.test_cave_worn. Fits about 1,880 of 2,600 natural rooms by their words; kept: smooth, round, basalt columns, earth, mud, web, ice, wood, and 13 rooms named in the pilot file. Checked by another worker against the words (40 corrections, taken). Running: all cave tests and every natural cave built both ways in memory. Open: independent review, one look with the real materials in Godot, size on disk, the user told which caves change before the bake. Evidence: storage/topics/natural-rock-0101.

## Note 2027-01-01

2027-01-01 late: NOT READY, do not put into a bake. feat/920-natural-rock-0101 @ 3193e0c6d9 is sound (0 holes, tests green, review findings fixed), but rendered at the approved picture's own spot (space:sloping-corridor) it looks almost like today, not like the picture the user approved: bending the existing wall gives no boulders, overhangs or dripstones, and nothing darkens its hollows. Side by side: storage/topics/natural-rock-0101/shots2/compare.jpg. The approved one is cut from a solid volume on a 0.2 grid with shade in the hollows (uneven-poc/caves5/carve.py). Next: that method in the bake, one cave first. Kept and reusable: the room choice (worn.share, uncarved list), flat painted faces, seats on the wall, the sweep.

## Independent review 2027-01-02 · bfe452644c8a · Fable review of the review round 0102 (fresh read-only agent)

- reviewer: Fable review of the review round 0102 (fresh read-only agent)
- model: Fable 5.2
- day: 2027-01-02
- sha: bfe452644c8a
- verdict: hold
- check: test_cave_worn.py, test_cave_blocks.py
- remaining: six largest caves have no passing run at the tip; drawn dripstones unseen by play zones, depth maps and formations; cost unmeasured and not agreed (cave step 270 s to about 21,700 s of one process, cave_shell.bin 76 to about 200 MB, up to 4.3 GB a worker, no level of detail); seam artefacts; bake rules part 8 hand-over; one pilot place and the user's look before the rollout
- source: <storage>/topics/reviews-0102/fable-920.md
- holders: Fable review of the review round 0102 (fresh read-only agent)
- recorded_by: 152358c2-323a-54a0-9d6f-df15eb9a95ad

## Note 2027-01-02

2027-01-02, High Worker, @ 201a2268dc: on the review's HOLD at bfe452644c. Finding 2 was real and larger: standing dripstones were mostly dropped from the drawing as loose crumbs, and the drawn ones stood in the standing floor; one shape now draws them and keeps figures and formations out (test_nobody_stands_in_a_dripstone_that_is_drawn). Debug switch removed, pool floor of the step 3000 MB. The crash of the six large places (empty patch) is fixed, Black Forest ran through. Queued on the free machine as job cave-final: all 389 places and the 49 cave modules at one SHA, with CPU seconds. Still open: that run, true size and bake minutes, frame cost on the low bar, more places pictured in the game, seam marks seen in thin.jpg, the three lists of bake rules part 8, and the user's word on size, pilot and Moria.

## Moria's answer, 2027-01-02

Asked at the user's word ('Align with codex sessions, i think Moria session was particularly looking for natural caves'). Moria (Codex architect), board 8fe3325053dd: keep Moria's 187 natural rooms as landed until the carve's failures, memory and dripstone/play boundaries are resolved; wants the shared natural treatment once safe for ordinary wild rooms; no separate Moria carve; authored rooms and crossings stay out. Protection and regression ids, not requests to carve: 34345 under the gallery, 34347/37873, 37876/38219, 37886/37885, 38024/37443/34322, Chimney 34316-34313 and the shaft. The carve must keep floor shapes, standing areas, authored paths, clear doorways, all bridge bearings, stair headroom, the shaft void and sightlines. Moria's next playable slice does not depend on this. Matches the Fable review's recommended option (storage/topics/reviews-0102/fable-920.md, decision 2); the user's word on it is still open.

## Moria's answer, addition, 2027-01-02

Moria, board 8411f6c70273: include the actual shaft models in the carve exclusion check: 37520/37521 crossing, 37813 stair, 37770/37771 split arch. The 34316-34313 road is separate.

## Decisions by Fable, 2027-01-02

Decided by Fable, 2027-01-02 (this session runs on Fable; the user answered 'Go on' twice to the open question, and the project rule leaves design questions that neither reverse the user's words nor change what is seen to Fable, recorded as Fable's). Source: <storage>/topics/reviews-0102/ fable-920.md. (1) Rollout: one pilot place first, space:sloping-corridor of the approved picture, with measured bake minutes, megabytes and frame cost and the user's look in the game; the other natural rooms follow only after it. Not all at once. (2) Moria's 187 natural rooms stay as landed until Moria's rebuild; the carve treats Moria's listed rooms and shaft models as protected (Moria's answer above). (3) Rock standing into a room: up to 0.9 in under head height with a free lane of 2.6, written into the ticket as the rule replacing 'no way narrows'. Still the user's: the stone's colour and light (the game's grey, dark rock against the warm, bright approved picture), asked separately.

## The user on the stone's colour, 2027-01-02

Asked whether the carved cave stone should move toward the warm, bright look of the approved picture or keep the game's grey, the user answered (verbatim): 'The coliur shall depend o. The cave mineral'. So neither one warm tone nor one grey: the carved rock takes its colour from the mineral of its cave (limestone, granite, basalt, sandstone, slate, ore-bearing rock ...), as the room's words and the place's reading name it; one cave system keeps one mineral unless the words change it. To do: find where the mineral is decided today (facts: tools/facts.py who, the cave surface and material readings of FEAT.453) and let the carved mesh's tone read that one fact, no second table; where no word names a mineral, the place's default. The pilot place shows its own mineral's colour. An ADR goes with the implementation.

## Note 2027-01-02

2027-01-02, High Worker, on the user's 'The coliur shall depend o. The cave mineral': already so at 201a2268dc, no new code or table needed. Fact shell.surface (bake/cave_shell/tone.py surface_of) reads the mineral from the room's words; tone.rocks_of_frame() gives it to the unnamed rooms joined to a named one; the carved mesh takes its layer from the same function (checked on a made-up limestone cave: every carved wall point is the limestone layer). Of the natural rooms in today's file 938 name or inherit a mineral, 1376 have none and take the land's rock. The pilot place names no mineral; its words say 'hard grey stone' (8133), and 8147-8150 are sooted by hand, so its dark grey follows its words. Next, after the running check: a list of places carved, with space:sloping-corridor alone in it (the pilot); Moria stays as landed by it.
