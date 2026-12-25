---
id: "FEAT.761"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Graphics"
verification: {"visual": "106309's floor reads as woven branches and web"}
topic_plan: "self"
fast_check: "cave surface tests"
deep_check: "landing gate"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "day": "2026-12-25", "sha": "06fe628355", "verdict": "land", "check": ["test_cave_shell.py"], "source": "<storage>/topics/webbed-floor-761/review.md, Second review", "topic": {}, "recorded_by": "unregistered"}
implementers: ["1c9c0a5b-a3d6-5222-8cf4-0f91579be282", "79917765-c8e9-44ab-adaa-a9dacae0def8", "Graphics"]
stage: "baking"
branch: "feat/webbed-floor-761-1224"
worktree: "mume3d-floor761"
stage_note: "package nl1515"
assignment: {"session": "79917765-c8e9-44ab-adaa-a9dacae0def8", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-floor761", "branch": "feat/webbed-floor-761-1224", "started": "2026-12-25T12:19:30Z"}
---

# FEAT.761 — Webbed tunnels among boughs: a floor of woven branches and web in place of the giant bark (106309)

## Goal and scope

The user, 2026-12-24, on the picture of 106309 from above: "One note, this webbed tunnels have floor, whick looks like 100 times
mgnified branch of a tree. Keep it, but we need a replacement".

The present floor stays until the new one is there. It is the cave surface "bark" (Bark001, a close-up of a trunk) spread over a whole
floor; `tree_of_text()` in `bake/cave_shell/tone.py` gives it to rooms woven of web among boughs. The room's words: "The tunnel is rough
and imperfect, and its route seems to be the result of the lay of branches and ease of passage between them rather than design."

Proposal (Bugfixing session): a texture at a person's size, many thin branches and twigs laid over each other, matted with grey-white
web, dark gaps between. The surface keeps its place in the list of cave surfaces, so only the two packed pictures change
(`tools/pack_cave_stone.py`) and no bake is needed; to be checked by whoever takes it.

## Acceptance

- The floor of the webbed tunnels reads as woven branches and web at the size of the figure standing on it, not as magnified bark.
- Walls of web, trunks from inside and other caves look as before.
- The user sees before and after pictures of 106309 before it lands.

## Validation

Capture rooms: 106309, 106311, 106510, 106596

## Decisions and evidence

Picture: `storage/rented/results/fix-859-staircase-hole-b-1224-1224-120007-921484/pics/r106309-above.png`. Cave surfaces: FEAT.453.

## Note 2026-12-24

Graphics takes it (board 8196f6f91a01, 2026-12-24).

## Note 2026-12-25

feat/webbed-floor-761-1224@a1ea36a2f8: main merged; reviewed LAND AFTER pictures (storage topics/webbed-floor-761/review.md); the user sees 106309 first

## Note 2026-12-25, the look

The user, on the pictures of 106309 with the second weave: "I like new weave look, go on". Main merged at e1f043669b; gate next.

## Independent review 2026-12-25 · 06fe628355 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- day: 2026-12-25
- sha: 06fe628355
- verdict: land
- check: test_cave_shell.py
- source: <storage>/topics/webbed-floor-761/review.md, Second review
- recorded_by: unregistered
