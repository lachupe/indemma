# 0575 — Adapt GPU detail to the active card and available shared memory
Status: accepted
Date: 2026-12-28   Decided by: the user
Tags: memory, streaming, perf, graphics   Tickets: PERF.292

## Evidence
The user requested budgets based on the actual device and current availability, flexible sharing between categories and Medium visible characters. Asked whether a room cache may exceed 8 GiB, the user said “Yes, let available RAM and explicit user limits decide”.

## Context
The same graphics memory capacity can accompany very different GPUs, CPU resources and host memory. Integrated graphics use the same physical RAM as room caches and model data.

## Decision
Start the Auto calculation from Full and apply known constraints before loading. Retain the fragile-device rules and the fallback for unknown hardware in ADR 0465. The game may refine an untouched launcher preview on that launch when the active device supplies a missing memory reading. Keep explicit choices. Track requirements and cost drivers per setting. Distinguish measured, estimated and unknown costs.

GPU admission uses current demand, the active device's capacity and driver allowance where readable. Reserve headroom and prioritise visible character detail. Scenery can borrow the remaining space. Keep the CPU source images and preload rule of ADR 0573.

Replace the fixed room-cache bounds and preset limits of ADR 0469 items 6 to 9. Use a share of available RAM above a safety margin. Include only the category's own reclaimable bytes in its calculation. On shared graphics leave room for both CPU and GPU growth. Re-evaluate, shrink under pressure, and respect explicit limits.

## Consequences
No room-cache ceiling is implied by choosing a graphics preset. A limit already saved remains effective. Cached model sources, pinned rooms and required rendering allocations can still exceed available memory. Hardware support requires testing on the target device.
