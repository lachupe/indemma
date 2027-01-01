---
id: "FIX.2466"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "11781 west shows no pure black land face in daylight"}
topic_plan: "self"
fast_check: "picture of 11781 west"
deep_check: "quick_gate --landing"
landed: "2bcee51c84a9 2027-01-01"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Gemini Neon", "day": "2027-01-01", "sha": "2bcee51c84", "verdict": "land", "check": ["test_land_shader.py"], "remaining": "The daylight picture at the ticket's own place is still owed.", "source": "<storage>/topics/bugfixing-1230/reviews/review-376.md", "landed": "2bcee51c84a9 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2466 — The land has 8082 dry slots one point wide and 1.5 deep or more, their walls drawn black where they turn from the sun
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: No land face is drawn pure black in daylight; steep faces that belong there stay.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 11781 west shows no pure black face in a daylight picture.
- The cause is shown by a picture with and without the suspected term.
- A check is red before and green after.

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

## Note 2026-12-31

31 Dec, found by D7 for FIX.1455 in the baked world of main (height_fine.bin), count by data, not seen in pictures but one: 11781 west. First in the planes tile solve. How many are meant (gullies, ditches, steps beside houses) is not sorted. Black: likely the uncapped normal in the lit land shader (land_light.gdshaderinc), not proven; a picture with the cap and one with SSAO off decide. FIX.2398 may be the same black. Details: storage/topics/bugfixing-1230/d7-findings.md

## Note 2027-01-01

Seen also at 8345 (MAPEDIT.1814 player view) and 107778 (MAPEDIT.1063 play-north, play-south). One capture with the line of 94b64d364e on top of main b23d4ebf76 clears those patches; the black openings left at 107778 look like the cave mouths of 107794 and 107797.

## Independent review 2027-01-01 · 2bcee51c84 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Gemini Neon
- day: 2027-01-01
- sha: 2bcee51c84
- verdict: land
- check: test_land_shader.py
- remaining: The daylight picture at the ticket's own place is still owed.
- source: <storage>/topics/bugfixing-1230/reviews/review-376.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
