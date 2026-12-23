---
id: "FIX.1452"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Marsh words beside a river give marsh, river words stay river"}
topic_plan: "self"
fast_check: "test_marsh_words.py"
deep_check: "tools/quick_gate.sh --landing"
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
