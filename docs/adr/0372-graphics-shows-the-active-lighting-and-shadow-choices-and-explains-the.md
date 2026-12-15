# 0372 — Graphics shows the active lighting and shadow choices and explains their cost
Status: accepted
Date: 2026-12-15   Decided by: the user
Tags: rendering, settings, perf   Tickets: FEAT.625, FEAT.624

## Evidence
Advanced Graphics, 2026-12-15, on lighting and shadows, “Try to review and bring them together. Also with understandable and coince graphics settings and understandable impact on performance”.

## Context
The atmosphere pass could override terrain lighting and ambient occlusion after the individual controls had been read. Switching to a cheaper preset could leave bounce lighting active.

## Decision
Lighting and shadow settings must agree with the running renderer. Explain the visible result and relative cost concisely. Make dependencies and unavailable effects clear. Check presets and transitions alongside individual effects.

## Why
A player needs to know which setting will improve the picture and which to lower to regain performance.

## Consequences
Keep explicit preferences and the shadow cascade option (ADRs 0031 and 0258). Measurements describe their tested workload. The advanced graphics epic contains proposals for further experiments.
