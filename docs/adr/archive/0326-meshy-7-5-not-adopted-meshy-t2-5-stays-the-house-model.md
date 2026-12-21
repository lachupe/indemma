# 0326 — Meshy 7.5 is not adopted; meshy-t2.5 stays the house model
Status: superseded by 0484
Date: 2026-12-11   Decided by: the user (the coordinator reading the blind test)
Tags: models, meshy   Tickets: none

## The user's words
> BTW about the meshy test - about everywhere i liked B more. Which one was it? What are the settings?

> I did not check the last two to be honest. This would mean - i did not really notice any difference

## Context
A blind test of six east-temple models: each made once with the house settings (meshy-t2.5, meshy-n1 paint, 3000
triangles; the temple 6000 with PBR) and once with meshy-7.5 (image to 3D from the same picture, 3000 triangles,
triangle topology, remeshed, textured, 2K colour, no PBR; the temple 6000). Sheets showed A and B side by side, the
side drawn at random per pair. The user judged the first four; B was 7.5 for the bell and the stair and t2.5 for the
column and the grave panels: 2 to 2.

Measured on the finished models (Blender, same rig): 7.5 gives many more loose parts and open edges at the same
budget, for example the marble desk 838 parts and 4078 open edges against 110 and 1755, the grave panels 510 and
3078 against 68 and 1506.

## Decision
New models keep the house settings (meshy-t2.5 with meshy-n1 paint, caps by ADR 0078). Meshy 7.5 is not used for
props or places.

## Why
No difference the user saw (a 2 to 2 split from someone who picked B everywhere), and 7.5's meshes are more broken
up at the same triangle budget.

## Consequences
tools/meshy/meshy.py keeps meshy-t2.5 as its default. A later Meshy model gets the same blind test before any switch.

## Sources
The study: indemma-knowledge `readings/meshy-7.5-comparison-2026-12-11/` (blind sheets and the measurements).
