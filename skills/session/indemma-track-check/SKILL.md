---
name: indemma-track-check
disable-model-invocation: true
description: >-
  Keep a topic on its agreed outcome across discussion, handovers, landings and review.
  Use at start or resume, after material steering, before dispatch and after every landing or verdict.
---

# Keep a track on course

Runs in the topic lead's session. This is a short check, with no separate service or landing authority.
Use the [session rules](../../../docs/agent-workflow.md#keeping-a-track-on-course).

1. Read `tools/status.py brief --topic="NAME"`, the current section of the linked plan, and
   `tools/status.py brief ID` for the active ticket. Check the actual branch, landed revision and proof.
   Recover the goal from the user's latest decisions if a summary disagrees.
2. Say in one sentence what the player should be able to see or do. Name what must remain true.
   Compare the last change with that outcome. A green component test can still leave the route broken.
3. Classify new input. Answer questions and resume. Record an explicit change of goal, constraints or order
   immediately, including what it displaces. Link adjacent ideas to the plan or a ticket. Preserve an
   interrupted task and its next action. Escalate only consequential unresolved choices.
4. For the last ticket, reconcile Git, the ledger and evidence. Record what passed, what failed, what was
   superseded and which checks remain. Use [ticket procedures](../../../docs/agents/issue-tracker.md).
   Reopen a failed outcome. Preserve independent asks when merging duplicates.
5. Pick the next ready dependency in the agreed order. If held, check independent work on the same goal
   ([ADR 0509](../../../docs/adr/0509-the-board-page-the-user-s-clicks-are-events-and-each-list-means-one-th.md)).
   Name one owner and the next observable result per assignment. Keep shared writes and captures serial.
6. Return to the plan after the worker or reviewer answers. Update its current section only when the
   direction or milestone changed. Publish the [topic handover](../../../docs/manual/status-board.md#topic-handover)
   at a pause or handoff. Link evidence and the next action. Do not copy the backlog.

A useful checkpoint fits in four lines.

- **Goal** — what the user wants to experience and what must stay intact.
- **Evidence** — last proven result, build and ticket. Separate proposal, prototype, landed and seen.
- **Next** — ticket, owner, dependency, one action and the observation that would finish it.
- **Held** — reason, restart condition, interrupted work and links to later ideas.

Example. The two doors open. The hill still appears as separate roofs. Keep the terrain ticket active,
compare the approach and reverse view on the same build, and defer window ornament. If captures are held,
check whether the exterior uses the same footprint and entrances.
