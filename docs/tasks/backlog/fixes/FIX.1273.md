---
id: "FIX.1273"
kind: "fix"
status: "done"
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
requests: ["92bba6dff4f87b36ac776c6d45a89dbc", "9edba26202eb39a583edaff3c42e1447"]
visual_proof: {"landed": "4433d3a87fb9 2026-12-19", "scope": "9a878076830c734fc4033fa9348c3c7b58b4904820652d01fb3af4b1c7ea76d2", "cameras": ["117072|3517.11:39.43:1318.55:359.9:35.4", "117086|3520.23:39.43:1267.55:359.9:35.4"], "pictures": ["<keep>/finds/after-pictures/FIX.1273/0943ca10222f5012d233a5d0fa83d4b771fd9ab72a2f7e7d3e24e5fdc69466fd-2026-12-24-117072-player.png", "<keep>/finds/after-pictures/FIX.1273/9787191cc63c93e307b3015ecf40f05a9e0cdffde3f6f6dcda5abc4a0fb179f8-2026-12-24-117086-player.png", "<keep>/finds/after-pictures/FIX.1273/6bb87a195f0a3851fef825f14d8d4be8b9589accec8b4829c72c684a2d3c515d-2026-12-24-117072-overview.png", "<keep>/finds/after-pictures/FIX.1273/c5a6d49e8d39dd63f799dca773af11995b37eb93d68518231087ee9ccfde27d9-2026-12-24-117086-overview.png"], "condition": "Instance between Old East Road (117072) and Sharp Bend in the Cobble Street (117086) has proper walls/enclosure instead of flat open void", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: both asks are met. 117072 north is no longer a flat featureless void: grass ground with the blue-walled house and the tower around it (117072-player, 117072-overview); 117086 south now has the instance closed by four walls with a door and windows east of the cobbled street (117086-player, 117086-overview)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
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

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1273/0943ca10222f5012d233a5d0fa83d4b771fd9ab72a2f7e7d3e24e5fdc69466fd-2026-12-24-117072-player.png
- <keep>/finds/after-pictures/FIX.1273/9787191cc63c93e307b3015ecf40f05a9e0cdffde3f6f6dcda5abc4a0fb179f8-2026-12-24-117086-player.png
- <keep>/finds/after-pictures/FIX.1273/6bb87a195f0a3851fef825f14d8d4be8b9589accec8b4829c72c684a2d3c515d-2026-12-24-117072-overview.png
- <keep>/finds/after-pictures/FIX.1273/c5a6d49e8d39dd63f799dca773af11995b37eb93d68518231087ee9ccfde27d9-2026-12-24-117086-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
