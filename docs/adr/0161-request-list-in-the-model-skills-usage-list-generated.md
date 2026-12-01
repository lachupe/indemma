# 0161 — The request list is the one wish list and every model skill moves its row; the "built, not used" list is generated
Status: accepted
Date: 2026-11-28   Decided by: the user
Tags: process, models, skills   Tickets: asset-management review 2026-11-28

## The user's words
> The unused models list might ok to replace, we should have an asset list somewhere else, automated, anyways

> But tue requests list must be part of skill request model, skill use and import model and generate model etc

> If i write in a mrequest that we need a model here, this causes request linked ro the ticket, by a skill
> Then this leads to creation, processing or a ticket, import, etc

## Context
The asset-management review (docs/tasks/review/asset-management-2026-11-28.md, "Decisions for the user", the third) asked whether the two hand-kept lists,
docs/model-requests.md (wanted, not built) and docs/model-usage.md (built, not used, last counted 2026-11-07), could be replaced by
lists the tools print. Only two of the eight model skills mentioned the request list, so its statuses drifted.

## Decision
- docs/model-requests.md stays the one wish list. Skill request-model adds a row and names the order of statuses; each model skill
  (picture-batches, create-models, tripo-bodies, import-meshy-kit, place-assets; fix-models and rig-and-animate add notes) moves the
  row at its step, on the same branch as the step; the coordinator sets `landed`.
- A ticket (a map edit or feature) that asks for a model gets its row through request-model, linked both ways (`Waits on model:`
  in the ticket); the open rows are the model queue; once installed, place-assets puts the model in that ticket's room and the
  ticket goes on to the gate, the package and its pictures.
- docs/model-usage.md is replaced by an asset list the landing generates after each release bake (every installed model, what
  places it, rooms drawn), never edited by hand; the landing summary prints its change since the last release. Until that lands,
  model-usage.md stays as it is.
- No credits are recorded per model (review decision 4: "No"); the user backs up the paid sources by hand (decision 5).

## Why
A wish list only stays true if the steps that change a model's state also change its row; a hand-refreshed count was three weeks
stale.
