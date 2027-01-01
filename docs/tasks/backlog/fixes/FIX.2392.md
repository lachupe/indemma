---
id: "FIX.2392"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "After the next bake the six map tests pass with no ratchet rise"}
topic_plan: "self"
fast_check: "python unit tests of the changed bake steps"
deep_check: "the six map tests on the next bake"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "claude-sonnet-5-6", "day": "2026-12-30", "sha": "eefd1af3934a", "verdict": "hold", "check": ["test_building_fronts.py"], "remaining": "off-middle plan door seating, lid check exemption, then the bake proof", "source": "<storage>/coordinator/FIX.2392-review.md", "holders": ["indemma-reviewer (fresh read-only agent)"], "topic": {}, "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
implementers: ["927ad807-151c-5fc8-8bcf-b5815dc2ebac"]
track: "Bugfixing"
---

# FIX.2392 — Map test reds after 0.6.0, next bake: outsides with air under one end, Mayor's Office roof gap, a Fornost market lamp, one wall kit, land over a Rivendell floor (entrances, rules_build, lid_height_map, lamp_spacing, place_people_drawn, instance_floors)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- On the next bake entrances and rules_build report no floating portal model, with no ratchet rise, and a new house-kit outside cannot float again.
- On the next bake lid_height_map (2217), lamp_spacing (Fornost Market Square), place_people_drawn (4367 east) and instance_floors (8044) pass.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-30

WIP fix/2392-map-reds-1230 @ 8d16bad110 (gate passed, pushed, not landed): the bake now seats house kit outsides where the game draws them. Next: on the bake check entrances/rules_build for 1191 N, 110813 S, 8228 E, 14400 N; a front left unlaid (river or drop under its own footprint) needs a moved outside or a plan plinth decision. Not started: lid_height_map 2217 (and 101440), lamp_spacing Fornost Market Square, place_people_drawn 4367 E, instance_floors 8044. Adviser rows storage/coordinator/FABLE-REDS-1230.md.

## Note 2026-12-30

fix/2392-map-reds-1230 @ eefd1af393, pushed, not landed. All four remaining causes done: 4367 test (4287b6da18), Market Square lamp (bfafb7f53b), Mayor's Office hand scale (7cff42809c, needs bake; found.json stale, not regenerated), tower-body lid check (0132ecbd49), 8044 land (eefd1af393). quick_gate --landing: red only on lid_height_map_smoke 2217, which waits for the bake. Next: independent review, bake, then check entrances/rules_build and lid_height_map.

## Independent review 2026-12-30 · eefd1af3934a · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: claude-sonnet-5-6
- day: 2026-12-30
- sha: eefd1af3934a
- verdict: hold
- check: test_building_fronts.py
- remaining: off-middle plan door seating, lid check exemption, then the bake proof
- source: <storage>/coordinator/FIX.2392-review.md
- holders: indemma-reviewer (fresh read-only agent)
- recorded_by: 927ad807-151c-5fc8-8bcf-b5815dc2ebac

## Note 2026-12-30

2026-12-30: the hand scale 1.0 for 2217/110143 (7cff42809c) is taken out of the branch: the user chose on FIX.2208 to measure a named house model by its own walls and roof; FIX.2208's branch cures that red.

## Note 2026-12-30

Land part taken out of bake1230e (4ba35e2d58 on fix/one-roof-keys-1230 restores main's building_fronts.py). Measured over 96 plan fronts on the bake's own world: 9 badly standing before, 12 after, none cured; 16 left unlaid; worse 110944 W, 8557 E, 9062 N; it also opened a 1.56 gap at 117177 north (pads of 117154 S and 117263 E moved) and lost the seat of 119773 N. The code is 8d16bad110 + 213e8aa2fb. Before it comes back: a plan with no spot at full size falls back to the fitted seat, sides beside moved pads are checked, and houses over water or a deep drop get a plinth or a moved outside (the user's look). The lid check part of 213e8aa2fb stays in.

## Note 2026-12-30

On main dd87acf460 lid_height_map, lamp_spacing, place_people_drawn and instance_floors are green. Left: entrances and rules_build. Four portal models float over the ground: Abandoned Mountain Cabin 8228 east by 1.92, Elostirion 1191 north by 6.60, Rundown Entryway 110813 south by 9.17, Remains of an Inn 14400 north by 1.53; and the Guardroom by the Covered Bridge stands on water.

## Note 2026-12-31

2026-12-31, no code change. Left: floats 8228 E 1.92, 1191 N 6.60, 110813 S 9.17, 14400 N 1.53 and the Guardroom by the Covered Bridge on water. No full-size seat at any of the four (the earlier try cured none). Proposals, a user decision: a stone plinth under each (low at 8228 E and 14400 N, tall at 1191 N and 110813 S), or a smaller or moved outside. Guardroom: the bake would state on_water for a house its words call pontooned; proof only on a bake.

## Note 2026-12-31

31 Dec: pictures of the five from their rooms (<storage>/topics/bugfixing-1230/floating-sheet.jpg, main dd87acf460): from there none looks wrong; the gap is on the far side (8228 E 1.92, 14400 N 1.53, 1191 N 6.60, 110813 S 9.17). Views from the far side ordered (floating2.log); then the user chooses, recommendation: a stone footing down to the land. Guardroom 118836 E stands beside the pontoon bridge, its words say pontooned: on water is right there, the record should say so (no choice for the user).

## Note 2026-12-31

The user, 31 Dec 2026, asked whether a stone footing shall be built that closes the gap under the four buildings (cottage 110813, Elostirion 1191, 14400, 8228): "Yes, please. Align with house kit. Use what they call the new plan". So: a stone footing under all four, agreed with House kit and made the way of their new plan.

## Note 2027-01-01

1 Jan 2027: two map checks (entrances_smoke, rules_build_smoke) are red on main since 30 Dec for the same cause: fronts with a door_foot stand by BuildingFront.stand() (building_front.gd:108) on the room's door face and get no foot over falling land: 110813 south 9.17, 1191 north 6.60, 8228 east 1.92, 14400 north 1.53, 5940 south 0.66; 118836 east drops its row's gap and stands on water. Details: storage/topics/bugfixing-1230/reds063/entrances-camera.md

## Note 2027-01-01

1 Jan: split in two. House fronts over falling ground get a stone footing down to the land, drawn by the game (branch fix/client-bundle-b-0101, no bake; waits for its gate and for pictures of the cabin 8228 and the deep entry 110813). The guardroom on water (118836 east) is mended by the next bake (fix/land-bake-d-0101 and the shared bake part); its check in rules_build_smoke stays red until then.

## Note 2027-01-01

1 Jan 2027: the user was shown a house over falling land on its new stone footing and asked 'Does the stone footing in the picture I sent around 12:50 look right to you, so the no-rebake update can land?'. Answer: 'close it'. Read by the Bugfixing session as: the footing is accepted. The ticket stays open until the Guardroom by the Covered Bridge, which stands on water, is mended by the next bake (its mend is in fix/land-bake-d-0101).

## Note 2027-01-01

1 Jan 2027: the guardroom's mend (fix/guardroom-afloat-0101) is merged by House kit into the shared bake now being prepared. After it: rules_build_smoke green for the guardroom, and a picture.

## Note 2027-01-01

1 Jan 2027, the user, asked 'May the no-rebake update land with that one known failure, the guardroom on water, left for the next bake?': 'Yes, fix things'.
