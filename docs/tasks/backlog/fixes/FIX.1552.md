---
id: "FIX.1552"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No rule names lily_large or lily_small; lilies and the pool stand the white water lily bed, its pads read green in the game's colours, and a flat plant changes level by its longest side"}
worker_size: "medium"
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "far_levels_smoke"
requests: ["FEAT.113"]
implementers: ["Vegetation"]
landed: "0236f2a8a3b0 2026-12-24"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1552 — Water lilies are toy trays: replace both with a real lily bed
## Goal and scope

Request: the user, 2026-12-23, on a comparison picture of our lily_large and lily_small: "This has to go though. What is it??"
Outcome: both Kenney pads leave every rule and the release. The rules `lilies` and `pool` stand one bed of white water lilies (tevy `water-lily-pads`, CC0): 1.3 m wide in `lilies`, small enough to lie inside the rock rim in `pool`.
Colour: in the game's muted colours the new pads turn almost black (sheet lilies-near.png), so they get a lighter green of their own.
Levels: the switch reads a model's height, so a bed 5 cm high would always show its far card. Flat plants switch by their longest side, as one general rule in `NatureMeshes.lod_keys`' caller, never a case for lilies.
Scope: only the lilies. The other small plants of FEAT.113 wait for the user's answer. Needs a bake.
Source: <storage>/topics/vegetation-1221/small-plants/PROPOSAL.md

Depends on: fix/1544-three-bushes-out-1223 (the branch stands on it). The colour waits for FIX.1554 (Graphics).
Constraints: ADR 0012, ADR 0212.

Fact and owner: new: plant.level_switch

## Acceptance

- No rule, release list or stand-in names lily_large or lily_small.
- Rooms with lilies show a bed of round pads with white flowers lying on the water; the pool shows a smaller bed inside its rock rim, dyed when murky, none when frozen.
- A flat plant changes level by its longest side, a tall one by its height.
- The user sees it in the game before it is called done. Its colour is FIX.1554.

## Validation

far_levels_smoke, props_smoke, meshy_looks_smoke, prop_floor_clear_smoke. A picture of one lily room and one pool, close and at the high view.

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

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
