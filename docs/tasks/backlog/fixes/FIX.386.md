---
id: "FIX.386"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "9ca4ac6b3dd4 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "9ca4ac6b3dd4", "verdict": "land", "check": ["test_side_land.py"], "remaining": "A saved run of test_side_land.py.", "source": "storage/topics/bugfixing-1224b/review-independent-386.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "9ca4ac6b3dd4 2026-12-26"}
prove_by: "fall_rule_smoke,protocol_frames_contract_smoke,test_cache.py,test_quick_gate_cache.py,test_quick_gate_gate.py,test_quick_gate_verifier.py,test_separator_audit.py,test_side_land.py,test_surface_native.py,water_flume_smoke,water_sheet_smoke"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-386"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.386 — Tests: fix or delete the cases that are always skipped or cannot fail (quick_gate strace cases, surface_native, water_flume/water_sheet SKIP passes, side_land, separator_audit)
## Goal and scope

Cases that never fail: test_quick_gate.py has 6 cases skipped in all 462 runs (no strace); test_surface_native.py 1 case skipped in all 238 runs; test_side_land.py and test_separator_audit.py skip when their data is missing; water_flume_smoke and water_sheet_smoke pass with check(true, "SKIP...") when water_sheet.bin is absent. Make each run (provide the data or fixture, or make the prerequisite a failure, see FIX.384) or delete it. Also read fall_rule_smoke and protocol_frames_contract_smoke (1-2 checks, never red) and keep them only if they guard a real rule.

Done when: No case skips in every run; no smoke passes by SKIP.

## Decisions and evidence

Evidence: test audit 2026-11-07 (arch:~/mume/storage/test-audit-2026-11-07/REPORT.md and tests.csv; gate records 10-23..11-07, logs 10-31..11-07), following the 2026-11-03 audit (arch:~/mume/storage/test-audit-2026-11-03/PROPOSAL.md). AGENTS principle 2: tests guard rules, not map state.

## Handoff / resume

Updated: 2026-11-07 CET
Commit: none
Implemented: nothing
Validation: none
Next action: pick it up as part of a test-cleanup track
Blockers / unverified: none

## Validation

Named checks: tests/test_quick_gate_gate.py, tests/test_surface_native.py, tests/test_side_land.py, tests/test_separator_audit.py, water_flume_smoke and water_sheet_smoke: no case skips in every run.
Updated: 2026-12-17 CET
Commit: branch fix/386-never-failing-tests-1217
Implemented: water_sheet_smoke and water_flume_smoke fail when the pack has no water_sheet.bin (it ships in every world pack,
bake/shared/manifest.py; FIX.384's ready check stops a worktree without the store before any test), the SKIP passes are gone;
test_surface_native's test_real_band deleted (MUME_SURFACE_SNAPSHOT is set by nothing; the made-up land cases hold the native/numpy
parity); test_separator_audit's Ratchet deleted with tests/separator_ratchet.json (it only printed, the user 2026-11-15: no count
limits gate a landing; the census stays `python3 -m bake.tools.separator_audit`). Kept: test_side_land's flight check and the
separator categories run (sides.json and side_land.json are bake-only files the landing checkout holds after its bake, and
`# reads: world` modules run there); fall_rule_smoke (death_kind on the map's own sentences) and protocol_frames_contract_smoke
(builders against the golden frames) guard real rules with made-up input.
Validation: see the branch's gate.
Next action: the six strace cases (tests/test_quick_gate_cache.py Fine, tests/test_quick_gate_verifier.py
test_it_records_the_lists_of_what_it_ran) skip because strace is installed on neither machine; docs/setup.md asks for it. Needs the
user: install strace on the test machine (then they run), or retire the fine key (run_all.sh --record-deps, tools/test_cache.py fine
lists) and delete the cases with it.
Blockers / unverified: the user's choice above

## Sweep 2026-12-24

The six strace tests run on arch today without a skip (28 and 11 OK); strace on the rented machine is not checked. <storage>/topics/bugfixing-1223/sweep-oldest-50.md

## Independent review 2026-12-26 · 9ca4ac6b3dd4 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 9ca4ac6b3dd4
- verdict: land
- check: test_side_land.py
- remaining: A saved run of test_side_land.py.
- source: storage/topics/bugfixing-1224b/review-independent-386.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
