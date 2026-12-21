# 0362 — Bake steps consume changed keys and restart independently
Status: superseded by 0458
Date: 2026-12-15   Decided by: the user
Tags: bake, perf, architecture   Tickets: PERF.79, FEAT.517, FEAT.586

## The user's words

> My original idea was to provide a sort of change queue between steps.
> So that each next step KNOWS what to do based on the previous steps outputs.
> No scanning, no recalculating to find out that something did not change etc

> TO reduce code dependency - try to keep the calculation code to that one folder only. I am not eve sure about change detection, input putput handling code. Tools code for sure is out.

> Steps must be restartable. If I want to, i have to be able to just say - recalculate step (or from step) X

> The code changes and what they trigger. My proposition - nearly completely independent folders.

> This path only calculation shouldn't make the full map re-layout much slower though

## Context

Moving one room for MAPEDIT.1328 resized its containing space. The layout changed 56 room records.
The edge rules already reused almost every room decision, yet handed 343,254 pieces back to storage.
A change to the face cache key also reached geometry consumers when no answer had changed.

## Decision

Ingest source files once per run. Each consumer owns a cursor. Read the additions, replacements and removals
since that cursor. Index dependencies so a change can find its readers directly. Account for absence, neighbours
and old and new membership. A producer commits its results, dependency updates and cursor together. A partial
checkpoint can preserve work while the previous completed cursor still identifies what must be consumed.

On unchanged input, decide to skip before starting the transformer. On edits, feed the affected calculations
and propagate only changed payloads. Scope a file dependency to the file the consumer uses. Keep receipts,
diagnostics and scheduling state private. A genuinely global dependency must be named and justified.

Keep the calculation in the step's folder. Keep orchestration and storage out of calculation keys. Move any
calculation still in a tool into its owner before dropping its dependency. A tool edit alone should cost no bake.

Test code edits separately from data edits. In ADR 0324's recorded code, keep the calculation and its
executed dependencies, including helpers called through the runner. Skip the runner itself. A calculation
whose inputs are already fully keyed may stop recording callers at its own entry file. Check both the full
recalculation time and the cost of a single edit against the same map.

Support ordinary resume, forced recalculation of a single step and forced recalculation of a suffix. Keep
unrelated completed work. Validate prerequisites before forgetting results. Recalculation ends before placement
or publishing.

## Why

The user wants the previous step to tell the next one what to do and wants to reduce code dependencies.

## Consequences

This refines ADR 0256 and ADR 0355. PERF.79 tracks the conversion. Measure the records visited, work scheduled,
outputs offered and actual payload changes separately. Check an edit, its undo, deletion, interruption and
unchanged replay against clean results. A warm run scanning a table to select its work still needs conversion.

## Sources

User conversation on bake reshaping, 2026-12-14 and 2026-12-15. PERF.79 covers replay, FEAT.517 covers
piece ownership and FEAT.586 covers the Python bake. See `bake/recipe.py` and `bake/step_folders.py`.
