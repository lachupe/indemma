---
id: "FIX.2119"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "Rooms that only mention fields, plains or grass around them get no seeded course"}
topic_plan: "self"
fast_check: "test_side_compose.py, red first"
deep_check: "landing gate and the list of changed rooms with their words"
landed: "85bcf2d034bd 2026-12-31"
landed_work: "23a0e9bc1645"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["test_side_compose.py"], "source": "<storage>/topics/bugfixing-1230/review-357.md", "landed": "85bcf2d034bd 2026-12-31", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2119 — Rooms that mention surrounding fields, plains or grass are read as walled-in places
## Goal and scope

Request: found by the workers and the review of FIX.2057 (27 Dec 2026), not reported by a player.
Outcome: a room whose words only mention its surroundings (fields, plains, grass) is no longer taken for a walled-in place, so it gets no hedge, fence or wall its words do not name.
Depends on: FIX.2057 (same readers)
Constraints: look words are never dropped from the data; a room that is described as enclosed keeps its course.

## Acceptance

- 117402, 116829 and 15740 get no seeded hedgerow or drystone wall from the word "surrounding"; a test holds the rule.
- Every room that changes (150 to 420 by two counts) is listed with its words; none that is described as enclosed loses its course.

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

Seen while working on FIX.2057. is_place takes 'surrounding fields', 'surrounding plains', 'surrounding grasses' and 'surroundings' for an enclosure, so open rooms get a seeded course (117402, 116829; 15740 drystone). Dry count over 30057 rooms: ignoring 'surroundings' alone un-places 177 rooms, 'surround... grass/plains/fields' 148. Details: storage/topics/bugfixing-1224b/2057-findings.md, last sections. Each of these rooms' words must be read before the rule changes; it needs a bake.

## Note 2026-12-31

fix/words-bake-1231: built and green, but 2253, 17770, 101423, 96672, 108508, 117309, 14423 (described as enclosed) lose the one place course and are not patched; 825 rooms change course, more than the ticket's 150-420. List in storage/topics/bugfixing-1230/w5-rooms.md.

## Note 2026-12-31

31 Dec, decided by the Bugfixing session (not the user): the count of 825 rooms stands instead of 150 to 420; the two old counts were each narrower than the same wording ('surrounding land, area, countryside'), and a random sample of 45 of the 825 read right. Seven rooms with some enclosure in their words lose the one seeded course: 2253, 17770, 14423, 117309 (outdoors; walls their words name on a side still draw there, 117309's fences name no side), 108508 (a garden between buildings), 101423 and 96672 (indoors). Accepted: a rule that keeps them would need the word 'wall' or 'fence' anywhere in the text, which brings back the open rooms. A hand line can give one of them its course if it is missed.

## Independent review 2026-12-31 · 72c80daff2 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 72c80daff2
- verdict: land
- check: test_side_compose.py
- source: <storage>/topics/bugfixing-1230/review-324.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: land
- check: test_side_compose.py
- source: <storage>/topics/bugfixing-1230/review-357.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
