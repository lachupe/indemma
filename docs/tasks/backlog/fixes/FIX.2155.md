---
id: "FIX.2155"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Preserve the quoted support for hand placements in 9700, 9703 and 11507. Reject missing or mismatched evidence without changing the map."}
topic_plan: "self"
fast_check: "hut_frontage_smoke and frontage_smoke"
deep_check: "Check against the shipped map with hut_frontage_smoke and frontage_smoke and compare the affected rooms against deb2541994."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
landed: "d1782f7ee911 2026-12-28"
landed_work: "d1782f7ee911"
review: {"reviewer": "reviewhut", "model": "gpt-6.3-astra", "day": "2026-12-28", "sha": "d1782f7ee911", "verdict": "land", "check": ["hut_frontage_smoke", "frontage_smoke"], "source": "storage/topics/alpha-checks-1228/review2155.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "landed": "d1782f7ee911 2026-12-28"}
proven: "6b45927ce4d8 2026-12-28 frontage_smoke,hut_frontage_smoke"
proof_landing: "d1782f7ee911 2026-12-28"
closed: "2026-12-28"
---

# FIX.2155 — Hut frontage evidence missing in 9700, 9703 and 11507
## Goal and scope

Verify authored frontage evidence alongside generated placement evidence.

The user asked on 28 December “Go on, fix all 3, parallel workers. Align with the bake and bug fixing sessions so we don't duplicate the work. Implement and land them. Still no tests or bakes on arch.”

Relevant code and evidence come from MapOverlay.room_items and frontage provenance checks.

## Acceptance

- Preserve the quoted support for hand placements in 9700, 9703 and 11507. Reject missing or mismatched evidence without changing the map.
- Retain the regression check and cover both valid and invalid input where applicable.

## Validation

Run hut_frontage_smoke and frontage_smoke on the rented machine. Compare with the failure on deb2541994. Recheck against the new world after any required bake.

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

Rented host, baked main deb2541994, 28 December. Logs in storage/rented/results/main-1228-091543-134399/tests. User asked “What about those 3 failing checks, have they been addressed?” Coordinator fbddba362437 requested separate tracking after nb4. Confirm against room evidence before changing behaviour. hut_frontage_smoke fails three of 172 checks. In 9700, 9703 and 11507 the item evidence lacks 'a hut beside the room'. Same failures on base 4f55149a15. Trace the source rows and provenance through MapOverlay.room_items. Preserve the supported hut placements, resolve the evidence discrepancy without inventing evidence and rerun hut_frontage_smoke.

## Independent review 2026-12-28 · d1782f7ee911 · reviewhut

- reviewer: reviewhut
- model: gpt-6.3-astra
- day: 2026-12-28
- sha: d1782f7ee911
- verdict: land
- check: hut_frontage_smoke, frontage_smoke
- source: storage/topics/alpha-checks-1228/review2155.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d
