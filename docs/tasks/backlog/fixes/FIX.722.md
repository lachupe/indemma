---
id: "FIX.722"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/land-mmapper-gui-guard"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.722 — land.sh --mmapper pushed a branch without the GUI onto the user's MMapper Indemma
## Goal and scope

On 2026-11-30 `tools/land.sh --mmapper=exp/core-backend` (FEAT.414) pushed `exp/core-backend` onto lachupe MMapper `mume3d`.
It was a plain fast-forward, since `mume3d` had been merged into the core branch, and it deleted the mapper's GUI
(`src/mainwindow`, `src/display`, about 110k lines) from the user's mapper branch. Owned path: tools/land.sh's MMapper half
(and tests/test_landing.py, docs/manual/landing.md). Restoring lachupe `mume3d` itself (a force push back to 1ffda956) is
the user's call and is not part of this ticket.

## Acceptance

- `--mmapper=BRANCH` refuses (exit 5, nothing pushed) a branch that lacks the GUI paths when the target has them.
- A record naming such a branch (`MMapper: <url> exp/core-backend <sha>`) is checked against that branch and pushes nothing;
  no `MMAPPER_REPO`/`MMAPPER_BRANCH` by hand.
- The post-landing fast-forward of the user's MMapper checkout never moves it onto a commit without the GUI.
- A test for each.

## Validation

`python3 -m unittest tests.test_landing` (LandMMapperGuiLineTest: three tests, each fails on the old land.sh); quick_gate.

## Decisions and evidence

The GUI line is told by paths (`MMAPPER_GUI_PATHS`, default `src/mainwindow src/display`), checked only where the target has
them, so a scratch or core-only target is unaffected. Decided by the laptop session, 2026-11-30, on the coordinator's brief.

## Handoff / resume

Updated: 2026-11-30 CET
Implemented: mm_has_gui / mm_drops_gui in tools/land.sh; the three guards; the manual's MMapper section.
Validation: tests.test_landing 27 OK; the three new tests fail on origin/main's land.sh.
Next action: land (tooling, no bake).
Blockers / unverified: lachupe MMapper `mume3d` still lacks the GUI until the user restores it.
