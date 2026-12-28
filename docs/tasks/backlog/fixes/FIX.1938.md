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

## Decisions and evidence

From Bugfixing (arch), work on the same fault as FIX.2154, count and cause only, no code: Counted on data/world at fix/2148-hidden-way-up-1228 (cave shell rooms: rooms of data/world/cave_shell.bin's frames with shell set; ways up: the vertical edges of those rooms). ### Count: 854 ways up in shell rooms | way | found or open later | opening baked | how many | |---|---|---|---| | never hidden, climb (ladder, stairs, slope, ...) | open | yes (record shell_cut) | 308 | | never hidden, side passage | open | rock opened along the passage | 18 | | never hidden, other ground way (77008) | open | not checked | 1 | | never hidden, no way record | - | not assessed | 38 | | hidden, climb | found | no: ceiling whole | 278 | | hidden, side passage (13415, 109560) | found | no: rock left, steps outside the shell | 2 | | hidden, no way record | - | not assessed | 12 | So: never hidden, ceiling closed 0 by the records; hidden, closed after the find 280. It is one fault of hidden ways only. vertical_ways_census: no arrow of a shell room's way up is buried (0). ### Cause The shell's tiles keep the rock whole over a hidden way (bake/cave_shell/ways.py up_boxes() skips anchor "hidden"; bake/ways/way_records.py shell_passages() "A hidden way's is left rock"), rightly (ADR 0504). A flat hidden way then has a patch (bake/cave_shell/secrets.py) the game shows once it is known; a way up has none, so nothing ever opens. Since: B10c, 2026-11-30 (c482634d0e, ADR 0185), when ways up got their ceiling openings. ### Plan (needs a shell bake) Bake a secret patch for each hidden way up, as for flat hidden ways: the storey's field with that one way's ceiling opening and lining (ways.opened()), and for the 2 side passages the hollow along the passage; row "room:up" in the frame's "secrets"; the game's CaveSecretDraw shows it when CaveSecretFaces.known() says so. 280 more patches. To settle in the work: whether a hidden way's seat stands inside the hollow (stands_open(); else the patch opens the hollow too, as a collar does), and the patch over a ceiling rather than a side (rect round the opening). Without a bake (not preferred): a shader cut in the rock over a found way plus a dark well drawn at run time, as floor_holes does for floors; it cannot make the side passages' hollow, and draws a second kind of opening beside the baked one. ### Not checked Only 13415 is pictured; whether each of the 278 climbs stands wholly inside the hollow; the 38 + 12 ways without a record; 77008.
