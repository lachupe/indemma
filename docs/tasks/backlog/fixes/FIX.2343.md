---
id: "FIX.2343"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "A found secret opening is open at once"}
topic_plan: "self"
fast_check: "a smoke red before"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "0e0866752eea", "verdict": "land", "check": ["cave_secret_patches_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-167.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1229s@fb5ff023634ff5a2f6e86b77fecb7e0d34cd4fec"
worktree: "mume3d-bf-2342"
stage_note: "No bake. Reviewed LAND (162, 163, 166-169). Landing gate: only reds the base has too (six smokes, five Python modules)."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2342", "branch": "fix/bugfixing-nobake-1229s@fb5ff023634ff5a2f6e86b77fecb7e0d34cd4fec", "started": "2026-12-29T19:23:54Z"}
---

# FIX.2343 — A found secret opening in a cave can stay covered by rock until you walk on
## Goal and scope

Request: found 2026-12-29 by the House kit partner by reading (HKP-P4L-1, storage/topics/house-kit-proofread-1229/findings.md); not reported by a player.
Outcome: the cut of a found secret way is in every cave rock material, also in one that is made after the cut was set. CaveShellDraw.set_secret_cuts() sets only the materials that exist, and CaveSecretDraw.follow() does not see new ones.
Depends on: none
Constraints: client only, no bake; an unfound secret stays covered and gives nothing away

## Acceptance

- A cave rock material made after set_secret_cuts() carries the current cuts, and drops them when they are cleared.
- An unfound secret shows no cut.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Independent review 2026-12-29 · 0e0866752eea · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 0e0866752eea
- verdict: land
- check: cave_secret_patches_smoke
- source: storage/topics/bugfixing-1224b/review-independent-167.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
