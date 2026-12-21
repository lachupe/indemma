# 0369 — Share spare scenery time across waiting queues without delaying play
Status: superseded by 0463
Date: 2026-12-15   Decided by: the user
Tags: perf, streaming, rooms   Tickets: PERF.112, PERF.117, PERF.118

## Evidence

On 15 December the user approved the [runtime order](../../plan/room-build-track.md#runtime-streaming).
The earlier PERF.112 audit found 123 zero allowances in 128 prefetch and roof calls. These
are missed opportunities. Some queues could have been empty.

## Decision

FrameBudget shares the time remaining after ADR 0364. A denied queue can reserve a turn
within a later allowance. Prefer nearby work and age continuing demand ahead of new work.
Release unused time to the following queues. Drop expired demand and stale predictions.
Never raise a gameplay limit or lower the frame rate to satisfy a reservation.

Keep the land and body room first in their existing traversal (ADR 0317). Aim for 1–3 ms
between yields. Share immutable side inputs and reuse likely models within memory limits.
Measure time without a turn, overruns and cache reuse alongside the observations in ADR 0363.

## Consequences

A reservation can reduce one early batch. Callbacks already running remain non-preemptible.
An offer measures the opportunity to work. A separate observation must establish when a
visible item was replaced. Thresholds and cost estimates are implementation choices.
