---
id: "FIX.2321"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2321 — Inventory open with nothing carried or worn repeats inventory and bare examine every ~5.4 s
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

Found in laptop live test 2026-12-29 (board ba18de5198b0). With Inventory open and nothing carried or worn, client repeats inventory and bare examine every ~5.4 s. Confirmed in src/runtime/hud/inventory.gd:857-888 and 1661: poll_visible() calls request_inventory_poll() and request_ground() (room_query()) every STALE_MS = 5000 ms while idle_ms < IDLE_PAUSE_MS (300000). Overlaps FIX.2290 (Bugfixing, auto-examine appearing in Transcript).

## Decisions and evidence

29 Dec: the same fault as FIX.2290 (the client's own examine for the ground list); cured there: client 13cd8ce2c8 in fix/bugfixing-nobake-1229q and indemma-libs fix/quiet-rest-1229 @ 0a6c00395f, both needed. The question itself stays every 5 s, only its answer no longer shows.

## Decisions and evidence

29 Dec 19:57-20:04, tried live by the Live testing session (client 13cd8ce2c8, library 0a6c00395f, room 117091; board 32cd60ad277b): same cure as FIX.2290; passed.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
