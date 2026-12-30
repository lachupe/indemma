---
id: "FIX.1324"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"visual": "13233 and 13234 each stand as a round hut facing west, with no door model for the way between them; 13235 stays an open yard"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_edges_houses"
deep_check: "screenshot of rooms 13233 to 13235 after a bake"
stage: "in-progress"
branch: "fix/1324-huts-1224"
worktree: "mume3d-refix-c"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-c", "branch": "fix/1324-huts-1224", "started": "2026-12-24T19:48:32Z"}
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "2b7d98ec42", "verdict": "land", "check": ["test_edges_houses.py"], "remaining": "bake, then pictures of 13233-13235: two round huts facing west, no door piece between", "source": "storage/verify-queue/review-repaired-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
track: "House kit track"
---

# FIX.1324 — Dunlending village 13233 and 13234 lost their house models and 13235 has no building: round huts in the player's picture, square rooms today
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 13233 and 13234 each stand as a round hut facing west, after a bake.
- No door model stands on the hut for the way between 13233 and 13234.
- 13235 stays an open yard.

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

## Evidence 2026-12-21

House kit's ground. The user's picture MAPEDIT.1390 shows round huts on the east side; the landing store's records have model_over false for 13233 and 13234. Why is not looked into. If a hand chose the model, ADR 0216 is broken (a rule never drops a hand's model). Found by the stabilization batch of 2026-12-21; evidence and the adviser's reading in <storage>/topics/stabilize-1221/plans/FIX.1289.md.

## Cause 2026-12-24

Cause found by reading and the main checkout's layout.var of 12-24 17:20; nothing run or baked. Since touching rooms in an instance are separate buildings (ADR 0434, MAPEDIT.1471), 13233 has ways out north and west and 13234 south and west. The only Dunland round hut model (Dunland_Round_House) has one doorway, its front, and its look has no other piece and no kit design, so door_models.standing_for() returns no model (fit() wants a doorway on every side with a way) and nothing says so. 13227, 13229, 13231, 13393 have one way out and keep their hut. Not a hand-chosen model that was dropped: the pick is the rule's (hut_model). 13235 has no building record; FIX.934 lists it as open sky (its sky reading was not re-checked). No code changed: what should stand there is the user's choice. After the answer: A is a change in door_models.fit for ways between buildings of one instance; B needs a per-group hand join (one_roof covers a whole space, so it would rejoin the other huts); C is model work. Branch fix/1324-refix-1224 is unchanged at origin/main 95d38da78b and not pushed. Pickup was refused (no verification method set).

## Question for the user

- Dunlending village: the Chieftain's Quarters 13233 and Storage Hut 13234 each have doors on two sides, and the round hut model has only one doorway, so no hut stands. Which do you want? (A, recommended) two separate round huts as in your picture, with no door drawn on the hut for the way between them; (B) one round hut over both rooms; (C) a new round hut model with a second doorway. 13235, the horse corral, stays an open yard unless you say otherwise.

## Answer 2026-12-24

The user answered A (relayed by the launching session) to: "Dunlending village, rooms 13233 and 13234: the two rooms have a door between them, and no model we have fits that. A (recommended): two round huts, as pictured, with no door model between them. B: one hut covering both rooms. C: make a new hut model with two doors." 13235 stays an open yard.

## Capture

Capture rooms: 13233, 13234, 13235

## Change 2026-12-24

Branch fix/1324-huts-1224 @ 20d1d294d7, pushed, not gated, no PLEASE LAND. door_models.standing_for: when no model, family model or kit house has a doorway on every way, ways into other roofed rooms of the same instance are left out and the model is fitted again (asked, family, turned). One rule test added in tests/test_edges_houses.py, the house.front text in facts.json updated. tools/house_waves.py still calls fit() with all ways. Woken steps and cost not worked out (bake.needs needs a prepared worktree). Unrun: tests, imports, gate, bake, screenshots. Also not checked by running: that the round hut gets no kit house.

## Independent review 2026-12-25 · 2b7d98ec42 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 2b7d98ec42
- verdict: land
- check: test_edges_houses.py
- remaining: bake, then pictures of 13233-13235: two round huts facing west, no door piece between
- source: storage/verify-queue/review-repaired-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## House kit check 2026-12-30

Stays open. In tonight's world 13234 has no hut, but 13235 still has one though it should be an open yard.
