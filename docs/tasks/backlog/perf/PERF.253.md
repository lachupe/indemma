---
id: "PERF.253"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Time and list count of the same entry and updates before and after on Arch"}
topic_plan: "self"
fast_check: "room_card_smoke"
deep_check: "hud, keeper_card, thing_card, mobs, crowd and link smokes"
implementers: ["Sightings once a frame", "dd7d4f80-6cc1-4f06-93a1-407de61a868a"]
landed: "e9e016edfc59 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "287839227ff3", "verdict": "land", "check": ["room_card_smoke"], "remaining": "Measurement from arch, laptop, or a recorded session once arch is unfrozen (rented probe already measured 24 creatures 169.65-182.31 -> 36.18-36.59 ms enter, 380.66-408.92 -> 98.44-98.70 ms update)", "source": "<storage>/reviews-1227/review-sightings-253.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "e9e016edfc59 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

The link says when a frame's delivery of packages begins and ends. UiContext holds the marks and the list until the end,
with the hold PERF.255 made for position changes. A deferred call (the earlier 79a2b9f881) left one list for each package.
A change outside a delivery refreshes at once.

Who reads the room after a sighting:
- InfoBar.note_hit (a blow flashes the attacker's row) runs inside a delivery: it settles the list first; tested.
- The HUD's own frame work (picked row, layout, card height) runs after the link's in the same frame.
- MobPanel.on_changed keeps its own immediate connection and reads the database, not the list.
- Hover, clicks and cards read RoomChars and the database themselves, which are never held.

Measured 2026-12-27 on the rented machine, because Arch was frozen for package nb3-1227 by the user's word. The same made-up
packages both times, headless, 30 rounds, median of a delivery; the range is that of three runs. The rows at the end are the same.

| One delivery | Before | After | Lists |
|---|---:|---:|---:|
| Entering a room with 12 creatures | 44 to 59 ms | 19 to 24 ms | 14 to 1 |
| Entering a room with 24 creatures | 141 to 182 ms | 36 to 37 ms | 26 to 1 |
| 12 creatures change | 99 to 134 ms | 46 to 59 ms | 24 to 1 |
| 24 creatures change | 323 to 409 ms | 98 to 100 ms | 48 to 1 |

Every creature in the probe is new to the database, so this is the worst case. Probe: <storage>/perf/online-bm-1226/sightings_probe.gd.

## Handoff / resume

Updated: 2026-12-27
Commit: 287839227ff3c35f56e2bb4cf4f70dfc29218888 on perf/sightings-once-1227, from integration/client-fixes-1227
Implemented: one refresh of the marks and the list for each delivery.
Validation: room_card_smoke red at 64b5b1d79e (10 lists, 80 database questions for five sightings), green at the commit (1 and 15).
14 smokes pass there: room_card, examine_marks, link_waits, keeper_card, mobs, link_frame_size, hud, offline_link,
link_transports, thing_card, architecture, scripts_compile, crowd, tutorial_offers.
Next action: Live session bugs joins the branch into integration/client-fixes-1227, reviews and gates it.
Blockers / unverified: no time from Arch, from a recorded session or from the laptop.

## Work 2026-12-27

Agreed with Performance neighbours (Codex): perf/253-sighting-refresh-1227 @ 79a2b9f881, on PERF.251, PERF.252 and FIX.1942. room_card_smoke counts one refresh for five changes. Not run yet; waits for package nb2-1226. No measured gain yet.

## Independent review 2026-12-27 · 287839227ff3 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 287839227ff3
- verdict: land
- check: room_card_smoke
- remaining: Measurement from arch, laptop, or a recorded session once arch is unfrozen (rented probe already measured 24 creatures 169.65-182.31 -> 36.18-36.59 ms enter, 380.66-408.92 -> 98.44-98.70 ms update)
- source: <storage>/reviews-1227/review-sightings-253.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
