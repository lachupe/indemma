---
id: "FIX.2008"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Performance neighbours"
verification: {"scenario": "The red-eye-daub in 38244 does not repeat within 4.5 metres. Keep legitimate spaced repetitions and earlier orc cave coverage."}
topic_plan: "self"
fast_check: "murals_smoke"
deep_check: "Check against the shipped map with murals_smoke and compare the affected rooms against deb2541994."
review: {"reviewer": "reviewart", "model": "gpt-6.3-astra", "day": "2026-12-28", "sha": "c2ec65a2b830", "verdict": "land", "check": ["murals_smoke", "architecture_smoke"], "source": "storage/topics/alpha-checks-1228/review2156.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "handed-over"
branch: "fix/check-2156-1228@c2ec65a2b8307ec8a259eae80a47af648e906ccb"
worktree: "mume3d-check-2156-1228"
stage_note: "Rented gate passed 372s, architecture_smoke and exact_hand_smoke passed. murals_smoke ran full map with no faults, suite reports skipped due to three existing unrelated skips."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-check-2156-1228", "branch": "fix/check-2156-1228@c2ec65a2b8307ec8a259eae80a47af648e906ccb", "started": "2026-12-28T10:29:16Z"}
---

# FIX.2008 — murals_smoke red on main: an orc cave hangs the same frieze again within 4.5 m
## Goal and scope

Prevent unintentional close repeats of the same orc mural.

The user asked on 28 December “Go on, fix all 3, parallel workers. Align with the bake and bug fixing sessions so we don't duplicate the work. Implement and land them. Still no tests or bakes on arch.”

Relevant code and evidence come from PropWallArt and authored mural placement.

## Acceptance

- The red-eye-daub in 38244 does not repeat within 4.5 metres. Keep legitimate spaced repetitions and earlier orc cave coverage.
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

## Evidence

Red on main afe17b05de and 27155dae67 (2026-12-27): 37083 (Shaman's Chamber) hangs orc-frieze-crimson-runes 0.39, 3.20 and 3.93 m apart; other orc cave rooms in the first run: 38150, 37470, 37976, 37977, 7881. Came with the orc caves of FEAT.776 (nb2).

## Note 2026-12-27

Taken by the Orcish caves house kit session. Fixes are already handed over for the second bake of 27 Dec: feat/orc-palisade-776-1227 @ dfd8146951 removes the doubled hand rows in 37083, 38150, 37470, 37976, 37977; fix/orc-rock-pictures-776-1227 @ 84fa0ac7f4 names the rock pictures of 38150 and 7881 (those two failures are gone in its run). The repeats need the bake: murals_smoke is to be run on the baked world before this closes.

## Post-bake murals check

Rented host, baked main deb2541994, 28 December. Logs in storage/rented/results/main-1228-091543-134399/tests. User asked “What about those 3 failing checks, have they been addressed?” Coordinator fbddba362437 requested separate tracking after nb4. Confirm against room evidence before changing behaviour. murals_smoke still reports red-eye-daub twice within 4.5 m, only 0.23 m apart in 38244, Great Hall of the Durghash. Same duplicate on 4f55149a15. Previously named orc rooms did not recur. Check the duplicate while preserving legitimate repeats. Other failures tracked in FIX.2156.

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
