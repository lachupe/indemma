# 0285 — A gate whose only reds are main's own passes a landing, and the landing names each one
Status: superseded by 0513
Date: 2026-12-07   Decided by: the user (in the Bake reshaping session, passed on by the coordinator)
Tags: landing, tests, process   Tickets: none

## The user's words
> 1 Land or merge asap, ignore red, fix them later.

Asked how fix/shell-joined-floor lands while its gate is red on checks main's own stored record is red on too (the three
rock-at-edge points of sloping_runs that wait for the per-storey plane): a landing-tool change that passes such a gate, or
hold the branch.

## Context
tools/land.sh took a gate only when tools/quick_gate.sh passed (status 0), in all three of its gate paths: `--no-tests`
reading the branch tip's gate record, the gate before or after the bake, and the gate after merging a moved main. The gate
record already split the reds into `new_reds` (main's stored result is green on them) and `shared_reds` (main is red on
them too), but a red main already had stopped a branch exactly like a red the branch brought.

## Decision
A landing takes a gate (tools/gate_results.py accept, the one rule) when its record passed, or when every one of these holds:
it failed on test reds alone (no other check failed: JSON, syntax, gdlint, .uid, the Python picker, a Python module), main's
stored result is known, no red is new, every red is one main's result has, the tree was clean, and the record is this gate's
(written after it started). Each such red is said on its own line in the landing log, every time: `ACCEPTED shared red:
<test> (main <sha>)`. Anything else stops the landing as before (exit 1, or 5 for a `--no-tests` record), with the reason.
No check is excluded and no gate record is edited by hand; a Python module's red is never shared (main's stored result holds
the map tier's tests only), so it still stops.

## Why
The user wants work landed now and the reds fixed after; a red main already has is not the branch's to fix before landing,
and naming it every time keeps it in sight.

## Consequences
tools/quick_gate.sh records `checks_failed` in the gate record; a record without it (written before this) never passes on
shared reds. tools/land_package.sh runs its gates through land.sh, so a package's land.log names the accepted reds too.
