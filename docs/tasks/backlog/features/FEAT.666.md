---
id: "FEAT.666"
kind: "feature"
status: "needs-verification"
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
stage: "live"
branch: "feat/landing-kind-1218"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FEAT.666"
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
