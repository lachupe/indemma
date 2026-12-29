---
id: "FIX.1681"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "118675's east and north walls show no daylight between their panels from the ticket's cameras"}
topic_plan: "self"
fast_check: "a unit test: no far level of a kit wall piece opens more of its face than its finest level"
deep_check: "pictures of 118675 from the ticket's four cameras"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "a9eb107abf0b", "verdict": "land", "check": ["side_fill_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-131.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "4df3957dd453 2026-12-29"}
landed: "4df3957dd453 2026-12-29"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1681 — Open slits between the wall panels of 118675 (Ancient Broken Road), and half of its east wall not drawn
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 118675's east and north walls stand closed: no daylight between or through the panels, near or far.
- Trees, rocks and houses keep their far copies as they are.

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

## Found with the causeway (MAPEDIT.1236), 25 December 2026

Pictures: storage/rented/results/tmp-causeway-1236-shots-1224-1225-003327-134003/pics/new/in75-e.png, in75-n.png, in75-ne.png: open upright slits, about 0.3 m, through both courses of 118675's east and north wall, daylight behind. Older than the causeway. Ruled out: the baked rows (four mannish/wall pieces 4 m apart, 0.08 m overlap), the poses and scale drawn (1.02, 1, 0.5), the mesh (covers the full 4 m on both faces, double sided). A probe on the trial branch tmp/causeway-1236-shots-1224 @ d3a301410f says only 2 of the 4 east pieces are drawn (z 6 and 2; nothing for z -8 to 0), though the pictures show wall there: settle that first. Next: dump the drawn, flattened and mirrored mesh (side_kit_draw.gd make_mesh) and the wall shader's cuts. Capture rooms: 118675 east, 118675 north.

## Note 2026-12-25

2026-12-25 (Bugfixing): likely cause, by an offline replay, not yet seen in a run: the simplified far copies of the wall panel (FarLevels.with_levels, src/runtime/render/far_levels.gd) open holes: at 0.52 m cells 7-17 % of the face, at 1.04 m 25 %. The room's words and rows ask for no broken wall. Next: one run with and without the far copies, then a cure for flat kit pieces only.

## Pictures

Capture rooms: 118675

## Note 2026-12-25

2026-12-25 (Bugfixing): cause found offline: in assets/wallkits/mannish/wall.glb side faces of the strip in the panel's middle are wound backwards; with back faces culled the panel is open 0.4 m wide when seen from one side at about 35 degrees (storage/topics/bugfixing-1224b/1681-oblique.py). Not the far copies. Every room with this panel is affected. Next: a census of the wall kits for such faces, then turn them in the models.

## Note 2026-12-25

2026-12-25 (Bugfixing): cure built, models NOT yet in the store. fix/1681-1225 @ 7297ec9f34: tools/meshy_kit/turn_blocks.py turns the faces that look inward in five mannish models (wall, wall-half, wall-buttress, wall-course, wall-half-course), test tests/test_wall_kit_culling.py stays red until they are installed. Before and after, with the turn made at run time: storage/topics/bugfixing-1224b/1681-before-after.png: the slits at 118675 and 9204 east and the dark strips are gone, nothing vanished. Small dark nicks stay in plinth and middle course. No picture proves wall-buttress. House kit agrees (2c9086806d76). Next: review, the user's look, store push after tonight's bake.

## Independent review 2026-12-25 · 7297ec9f34 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 7297ec9f34
- verdict: hold
- check: test_wall_kit_culling.py
- remaining: the low-texture copies of wall, wall-half and wall-buttress have the same fault; test gaps; pictures of the buttress and of low textures; the user's look; store push with its records
- source: storage/topics/bugfixing-1224b/review-independent-1681.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · cdbcebadcf · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: cdbcebadcf
- verdict: land
- check: test_wall_kit_culling.py
- remaining: land only together with the turned models: store push, provenance, stand-ins, test green on them; pictures of buttress and low textures; the user's look
- source: storage/topics/bugfixing-1224b/review-independent-1681.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## User decision, 2026-12-25

Asked whether the repaired wall pieces may go in, with 1681-before-after.png: "Yes, let them in. look better".

## 26 December

FIX.1922 is the same cause at more places; its branch fix/1922-wall-gaps-1226 carries this cure and the low copies. Models are installed with the next joint branch.

## Independent review 2026-12-26 · ec66f3f9a9e8 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ec66f3f9a9e8
- verdict: land
- check: test_wall_kit_culling.py
- remaining: only together with the eight turned models, their stand-ins and a green run
- source: storage/topics/bugfixing-1224b/review-independent-26.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Question for the user

- May the three unfinished wall models of the other session be replaced in the store with our finished ones?

## Decisions and evidence

28 Dec, the user, asked whether our finished set may replace the three unfinished wall models of 24 Dec in the shared store: "Yes, please, replace". One set of eight files for FIX.1469, 1681 and 1922, branch fix/1469-wall-bands-1228.

## Independent review 2026-12-28 · a9eb107abf0b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: a9eb107abf0b
- verdict: land
- check: side_fill_smoke
- source: storage/topics/bugfixing-1224b/review-independent-131.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
