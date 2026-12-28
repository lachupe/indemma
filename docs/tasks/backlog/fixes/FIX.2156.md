---
id: "FIX.2156"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Performance neighbours"
verification: {"scenario": "Verify the painting in 1773 and the correct rock surfaces in 12916 and 5608. Preserve intentional art and keep the foreground unpainted."}
topic_plan: "self"
fast_check: "murals_smoke"
deep_check: "Check against the shipped map with murals_smoke and compare the affected rooms against deb2541994."
review: {"reviewer": "reviewart", "model": "gpt-6.3-astra", "day": "2026-12-28", "sha": "c2ec65a2b830", "verdict": "land", "check": ["murals_smoke", "architecture_smoke"], "source": "storage/topics/alpha-checks-1228/review2156.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "handed-over"
branch: "fix/check-2156-1228@c2ec65a2b8307ec8a259eae80a47af648e906ccb"
worktree: "mume3d-check-2156-1228"
stage_note: "Rented gate passed 372s, architecture_smoke and exact_hand_smoke passed. murals_smoke ran full map with no faults, suite reports skipped due to three existing unrelated skips."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-check-2156-1228", "branch": "fix/check-2156-1228@c2ec65a2b8307ec8a259eae80a47af648e906ccb", "started": "2026-12-28T10:29:13Z"}
---

# FIX.2156 — Wall art missing in 1773 and rock paint reaching foreground objects in 12916 and 5608
## Goal and scope

Restore wall art in 1773 and prevent paint on rock from affecting objects in front.

The user asked on 28 December “Go on, fix all 3, parallel workers. Align with the bake and bug fixing sessions so we don't duplicate the work. Implement and land them. Still no tests or bakes on arch.”

Relevant code and evidence come from PropWallArt and the wall art surface checks.

## Acceptance

- Verify the painting in 1773 and the correct rock surfaces in 12916 and 5608. Preserve intentional art and keep the foreground unpainted.
- Retain the regression check and cover both valid and invalid input where applicable.

## Validation

Run murals_smoke on the rented machine. Compare with the failure on deb2541994. Recheck against the new world after any required bake.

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

## Reproduction and acceptance

Rented host, baked main deb2541994, 28 December. Logs in storage/rented/results/main-1228-091543-134399/tests. User asked “What about those 3 failing checks, have they been addressed?” Coordinator fbddba362437 requested separate tracking after nb4. Confirm against room evidence before changing behaviour. murals_smoke fails four checks. Restore or account for the painting in 1773, other-tall-crude-carved-figures in 12916 and east-temple-blue-veins in 5608. Paint on rock must leave objects in front uncoloured. Same failures on 4f55149a15. Check room readings and actual surfaces, rerun murals_smoke. The separate duplicate in 38244 is under FIX.2008.

## Independent review 2026-12-28 · 311f866ea155 · reviewart

- reviewer: reviewart
- model: gpt-6.3-astra
- day: 2026-12-28
- sha: 311f866ea155
- verdict: land
- check: murals_smoke
- source: storage/topics/alpha-checks-1228/review2156.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Independent review 2026-12-28 · c2ec65a2b830 · reviewart

- reviewer: reviewart
- model: gpt-6.3-astra
- day: 2026-12-28
- sha: c2ec65a2b830
- verdict: land
- check: murals_smoke, architecture_smoke
- source: storage/topics/alpha-checks-1228/review2156.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d
