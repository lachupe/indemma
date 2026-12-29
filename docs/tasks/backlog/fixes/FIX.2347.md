---
id: "FIX.2347"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2347 — The grey stone rim of the gate door swings open together with its planks
## Goal and scope

Request: found 2026-12-29 by Bugfixing on pictures (round three of FIX.2312, picture d); not reported by a player.
Outcome: only the leaf turns; the stone rim stays in the wall. The rim is part of the leaf mesh: assets/dungeonkit/gate-door.glb, node door. It serves every kit leaf without a model of its own: 784 ways (422 timber, 182 stone, 176 rock, 3 iron, 1 marble) and the portal leaves stone and iron.
Depends on: none
Constraints: needs another leaf model or an edited one, so the store and the user's yes for a store push; ask FEAT.739 (house kit) first, plain doors already wear a house leaf since c7bf621802, which may lower the count

## Acceptance

- An open gate door shows its frame in the wall and only the leaf turned.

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

## Decisions and evidence

29 Dec: cured by the house kit's change c7bf621802 (house leaves instead of the dungeon kit's gate-door): 0 leaves still use the model on that base. Left over: the unused assets/dungeonkit/gate-door.glb and its row in data/render/model_stand_ins.json. Close when c7bf621802 is on main.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
