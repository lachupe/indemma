---
id: "FIX.2261"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "2a406bb38861 2026-12-29"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2261 — Open tower tops are baked as roofed rooms: black sky and indoor light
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

## Rule, need and order

fix/open-tower-tops-1229: five tower tops (11450, 14035, 14351, 116130, 116945) are baked open by their words. Need: a room open to the sky but dark on the roof even by day, with the surrounding lands still visible. 75960: 'some magical force has managed to cloak the roof in darkness, even in the full light of day. oddly enough, you can still see the surrounding lands.' No existing rule draws this, so 75960 stays roofed and dark until one does. Before the bake: found.json has no sky entry for these rooms, so tools/found_refresh.sh runs first. After the bake the client's unceiled list can go, except for 75960.

## HOLD: waits for the user

Do NOT merge or land fix/open-tower-tops-1229 @ 5582ade838. It drops 4 over_skies rows (11450, 14035, 116130, 116945) in data/world/readings/places_accept.json and edits place-apply/PUSH2-lines.tsv. House kit ordered this by mistake: data/world is not written by this session, and the rows were accepted in earlier batches, which the worker traces to the user's 'Just apply it all' / 'Apply them' (2026-10-09/10). Asked the user whether these tops are open. On yes: the owner of those files or the coordinator takes the change. On no: the four rows stay and only 14351 is opened. Not in main, integration/house-kit-bake-1229a or feat/tower-bodies-1229.

## The user's decision

Asked whether the tops 116945, 116130, 11450 and 14035 should be open to the sky, the user said (2026-12-29): "Yes, make tower tops open, but the structure itself a building with walls." This replaces the October acceptance of the four roofed rows. The HOLD on their removal is lifted; the change in data/world/readings stays with the coordinator.

## Merged for the bake

2a406bb388 reviewed (REVIEW-TOPS-2.md: MERGE) and in integration/house-kit-bake-1229a without places_accept.json, PUSH2-lines.tsv and readings_places.json. Order for the bake: the coordinator's four rows, tools/readings_places.py, tools/found_refresh.sh with a hand found_review (RULES_VERSION 18), bake, tower_bodies.json again. 75960 keeps its accepted dark roofed sky; only its edge becomes broken stone. Look after the bake for doubled edges: 11586 south, 4033, 113030.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
