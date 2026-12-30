---
id: "FIX.2437"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2437 — Leaves of ordinary room doors open toward the character, not away as the rule says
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

## Cause and way to fix

30 Dec, House kit, by code reading, not yet seen in play: door_state.gd's rule is that a door opens away from the character. WayObject.swing() calls WayLid.swing_leaves() without `away`, so the leaves it hangs always swing into their own room; from 111188 looking north both stand edge-on before the arch like two posts (storage/rented/results/main-1230-003054-423617/pics/2288.png). Hatches, up and down doors, gem gates and house-model leaves follow the rule. Way: give WayObject's leaves the same `away` from DoorState, both copies of the door; room across needs space for the leaf. Client only, no bake. After bake1230e has landed (it changes way_object.gd). Pictures before and after of a plank door, a gate and a hidden-door leaf; first visible change gets the user's look.

## Cause and way to fix

Picture tool (#doors open): a first try is commit 4b0ba3e222, taken back out of fix/2288-doorway-posts-1230; its check in capture_console_smoke fails (the door does not swing away). Redo it with the doors themselves.
