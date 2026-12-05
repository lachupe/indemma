---
id: "PERF.51"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.51 — Profile editor: shader compilation blocks the rendering on Windows (the figure preview compiles on demand)
## Goal and scope

The user, 2026-12-05, on the published v0.0.1 on their Windows machine: "On the windows machine shader compilation
sometimes heavilly blocks the rendering in profile editor."

The profile editor's figure preview draws bodies, hair, clothes and gear whose materials are not in the warm-up's held
set, so each new pick compiles its pipelines on the render thread and the window freezes. Part of PERF.50 (blocked frame
time under 15 ms; FrameBudget is the one owner) and of the start-up track (FIX.821 keeps the world built behind the start
window; PERF.39 found the stalls are the driver's pipeline builds, and that most materials are made in code by
MaterialLibrary, outside the shader baker's set).

Remove the class: every material the profile editor can show is compiled before its window opens (in the start-up
warm-up, behind the logo screen, ADR 0209), or a preview swap waits for its pipelines off the render thread and shows the
old look until then. Never a frozen frame.

Fact and owner: the warm-up's held set (look up with `tools/facts.py who warmup`); the editor's preview is a reader.

## Acceptance

- Picking through every body, hair, clothing and gear option in the profile editor on a cold shader cache gives no
  frame over the PERF.50 limit.
- A check lists the materials the editor can show and fails if one is outside the warm-up's set.

## Validation

A perf run of the profile editor on a cold cache (Windows build or Wine), the frame times before and after.

## Decisions and evidence

- PERF.39 (shader-baker trial, 2026-12-05): driver pipeline builds; baked set covers about 10 of 52 scene shaders.
- Route: m821's start-up work (FIX.821, PERF.50).

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none
Implemented: nothing
Validation: none
Next action: list the profile editor's materials against the warm-up's held set on a cold cache
Blockers / unverified: none
