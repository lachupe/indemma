---
id: "FIX.199"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.199"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.199 — log_off_smoke red on main: the character select's `list` after a rent counted as typed
## Goal and scope

`log_off_smoke` (fast tier) is red on main 414237e1e (`/home/aza/mume/storage/long-6525a62f2/base-fast/log_off_smoke.log`): "and sends nothing yet", "asked a
second time, nothing sent yet", "Cancel at the second ask sends nothing", and "confirmed twice: `quit` goes:
[\"info MMXP ...\", \"list\", \"info MMXP ...\", \"quit\"]". Owned path: `tests/log_off_smoke.gd`.

## Acceptance

- The log off still types nothing but `quit`, and only after two confirmations; the test green.

## Validation

`./run.sh --headless --script tests/log_off_smoke.gd`: 20 checks, exit 0 (was 4 failures of 19).

## Decisions and evidence

First bad commit (`git bisect run --first-parent` 2eec44c91..414237e1e on the failing line):
**7197e459c** "FIX.145: the character select comes up after a rent or a quit". At the account menu after a rent
(`game` "rented") the AccountScreen now asks MUME for the account's `list` (its MENU_WORDS), deliberately, so the
character select can come up. The test's rent step puts the session at "rented", so one `list` lands in the fake
link's sent lines and every later "nothing typed" check counted it.

Verdict: **stale test**. The test now checks that the character select asked for its list exactly once after the
rent (FIX.145's behaviour, cited) and takes that one line off before the Quit checks, which still hold that the
log off itself types nothing until `quit`. No check weakened; one added.

## Handoff / resume

Updated: 2026-10-15 (CEST)
Commit: on branch mume-da/fast-reds2 (the commit named "FIX.199")
Implemented: test only; no game code changed.
Validation: `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/log_off_smoke.gd`: 20 checks, exit 0; the branch's quick gate.
Next action: none
Blockers / unverified: none; nothing drawn or shown changes.
Proposed TODO / changelog text: "log_off_smoke green again (FIX.199): the character select's `list` after a rent
(FIX.145) is checked as such, not counted as typed by the log off."
