# 0364 — Give commands and text first use of each frame and pace scenery for combat
Status: superseded by 0463
Date: 2026-12-15   Decided by: the user
Tags: perf, input, streaming, combat   Tickets: PERF.112

## The user's words

> Ok, go for the adaptive budget too. Make sure networking and text rendering always have priority, especially in combat.

## Decision

After the link polls, apply queued transcript changes and refresh the action facts before
spending time on scenery. This includes model delivery, which used to run on process_frame
ahead of the link. Retain the embedded transport thread and the player's frame rate setting.

During play the standing bonus of ADR 0325 decision 1 yields to input, output, network
backlog, combat and reported enemy players. Reduce the allowance immediately. Allow time
for a quiet period and increase gradually after pressure clears. Keep the existing offline
policy and arrival read order. The player can be stationary and fighting at the same time.

FrameBudget owns frame.stream_slice. PlayPacing uses the current session's signals, independent
of the visibility or refresh interval of Frame times. The initial limits are engineering choices,
recorded in docs/current/performance.md for comparison with the release traces of ADR 0363.

## Consequences

Under sustained pressure detail can arrive later. A deadline prevents starting more work.
An individual job in progress, rendering itself and the time before Godot handles an event
can still delay the user. No frame rate or end-to-end latency is guaranteed.
