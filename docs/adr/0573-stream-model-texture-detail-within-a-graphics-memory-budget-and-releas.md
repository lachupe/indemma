# 0573 — Stream texture detail and release unused Mobile shadows
Status: accepted
Date: 2026-12-27   Decided by: the user
Tags: memory, streaming, perf, models   Tickets: PERF.277, PERF.278

## Evidence
The user on 27 December requested dynamic texture streaming and dropping dedicated Mobile shadow meshes with shadows off. “Aim for below 3 GB while keeping visible characters at Medium and avoiding loading stalls.” Each preset must affect the textures loaded.

## Context
PERF.274 measured more than 4 GiB even at the previous Minimum settings. Fewer effects and fewer draws alone did little to reduce texture residency.

## Decision
Keep the model preload and no late model reads of ADR 0469. The game can keep picture data in RAM and change which mip levels are on the GPU. Give visible characters priority at Medium. Change the model detail limit with the graphics preset and keep custom choices separate. Avoid dedicated shadow meshes on Mobile when shadows are disabled. Keep other renderers' depth paths unchanged.

## Why
A 4 GB card needs space during startup, movement and changes of detail. Make requests for finer detail only when there is room to replace the current allocation.

## Consequences
The 3 GiB goal applies to the measured graphics footprint. It is not a hardware support guarantee. Check RAM, GPU allocation and frame delays together. Keep the existing model geometry and the room cache policy. The 27 December user request deferred geometry sharing.
