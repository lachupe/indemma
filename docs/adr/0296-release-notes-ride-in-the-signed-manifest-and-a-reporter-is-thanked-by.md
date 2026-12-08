# 0296 — Release notes ride in the signed manifest, and a reporter is thanked by name only if they opted in
Status: proposed
Date: 2026-12-08   Decided by: the user via the coordinator (the format); the credit name waits for the user's word
Tags: release, launcher, privacy, tickets   Tickets: FEAT.558, FEAT.559, FEAT.560, FEAT.561

## The user's words
> Build it, changes may be taken from the commit messages and tickets, but they should be adjusted once by you - not just plain tickets wording, but text accessible by most people with different background. Structure. Info with main topics + 'some small changes and bugfixes'. And then section with more detail explanation and exact list of things fixed, thought everything in plain english. In the end a section with mapedits closed in this iteration, praising main contributors. Do we have a char name in ticket report? Actually not just mapedit!, for the guy who reported ticket originally, mark the ticket and say thank you.

## Context
The launcher had no player-facing text about a release; CHANGELOG.md is for developers. A ticket from a player holds only a short install tag, not a name.

## Decision
1. A release's "What's new" is one file, `data/release-notes/X.Y.Z.md`, written by a person (the draft from `tools/release/notes.py draft` is input only), with the sections The main changes, In more detail, Thank you, in plain words and no ticket numbers in the text players read.
2. `build.sh --release=X.Y.Z` runs `notes.py check`; a missing file, the DRAFT marker, a TODO or a missing section stops the build.
3. The text is the manifest's `notes` field, signed with it; a delta manifest carries the new release's. The launcher shows the delta's, else the base's.
4. (Proposed, waits for the user) A player may set an optional credit name; it travels with a request and is stored in the ticket as `credit_name`. Notes thank a reporter by that name, otherwise "a player". No character name or install id appears in committed text without it.

## Why
The manifest is already fetched and verified by the launcher, so the text cannot be missing or altered while the update goes on. Names are personal data; an opt-in keeps AGENTS.md's privacy rule.

## Consequences
Every release needs its notes file before it builds. The Thank you section names no one until FEAT.559 is built. Player feedback inside the client and a "My tickets" view are separate designs (FEAT.560, FEAT.561) that need the requests Worker.

## Sources
FEAT.558, FEAT.559, FEAT.560, FEAT.561; tools/release/notes.py.
