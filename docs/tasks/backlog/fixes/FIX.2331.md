---
id: "FIX.2331"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"measurement": "rock_door_clear_smoke count of mouths with land over the sill, by replay in memory before and after; no mouth worse"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
landed: "a3e896e37393 2026-12-31"
landed_work: "23a0e9bc1645"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "9de0b5050623", "verdict": "land", "check": ["test_small_seats.py"], "source": "<storage>/topics/bugfixing-1230/review-329.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "a3e896e37393 2026-12-31"}
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
---

# FIX.2331 — The land in front of 16 rock mouths lies higher than their sill and covers the foot of the opening
## Goal and scope

Request: rest of FIX.2312, counted 2026-12-29: 780 west, 8598 east, 14674 east, 106158 north, 106628 east, 107238 east, 108027 west, 111475 east, 111713 south and north, 111856 east, 112226 west, 113099 north, 114131 west, 119310 north, 119318 east.
Outcome: the baked land in front of a rock mouth is level with its sill.
Depends on: FIX.2312
Constraints: the bake cures the land; knob_seat_smoke (no air under the rock) is not loosened; goes with a bake.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Mouths with land over the lowest quarter of the opening: 16 of 83 today, 0 after the bake, or each rest named with its reason.
- knob_seat_smoke stays green.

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

## Decisions and evidence

29 Dec: the 16 mouths with land before the opening, counted by rock_door_clear_smoke (whole map, 16 of 83; was 26): 780:w, 8598:e, 14674:e, 106158:n, 106628:e, 107238:e, 108027:w, 111475:e, 111713:s, 111713:n, 111856:e, 112226:w, 113099:n, 114131:w, 119310:n, 119318:e. mouth_seats.json gives a reason for 14 (no plate 8, raised alone on flat land 4, a walk across 1, would tear the land 1); 112226 west and 119310 north are untried. Review 166. Lower the bound in the smoke with each cure.

## Note 2026-12-30

Still so on main dd87acf460: rock_door_clear_smoke counts 16 of 84 mouths, the same 16.

## Worker W7, 31 Dec

Branch fix/door-ground-bake-1231 @ c0da6aa0be, landing gate passed (34 python modules; needs a bake: steps 5 and 7s). Cure in step 5: the land before a knob of rock is cut down to the ground the rock stands on. In-memory replay on main's bake: rock_door_clear_smoke count 16 -> 11 (780W, 106158N, 107238E, 113099N, 114131W cured; at most 0.77 cut, nothing raised). Of the 11 left: 9 stand in frame rooms where the check reads the world land the game never draws (model_footing.gd applies()), 14674E is a room under other land, 106628E keeps the land of the room's own floor point. After the bake the smoke's LAND_MOST can drop to 11. No independent review yet; no picture after a bake.

## Independent review 2026-12-31 · 9de0b5050623 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 9de0b5050623
- verdict: land
- check: test_small_seats.py
- source: <storage>/topics/bugfixing-1230/review-329.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-31

2026-12-31: package bake1231b stopped at 7s on 9601 west. The cuts before knobs are written into mouth_seats 'laid', which the side pass reads as a mouth's footprint: 30 sides lost their wall pieces. Cured in the side pass by fix/knob-cut-wall-1231 @ fd09005617. Rest for the next bake: bake/planes/face_kinds.py mouth_sides() gives those 30 sides the mouth's rock tint too; better a key of their own for the cuts in small_seats.seat_knobs().

## Note 2026-12-31

31 Dec: the last rest, the 30 cut sides coloured as cave mouths, is cured on fix/land-bake-b-1231 @ 90393915cb (small_seats.knob_sides, read by the side pass and by face_kinds.mouth_sides); test_mouth_footprints. Next bake.

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
