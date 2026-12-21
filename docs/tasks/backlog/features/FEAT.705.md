---
id: "FEAT.705"
kind: "feature"
status: "needs-verification"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "ruff step passes on main and fails a bad file; gdlint unchanged"}
topic_plan: "self"
fast_check: "tests/test_ruff_check.py, tests/test_worker_gate.py, whole-tree ruff_check check on the branch"
deep_check: "none: a lint step outside the game; the gate test covers its wiring"
implementers: ["9c745c46-be88-4066-8f37-f094307cb685", "Indemma: ruff for Python with a ratchet baseline", "Python lint (ruff)"]
landed: "df8e0daa5f46 2026-12-21"
stage: "live"
---

# FEAT.705 — Python lint in the gate: ruff with a baseline, like gdlint
## Goal and scope

Request: the user asked for best practices on style rules and linters for the repository (Python, C++, GDScript),
2026-12-21. The research (a coordinator side session) found GDScript already covered (typed warnings as errors, ADR 0173;
gdlint with a ratcheting baseline in the quick gate) and Python not covered at all: ~1,900 scripts, no linter or formatter
check. The task given to this session: "add Python linting the way GDScript already has it": ruff pinned in
`tools/requirements-dev.txt`, a config selecting E, F, W, I, B, UP, SIM, RUF, PT matched to the code as it is (measure
first, like the header of `gdlintrc`; relax rules the whole tree breaks by its own style), no mass `# noqa` sweep but a
JSON baseline like gdlint's, a quick-gate step that checks only changed Python files and fails only beyond the baseline,
`ruff format` report-only like gdformat.
Outcome: `ruff.toml`, `tools/ruff_check.py`, `tools/ruff_baseline.json`, a `ruff` step in `tools/quick_gate.sh`; the
baseline comparison shared with gdlint in `tools/lint_baseline.py`. Excluded: a type checker (ty / mypy), fixing the
baselined findings, removing the tree's `# noqa` directives, reformatting the tree.
Depends on: none.
Constraints: AGENTS.md "No comments in the code" (fix findings, no `# noqa` sweep); AGENTS.md Verify "a ratchet rises
only by the user's word" (the baseline only falls: `prune`); principle 1 "never leave two systems side by side" (one
baseline module for both linters); the user 2026-12-03 on gdlint: size findings warn, never fail (E501 likewise).

Fact and owner: none (tooling, decides no game fact).

## Acceptance

- The quick gate runs ruff on the branch's changed `.py` files (all tracked ones when `ruff.toml`, the checker, the shared
  baseline module or the baseline change) and prints `ruff: N scripts, nothing new` or `ruff: FAILED` with each new
  finding's line; a failure adds `ruff` to the gate record's bad checks, so the hand-over is refused.
- Findings already in `tools/ruff_baseline.json` (per script and rule, counts) never fail; a count above it, a new rule
  in a script, or a new script with findings fails. E501 only warns.
- `ruff format --check` on the changed files is a report line only, never a failure.
- Without ruff installed the step warns `not installed` and passes; `tools/dev_venv.sh` installs the pinned ruff.
- On main (origin/main b7d2f1540d) the whole-tree check passes with nothing new; a deliberately bad file fails.
- gdlint behaves as before (its tests pass) after moving to the shared baseline module.

## Validation

Test-only: tests/test_ruff_check.py (counts, syntax errors, baseline pass/fail, E501 warn-only, missing ruff),
tests/test_gdlint_check.py (unchanged behaviour on the shared module), tests/test_worker_gate.py
(`test_ruff_failure_blocks_the_worker_and_only_changed_python_is_checked`: the step gets `--files-from` and a failure
lands in `bad_checks`). Plus a whole-tree `python3 tools/ruff_check.py check` on the branch (nothing new) and a bad file
(B006, B007, B905, F401, I001) failing it, on the test machine.

## Decisions and evidence

Measured 2026-12-21 on the test machine with ruff 0.17.8, origin/main b7d2f1540d, everything selected, lines to 200:
44,296 findings; PT009 27,062 (unittest asserts: the tree has no pytest, 809 unittest test files), UP031 7,712, I001 1,245,
RUF046 689, RUF059 664, RUF005 636, E702 562, PT027 558, E701 335, E402 296, E741 283, E731 227. Turned off as the tree's
own style (reasons in `ruff.toml`): PT009, PT027, E402, E701, E702, E731, E741, UP031, RUF005, RUF046, RUF059, and RUF100,
because with those rules off the tree's existing `# noqa: E402` and kin (2,229) count as unused suppressions. Kept and
baselined: 4,443 findings in 1,220 scripts, mostly I001 1,245, B905 511, SIM115 388, E501 364, F401 308, B007 211,
B023 193. `ruff format` would change 1,803 files: report only. Whole tree checks in 0.3 s. Exclusions: `data/`
(retired reading scripts), `native/`. No ADR: this follows the gdlint mechanism, which has none; the reasons are here and
in docs/manual/profiling.md "ruff (in the quick gate)".

Follow-ups (not in this ticket): a Python type checker (ty or mypy) with the same baseline mechanism; removing the
`# noqa` directives the relaxed rules made unneeded, then RUF100 on; fixing baselined bug-class findings (B023, B905,
SIM115, F401) and pruning.

## Handoff / resume

Updated: 2026-12-21 CET
Commit: branch ruff-python-lint
Implemented: ruff config, checker, baseline, shared lint_baseline module, quick-gate step, tests, manual.
Validation: unit tests and gate test green on the test machine; gate run pending.
Next action: quick gate, review, hand-over.
Blockers / unverified: none

## Closed 2026-12-21

The user, 2026-12-21: "Skip the reiew, land the ticket and close". Landed at 7c152163df (last030, combined gate passed); the independent review is skipped by the user's word. Proof: landing gate on the test machine (ruff: 1917 scripts, nothing new), tests named in Validation green.

## Closed by the user's word 2026-12-21

The user, 2026-12-21, after being told the tools refuse done (the review needs a test-only proof, refused because ruff.toml sits at the repo root; route is locked after landing): "Close". Status set to done by hand under that word; the independent review is skipped. Landed df8e0daa5f in 7c152163df.
