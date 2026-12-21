# 0453 — The world lives in packed columns and shared records behind the typed readers
Status: superseded by 0464
Date: 2026-12-21   Decided by: the user ("Ok, this may be done, centralized room data"), design by the Performance session
Tags: memory, perf, architecture, bake   Tickets: PERF.167, PERF.168, PERF.169

## Evidence
The user, 2026-12-21: "May we invent a nice optimal in memory structure for the world storage? Which would profit all access types we have?"; "Continue, do a proper study, do some performance tests with POC memory structures. Shall we go for rust? :)))"; on the results: "Ok, this may be done, centralized room data."

## Context
A start with everything prepared holds about 41 million allocations; a drawn one takes about 12 GB. Rooms and edges became row files in ADR 0310, but the room table, the walls' facts, the overlay and much of the land are still a dictionary a record. The study (`<storage>/perf/world-store-1221/STUDY.md`) packed two of them and rebuilt every record equal: the room table 475 MB to 21 MB, the walls' facts 652 MB to 90 MB, reads several to dozens of times faster.

## Decision
- A room has a number. A fact of every room is a packed column; exits, neighbours and targets are ranges into one packed list. Numbers follow the room id: numbering by place was measured and gave nothing.
- A record that repeats is held once, read-only, and pointed to by its number.
- Texts and rare facts stay in rows decoded on demand (ADR 0310). Geometry stays in tiles (ADR 0415, ADR 0428).
- What changes in play (discoveries, live edits) is a small layer over data that is never written.
- Readers ask typed functions. No layer rebuilds the old dictionaries: that is slower than today. Each table that moves deletes its old form in the same change.
- Room numbers live in memory and in exported files, never in a bake key, so a one-room edit costs what it does today.
- GDScript first. C++ only for a loop a trace names. No Rust: it measured in the same class as C++, which already builds for every platform we ship.
- Order: the walls' facts (runtime only), the room table (one bake), then the rest by measured size.

## Why
The memory goes into millions of small dictionary entries, not into data. The start's memory is what gets swapped out, and swapped memory was the largest stutter source in the logged play of 2026-12-17.

## Consequences
Extends ADR 0310 to the seed's rooms and to facts made at Loading. ADR 0404 and ADR 0428 stand: everything is still prepared and kept. The gain in the running game is not measured yet; each ticket records its own.

## Sources
PERF.167, PERF.168, PERF.169; ADR 0265, ADR 0310, ADR 0328, ADR 0404, ADR 0428; `<storage>/perf/audit-1221/REPORT.md`.
