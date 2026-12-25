---
id: "FIX.1452"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Marsh words beside a river give marsh, river words stay river"}
topic_plan: "self"
fast_check: "test_marsh_words.py"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Sonnet worker of the Bugfixing session", "mume-9f"]
landed: "e39023e2ee01 2026-12-24"
landed_work: "c1f8fc92f97a"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "9140a7a13c7e", "verdict": "land", "check": ["test_marsh.py"], "source": "<storage>/topics/bugfixing-1223/review-1452.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "e39023e2ee01 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1452 — Wet land beside 11897 is drawn as open river (11904, 11906, 11907, 11892, 12588, 1057, 101607, 118834)
## Goal and scope

Request: none from the user; from FIX.1347's advice, Big Stabilization, 2026-12-22.
Outcome: A room whose words say marsh or wet ground is drawn as marsh, not as open river: 11904, 11906, 11907, 11892, 12588, 1057, 101607, 118834. Rooms dry by their words are FIX.1347's.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: marshiness in the water plan; find the row with tools/facts.py who

## Acceptance

- Each of the eight rooms is read against its own words; those that say marsh or wet ground get it.
- A room whose words say river, stream or open water does not change; the count of changed rooms is given with their words.

## Validation

- `test_marsh_words.py`: a Python test on made-up rooms: marsh words beside a river, river words, no words.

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

## Found 2026-12-22 (Big Stabilization)

The words say marsh or wet ground, the water plan gives an open river. From FIX.1347's advice; owner: marshiness in the water plan. Rooms dry by their words are FIX.1347's.

## Note 2026-12-23

Decided by the Bugfixing session, 2026-12-23: 1057 Stream Bank is marsh; a stream-named room whose water neighbours are all marsh keeps a short line to the marsh's edge, so 1058 Small Stream does not lose its stream. 12585 Bushes loses its only link and stays without a line.

## Note 2026-12-23

Decided 2026-12-23 (replaces the note before it): no extra stream rule. With 1057 a marsh, 1058 Small Stream has no water link left and becomes a small pond body, as every water room with only marsh beside it does; a short stream line would need changes in lake_bodies.py, water_bake.py and hand.py for one room. Look at 1058 after the bake.

## Independent review 2026-12-23 · 9140a7a13c7e · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 9140a7a13c7e
- verdict: land
- check: test_marsh.py
- source: <storage>/topics/bugfixing-1223/review-1452.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
