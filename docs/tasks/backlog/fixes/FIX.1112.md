---
id: "FIX.1112"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e14b7eb3093d 2026-12-12"
asked_user: "2026-12-16 e14b7eb3093d 1f5542dca0d1bf3a the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# FIX.1112 — Character creation: the body is chosen by the avatar picture only; drop the separate body arrows (old low-poly kit and other races' bodies show)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## The user's words (2026-12-12, offline character, after v0.2.0)

"Body selection for at least the offline character offers bodies that should be long gone from the game.
Some old low poly kit.
They appear on the right, when you keep clicking on body right button.
Also, there appear bodies that belong to beorning for example, when I picked the face below.
ACTUALLY the body selector should be gone. You select body by picking the avatar icon - they are linked.
When you click left & right down below left, where the avatars are the body should also update.
Right now it only updates on click on avatar"

## Wanted

1. Remove the body arrows: the avatar picture is the one choice, the body follows from it (one owner of the avatar -> body link).
2. The avatar row's left/right arrows change the shown body at once, as a click on an avatar does.
3. No body the game no longer ships (the old low-poly kit) and no other race's body is offered: the offered bodies come from the avatars of the chosen race only. A test that every offered body is a shipped one of that race.
