---
id: "FIX.1227"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_status_store.py: concurrent appenders to one day file plus sync keep every line once with no conflict marker"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_status_store tests.test_status_wake"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["59a4b931-998e-4aad-9d0d-2ffae72e1762"]
landed: "9a97fb7cb22c 2026-12-19"
proven: "e021c2df7818 2026-12-19 test_status_store.py,test_status_wake.py"
proof_landing: "9a97fb7cb22c 2026-12-19"
review: {"reviewer": "coordinator-f0d5badac332", "model": "Gemini Helium (indemma-reviewer)", "day": "2026-12-19", "scope": "82ca3ccdfc9dd4307ceffc9de6c9973f49eb943e8c995931fe17d95f6b9ec0c0", "topic": {}, "checks": {"ticket-1": ["pass", "tools/status_store.py defines UNION = 'events/**/*.jsonl merge=union', writes it to .git/info/attributes (union_merge) and committed .gitattributes (union_tracked, called in pull() after clean pull and in tools/status.py setup() under store.locked). Verified by test_two_appenders_to_one_new_day_file_then_sync_keep_every_line_once and test_the_store_carries_the_union_so_a_hand_run_pull_merges_event_logs in tests/test_status_store.py."], "ticket-2": ["pass", "tools/status_store.py unsettled() checks in-progress git ops and git diff --name-only --diff-filter=U; commit() calls require_settled(); pull() aborts and reports if unsettled() is non-empty and skips union_tracked(); sync() returns (False, undone) on abort."], "ticket-3": ["pass", "tools/status_store.py append() writes each JSON line + newline with one O_APPEND os.write(); read_events() reads only text[: text.rfind('\\n') + 1]; tools/status_wake.py readable_unread() catches BadEvent and logs each error once on stderr. Verified by test_a_line_still_being_written_is_not_read and test_an_unreadable_event_line_does_not_stop_the_waiter."], "fast_check": ["pass", "Fresh reviewer ran python3 -m unittest tests.test_status_store tests.test_status_wake (with inherited INDEMMA_* session env vars unset): Ran 35 tests in 0.899s, OK."], "deep_check": ["pass", "land-fix1227 ran tools/quick_gate.sh --landing: PASSED in 1062 s (5 scripts changed, syntax 0 broken, 197 Python modules passed, 0 failed; landed as 124227724d)."], "test": ["pass", "tests/test_status_store.py covers 3 concurrent appenders to one new day file plus sync (every line once, no conflict markers, settled) and a fresh clone hand-run git pull --rebase union merge."], "regression": ["pass", "Reviewed diff (9a97fb7cb22c, 5 files, +111/-14) and callers: tools/status_wake.py:100 calls status_store.pull(store) under locked(store); tools/status.py:125 calls store.commit only during empty-repo bootstrap before union_merge/union_tracked under lock. No regressions found."]}}
closed: "2026-12-19"
---

# FIX.1227 — Board store commits git conflict markers into event logs
## Goal and scope

Request: found by the Orga session, 2026-12-17, while every board read on the test machine failed
(`tools/status.py wait` JSONDecodeError at events/archalpha/2026-12-17.jsonl line 2044: `<<<<<<< HEAD`).
Outcome: the board store's event logs never hold conflict markers. Excluded: the board's message rules (FEAT.653).
Depends on: none
Constraints: ADR 0366 (the board is the one channel), ADR 0411.

Fact and owner: none; board tooling (tools/status_store.py sync).

## Acceptance

- Two sessions on one machine appending to the same day file, then syncing, never produce a conflict: the store merges
  event logs as a union (`.gitattributes` in the store: `events/**/*.jsonl merge=union`, or the sync's own line merge).
- The sync never commits while `git diff --name-only --diff-filter=U` is non-empty; it stops the rebase and reports.
- Readers parse only complete lines.

## Validation

A Python test that runs two appenders and a sync on a temporary store and finds every line once and no marker.
Checks: tests/test_status_store.py (two appenders to one new day file plus sync: every line once, no marker; a
hand-run pull merges as a union; a partial line is not read) and tests/test_status_wake.py (a bad line does not stop wait).

## Decisions and evidence

Evidence: commits a406bb8cf6 (markers committed), e42cbdc29 and 72de2c162 (two repairs the same day) in the board
store; the stuck interactive rebase seen on 2026-12-17 about 11:55.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: an owner reads tools/status_store.py sync and the store's git setup
Blockers / unverified: none

## Independent review 2026-12-19 · 9a97fb7cb22c 2026-12-19 · Gemini Helium (indemma-reviewer) · coordinator-f0d5badac332

- ticket-1 pass · tools/status_store.py defines UNION = 'events/**/*.jsonl merge=union', writes it to .git/info/attributes (union_merge) and committed .gitattributes (union_tracked, called in pull() after clean pull and in tools/status.py setup() under store.locked). Verified by test_two_appenders_to_one_new_day_file_then_sync_keep_every_line_once and test_the_store_carries_the_union_so_a_hand_run_pull_merges_event_logs in tests/test_status_store.py.
- ticket-2 pass · tools/status_store.py unsettled() checks in-progress git ops and git diff --name-only --diff-filter=U; commit() calls require_settled(); pull() aborts and reports if unsettled() is non-empty and skips union_tracked(); sync() returns (False, undone) on abort.
- ticket-3 pass · tools/status_store.py append() writes each JSON line + newline with one O_APPEND os.write(); read_events() reads only text[: text.rfind('\n') + 1]; tools/status_wake.py readable_unread() catches BadEvent and logs each error once on stderr. Verified by test_a_line_still_being_written_is_not_read and test_an_unreadable_event_line_does_not_stop_the_waiter.
- fast_check pass · Fresh reviewer ran python3 -m unittest tests.test_status_store tests.test_status_wake (with inherited INDEMMA_* session env vars unset): Ran 35 tests in 0.899s, OK.
- deep_check pass · land-fix1227 ran tools/quick_gate.sh --landing: PASSED in 1062 s (5 scripts changed, syntax 0 broken, 197 Python modules passed, 0 failed; landed as 124227724d).
- test pass · tests/test_status_store.py covers 3 concurrent appenders to one new day file plus sync (every line once, no conflict markers, settled) and a fresh clone hand-run git pull --rebase union merge.
- regression pass · Reviewed diff (9a97fb7cb22c, 5 files, +111/-14) and callers: tools/status_wake.py:100 calls status_store.pull(store) under locked(store); tools/status.py:125 calls store.commit only during empty-repo bootstrap before union_merge/union_tracked under lock. No regressions found.
