---
id: "FIX.2476"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["d4ee85b015b17c52aabe920d231dc164", "064407232fcf6315af70c910860961d6", "04e6db3a5536b7587b4df9065b17f6f2", "01d13ec6e83814be80bd03564ac3c128", "87e4ffdcb8a382b7341576e94d5b5983"]
review: {"reviewer": "floors reviewer (fresh)", "model": "opus", "day": "2026-12-31", "sha": "875a7cf1d057", "verdict": "land", "check": ["test_fornost_hand_turns.py"], "remaining": "bake, then views 3923 17857 3915 3914 and the seven arms", "source": "<storage>/topics/town-reports-1231/REVIEW-floors.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
user_word: {"quote": "Screenshots look great. Close the tickets", "day": "2027-01-02", "source": "the user in the map edit session", "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
closed: "2027-01-02"
---

# FIX.2476 — Fornost: floor mosaics, the bath's pool, the winch and the washing are flat coloured stand-ins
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

## Request, the user in the game, 2026-12-31

3914: "Oh man, wtf" (a rug where the room says "A mosaic picture of Ulmo, lord of the waters, covers the floor"). 3915: "AND THIS" (a small raised yellow octagon; the room says "this large, shallow pool", "a light-yellowish colour"). 17857: "real crappy model" (the oil pot on its axis). 104201: "WTD" (a cream sheet with four yellow shapes; the room says the coat-of-arms of the Eketta family "has been inlaid into the pavement in coloured stones, faded over time"; look at 104228, the Orros family, too). 3923: "And this ..." (a dark cloth on a frame; the room says "Rows of laundry stretch between the houses and in some cases over the road"). Expected: inlaid mosaics in the floor, a real pool, a believable pot and washing lines. Pictures: keep/finds/request-pictures/REQUEST_ID.webp for each request id above; camera and room context in keep/finds/remote/records.

## Independent review 2026-12-31 · 875a7cf1d057 · floors reviewer (fresh)

- reviewer: floors reviewer (fresh)
- model: opus
- day: 2026-12-31
- sha: 875a7cf1d057
- verdict: land
- check: test_fornost_hand_turns.py
- remaining: bake, then views 3923 17857 3915 3914 and the seven arms
- source: <storage>/topics/town-reports-1231/REVIEW-floors.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## active_area_smoke

Passed on integration/town-bake-1231 @ 97ae9c75ce (with scripts_compile_smoke), 2027-01-01.

## Closed by the user, 2027-01-02

> Screenshots look great. Close the tickets

Source: the user in the map edit session. Recorded by 2e348d3e-1bd7-53f9-a43e-a98404ee970d.
