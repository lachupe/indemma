---
name: indemma-intake-requests
disable-model-invocation: true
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
   `review` (arrival, reporter, contact, rooms, words).
   **Always note who reported it**, for feedback and questions (the user, 2026-12-27: "always pull the ID or char name of the
   one reporting"). `review` prints the character name, the install tag and the contact the player gave when joining the data
   collection program. The ticket gets the tag as `reporter`; the tag's latest contact is in <keep>/finds/remote/contacts.json.
   Tickets are public: never write a contact or a character name into one (ADR 0296).
2. Assess each: is it a real defect or wish for the map; which category (map edit, bug, model wanted, feature, finds of
   another kind); which goal it serves (docs/plan/goals.md); a duplicate of an open ticket (`task_index.py find "words"`).
3. Requests from the user's own install: file directly, `accept ID,ID --write` (it reads each picture into the ticket and keeps the picture for good in keep/finds/request-pictures/<ID>.webp, named under `## Request picture`; FIX.791, the user: "keep the screenshots with the tickets for later use"), set A request on a room whose map edit is at `in-progress`, `handed-over`, `shots` or `user` is filed with `follows: OLD`, and the old ticket closes via `tools/task_index.py supersede OLD --by=NEW --why="..."` (never done; FIX.791 step 6), so the page shows the new one only.
   priority by skill indemma-prioritize; a model wish goes through skill indemma-request-model.
4. Requests from anyone else: do not file yet. Make a review table (id, install tag, rooms, words, picture, your verdict take/drop and
   why) as a ticket with a `## Cases to check` table, and open it for the user with `tools/accept.py ID` (the page shows
   each case's room; the pictures are in the storage `request-shots/` folder), or a picture page when the user is remote.
   The user's verdicts decide: take → `accept --write`; drop → `reject ID --reason="..."`.
   A request filed as another kind than a map edit carries its link: `tools/task_index.py new ... --request=REQUEST_ID` (32 hex
   digits, or the MAPEDIT it comes from). Without it its camera is unclear and the ticket cannot close (ADR 0521).
5. Group the filed map edits by place for the batches (mapedit-process step 3); tell the coordinator the new ticket ids.

## Nothing stays on the Worker (2026-12-02)

On 2026-12-01 the user's 87 requests were pulled, copied into a study folder as REQ-00..86 and analysed by eight Fable
reviewers, but never filed: the next morning all 87 still waited on the Worker, `review` showed them as "new", and the
user's own words (the open sides of small houses) were found in no ticket. The user: "make sure the skill responsible for
pulling them knows how and does it too".

- A pull ends with every request filed (`accept --write`) or rejected (`reject --reason=`), in the same session. "Hold"
  means filed and parked (a stage note, a `## Question for the user`), never left on the Worker. The only exception is
  step 4's review of requests NOT from the user's install, and then only until the user's verdict.
- A study, root-cause run or review that uses requests files them FIRST and works from the ticket ids. A copy of the
  requests in a storage folder is never a substitute for the tickets (the pictures are kept only through the ticket).
- When a later analysis names a class ticket for them (a FIX that covers a whole cause), append to each filed map edit a
  `## Root cause (DATE)` section naming that FIX, and add the map edit to the FIX's `## Covers` table.
- Before saying "nothing new", run `review` and check each waiting id: `filed()` already skips the filed ones, so anything
  `review` lists is unfiled, however old. Report the count of waiting requests and their oldest date, never only "new ones".
- **Map edit or bug.** `accept --write` files a MAPEDIT: only for a change to this place (move, size, house, model,
  height, a side here). A request that reports a defect of the drawing ("flying", "double walls", "door opens but the wall
  stays", "tearing", "arrival in the corner") is a bug: put it on a FIX, never a MAPEDIT (the user, 2026-12-02: "some are
  actually bugs, so mapedit is wrong"). If a FIX already covers the class, add the request to that FIX (a `## Covers` row
  plus the words verbatim, its id, room and `<keep>/finds/request-pictures/<request id>.webp`, the picture copied there from
  the request-shots folder); else `task_index.py new --kind=fix` with the same. A request with both (a bug and a place
  wish) gets both: the bug on the FIX, the wish as a MAPEDIT pointing at the FIX.
- **Removing from the Worker** (the user: "If the tickets have either mapedit OR fix ticket filed, then they may be
  removed"): `accept --write` removes what it files; a request held by a FIX goes with `reject ID --reason="held by FIX.n"`
  only after the FIX record with its words and the kept picture is committed.
- Praise or a remark with no change asked: `reject ID --reason="no change asked: ..."` (it is logged, not lost).
- Large batches: `accept` reads each picture with a small model (about $0.001 a picture); run it as a job
  (`tools/job.sh start intake-MMDD -- python3 tools/finds.py accept IDS --write`) when there are more than about 20.
