---
id: "FIX.2456"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A figure whose look is redrawn while its body still loads walks in and is seen"}
fast_check: "creature_entrances_smoke"
deep_check: "tools/quick_gate.sh --landing"
---

# FIX.2456 — A newcomer whose look is refreshed while its body still loads stays invisible
## Goal and scope

Request: found by session Hardening on 2026-12-31 while picturing MAPEDIT.1791: both studio fighters threw shadows and had no body.
Outcome: a figure whose look is redrawn while it waits for its body comes in and is seen like any other. No bake.
Depends on: none
Constraints: a figure still waits out of sight until it has a body, then walks in.

Fact and owner: `src/runtime/world/room_occupants_bodies.gd`, redraw_all(). A probe showed fade 1, a body, and still waiting (`_entering`) 15 s later: the redraw (a shared player look arriving, a look picked in the mob panel, the spider setting) gave the body without RoomOccupants.body_came().

## Acceptance

- A newcomer whose look is refreshed before the body came walks in and is drawn whole (creature_entrances_smoke).
- demo_studio_smoke and riding_smoke stay green.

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
