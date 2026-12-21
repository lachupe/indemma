# 0405 — Board-started Claude workers run with a shell; the run time is their limit
Status: superseded by 0510
Date: 2026-12-16   Decided by: the user via the coordinator (the user's "You decide", 2026-12-16)
Tags: process, sessions, tooling   Tickets: FEAT.620

## Evidence
The user, 2026-12-16: "Something is wrong with claude sessions, they report they cannot run even bash".

The coordinator asked the user which tool list Claude workers should have (board message 2c8efcf8bc39, 2026-12-16):
seven of seven Claude workers that day came back without tested work. The user answered "You decide"
(11a05122654b). The coordinator decided that Claude workers keep Bash (f3abf6ccc146).

## Context
FEAT.620 (2513a4ec11) started Claude workers with Read, Glob, Grep, Edit and Write only and a 20-turn cap. No ADR
covered that choice. Without a shell a worker could not run tests, gates, `place_by_hand` or the board waiter, and the
Stop hook blocked its end while no waiter ran. FIX.798, FIX.800, FEAT.453, FIX.793, FIX.794, FIX.1172, MAPEDIT.1450
and FEAT.633 each ended at a checkpoint with no tested change.

## Decision
A Claude worker started by the status board runs in auto permission mode with Bash. Its limit is the board's run time
(30 minutes), the same as a Codex worker; there is no turn cap. Worker and coordinator runs that the board starts carry
`INDEMMA_WAKE=adapter`: the controller wakes them, so the hooks never ask them for a background `tools/status.py wait`.

## Why
A worker must run the checks its brief asks for (AGENTS.md, Verify). A worker without a shell can only hand back
untested edits, which cost a second session to finish.

## Consequences
Implemented by a7a8d86644 (landed with main 01f84270e6). The tool list and the wake setting live in
`tools/status_providers.py`, `tools/status_worker_run.py` and `tools/status_wake.py`; `tests/test_status_providers.py`
and `tests/test_status_wake.py` guard them. Workers still follow every rule of AGENTS.md (no bakes, slots, scratch
paths). The number of workers stays the user's Workers limit (ADR 0397, suspended by 0399).

## Sources
FEAT.620; commit a7a8d86644; board messages 2c8efcf8bc39, 11a05122654b, f3abf6ccc146, 54d86225d4ef (2026-12-16);
`docs/manual/status-board.md`.
