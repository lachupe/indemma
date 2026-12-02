---
name: indemma-intake-requests
description: >-
  Pull new players' requests (map edits and finds) from the Cloudflare requests Worker, assess and categorize them, file
  them as tickets, and for requests not from the user prepare a review page with their screenshots for the user to decide.
  Use for "pull tickets", "new requests", "check cloudflare", "#createticket", "player requests", or at the start of a
  coordinator's day.
---

# Intake of requests

Runs: this session (the session's model) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Tool: `tools/finds.py` (its header has every command); intake rules: docs/current/mapedit-process.md, step 1-2. A request never
becomes a ticket by itself (the user, 2026-11-07: "I would like the mapedits to go through your control first").
1. `python3 tools/finds.py pull` (stores finds, clears requests already filed, fetches the pictures on the test host), then
   `review` (arrival, install tag, rooms, words).
2. Assess each: is it a real defect or wish for the map; which category (map edit, bug, model wanted, feature, finds of
   another kind); which goal it serves (docs/plan/goals.md); a duplicate of an open ticket (`task_index.py find "words"`).
3. Requests from the user's own install: file directly, `accept ID,ID --write` (it reads each picture into the ticket and keeps the picture for good in keep/finds/request-pictures/<ID>.webp, named under `## Request picture`; FIX.791, the user: "keep the screenshots with the tickets for later use"), set
   priority by skill indemma-prioritize; a model wish goes through skill indemma-request-model.
4. Requests from anyone else: do not file yet. Make a review table (id, rooms, words, picture, your verdict take/drop and
   why) as a ticket with a `## Cases to check` table, and open it for the user with `tools/accept.py ID` (the page shows
   each case's room; the pictures are in the storage `request-shots/` folder), or a picture page when the user is remote.
   The user's verdicts decide: take → `accept --write`; drop → `reject ID --reason="..."`.
5. Group the filed map edits by place for the batches (mapedit-process step 3); tell the coordinator the new ticket ids.
