---
id: "FIX.1470"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1470 — Relief wall panels show black-and-white speckle: the hall wall west of 33 and the north wall of 5616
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

## Note 2026-12-24

Belongs to Graphics (the user's split of tickets by session, relayed by Bugfixing 2026-12-24, board 1da5c83f9626). Order: after FIX.1538 and FIX.1632.

## Note 2026-12-24

Cause found by reading, 2026-12-24: storage/topics/sheet-speckle-1467/cause.md. FIX.1470: wall pictures imported without mipmaps (286 of 288) though drawn with a mipmap filter; tools/texture_imports.py LOSSY. FIX.1467 sheet: turf hill lids outside build_hillside have a flat colour with no picture; use Smial.turf_material. The white line of FIX.1467 is not settled. No bake for either.

## Note 2026-12-24

Review: LAND AFTER the murals pack. Branch fix/mural-mipmaps-1470-1224 @ 6932954db8. Pack and data/store.json must land together; push from a checkout with the full mural set; afterwards check on another checkout that a mural's .ctex grew.

## Note 2026-12-24

Branch fix/mural-mipmaps-1470-1224 @ ea09d152e9 has the pack with mipmaps. Bake (24ae8bfcad1d, 2026-12-24) pushed another murals pack for tonight's bake (two east-temple-floor import files). After that bake has landed: merge main, tools/store.sh pull, texture_imports.py fix, push the pack again, then the landing gate.
