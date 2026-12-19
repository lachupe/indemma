---
id: "FEAT.686"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.686 — Request pictures show the whole screen, HUD included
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

## The user, 2026-12-20
- "Can we enable HUD for screenshots? Quite some bug reports will be about HUD." (FIX.1269's report picture had no log window in it.)
- Asked how (FEAT.363 left the HUD out for privacy: chat, tells, log in the upload), the user chose **whole screen**: the
  picture is exactly what the player sees, HUD and text included. The picture popup says it shows the player's windows and
  chat; Ask / Always / Never stay. This replaces FEAT.363's "3D view only (no HUD windows, no chat/log text: privacy)".

## Scope
- src/runtime/features/request_picture.gd (grabs a SubViewport of the 3D camera only) → grab the root viewport's texture
  as shown, taken when the request command was typed, before the popup is drawn; keep the size cap and WebP encoding.
- RequestPictureDialog words: say the picture shows the whole screen, windows and chat included.
- tests/request_picture_smoke.gd: its "no HUD in the grab" check turns into "HUD in the grab"; finds_share comment and
  FEAT.363's design line updated.
