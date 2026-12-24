---
id: "FEAT.751"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.751 — Caras Galadhon in Lorien on the house kit: walls, gate, tree houses and halls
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

## Request, 2026-12-24

The user, 2026-12-24, to House kit: "Start 2 parallel sessions on lorien city and vale city (near beorn) / Oh and one more session on the dol guldurs settlement!" Place: Caras Galadhon, rooms 21955 to 22047, 22522 to 22525, 119481. Branch feat/lorien-city-1224.

## The user on the platforms, 24 December 2026

On the pictures of the tree platforms: "This lorien platforn does not provide any view into the valleys." Platforms, wall walks and towers look out: no leaf ring at eye level, the golden forest to the horizon, the wall and fosse below, the Celebrant in the south (22529, 22026, 22041).

## The look and the city's place outside, 24 December 2026

The user on the sample pictures: "I think it fits well. We have an issue with lorien that there is like no place for the city cell and miniature." The look is approved. House kit's proposal, not yet decided: the city stands in the middle of the two by two block of the four rooms A Deep Fosse (21829, 21830, 21823, 21824), which become narrow strips round it.

## The city's place outside: decided, 24 December 2026

The user, asked whether the city should stand in the middle of the four rooms A Deep Fosse (21829, 21830, 21823, 21824) with these as narrow strips round it: "Go for it". The way in stays north of 21821 over the white bridge, 22495 gets narrower, no other room moves.

## Place on the map 2026-12-24

MAPEDIT.1526 (40dcaf480e on feat/lorien-city-1224): the city stands in the middle of its fosse, 24 x 20 m, the four Deep Fosse rooms as strips round it. Needs a found refresh and a bake.
