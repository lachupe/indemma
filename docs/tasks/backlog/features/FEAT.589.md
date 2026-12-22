---
id: "FEAT.589"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.467"
closed: "2026-12-21"
---

# FEAT.589 — News reader: MUME's news posts read in a window
## Goal and scope

The user, 2026-12-09 (exact words, among questions about the HUD): "Reader of the news posts?"

MUME publishes its news as boards (the game's `news` command and https://mume.org/news/). A window in the game lists the
posts newest first, opens one to read, and marks what is new since the last look (kept per profile); a notice says when
a new post has appeared. Where the posts come from (the game's own board text, or the site) is the first design call.
No build before the user's word on priority.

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

## Superseded 2026-12-21 by FEAT.467

One long-text reader serves news and help. Audit 2026-12-21, reviewed by Fable.
