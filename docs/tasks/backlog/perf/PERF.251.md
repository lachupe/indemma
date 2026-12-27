---
id: "PERF.251"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "Check exact ordered target parity and total preparation cost across small and crowded rooms."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare exact_for for duplicated names, keyword conflicts, labels, departures, reordered or retyped people and missing names."
deep_check: "Compare room list work at increasing population sizes with identical target strings."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "in-progress"
branch: "perf/251-people-1227"
worktree: "mume3d-perf251-1227"
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-perf251-1227", "branch": "perf/251-people-1227", "started": "2026-12-27T00:41:19Z"}
---

# PERF.251 — Build exact person targets once per room list, in room order
## Goal and scope

The user asked for a runtime review of data structures and repeated room work on 2026-12-27.
RoomChars owns exact target resolution. Repeated HUD room lists currently split every occupant name for each row.

## Acceptance

- Return the same label or numbered name as exact_for for every person, including repeated words and shared labels.
- Rebuild from current room order on each listing and leave the command path and gameplay unchanged.
- Compare growing room populations with and without repeated scans, including a one-person room.

## Validation

Compare legacy and batch results under exact_target_smoke and test the actual listing path.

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
