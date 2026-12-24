---
id: "FIX.1272"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "North door at East Gate of Bree (120219) is unobstructed by terrain mounding"}
topic_plan: "self"
fast_check: "Focused bake/surround door-clearance rule test"
deep_check: "quick_gate.sh + bake + visual check"
implementers: ["agy-ca702afd"]
landed: "568bf8b6a059 2026-12-19"
requests: ["6c448bea8d8bba87af0d53f833b3b216"]
visual_proof: {"landed": "568bf8b6a059 2026-12-19", "scope": "19a36e3eda757f54c3cda3399601649751da854739d2f8e14f118877815beab0", "cameras": ["120219|3532.31:16.69:1284.39:1.9:38.1"], "pictures": ["<keep>/finds/after-pictures/FIX.1272/f5468f60c4079a517bc85fdb4553021d2310e343487492e513f7baf91b3c1966-2026-12-24-120219-player.png", "<keep>/finds/after-pictures/FIX.1272/62e3a91174b3fdb9d0ebbe373ba8af25ad1ac04b4865cebbad6fcbcdad560d89-2026-12-24-120219-side-north.png", "<keep>/finds/after-pictures/FIX.1272/71a83fc67da6347adfa74c3bae90a8d17886117611d4b18f5cfcd27f2e7385da-2026-12-24-120219-side-east.png", "<keep>/finds/after-pictures/FIX.1272/d266a55cc29353932eb35ede36a023ac94879a91dd1e001599a1b50e078fc688-2026-12-24-120219-overview.png"], "condition": "North door at East Gate of Bree (120219) is unobstructed by terrain mounding", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: 120219-side-north shows the north doorway fully clear with open ground in front, the earth mound that blocked the door in the request picture is gone, and 120219-player shows the doorway clear as well"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# FIX.1272 — Earth mound blocks north door at East Gate of Bree (120219)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- North door at East Gate of Bree (120219) is unobstructed by terrain/earth mounding.

Capture rooms: 120219

## Validation

- Focused bake/surround door-clearance rule test
- `tools/quick_gate.sh --landing`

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

## Player request
- Request `6c448bea8d8bba87af0d53f833b3b216` (2026-12-18T21:49:32.882Z, install `2d367134`), rooms: East Gate of Bree (120219)
  > door to the north is blocked

## Request picture

- `<keep>/finds/request-pictures/6c448bea8d8bba87af0d53f833b3b216.webp` (East Gate of Bree (120219))

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 6c448bea8d8bba87af0d53f833b3b216)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1272/f5468f60c4079a517bc85fdb4553021d2310e343487492e513f7baf91b3c1966-2026-12-24-120219-player.png
- <keep>/finds/after-pictures/FIX.1272/62e3a91174b3fdb9d0ebbe373ba8af25ad1ac04b4865cebbad6fcbcdad560d89-2026-12-24-120219-side-north.png
- <keep>/finds/after-pictures/FIX.1272/71a83fc67da6347adfa74c3bae90a8d17886117611d4b18f5cfcd27f2e7385da-2026-12-24-120219-side-east.png
- <keep>/finds/after-pictures/FIX.1272/d266a55cc29353932eb35ede36a023ac94879a91dd1e001599a1b50e078fc688-2026-12-24-120219-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
