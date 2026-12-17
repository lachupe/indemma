# 0243 — A first start waits for the shipped kinds and its first view; kinds from earlier play compile after the view
Status: accepted, revised in part by [0271](0271-the-held-set-is-generated-from-the-game-s-catalogues-a-kind-drawn-but.md) and [0419](0419-every-drawn-shader-kind-compiles-before-the-player-enters-let-me-in-le.md) (every drawn kind holds the load)
Date: 2026-12-04   Decided by: the user (decision D2 of FIX.821's plan, asked in the Release build session)
Tags: start-up, render, perf   Tickets: PERF.18, FIX.821

## The user's words
D2 ("May kinds this machine met in earlier play stop holding a first start, and compile after the view instead?"),
2026-12-04: "Yes (Recommended)".

## Context
A start not proven warm (ADR 0242) held the load for every kind: 77 shipped, up to 256 recorded from this machine's
play; only the twins went after the view. On the test machine 349 kinds, "130 could not be made" every start: 112 of the
record's 199 kinds were ids of shaders made in code, hashes the next start cannot make again (FIX.821 P3).

## Decision
1. The kinds that hold a first start are the shipped ones (`data/render/warm_kinds.json`); the first view's own are held
   by the first view's hold as before. The twins, then this machine's recorded kinds (newest first), compile in the tail
   after the view (`ShaderWarmup.held_and_later()`, the one owner). The plain pass and `--warm-twins=held` hold them all.
2. A shader made in code is not recorded; a recorded kind that cannot be made is dropped from the record when met.
3. Online Play still waits for the whole pass, tail included (ADR 0209 item 3, ADR 0242).

## Why
A start's time went to kinds most starts never draw at once; the user wants the world ready, and a first view needs only
what it shows.

## Consequences
- Changes the accepted default-on pass (the user's yes of 2026-10-02 and 2026-10-09) in what holds the load, not in what
  is compiled.
- A cap on how many recorded kinds the tail takes waits for FIX.821's M3 measurement (does the memory scale with them).

## Sources
PERF.18, FIX.821; <storage>/fix821/WORKER-PLAN.md (P3, S2); src/runtime/render/shader_warmup.gd (held_and_later, note, forget).
