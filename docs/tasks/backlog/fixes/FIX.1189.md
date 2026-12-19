---
id: "FIX.1189"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "A branch that a ticket record names with no Fixes or Root trailer for it fails the hand-over check, and land.sh and land_package.sh refuse it before any merge"}
topic_plan: "self"
fast_check: "tests/test_handover_check.py and tests/test_landing.py untrailed cases"
deep_check: "land.sh --sha, a package merge of origin/BRANCH and a text-only landing on scratch repositories"
implementers: ["c75224d1-dc25-47c7-b0c4-9944f29bac88"]
stage: "fixing"
branch: "claude/fix-1189-1170-landing-tools-edd37c"
assignment: {"session": "c75224d1-dc25-47c7-b0c4-9944f29bac88", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T07:48:57Z"}
---

# FIX.1189 — Hand-over and landing refuse a ticket branch without a Fixes or Root trailer
## Goal and scope

Request: The user, 2026-12-16: "How did this happen? WE have this rule written in the very documentation and skills, isn't it?"
Outcome: tools/handover_check.py fails a branch that a ticket record names (branch: or stage gate --branch) when no commit on it carries a Fixes: or Root: trailer, and tools/land.sh / tools/land_package.sh refuse to merge such a branch instead of landing it with no stage change. Cause: the rule (FIX.791, skill indemma-gate-and-hand-over step 4) was prose only; PERF.112 291c749d3a, PERF.117 678e0d09ab, PERF.98 311da43821, PERF.105 e032032e2c and FIX.1166 ca1c176e1f landed with the id only in the subject and stayed at stage gate.
Depends on: none
Constraints: ADR 0398, FIX.791

Fact and owner: new: landing.ticket_landed (which tickets a landing lands or claims), owner tools/land_stages.py:fixes; the new rule tools/land_stages.py:untrailed is read by tools/handover_check.py, tools/land.sh and tools/land_package.sh.

## Acceptance

- A branch named by an active ticket record (`branch:` set by `stage ID gate --branch=NAME[@SHA]`, stage gate, package or baking) whose commits carry no `Fixes:` or `Root:` trailer naming that ticket fails `tools/handover_check.sh`, naming the ticket.
- `tools/land.sh` (plain, `--sha`, text only) refuses such a branch with exit 5 before the merge, and nothing reaches origin/main.
- `tools/land_package.sh` drops such a branch before merging it (plain and `--resume`), named in the log; the other branches go on.
- A branch whose record names it and whose commit carries `Fixes:` or `Root:` for the ticket lands as before; a ticket already landed (stage shots or later) or done is not asked again.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

Named checks: tests/test_handover_check.py asserts that a branch a ticket record names with no Fixes or Root trailer on any commit fails the hand-over check, and the landing refuses it.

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
