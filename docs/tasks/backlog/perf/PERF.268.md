---
id: "PERF.268"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Median session.inspector time per frame, with a client attached and without"}
worker_size: "small"
topic_plan: "self"
fast_check: "inspector_smoke, client_port_smoke"
deep_check: "Frame recorder on the laptop with and without an attached client"
implementers: ["Freezes 1227", "c74bcfb7-954e-49a8-96a9-47c1a91ce4ab"]
landed: "d48a95a5dedf 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "e40d1d42854c", "verdict": "land", "check": ["inspector_smoke", "client_port_smoke"], "remaining": "laptop median session.inspector per frame with an attached idle client (<= 0.5 ms)", "source": "<storage>/reviews-1227/review-perf-freezes.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "d48a95a5dedf 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.268 — While another client is attached the inspector takes 3 ms of every frame
## Goal and scope

Request: the user, 2026-12-27, about this play session: "Search for other bugs, problems, unnoticed things". Found by the study of the whole session; the user did not report it.
Outcome: a client or session attached to a running game costs the player no frame time worth noticing while it asks nothing.
Constraints: An attached session still gets the slow frames it asked to follow. The record of a developer's own game stays on.

Fact and owner: new: none; `Inspector.session_attached` is set by `GameHands.visit_changed()`

## Acceptance

- On the laptop the median of `session.inspector` per frame is under 0.5 ms with a client attached that asks nothing.
- With the flow switched on, each slow frame still arrives, at a bounded rate.

## Validation

inspector_smoke, client_port_smoke, and the recorder's median of `session.inspector` with and without an attached client.

## Decisions and evidence

Laptop, 2026-12-27, 12:40 to 13:36 local time, code `049c22b380`. Files in `<storage>/perf/live-1227-position/`: the client log `indemma-2026-12-27-124049-145754.log`, the all-log `all-2026-12-27-125105.log`, the frame recorder `full/frames-recorded.jsonl`. Study: `<storage>/topics/session-study-1227/FINDINGS.md`.

- Median of `session.inspector` per frame: 0.34 to 0.41 ms in every minute from 12:55 to 13:09, 3.25 ms in 13:10, and 2.8 to 3.4 ms from then until the end at 13:36.
- The step falls together with the first support request: `session.hands` runs only while a client is attached, and it runs in every frame from 13:10:08 (frame 55951) until the game closed. So the client stayed attached for 26 minutes; which program held the connection was not found.
- Read from the code: with `session_attached` set, `tell_slow_frame()` (`src/runtime/app/inspector.gd`) copies, masks and serializes the whole budget of every frame over 25 ms, where without a client it does so at most once a second (`SLOW_NOTED_EVERY_MSEC`). On this laptop most frames are over 25 ms. That this is the whole 3 ms is not measured.

## Handoff / resume

Updated: 2026-12-27
Commit: none
Implemented: nothing
Validation: none; found by reading logs and code, no test was run
Next action: measure or replay the case, then fix
Blockers / unverified: what is marked as read from the code or as a guess above

## Fix 2026-12-27

Fixed on perf/freezes-1227 @ 751323c1e8. Slow frames go out once a second, the longest in full and the length of each. Rented machine: 0.865 ms a slow frame before with a client attached, 0.001 ms after. inspector_smoke and client_port_smoke pass. Left: the laptop's median of session.inspector with a client attached.

## Independent review 2026-12-27 · e40d1d42854c · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: e40d1d42854c
- verdict: land
- check: inspector_smoke, client_port_smoke
- remaining: laptop median session.inspector per frame with an attached idle client (<= 0.5 ms)
- source: <storage>/reviews-1227/review-perf-freezes.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
