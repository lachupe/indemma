---
id: "PERF.253"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Sightings once a frame"
verification: {"measurement": "Time and list count of the same entry and updates before and after on Arch"}
topic_plan: "self"
fast_check: "room_card_smoke"
deep_check: "hud, keeper_card, thing_card, mobs, crowd and link smokes"
implementers: ["Sightings once a frame", "dd7d4f80-6cc1-4f06-93a1-407de61a868a"]
stage: "in-progress"
branch: "perf/sightings-once-1227"
worktree: "elated-burnell-d3717f"
assignment: {"session": "dd7d4f80-6cc1-4f06-93a1-407de61a868a", "name": "Sightings once a frame", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "elated-burnell-d3717f", "branch": "perf/sightings-once-1227", "started": "2026-12-27T13:30:45Z"}
---

# PERF.253 — A creature sighting refreshes the room's figures and list once a frame, not once per sighting
## Goal and scope

Request: opened 2026-12-27 01:53 by the session Online game performance, from the user's report that steps into rooms with
people in them are slow (FIX.1942, PERF.249). The user asked on 2026-12-27 for all open reports "asap", priority 1.
Outcome: sightings that arrive in one frame refresh the figures' marks and the room list once. What is shown stays the same.
Excluded: laying out the crowd (FIX.1942) and building bodies.
Depends on: PERF.251, PERF.252 (landed).
Constraints: PERF.255's rule that a position change leaves the list current when it returns.

Fact and owner: none changes owner; MobDatabase keeps the sightings, UiContext decides when the list and marks are redone.

## Acceptance

- Several sightings in one delivery cause one refresh of the marks and one of the list.
- The rows, their order and the marks equal a fresh rebuild.
- Nothing that reads the room after a sighting sees old data; the readers are listed below.
- A time before and after on Arch, from the same input.

## Validation

room_card_smoke (sighting_checks) counts the lists and database questions for five sightings in one delivery.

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

## Work 2026-12-27

Agreed with Performance neighbours (Codex): perf/253-sighting-refresh-1227 @ 79a2b9f881, on PERF.251, PERF.252 and FIX.1942. room_card_smoke counts one refresh for five changes. Not run yet; waits for package nb2-1226. No measured gain yet.
