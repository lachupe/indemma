# 0116 — Text in the 3D scene stays small, constant on screen and short, and fades when far
Status: accepted
Date: not recorded   Decided by: the user
Tags: ui, hud, rendering

## The user's words
> like games do

(of nameplates over characters: short, small and unobtrusive, never scaling up to occupy the screen.)

## Decision
- Text that floats in the 3D scene (nameplates, and by extension damage numbers, status callouts, room labels) holds a roughly
  constant size on screen (scaled against camera distance), never a plain world-space `Label3D` that grows as the camera
  dollies in.
- It fades out or disappears once the camera pulls back far enough that the labelled thing is no longer the subject.
- Names are shortened rather than given in full.
- This applies to every new heads-up element without being asked again.

## Why
Not recorded beyond the quote.

## Consequences
Refines [0012](0012-muted-tolkien-art.md) ("Small restrained labels").

## Sources
The session notes (date not recorded); docs/decisions/current-project-decisions.md "Readability, discovery and figures".
