# 0027 — After a landing, the user's own checkout is brought current
Status: superseded by 0515
Date: 2026-10-25   Decided by: the user
Tags: process, landing

## The user's words
> Always execute the store pull when you push stuff to main and say its in my mume3d folder

## Decision
After anything lands on main, the user's own mume3d checkout is updated (pull, store pull, native rebuild when native/
changed, import) and the user is told it is there. Its branch and dirty files are never touched.

## Why
The user reviews on that checkout; a stale store or native library gave errors and red tests.

## Consequences
`tools/land.sh` does it; after any other landing run `tools/sync_checkout.sh`. AGENTS.md principle 6.

## Sources
The coordinator's notes, 2026-10-25; AGENTS.md "Principles".
