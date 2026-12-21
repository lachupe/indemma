# 0151 — A model named by hand for a room is drawn as told; the land is shaped to fit it
Status: accepted
Date: 2026-11-28   Decided by: the user
Tags: models, placement, land, bake

## The user's words
> YES, or the model we specifically render for this place.

(Answer to: should a model named by hand for a room always be drawn as told, with the land shaped to fit it?)

## Context
Fit rules (slope, footprint, clearance) sometimes refused a hand-named model and the room got a stand-in or nothing
(MAPEDIT.229, `storage/blocks-1128/MAPEDIT229-fable.md`; review in `docs/tasks/review/asset-management-2026-11-28.md`).
See [0133](0133-model-variety-stable-per-place.md), [0146](0146-a-house-socket-is-the-land-levelled-under-the-model.md).

## Decision
A hand model row is authoritative. The room draws that model, or the model specially rendered for this place. The fit
rules shape the land (socket, levelling, clearance) and never refuse the model.

## Why
The user: the hand row says what stands there.

## Consequences
Extends [0146](0146-a-house-socket-is-the-land-levelled-under-the-model.md) from houses to every hand-named model.
A model that cannot fit even after shaping is reported (see [0152](archive/0152-an-unplaced-installed-model-is-reported-not-blocking.md)),
not dropped.

## Sources
MAPEDIT.229; docs/tasks/review/asset-management-2026-11-28.md; the coordinator's notes, 2026-11-28.
