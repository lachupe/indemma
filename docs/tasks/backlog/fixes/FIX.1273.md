---
id: "FIX.1273"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Instance between Old East Road (117072) and Sharp Bend in the Cobble Street (117086) has proper walls/enclosure instead of flat open void"}
topic_plan: "self"
fast_check: "Focused bake instance-wall rule test"
deep_check: "quick_gate.sh + bake + visual check"
implementers: ["agy-ca702afd"]
landed: "4433d3a87fb9 2026-12-19"
stage: "shots"
branch: "fix/1273-instance-missing-walls-1219@4433d3a87fb92f143eb6e6d56157d2ca95f19bf1"
stage_note: "Verifier \u00b7 visual \u00b7 Instance between Old East Road (117072) and Sharp Bend in the Cobble Street (117086) has proper walls/enclosure instead of flat open void \u00b7 capture --queue"
requests: ["92bba6dff4f87b36ac776c6d45a89dbc", "9edba26202eb39a583edaff3c42e1447"]
---

# FIX.1273 — Open empty space and missing walls for instance between 117072 and 117086
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Instance between Old East Road (117072) and Sharp Bend in the Cobble Street (117086) has proper walls/enclosure instead of an open flat void.

Capture rooms: 117072, 117086

## Validation

- Focused bake instance-wall rule test
- `tools/quick_gate.sh --landing`

## Decisions and evidence

- 2026-12-19: Fresh independent review PASS (r2) on `fix/1273-instance-missing-walls-1219 @ 4433d3a87f` (r1 blockers fixed: `SHELL_STOREY` + `lone_face` handling and `open_world` `inside_kit` guard for `test_open_world_kits.py`; `quick_gate --landing` PASS 369 Python modules; NEEDS BAKE + visual check of 117072/117086).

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

## Player request
- Request `92bba6dff4f87b36ac776c6d45a89dbc` (2026-12-18T21:50:01.753Z, install `2d367134`), rooms: Old East Road (117072)
  > Also, totally open space to the north
- Request `9edba26202eb39a583edaff3c42e1447` (2026-12-18T21:50:26.692Z, install `2d367134`), rooms: Sharp Bend in the Cobble Street (117086)
  > and there, lacking walls for the instance soutj

## Request picture

- `<keep>/finds/request-pictures/92bba6dff4f87b36ac776c6d45a89dbc.webp` (Old East Road (117072))
- `<keep>/finds/request-pictures/9edba26202eb39a583edaff3c42e1447.webp` (Sharp Bend in the Cobble Street (117086))

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 92bba6dff4f87b36ac776c6d45a89dbc, 9edba26202eb39a583edaff3c42e1447)

## Decision 2026-12-23

The user was asked "Should the Bree guard tower's uncovered outer walls show from the street?" (show them / hide them) and answered 2026-12-23: "Show them" (FIX.1556). FIX.1174's rule stays for interior walls and for walls the model covers; outer walls of a miniature that its model does not cover show from outside, as FIX.1273 asked.
