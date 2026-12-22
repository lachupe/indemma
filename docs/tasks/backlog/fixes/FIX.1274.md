---
id: "FIX.1274"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No unwanted crystal clusters appear in Felak Barazinkheled (33) or similar dwarf halls"}
topic_plan: "self"
fast_check: "Focused prop/crystal placement rule test"
deep_check: "quick_gate.sh + bake + visual check"
landed: "9e300a2672d2 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 3e661500 (Antigravity subagent)", "day": "2026-12-19", "sha": "9e300a2672", "verdict": "land", "check": ["test_props_bake.py", "test_props_sky_layer.py"], "source": "reviewer's own transcript, Antigravity session 3e661500 (verdict PASS); it judged the diff of 9e300a2672, compared line by line on 2026-12-22", "landed": "9e300a2672d2 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["c53e824b44415fe14dcfbf107497ad16"]
visual_proof: {"landed": "9e300a2672d2 2026-12-19", "scope": "78be99931634006dd9fe3d453cd937e91e46ea619108453866fe1f0b8b13a224", "cameras": ["33|150.75:-4.72:5.1:16.5:20.9"], "pictures": ["<keep>/finds/after-pictures/FIX.1274/04a2e2d9db6c496ac70bf6bebb06e34955d8f19f91b2293bfd7fbd26d18bbcdf-2026-12-22-33-player.png", "<keep>/finds/after-pictures/FIX.1274/f913e4de9e76568e9b518b954e6e140f04595855e64eec72b4f9020d99d52e55-2026-12-22-33-overview.png"], "condition": "No unwanted crystal clusters appear in Felak Barazinkheled (33) or similar dwarf halls", "head": "f8f05de054525a51b6ecc9060fa08fe56ebda73f", "reason": "yes: from the player's camera at Felak Barazinkheled 33 the three white crystal clusters are gone and the whole visible floor is clear (fix1274.png, release v0.3.0, independent verifier); whole-room view fix1274-whole.png: no crystal in the room or in the hall to the west"}
closed: "2026-12-22"
---

# FIX.1274 — Crystal clusters still appear on floor in Felak Barazinkheled (33)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Unwanted crystal clusters no longer appear on the floor in Felak Barazinkheled (33) or similar dwarf halls.

Capture rooms: 33

## Validation

- Focused prop/crystal placement rule test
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
- Request `c53e824b44415fe14dcfbf107497ad16` (2026-12-18T22:46:25.573Z, install `10947ad3`), rooms: Felak Barazinkheled (33)
  > I thought this crystals were gone

## Request picture

- `<keep>/finds/request-pictures/c53e824b44415fe14dcfbf107497ad16.webp` (Felak Barazinkheled (33))

## Independent review 2026-12-19 · 9e300a2672 · fresh reviewer 3e661500 (Antigravity subagent)

- reviewer: fresh reviewer 3e661500 (Antigravity subagent)
- day: 2026-12-19
- sha: 9e300a2672
- verdict: land
- check: test_props_bake.py, test_props_sky_layer.py
- source: reviewer's own transcript, Antigravity session 3e661500 (verdict PASS); it judged the diff of 9e300a2672, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request c53e824b44415fe14dcfbf107497ad16 (<keep>/finds/remote/records), room 33, camera pose 150.75:-4.72:5.1:16.5:20.9, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing 9e300a2672d2 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests c53e824b44415fe14dcfbf107497ad16)

## Verification 2026-12-22: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1274/04a2e2d9db6c496ac70bf6bebb06e34955d8f19f91b2293bfd7fbd26d18bbcdf-2026-12-22-33-player.png
- <keep>/finds/after-pictures/FIX.1274/f913e4de9e76568e9b518b954e6e140f04595855e64eec72b4f9020d99d52e55-2026-12-22-33-overview.png
