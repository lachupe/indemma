# 0370 — Route new bugs and map edits by the evidence needed
Status: accepted, revised in part by 0521
Date: 2026-12-15   Decided by: the user (scope and order), Codex (tooling)
Tags: tickets, verify, acceptance   Tickets: FEAT.621

## Decision

New work declares the observable result and suitable checks before implementation. The landing sends only
visual checks to capture. Save a whole-room overview alongside the reported view when available. Ask for
more views if inconclusive. The saved pose is a way to find the original view, never proof in itself.
Follow ADR 0371 for independent review and ADR 0294 for a user decision without pictures.

Existing records without the verification field keep the old workflow. After bake reshaping, finish the
unfinished topics, supply missing textures and drive open bugs and map edits to zero in groups by shared cause.
The user makes the final check. The user also permits confident closure on those older fixes with a new ticket
if a defect resurfaces. Record the landed cause, affected tickets, evidence and residual uncertainty.
Do not claim a visual pass or user acceptance for a confidence-based closure. No bulk closure by age or by
mention in a commit. This limited legacy exception amends ADRs 0063 and 0064.

## Reason

The user reported slow, unreliable screenshot proofs and little experience replaying saved cameras.
A room capture cannot demonstrate a network stall, audio cue or build result. Retrofitting old tickets
would delay the backlog work and require details no longer available.
