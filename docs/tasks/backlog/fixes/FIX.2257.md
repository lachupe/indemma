---
id: "FIX.2257"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "The acceptance bullets hold in the named test and count"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "acc6b0df82dc", "verdict": "land", "check": ["kit_load_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-163.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2257 — Test runs without a window can crash (exit 134) when many threads read models at once
## Goal and scope

Request: found 2026-12-29 while curing the leak of FIX.2203; no words of the user.
Outcome: a headless run that reads many models from the pool threads ends without a crash.
Seen: 320 models read from 32 pool threads at once, headless, abort with exit 134 and dummy-renderer RID or null errors: 6 of 12 runs with plain loads, 7 of 12 with the helper thread of FIX.2203, so that cure is not the cause.
Not known: whether the windowed game can do the same, and whether any real test run reaches this load. A flaky red test with exit 134 would be a sign of it.

## Acceptance

- The abort is traced to the engine or to our code, with the call that fails.
- The windowed renderer is tried with the same load.
- If only the dummy renderer is affected: test runs read models in a way that cannot abort, or the case is recorded as an engine fault that no test reaches.

## Validation

- The benchmark of the rented run fix-2203-quay-edge-1228-1229-055247-1044277, twelve repeats without an abort.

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

2026-12-29, Bugfixing: seen in a real gate, storage/rented/results/fix-bugfixing-nobake-1229f-1229-071904-1778978/gate/tests/side_draw_smoke.log: "Attempting to initialize the wrong RID", then mem and m is null in the dummy renderer, with the main thread in house_scans.gd:84 (material_for). The test passed; six extra error lines, absent in the runs of the same smoke at 72fa9de07a and 3804f2a680. Probable reading, not proven: the dummy renderer's RID owners are not safe for two threads creating at once.

## Decisions and evidence

29 Dec: the headless abort (exit 134) is an engine fault: the dummy renderer's RID owners are not thread safe (material_storage.h:53, mesh_storage.h:50, texture_storage.h:45; rid_owner.h:91), so any pool thread that makes resources beside the main thread can hit it; it cannot be cured in the client. Windowed there is no abort, but the same load hangs in KitLoad._load_here (6 of 6 with 320 models in one group task); cured on fix/2257-2189-pool-reads-1229 @ acc6b0df82 (6 of 6 pass). In review 163.

## Independent review 2026-12-29 · acc6b0df82dc · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: acc6b0df82dc
- verdict: land
- check: kit_load_smoke
- source: storage/topics/bugfixing-1224b/review-independent-163.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
