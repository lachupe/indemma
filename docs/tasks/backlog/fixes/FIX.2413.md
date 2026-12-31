---
id: "FIX.2413"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"test": "plain_lids_smoke passes on the landing branch"}
topic_plan: "self"
fast_check: "tests/plain_lids_smoke.gd"
deep_check: "tests/buildings_smoke.gd"
landed: "008bbce7bd98 2026-12-30"
landed_work: "008bbce7bd98"
prove_by: "buildings_smoke,plain_lids_smoke"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["plain_lids_smoke"], "source": "<storage>/topics/bugfixing-1230/review-357.md", "landed": "008bbce7bd98 2026-12-30", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2413 — buildings_smoke is red on main: a trunk reaches into the lid of 110034 and an uncovered cell has no lid
## Goal and scope

Request: found on main on 2026-12-30 by another session: buildings_smoke and plain_lids_smoke are red and no landing list runs them.
Outcome: plain_lids_smoke is green on main; the lines of buildings_smoke at 13226 east and at 2474 into 17722 stay with FIX.2031 and FIX.2084.
Cause of the plain_lids_smoke red (by reading): since FIX.2389 a tower's body asks the way records, and the made-up catalogue of the check has none.

## Acceptance

- plain_lids_smoke passes, and the made-up house still keeps every tower body.
- No check or limit is loosened.

## Validation

Test-only proof: plain_lids_smoke. buildings_smoke is run beside it and must show no line that FIX.2031 does not list.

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

On main 4018fb81e6 the two first reds are gone (211ad8442d). Now red there: buildings_smoke: the leaf InlaySlab of 13226 east stands through a ceiling; the Portal_house walls of 2474 reach 2.92 m into the lid of building 17722. plain_lids_smoke: _a_joined_house_keeps_every_tower_body opens made-up maps that were never baked (4 reads)

## Note 2026-12-30

plain_lids_smoke is green; buildings_smoke is still red (run scratch-bf-check-main-1230-1230-230914-2068675 on main dd87acf460, 2026-12-30): 13226 east InlaySlab through a ceiling under the lid of 13226, and 2474 Portal_house walls 2.92 into the lid of 17722 (FIX.2031).

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: land
- check: plain_lids_smoke
- source: <storage>/topics/bugfixing-1230/review-357.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
