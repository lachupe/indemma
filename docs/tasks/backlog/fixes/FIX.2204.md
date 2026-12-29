---
id: "FIX.2204"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "On a Graceful Bridge shows one roof, that of the bridge"}
topic_plan: "self"
fast_check: "town_sides_smoke"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "6d7ee85f90f9 2026-12-29"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "e30401a6ed97", "verdict": "land", "check": ["town_sides_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-128.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "6d7ee85f90f9 2026-12-29"}
stage: "live"
stage_note: "Missing to close: a review of what landed (it judged e30401a6ed97, the work is 6d7ee85f90f9) \u00b7 planned: scenario \u00b7 On a Graceful Bridge shows one roof, that of the bridge"
---

# FIX.2204 — On a Graceful Bridge 111186: a second roof floats 3.6 above the railing
## Goal and scope

The covered bridge below Rivendell has its own roof; a house lid (base 4.55) hangs over it as well (town_sides_smoke: floats 3.60). By the measure; nobody has looked yet. Likely since MAPEDIT.1527 set 9 (b908284406), not proven. By reading it is not FIX.1956. Bake need open: none if the lid is made at run time.

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- 111186 shows one roof, that of the covered bridge.
- A covered bridge gets no house lid by rule; the covered bridges of the map are counted.
- town_sides_smoke is green. The smoke's checks stay as strict as they are; loosening one needs the user.

## Validation

town_sides_smoke; pictures of 111186 from outside and inside.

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

## Independent review 2026-12-28 · e30401a6ed97 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: e30401a6ed97
- verdict: land
- check: town_sides_smoke
- source: storage/topics/bugfixing-1224b/review-independent-128.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
