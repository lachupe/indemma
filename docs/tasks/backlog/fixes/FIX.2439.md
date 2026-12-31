---
id: "FIX.2439"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"test": "tests/test_landing.py: a skipped or failed release closure check stops the landing"}
topic_plan: "self"
fast_check: "tests/test_landing.py"
deep_check: "landing gate"
landed: "a4a8de42fd70 2026-12-31"
landed_work: "2e3b7bc50798"
proven: "705c49c800ee 2026-12-31 test_landing.py"
proof_landing: "a4a8de42fd70 2026-12-31"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "2e3b7bc507", "verdict": "land", "check": ["test_landing.py"], "source": "<storage>/topics/bugfixing-1230/review-340.md", "landed": "a4a8de42fd70 2026-12-31", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2439 — A bake or a change of the release lists can land although the check that every used model is in the release was skipped (test_release_closure without a store checkout)
## Goal and scope

Outcome: the landing itself refuses a skipped release closure check for a bake or a release list change. Tools only.

## Acceptance

- A landing that carries a bake or changes data/release/ stops when tests/test_release_closure.py was skipped or failed, and says what to run.
- A landing that does neither is not held by the check.

## Validation

Test-only proof: tests/test_landing.py (class AReleaseCheck).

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

## Note 2026-12-30

Found 2026-12-30 in review 312 of FIX.964. tests/test_release_closure.py skips when there is no store checkout or no asset list (asset_census.py check returns 75), and it skipped on the rented machine. A bake gated only there could place a model that has left the release, and nothing would be red; the player would miss the model. Rule: a landing that carries a bake or changes data/release/ refuses a skipped closure check; it must have run and exited 0 in a checkout with the store. Tools only, no bake.

## Independent review 2026-12-31 · a4a8de42fd · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: a4a8de42fd
- verdict: land
- check: test_landing.py
- source: <storage>/topics/bugfixing-1230/review-321.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 2e3b7bc507 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 2e3b7bc507
- verdict: land
- check: test_landing.py
- source: <storage>/topics/bugfixing-1230/review-340.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
