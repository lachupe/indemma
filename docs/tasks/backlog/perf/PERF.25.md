---
id: "PERF.25"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# PERF.25 — a review of every imported kit: what is used, what is loaded, what goes
## Goal and scope

Every asset pack under assets/ reviewed: which of its models the game uses (by the code and data that name them),
which it loads and when, and what can go. Models are loaded only when something names them (KitLoad, on demand), so an
unused model costs disk, the import and the store, not memory, except where a warmer asks for a whole kit:
KitWarmer.warm_kit() asks for every piece of NatureKit's PIECES (178 files, 7 MB) and, behind every other read, the town
pack's pieces. Example: the pirate kit (props/quaternius-pirate-kit, 73 uncompressed textures) is named by
src/runtime/rooms/ship_model.gd alone, a ship or a few boats.

## Acceptance

- A table per pack: models in it, models used, models warmed at start, size on disk and in memory.
- Unused models out of the import (or the pack), the store smaller; what a warmer loads whole is only what is used.

## Validation

The load test tour (PERF.1): the start's time and memory, the disk reads; quick gate.

## Decisions and evidence

The user, 2026-11-21: "we gotta do a review of all our imported kits ... Do we actually load the whole kit in the game?"
Licences and provenance stay as recorded (data/asset-provenance.json) for what is kept.

## Later findings (2026-11-21)

KitWarmer.warm_kit() asks for all 178 NatureKit pieces (7 MB) and the town pack's pieces at start: the whole of those kits
is loaded; other packs only by name.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: the per-pack table
Blockers / unverified: none

## Closing reason 2026-12-31

Overtaken: the game loads all shipped models at the start by decision (ADR 0404). The table per kit was never made. Open a new ticket for unused models if the load list proves costly.

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
