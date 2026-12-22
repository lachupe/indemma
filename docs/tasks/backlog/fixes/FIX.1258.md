---
id: "FIX.1258"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_records.py: a report on a code tip finds its ticket on the records branch; a leftover in-sync folder is said to every reader"}
topic_plan: "self"
fast_check: "tests/test_records.py"
deep_check: "none: the records tests already run real scratch repositories and the lock"
landed: "53df4db8efe3 2026-12-19"
proven: "082ce14ec161 2026-12-19 test_records.py"
proof_landing: "53df4db8efe3 2026-12-19"
implementers: ["FIX.1258 + FIX.1253 session (f6825cd3-3c7c-4aa3-ba50-8462e24335d5)"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "a29da9856d", "verdict": "land", "check": ["test_records.py"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "53df4db8efe3 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1258 — status.py report and leftover record-sync folders after the records branch cutover (FEAT.648)
## Goal and scope

Request: Orga (board message 10475e9a7977, relayed by the coordinator as 24075a6afded, 2026-12-18): "after the FEAT.648
cutover, status.py report must read ticket records from the ledger branch; today 'report --sha=625575e162
--tickets=FEAT.648' fails 'Missing at this revision'. Also: nothing reports a leftover .records.kept/in-sync-* folder."
Outcome: `tools/status.py report --sha=SHA --tickets=ID` finds a ticket whose record lives on the records branch
FEAT.648 introduces, so an author can file the user report on a branch tip that carries no record. A leftover
`.records.kept/in-sync-*` folder is reported (by the board, the session start or the record sync) instead of lying silent.
Depends on: FEAT.648 (landing as job land-feat648, branch tip 625575e162).
Constraints: ADR of FEAT.648 (records on their own branch); one reader for ticket records, no second lookup path.

Fact and owner: ticket record location; owner from `tools/facts.py who status.py` when picked up.

## Acceptance

- After FEAT.648 lands, `status.py report --sha=<a code branch tip> --tickets=FEAT.648 ...` stores the report.
- A ticket ID that exists nowhere is still refused.
- A `.records.kept/in-sync-*` folder left by an interrupted sync appears in a check the user or coordinator sees.

## Validation

Python test: tests/test_records.py (test_a_report_on_a_code_tip_finds_its_ticket_on_the_records_branch, test_a_folder_left_by_a_killed_sync_is_said_to_every_reader).

## Decisions and evidence

The FEAT.648 author report could not be stored for this reason and was relayed by board message 24075a6afded:
"moves ticket records, ADRs and docs to their own branch; ticket and doc pushes no longer wait behind gates or bakes;
land.sh carries old branches' record edits."

2026-12-19 (worker of the Laptop stabilization session): the report half was already done by FEAT.648 itself (9f7a06748a: status_reports.publish reads status_board.records_at on the records branch); the branch adds the proof in a scratch checkout. The leftover half: records.leftovers() names .records.kept/in-sync-* folders while the records lock is free; records.fresh() says each on stderr (every status.py command, context_pack, handover_check); records.py status lists them. Review: PASS WITH NITS (side-session notes, review-fix1258-1253.md), nits done.

## Handoff / resume

Updated: 2026-12-19 UTC
Commit: claude/fix-1258-1253-tools-d83c68 @ a29da9856d373d4a3db95d2089ff308e3ae7a00b
Implemented: leftover in-sync folders reported by every records reader and by records.py status; report lookup proven by a test
Validation: quick_gate PASSED in 337 s on the test machine at a29da9856d (3/3 Godot, 9 Python modules); handover_check ok
Next action: the coordinator lands it (PLEASE LAND, board message 5bf9f9533a45); no bake.
Blockers / unverified: none

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-19. Handed over at a29da9856d; the message names no separate SHA for the review. It contains the landed commit 53df4db8ef. Verdict: PASS WITH NITS, nits done in the tip. Original: status board, message 5bf9f9533a45, from FIX.1258 + FIX.1253.

## Independent review 2026-12-22 · a29da9856d · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: a29da9856d
- verdict: land
- check: test_records.py
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
