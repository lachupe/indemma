---
id: "FIX.2323"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "UX & UI track"
verification: {"scenario": "transcript_key_smoke with the driver's key"}
topic_plan: "self"
fast_check: "transcript_key_smoke"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/2323-ctrl-l-1229"
worktree: "mume3d-bf-2323"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2323", "branch": "fix/2323-ctrl-l-1229", "started": "2026-12-29T22:59:58Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "df6c779f766a", "verdict": "land", "check": ["transcript_key_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-173.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.2323 — Ctrl+L focused the command line instead of opening Transcript in laptop live run
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The play driver's Ctrl+L switches between Log and Transcript as a real keyboard's does.
- Modifiers are always let go again.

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

## Live test 2026-12-29

Observed in laptop live test 2026-12-29 (board ba18de5198b0, 950x1153, feat/899-ux-phase2-1229 @ 8de3a7263d): Ctrl+L focused the command line instead of toggling Transcript (tests/transcript_key_smoke.gd and tests/input_routing_smoke.gd expect Ctrl+L to run #cycle view). Needs repro check for keybind/focus/input-context conflict or WM shortcut on the laptop.

## Independent review 2026-12-30 · df6c779f766a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: df6c779f766a
- verdict: land
- check: transcript_key_smoke
- source: storage/topics/bugfixing-1224b/review-independent-173.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
