---
id: "FEAT.764"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Each of the eight places' ways shows its own small outside, no toy hut ring or stone town"}
topic_plan: "self"
fast_check: "tests/test_camp_outsides.py"
deep_check: "portal_icons_smoke and pictures from shots.sh"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
landed: "a4af6eb68011 2027-01-01"
landed_work: "7484279feefc"
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FEAT.764 — Village icon: replace the procedural village symbol with something better (seen at 12112, the hidden village)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- None of the eight ways (11969 east, 104576 east, 115027 east, 12112 south, 14094 east, 117013 south, 17242 north, 115247 north) draws the code-made ring of huts or the stone town.
- Each shows a small outside fitting its room texts, inside its footprint, doors towards the way in, without a bake.
- The user judges the pictures (the request is about looks).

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

## The user's ask 2026-12-24 (for the House kit track)

The user, 2026-12-24, shown <storage>/verify-queue/plan-1224/MAPEDIT.1116/12112-play-south.png (MAPEDIT.1116, room 12112's south way) and asked whether it reads as a village: "Yes, but send this to house kit to replace with something better. For now, close the ticket". The symbol is TownModel.village (src/runtime/rooms/town_model.gd: houses round a green inside a hedge), drawn for the village family of spaces. From play height it looks like one cross-roofed house in a hedge ring. Replace it with a better village icon from the house kit. Related: MAPEDIT.1116 (closed), FEAT.200 (settlements as icons), FEAT.177 (a village instance's way in). Capture rooms: 12112

## House kit's plan 2026-12-24

Two parts. (1) This place gets its own model, since its words are no village of cross-roofed houses: 12112 "structures, which have been covered with mud and thorny branches, and walled around by the same"; 12334 "walled with sheaves of grey-brown brush and thatched over with mud and canes ... one continuous room". So a low mound of joined huts of brush, cane and mud inside a thorn wall. (2) The common village symbol (TownModel.village) for every other place of the village family: small houses of the kit in place of the made-up blocks, built with the small-town work (FEAT.691). Starts after the small towns branch feat/city-miniatures-1224 is through its review, same files.

## Note 2026-12-31

31 Dec: House kit starts it on feat/764-village-symbol-1231. The ring of toy huts is the code symbol TownModel.village(), drawn at 7 places (Jasper's Tavern 11969 east, the farm 104576 east, Beorn's farmstead 115027 east, Hidden Village 12112 south, the small village 14094 east, the bandit camp 117013 south, Dwaling 17242 north), and a stone town symbol at the orc camp 115247 north. Plan: approved models or kit houses by each place's words, no bake. The field wall through Jasper's Tavern and the fence through the farm at 117418 east need the next bake. Study: storage/topics/toy-miniatures-1231/FINDINGS.md.

## Note 2026-12-31

Branch feat/764-village-symbol-1231 pushed at c0ae1245872d. Not gated: no Godot run by order. Next: import, smokes, shots.sh, landing gate, review. See storage/topics/toy-miniatures-1231/BUILT.md.

## Decision 2026-12-31

Asked whether the new villages can go into the game once their full check passes, with Dwaling's castle walls staying until the shared bake, the user answered: "Yes".

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.
