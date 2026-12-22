---
id: "FEAT.666"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_landing_kind.py passes: four kinds, bake bucket with window, land.sh parity"}
topic_plan: "self"
fast_check: "tests/test_landing_kind.py"
deep_check: "tests/test_handover_check.py"
implementers: ["463dedd3-6e37-4dea-8700-09130f7a0ea1", "bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485"]
landed: "b8a8142e92ad 2026-12-19"
proven: "6c40b27e0736 2026-12-19 test_fact_owners.py,test_handover_check.py,test_landing_kind.py,test_status_board.py,test_status_page.py"
proof_landing: "b8a8142e92ad 2026-12-19"
review: {"reviewer": "coordinator-f0d5badac332", "model": "Gemini Helium (indemma-reviewer)", "day": "2026-12-19", "scope": "87e626f1108f746342aa9396f65121e0ebaa91743f8f9d4477c506390be69351", "topic": {}, "checks": {"ticket-1": ["pass", "tools/status_board.py:856-857,945-946,961,1126-1127 splits waiting and waiting for a bake (next bake window HH:00 today|tomorrow); queue_line() emits [landing_mark(...)] right after one['what'] before context/about."], "ticket-2": ["pass", "tools/status_page.py:960-962,1004-1010 renders both groups with next bake window in the bake group head and landing-kind span per row; tools/status_overview.py:177-178 sums WAITING_PARTS in pulse(). Covered by tests/test_landing_kind.py:102-117."], "ticket-3": ["pass", "tools/landing_kind.py:28-31,91-110 implements PIPELINE (5 files), pick_tests.rule_code_files, perf/* touching bake/ -> full bake (maybe)+alone; needs_bake/bake_reds, bake_inputs, or bake/ -> needs bake; land.sh text rule (md/docs/, symlink 120000) -> docs only; else runtime code only; tools/land*.sh and godot_slot.sh add lands alone (R3). Registered in docs/contracts/facts.json."], "ticket-4": ["pass", "tools/landing_kind.py:157-176 supports [BRANCH|SHA ...] [--base] [--json]; verified python3 tools/landing_kind.py HEAD prints 'HEAD: docs only (text only)'."], "fast_check": ["pass", "Fresh reviewer ran tests.test_landing_kind: 13 tests passed."], "deep_check": ["pass", "Fresh reviewer ran tests.test_handover_check: 13 tests passed."], "test": ["pass", "tests/test_landing_kind.py passed all 4 kinds, bake bucket with window, unknown-diff fallback (c513924bdc), and land.sh regex/symlink parity (tools/land.sh:245-246)."], "regression": ["pass", "Diff failures return unknown instead of docs only (c513924bdc); callers status_board.py:186-189 and handover_check.py:218-221 catch exceptions safely. Non-blocking notes: TRIGGERS cache uses write_text (falls back cleanly on corrupt JSON) and KNOWN cache keys on (tip, base)."]}}
closed: "2026-12-19"
---

# FEAT.666 — Landing kind on the status board: needs bake, full bake (maybe), docs only, runtime code only; bake branches as their own bucket with their window
## Goal and scope

Request: the user, 2026-12-18, through the coordinator: "Add this marker for the tickets in the landing queue - needs bake,
full bake may be and just docs or just runtime code. Most importantly, i want to see handed over tickets that need bake as
a separate bucket, probably."
Outcome: every handed-over or queued branch on the status board (text board, page) carries one landing kind: needs bake,
full bake (maybe), docs only or runtime code only. Handovers that need a bake wait in their own bucket, "waiting for a
bake", with the next ADR 0421 window (13:00 or 22:00, local time). handover_check's PLEASE LAND line names the kind as
`LANDING:`. The kind is derived, never a hand label. Not in scope: the coordinator's landing tools (land.sh is unchanged).
Depends on: none
Constraints: ADR 0421 (bake windows), COORDINATOR R3 (pipeline and landing-tool branches land alone), ADR 0057 (text
only: land.sh's rule, `*.md`, `docs/`, symlinks), ADR 0212 (one fact, one owner).

Fact and owner: new: `landing.kind`, owner `tools/landing_kind.py:decide`; land.sh's text rule is its registered mirror.

## Acceptance

- `tools/status.py board` lists "waiting" (no bake) and "waiting for a bake (the next bake window: HH:00 today|tomorrow)"
  apart; each handed-over line ends in its marker, e.g. `[needs bake · bake window 22:00 today]`.
- The served page shows the same two groups, the window in the bake group's head and the marker on each row; the pulse
  counts both groups.
- The kind: the R3 pipeline files (bake/release.sh, call_cache, needs.py, recipe.py, manifest.py), found's rules
  (pick_tests.rule_code_files) or a perf/* branch touching bake/ give full bake (maybe), landing alone; the gate record's
  NEEDS BAKE, a bake input or the Godot reach (bake/bake_inputs.py) or code under bake/ give needs bake; text only by
  land.sh's rule gives docs only; anything else runtime code only. tools/land*.sh and godot_slot.sh add "lands alone (R3)".
- `tools/landing_kind.py [BRANCH...]` prints the kind, window and why for the coordinator.

## Validation

- tests/test_landing_kind.py: the four kinds, symlinks, the window, land.sh parity, the board split, text line, page and pulse.
- tests/test_handover_check.py: the LANDING note, with the window for a bake branch.
- tests/test_status_board.py, tests/test_status_page.py, tests/test_fact_owners.py.

## Decisions and evidence

- Landing tools (tools/land*.sh, godot_slot.sh) land alone under R3 but need no bake: they stay runtime code only with
  "lands alone (R3)", not full bake (the coordinator's brief listed them with the R3 files; this split is the fixer's).
- The bake inputs and Godot reach take about 6 s to compute; they are cached per checkout HEAD in
  `<git common dir>/landing-kind/`.

## Handoff / resume

Updated: 2026-12-18 (local)
Commit: feat/landing-kind-1218
Implemented: tools/landing_kind.py; the board, page, pulse and handover_check read it.
Validation: see the gate line in the hand-over.
Next action: land (no bake).
Blockers / unverified: the served page was not looked at in a browser.

## Independent review 2026-12-19 · b8a8142e92ad 2026-12-19 · Gemini Helium (indemma-reviewer) · coordinator-f0d5badac332

- ticket-1 pass · tools/status_board.py:856-857,945-946,961,1126-1127 splits waiting and waiting for a bake (next bake window HH:00 today|tomorrow); queue_line() emits [landing_mark(...)] right after one['what'] before context/about.
- ticket-2 pass · tools/status_page.py:960-962,1004-1010 renders both groups with next bake window in the bake group head and landing-kind span per row; tools/status_overview.py:177-178 sums WAITING_PARTS in pulse(). Covered by tests/test_landing_kind.py:102-117.
- ticket-3 pass · tools/landing_kind.py:28-31,91-110 implements PIPELINE (5 files), pick_tests.rule_code_files, perf/* touching bake/ -> full bake (maybe)+alone; needs_bake/bake_reds, bake_inputs, or bake/ -> needs bake; land.sh text rule (md/docs/, symlink 120000) -> docs only; else runtime code only; tools/land*.sh and godot_slot.sh add lands alone (R3). Registered in docs/contracts/facts.json.
- ticket-4 pass · tools/landing_kind.py:157-176 supports [BRANCH|SHA ...] [--base] [--json]; verified python3 tools/landing_kind.py HEAD prints 'HEAD: docs only (text only)'.
- fast_check pass · Fresh reviewer ran tests.test_landing_kind: 13 tests passed.
- deep_check pass · Fresh reviewer ran tests.test_handover_check: 13 tests passed.
- test pass · tests/test_landing_kind.py passed all 4 kinds, bake bucket with window, unknown-diff fallback (c513924bdc), and land.sh regex/symlink parity (tools/land.sh:245-246).
- regression pass · Diff failures return unknown instead of docs only (c513924bdc); callers status_board.py:186-189 and handover_check.py:218-221 catch exceptions safely. Non-blocking notes: TRIGGERS cache uses write_text (falls back cleanly on corrupt JSON) and KNOWN cache keys on (tip, base).
