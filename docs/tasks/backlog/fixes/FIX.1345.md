---
id: "FIX.1345"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A package whose gate got no slot says so, keeps its branches and holds the queue"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms in play or a real package"
landed: "356831ce0f36 2026-12-23"
landed_work: "356831ce0f36"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_land_package.py", "test_landing.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "356831ce0f36 2026-12-23", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1345 — land.sh reports a gate that found no slot (exit 75) as failed tests, so a package can drop good branches for lack of memory
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A package whose gate ends with 75 stops as "no slot", names the reason the slot gave, keeps every branch and its bake, and can be resumed. It is never reported as failed tests.
- The next queued package does not start into the same shortage: the queue holds until a slot can be had, and says so once.
- A real test failure is reported and handled as today.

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

By reading only (the FIX.1310 worker). AGENTS.md Verify: exit 75 is neither pass nor failure. tools/land.sh treats a gate's 75 as failed tests, and a package answers a gate red by dropping branches. FIX.1310 gives a package's job a 600 s limit when other programs hold the memory, after which it exits 75 with its reason, so this path becomes likelier. Wanted: a landing or package that got no slot stops with that reason, keeps every branch, and can be resumed. Check on the merged state of FIX.1212 and FIX.1310.

## Correction 2026-12-21

The final review of the batch (REVIEW-7.md in <storage>/topics/stabilize-1221) read the path on the merged scripts: no good branch is dropped, against this ticket's title. A gate's exit 75 fails the package as 'tests failed'; it keeps its branches and its bake and can be resumed. The real faults: (1) the reason is wrong, no slot is reported as failed tests; (2) the next queued package starts at once into the same shortage, so a whole queue can drain in one memory squeeze. Wanted: say no slot, and hold the queue until memory is back. Should land soon after FIX.1310.

## Handoff 2026-12-22

Implemented on fix/1345-no-slot-package-1222 @ 1f95239c9c, two commits; not landed. The title's 'drops good branches' was wrong (Correction 2026-12-21); the faults were the reason and the draining queue. The user has not decided anything here; the choices (stay held after 6 h, the bake-lock loss taken in) are the adviser's. Exit 75 along a landing now has one meaning, no slot or no memory. A worktree that is not ready is 5. Givers of 75: tools/godot_slot.sh (reason in godot-slots/refused.log, --refusal=SINCE), tests/run_all.sh, tools/quick_gate.sh (slot or gate token), tools/sync_checkout.sh, tools/found_refresh.sh, tools/headless_gpu_run.sh, bake/release.sh (beside a package, and now a step whose job was refused), tools/package_locks.sh (bake lock). Changed givers: ready_or_stop in tools/lib/machine.sh (75 to 5), so run_all.sh, quick_gate.sh, land.sh, release.sh and bake/step_folders.py. Readers changed: tools/land.sh (import, gate before and after the bake, bake, moved main), tools/land_package.sh (sync, found run, found bake-input, land.sh), tools/wait_for.sh (75 unless another job failed), tools/package_status.py (state no-slot), tools/quick_gate.sh, tools/gate_results.py, tools/gate_json.py (NOT READY). Readers looked at and left: tools/verifier.sh (reads results lines; no results is 75), tools/remote_gate.sh (passes 5 on as refused), tools/preview_bake.sh, tools/mapedit_batch.py, tools/verify_tickets.py, tools/perf_quick.sh, tools/perf_tour.sh, tools/asset_census.py, tools/made_for.py, tools/import_cache.py, run.sh and tools/release/build.sh (75 there is the renderer restart). Texts: docs/manual/landing.md, tests-and-gates.md, store-and-machine.md, docs/current/testing-and-tools.md, docs/setup.md, docs/COORDINATOR.md, skills indemma-gate-and-hand-over and indemma-run-batch. AGENTS.md, docs/agent-workflow.md, found-and-bake.md, map-edits.md, profiling.md hold as written. The hold: fact machine.landing_hold, owner tools/landing_queue.py, only reader tools/package_status.py. Job landing-hold. Left as today: a Godot test whose own import inside run.sh gets no slot, a place_by_hand probe in the preflight, and room prints. A held package started with --bake-manual is refused by its resume when main moved, as a hand resume is. It must land alone, with an empty queue behind it and no bake (bake.needs says fresh). Unproved: a real package, on the real machine, that gets no slot.

## Handoff after REVIEW-19, 2026-12-22

On fix/1345-no-slot-package-1222 @ 2ddbf22da4. REVIEW-19 mended, origin/main merged. Not landed. (1) A held or waiting line is taken out by a start by hand only when that start names every branch and option of it (`landing_queue.py began -- LINE...`). A line without --alone is left to absorb; any other stays queued and steps.log says what was not named. The put-back and `resume` follow the same rule, so a waiting `--resume NAME FIXBRANCH` is never dropped. Options of an absorbed line that a start cannot take over are said too. (2) A hold job of another pid namespace is left alone while the hold's record shows it still asks (its time is renewed at every look; silent for 10 minutes counts as gone). A held queue whose job is gone gets one notice, from whoever looks next: any call of the queue tool or the machine's beat (tools/status.py). With no beat and no call nobody is told. (3) The held line lies in landing-queue.hold and no longer in landing-queue.txt, so an older landing_queue.py in another worktree cannot start it without its options. Such a copy still knows no hold and starts the lines BEHIND it into the same shortage: queue only from the shared checkout until old worktrees are gone (docs/manual/landing.md, The hold). (4) `hold` cleans the spaces of --sides-probe= and of --rehearsal= alike. Merging with origin/prep/bake1300-1222 (seen at ee8a384855): two conflicts, neither solved by taking a side. - tools/land_package.sh, the attempt record and the `carry=` block: keep THIS branch's side (the printf with `drops %s`, then `carried_options`), and add to the function carried_options, after its --sides-probe line: [[ -z "$rehearsal_warn" ]] || carry+=("--rehearsal=warn:$rehearsal_warn"). Their variable, its two argument cases and phase_preflight merge by themselves. Without that line the reason is lost at the exec of the merged tool and at the put-back. - tests/test_land_package.py, STUBS: keep this branch's godot_slot.sh, run.sh and land.sh lines and THEIR preflight.sh line (it writes $STUB_PREFLIGHT_ARGS). setUp's STUB_PREFLIGHT_ARGS and their new test merge by themselves. - Then run tests.test_land_package and tests.test_landing_queue, and check by hand: `grep -n rehearsal_warn tools/land_package.sh` shows it in carried_options.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_land_package.py, test_landing.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
