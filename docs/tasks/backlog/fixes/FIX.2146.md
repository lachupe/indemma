---
id: "FIX.2146"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "containers_smoke"}
topic_plan: "self"
fast_check: "containers_smoke"
deep_check: "none: the smoke drives the zoom"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Bugfixing", "Live session bugs", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "3adf3481da88 2026-12-28"
landed_work: "3adf3481da88"
review: {"reviewer": "small-fixes-review", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "3adf3481da88", "verdict": "land", "check": ["containers_smoke"], "source": "<storage>/readings/hardening-five-1227/review-2115-2146.md", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "landed": "3adf3481da88 2026-12-28"}
stage: "live"
stage_note: "Missing to close: camera unclear: the text of FIX.2146 names FEAT.513; say whose request it is with task_index.py set FIX.2146 --request=ID, or --drop-request=ID --note=WHY where it is only quoted"
requests: []
dropped_requests: ["FEAT.513"]
---

# FIX.2146 — A kill seen from far out leaves the corpse too large after zooming in, until the ground is listed again
## Goal and scope

Request: found by the review of FEAT.513, 2026-12-28 (by reading, not reproduced; not reported by the user).
Outcome: a corpse has its right size at every zoom. Today a body goes to rest 1.8 s after its fall even when MUME has not listed it, which stops its far-zoom sizing; `ReadableSize.hold_stand_in` covers listed corpses only. MUME sends no listing after a kill, so a kill seen from far out (camera size over about 55-75, play is about 21) and then zoomed in on stays too large until the next listing.
Depends on: FEAT.513
Constraints: a resting corpse costs no work per frame.

Fact and owner: `corpse.body`, src/runtime/world/room_corpses.gd:255-268

## Acceptance

- Killed while zoomed far out, then zoomed in: the corpse has the size of the living creature, without a new listing.

## Validation

containers_smoke, with a case for this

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

## Independent review 2026-12-28 · 3adf3481da88 · small-fixes-review

- reviewer: small-fixes-review
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 3adf3481da88
- verdict: land
- check: containers_smoke
- source: <storage>/readings/hardening-five-1227/review-2115-2146.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562

## Request link 2026-12-28

FEAT.513 is only quoted: its review found this fault by reading; no player camera belongs to it (requests none. dropped FEAT.513, which held camera in room 3930 at 3043:17.46:-383.72:0:45.8)
