# 0361 — Try native unpacking for room tile meshes
Status: accepted
Date: 2026-12-15   Decided by: the user
Tags: perf, native   Tickets: PERF.113

## Decision

The user, on the proposal to try C++ for the remaining runtime work after moving static work to bake

> Ok, go for it.
>
> and lets try the C++ part too

Trial the numeric mesh unpack in the existing Fast rooms extension. The tile reader still owns the
format, validation and script fallback. Test both against the same packed batches. Existing builds
without this method can still load the world. Dressing needs only the record prefix and placements.
Keep the current cache, thread pool and scene attachment path while measuring the effect on arrivals.

## Evidence

PERF.113 records the paired timings and full stored-world comparison. Evaluate frame times and nearby
detail readiness separately. A faster unpack alone cannot establish that an arrival is faster.
