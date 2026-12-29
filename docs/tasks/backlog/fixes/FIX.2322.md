---
id: "FIX.2322"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "UX & UI track"
verification: {"scenario": "Windows opened on top of each other now step aside so each title stays visible"}
topic_plan: "self"
fast_check: "window_place_popup_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "b29acd4ba3c8 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["window_place_popup_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "b29acd4ba3c8 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2322 — Inventory, Skills and Trophies stack directly on top of one another
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Windows opened on top of each other now step aside so each title stays visible.
- A tall window opened over another no longer covers the action bar.

## Validation

`window_place_popup_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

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

Found in laptop live test 2026-12-29 (board ba18de5198b0, 950x1153). InventoryWindow (WindowPlace.set_fill), SkillsWindow (fit(&"list")) and TrophiesWindow (fit(&"list")) all center on hud.dialog_region/window_area via WindowPlace.place_default() (window_place.gd:279-300) with no cascade offset when multiple windows are open.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: window_place_popup_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: window_place_popup_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
