# 0379 — Reconcile active assignments separately from topic ownership
Status: accepted, revised in part by 0441
Date: 2026-12-15   Decided by: the user
Tags: process, tickets, sessions   Tickets: FEAT.627, FIX.1169

## Decision

On 15 December the user approved automated ticket and ownership reconciliation in the coordinator
service and requested a repair to the failed verification workflow. The audit found rejected work
still labelled as active and a stage clear that kept eligible work out of the queue.
This revises part 5 of [ADR 0306](0306-live-ticket-state-is-events-in-a-state-repository-written-by-the-tools.md).

- Keep topic responsibility, explicit ticket ownership and current work separate. At pickup record
  the session, machine, branch and start. A new pickup replaces an old one. Apply board changes
  only to the matching ticket revision or recorded assignment. Stage and status holds are independent.
- While online and explicitly assigned, the service checks main, stage, worker and session completion
  changes on refresh and checks again after 15 minutes. Use the existing dispatcher for ambiguous
  cases. Warn the assignee after 24 hours of inactivity. Release after 72 hours only with current,
  safe evidence. A merged, recorded gate without a completion marker can release earlier.
  A merge alone never closes, verifies or accepts a ticket.
- Respect active sessions, worker review, queued work, handovers, holds and local changes. If a
  session ends with unfinished work or evidence is unsafe, show the issue and send at most one
  coordinator request per assignment. Keep the work and branch intact. Check again before release.
- The board and worker admission use the same release immediately. The next ordinary landing clears
  a still-matching record after another safety check. Only the coordinator lands. Eligibility grants
  no dispatch authority. A clear (`none`) removes a stage and cannot lift another hold.
- A failed verdict, broken acceptance or unmet bake statement records the finding, clears obsolete
  proof and returns the ticket to the open backlog. Keep the landing, implementation history and
  review findings. Retakes stay at shots. Refused or stale proof is not a verdict.
  A worker explicitly picks up the next attempt under ADRs 0370 and 0371.
