---
id: "FIX.2291"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
landed: "5c6abc8295a9 2026-12-29"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2291 — A tall model that loads late around the player stays closed, or keeps the size of its stand-in
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-P2D-1, storage/topics/house-kit-proofread-1229/findings.md); by reading, not seen in the game.
Outcome: when a prop is swapped for its real model, the list of shells round the player and their boxes are made new, and a shell that was open stays open.
Depends on: none
Constraints: client only, no bake

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A prop swapped for a tall shell is opened round the player without another step (red before).
- An opened shell that is swapped stays open; its box is the new model's.

## Validation

A smoke on WindowRoofs and MapProps.redress().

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

## Taken

House kit, with HKP-P2E-1/2/3/6, branch fix/fade-owner-1229.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
