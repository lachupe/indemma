---
id: "FIX.1645"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"scenario": "It asks again when free, or says how to retry."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1645-refix-1224"
worktree: "mume3d-refix-b"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-b", "branch": "fix/1645-refix-1224", "started": "2026-12-24T18:40:08Z"}
---

# FIX.1645 — Guild window stays on 'refused: busy' when opened right after Info
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: Click Info, then Guild at once: unchanged 14 s later. Reproduced three times on the stand-in.
Outcome: It asks again when free, or says how to retry.

## Acceptance

- It asks again when free, or says how to retry.

## Validation

A smoke of the reported case, then the stand-in play test.

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.

## Note 2026-12-24

fix/1645-refix-1224 @ 1155ec0151, pushed. A guild, shop or trophies window whose opening request is held back (gate shut or an operation running) now says it waits, asks once when free, and drops it on close (TradeWindows.ask_opening, TradeState.held_back). Gate unchanged. Unrun: all of it (no Godot, tests, import or gate; new check in tests/trade_windows_smoke.gd never ran, GDScript not parsed). Not handed over, not to be closed.
