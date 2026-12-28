---
id: "FIX.1661"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "On long typed walks under load the room stepped into already stands at every step"}
topic_plan: "self"
fast_check: "reach_preload_smoke: 40 typed steps at 200 ms, the room stepped into stands"
deep_check: "several walks each with the change on and off, under load, counting rooms not built before the step"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bake", "Tickets Verification", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "4a317362f8c0 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1661 — On a long typed walk the room stepped into may not stand yet: the next steps' rooms have no place of their own in the window's build queue
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- On a long typed walk the room stepped into already stands at each step: the next four rooms of the typed line that wait in the window's queue are built first, behind the body's room (worded by the fixer from the diagnosis below).
- Observed by several walks each with the change on and off, under load.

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

## Diagnosis 2026-12-24 (from FIX.1497)

reach_preload_smoke, 40 typed steps at 200 ms: in 4 of 10 old walks 3 rooms were not built before the step (steps 31, 33, 34: 17344, 17372, 17351), machine load 26 to 38; in 5 walks at load 13 to 23 none, but leads of 0 and 44 ms at 250 ms a step. Measured: MapWindow's pending held up to 101 rooms on that leg, so build_next_ahead(), which runs only when pending is empty, advanced 0 places. By reading: order_along() sorts by distance to every second room of the line, so the next steps' rooms get no precedence; critical_waiting() does not count rooms in pending. Step 33 is not explained. Contract: world-streaming.md, the first CRITICAL_STEPS = 4 steps whatever the budget; ADR 0532. Proposed, untested: in MapWindow.refresh, after order_along() and beside_first(), put the line's next 4 rooms found in pending to the front, behind the body's room, and count them in critical_waiting(). Cost: a few lookups a step. Proof needs a run with the cure on and off, several walks each, under load. Touches the same order as PERF.206, whose wants_ahead refuses rooms in wanted. Evidence: storage/topics/bugfixing-1223/b6-1497-findings.md; the strict check stands on fix/1497-reach-preload-red-1224 @ f031a292e2.

## Change 2026-12-24

fix/1661-refix-1224 @ 02d90cb9f8, pushed, not handed over. ReachPreload.into_first(): the typed line's next 4 rooms waiting in MapWindow.pending go to the front, behind the body's room; called in MapWindow.refresh after order_along()/beside_first(). critical_waiting() left as it is: nothing calls it. Unrun: everything (no Godot, scripts compile, tests, gate, walks with the change on and off); no new test. Overlap: origin/perf/206-forest-standing (PERF.206, held by Claude fixer PERF.206, not on main) already has a ReachPreload.into_first() with a wider rule (steps_into(): 4 to 12 line rooms, else the room behind each exit) and drops critical_waiting(). If PERF.206 lands, take its version and drop this one. The coordinator to choose whether this lands before it.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
