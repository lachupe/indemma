---
id: "FEAT.456"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.456 — One line engine: recognise MUME's messages, the player's rules (#action, #gag, #highlight, #print, route), and every destination (Log, Transcript, combat, notifications, affects, sound)
## Goal and scope

The user, 2026-12-02 (the "merging" of the client track): "we have a ticket and topic about gag, this log library, highlights
library - like 3 different solutions, mostly with the same goal - removing, categorizing, routing and highlighting input of the
mume. right? So this needs one and the same engine - actually a client engine. It's #action, #highlight, #gag, may be #print ->
show in log, transcript, combat, low notification panel, affects notification panel etc. All the different built-in messages,
like spells. All the cool notifications, like "You gain a level!" -> notification (and sound effect) All this needs to be
processed by one central library. We need to unite the data we collected as well. With modern UI we are building in mind"

Today, side by side: MMapper's Log ranking (indemma-libs mumetext/mumeproto, 1738 shipped rules), the client's #action/#gag
(CommandEngine, ADR 0156), the Highlights (HighlightList on ADR 0001's engine), MMapper's message recognisers (combat, affects,
level, weather, shop, guild packages) and the HUD's destinations each fed its own way.

The user chose (2026-12-02, asked by the Release build session): the engine lives in indemma-libs (C++), one engine shared by
the built-in core and a separate MMapper; the client language's rule files feed it. First a study, then an ADR proposal for
the user to accept; nothing built before.

## Acceptance

- The study maps every recogniser, rule set, rule syntax, data file and destination, with file paths and counts.
- An ADR proposal: one pipeline (recognise -> the player's rules -> destinations), one rule syntax, one catalogue of
  shipped messages, where each piece lives, and the migration in steps that each land on their own (no two systems
  side by side at the end of a step that replaces one).
- The user accepts or changes it before any build ticket starts.

## Validation

The study and the ADR proposal read by the user.

## Decisions and evidence

- 2026-12-02, the user: the engine lives in indemma-libs (C++), shared by the built-in core and MMapper.
- ADR 0001 (gags in a client C++ engine; "moving all Line rules into the client is a later step") and ADR 0156 (#gag is an
  #action) are the starting point; the new ADR supersedes what it changes.
- 2026-12-02, the user: "There is no need to repeat powwow patterns, take a look at mumecockpit or mudlet too. This were
  two modern and popular solutuons". Read from source (<storage>/line-engine-1202/modern-clients.md): ADR 0213 item 2 now
  takes Mudlet's rule record and tt++ patterns, fan-out actions, display-copy-only edits.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: branch feat/line-engine
Implemented: the study (<storage>/line-engine-1202/study.md) and ADR 0213 (proposed): one LineEngine in mumeproto, one rule syntax
  (the client language's), one catalogue, the client runs and shows, sound a destination; six steps, about 5-7 session days
Validation: the user reads ADR 0213
Next action: the user accepts or changes ADR 0213; then step 1 as its own ticket
Blockers / unverified: none
