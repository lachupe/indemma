---
name: indemma-request-model
disable-model-invocation: true
description: >-
  Ask for a Indemma model that does not exist yet, or check and move a model wish: add its one row to
  docs/model-requests.md (the request list), find whether it is already wanted or built, and read or set its status.
  Use for "we need a model for X" (also inside a map-edit or feature ticket), "request a model", "is a model for X wanted or made", "what models are wanted",
  "which requests are open", or before writing a picture batch, a Meshy or Tripo job for something no row names.
---

# Request a model

Runs: this session (the session's model) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

The list: docs/model-requests.md, one row per wanted thing, the only wish list (no second list in a ticket, a handover or a
chat: a wish there links to its row). Steps and statuses: docs/current/model-process.md, "The steps and statuses".

1. **Reuse first** (the user's rule): run `tools/assets.py find WORDS --sheet=OUT.jpg` on the test machine (`keep/` is there) and look at
   the sheet before proposing any new model. It searches everything ever generated (Meshy, Tripo, Hi3D, pictures never made into a model) by what
   each one shows, with its state and what uses it, then the installed pieces, the library's files and the request list (ADR 0197, ADR 0540). Try the
   ordinary words and the wider one (trout, then fish): file names do not say what a body is. Already built: no row; use place-assets. Already wanted: link
   the existing row in your ticket and add your rooms to its "For" cell. A new row: `tools/assets.py request THING --for=PLACE --ticket=TICKET [--importance=P1] [--class=module]`
   (it finds first and refuses a second row for a thing). To keep an installed model released for a use not yet drawn:
   `tools/assets.py reserve PATH|FOLDER --for=PURPOSE` (ADR 0197).
2. **Add one row**: thing id (`building:`, `module:`, `prop:`, `creature:`), what it is for (place and rooms, the game's own
   words), the ticket that asked for it (a map-edit or feature ticket; the ticket gets a `Waits on model: <thing id>` line) and the integrating session, importance (P1 needed by a running ticket or seen in 300 or more rooms; P2 50 to
   299 rooms or soon; P3 the rest), status `requested`, prompt (empty until the batch), triangle class. Tell the coordinator.
3. **Each row moves with the skill that does the step**, on the same branch as the step:
   `requested` → `picture` (indemma-picture-batches, once the picture is in the inbox and checked) → `modelled` (indemma-create-models or
   indemma-tripo-bodies, after the review says good) → `installed` (indemma-import-meshy-kit or the install step) → `placed` (indemma-place-assets,
   once a rule or hand line names the piece) → `landed` (the coordinator, after the user saw the look).
   The installed file is named after the mob, notable or place the row is for (`tools/made_for.py name KEY`; a creature is
   bound to its mobs at install, ADR 0254), never a loose description: Sable_Steed and Blow_Fly lost their targets.
   Side exits, with the reason in the cell: `rejected` (files kept in `keep/`, listed for a redo), `superseded` (by the row it
   names), `pack-covered` (an existing model fits). indemma-fix-models and indemma-rig-and-animate keep the row's status and add what changed.
4. **From the request to the room**: the open `requested` rows are the model queue, taken by importance (indemma-picture-batches, then
   indemma-create-models or indemma-tripo-bodies, then the install); when a row is `installed`, indemma-place-assets puts it in its ticket's room and the
   ticket goes on to the gate, the package and its pictures. A row never starts paid work by itself: indemma-create-models prices it and
   the user says yes.
5. Built but not used is not kept by hand: the asset list `tools/land.sh` generates after each release names the installed pieces no
   room draws (`python3 tools/asset_list.py unused`; `piece NAME` for one piece's rooms). Check it in step 1 before asking for a model.
