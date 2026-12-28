---
id: "FIX.1938"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["FEAT.776"]
---

# FIX.1938 — Rock round a hidden way up or down in a cave passage opens only once the way is found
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

## Where it stands

ADR 0504: a hidden way shows nothing until it is found. Of 155 hidden ways up or down in cave passages on the map, 41 now open no rock (bake/cave_shell/ways.py stands_open()); 38 do not stand in their passage without opened rock and 76 have a fixed spot (stays), so the passage still bulges there before the way is found. Their opening belongs in a patch drawn on discovery, as hidden side ways have (bake/cave_shell/secrets.py). Then kept_seats() and approaches() skip every hidden way of a passage.

## Started 2026-12-28

The user said yes to starting it (12-28), after 123225 up stayed closed in FIX.1909. Built on fix/1909-cave-ends-1228; needs a later bake. Built rooms and the room window are FIX.2147, FIX.2148 and FIX.2159 (Bugfixing), not here.

## Acceptance

- Before it is found, a hidden way up or down in a cave shell room leaves the passage's rock, floor and ceiling as they would be without the way, in every such room of the map (count: 0 opened). - Once it is found (or with Discovery off) the rock is open round it: the hollow reaches its spot, and its hole in the floor or ceiling is cut, 123225 up showing the sky. - Found ways beside it and hidden level ways keep working; no seam round the patch.
