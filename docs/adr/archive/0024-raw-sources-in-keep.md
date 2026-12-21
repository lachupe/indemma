# 0024 — Raw model sources, rejects and big files live in keep/, never in the store
Status: superseded by 0485
Date: 2026-10-22   Decided by: the user
Tags: models, store, assets

## The user's words
Not quoted; relayed by the ThinkPad session as the user's rule on 2026-10-22.

## Context
mume3d-store's git reached 4.5 GiB after readings runs, height-field data and all Tripo jobs were pushed.

## Decision
Raw Meshy, Tripo and picture sources, rejects, shortlists, split models and any file over 95 MB live in `keep/` beside the
checkouts; nothing there is deleted. The store gets only what a catalogue names (no `push --all` of raw folders).
The user syncs keep/ by hand as archives.

## Why
Raw sources grew the store's history past its limit.

## Consequences
One store history rewrite was deferred by the user until both machines hold keep/ (a "may be": ask again first).

## Sources
The coordinator's notes, 2026-10-22; AGENTS.md "Integrate".
