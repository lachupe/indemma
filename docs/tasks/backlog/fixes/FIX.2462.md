---
id: "FIX.2462"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "f73d77eed58d", "verdict": "land", "source": "<storage>/reviews-1230/review-2462-storeys-above.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2462 — In first person every solid storey above is drawn, in miniatures and in towns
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

## User's words and plan

The user, 2026-12-31, to Hause Kit Worker, with a picture of the stair 105221 up ending in the air (storage/topics/raised-decks-2457/user-1231-stair-into-nothing.webp): "I don't like this sight btw. The stair goes up in the air, and there is nothing to see. I can understand this in third person and high view, but fps should render all solid storeys above". This is wider than FIX.2457, which draws only an open deck over the room it spans, and it lifts the lead's limit 'no extra interior' for first person. Measured on the baked layout: (A) 57 miniatures have 87 rooms on storeys over the entrance's, cut away by StoreyRead.shown_storeys. (B) Instances with several storeys draw nothing over the body's storey in MapWindow.levels_drawn, except hillside towns (Rivendell, Blue Mountains) and pits (below: shown, Dunland), which already draw everything above in first person. Affected: Lorien, Fornost, Weathertop, Ost-in-Edhil, Tharbad, Dol Guldur, Grey Havens, castles, towers, houses. List: storage/topics/raised-decks-2457/storeys-above.json (the caves among them are not sorted out yet). Plan: in ViewRegime.EYES (1) shown_storeys has no upper bound from the entrance's storey up; (2) hillside_above becomes the rule for every instance: up to the frame's highest storey; roofs, walls and far view already follow hillside_top and house_top; (3) rooms underground stay out, rock closes over them; (4) an undiscovered room stays hidden; (5) MAP and THIRD unchanged; (6) StoreyRead.raised_deck then goes, the wider rule covers it. To check: miniature roofs and side pieces above the body, ceilings seen from below, room limit and frame time in Weathertop, Lorien and Dol Guldur. Client only, no bake.

## Written, waits for review

fix/2462-storeys-above-1231 @ f73d77eed5 on fix/2457-raised-decks-1231 (it replaces that branch's raised deck rule). Client only. gdlint and facts clean; no Godot test, parse or picture yet: Reviews was asked first (message 9d364eb0e8e2).

## Independent review 2026-12-31 · f73d77eed58d · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: f73d77eed58d
- verdict: land
- source: <storage>/reviews-1230/review-2462-storeys-above.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
