---
id: "FIX.2235"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the street face of a covered, unfound way stays plain wall after a visit indoors"}
topic_plan: "self"
fast_check: "hidden_house_side_smoke"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/drawn-face-kept-1228"
worktree: "mume3d-bf-drawnface"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-drawnface", "branch": "fix/drawn-face-kept-1228", "started": "2026-12-28T22:59:29Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "af65dd863081", "verdict": "land", "check": ["hidden_house_side_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-136.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.2235 — A house front shows a secret way from the street once the room behind it was visited
## Goal and scope

Request: found by the FIX.2186 worker, 2026-12-28, while checking who asks `side_concealed`.
Outcome: a way covered from the street and not found shows nothing on the street face, also after a visit to the open side indoors. A planned frame with no way in it keeps standing on the street wall.
Constraints: ADR 0504 (hidden ways are never given away).
Count (committed data): 613 side rows have one covered and one showing face; 1 Fornost crown side (116181 west) and 13 house sides with a planned frame are among them.

## Acceptance

- After a visit indoors the street face of a covered, unfound way is plain wall, without doorway or frame.
- Once the way is found it shows from both sides.

## Validation

hidden_house_side_smoke, fornost_crowns_smoke.

## Decisions and evidence

Cause: `HouseDoor.drawn_face` and `shut_bays` asked only `side_concealed`, which a visit to the open side ends for both sides.
Cure: `HouseDoor.kept_from_outside()` asks for the room beyond the face. Both smokes red before (2ecdeff4dd, 3347c58daa).
Findings: storage/topics/bugfixing-1224b/2186-findings.md. Built on fix/2186-open-ways-1228.

## Handoff / resume

Updated: 2026-12-29 00:05 CET
Commit: fix/drawn-face-kept-1228 @ af65dd8630
Next action: review 136, then the next no-bake batch.

## Independent review 2026-12-29 · af65dd863081 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: af65dd863081
- verdict: land
- check: hidden_house_side_smoke
- source: storage/topics/bugfixing-1224b/review-independent-136.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

Correction 29 Dec: fix/drawn-face-kept-1228 is not built on fix/2186-open-ways-1228; the two are separate branches from 98a5503365.
