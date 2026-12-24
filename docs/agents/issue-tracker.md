# One record per ticket

The Markdown record in `docs/tasks/backlog/{features,fixes,mapedits,perf,bake}/` owns scope, status, stage and evidence.
Its path stays fixed. The board reads records on `ledger` and overlays events about work in progress.
All work with tickets goes through the ticket skills and underneath them through scripts (`tools/task_index.py`,
`tools/ticket_review.py`, `tools/verify_tickets.py`, `tools/accept.py`, `tools/finds.py`, `tools/status.py`).
Never hand-edit ticket frontmatter, `owner`, `stage`, `branch`, `worktree` or `assignment`.
Use `tools/status.py brief ID` for local work, `tools/status.py board` for shared state.
TODO, pipeline, category indexes and the board archive are generated views.

The kinds: MAPEDIT (a change to a place), FIX (something is wrong in the game or the tools), FEAT (something new), PERF (how
fast the game runs) and BAKE (how the bake runs: its speed, what it makes again, its steps, checks and faults; not how a place
looks). `tools/ticket_ids.py` owns the list and the id pattern. BAKE numbers start at 101: BAKE.1 to BAKE.22 in code and old
documents are draft names of a review, not tickets.

## Searching tickets

A plain `rg WORD docs/tasks/backlog` skips `done` and `superseded` tickets closed more than 14 days ago. The generated,
untracked `.rgignore` at the checkout root lists them; `tools/task_index.py` rewrites it with the other views. Every
other status stays visible, as does a closed ticket without a `closed` day. The tools write `closed` when a ticket
closes and drop it when it reopens.

- By ID or words, closed ones included: `tools/task_index.py show ID`, `tools/task_index.py find "words"`.
- All text: `rg -uu WORD docs/tasks/backlog`. Naming a file, or a `-g` glob, also reaches hidden tickets.
- A plain `rg WORD` from the root reaches no record, since it does not follow the links: name the folder.

## Tickets within a track

At pickup link the current plan and state what part of its outcome this ticket proves. Keep dependencies,
the latest user decision and what must survive the change beside the original request. Use a short
observable acceptance check. For a settlement include a relationship and the view or walk that proves it.
Follow [the session workflow](../agent-workflow.md#keeping-a-track-on-course) when discussion branches.

After each landing or verdict, [check the track](../../skills/session/indemma-track-check/SKILL.md).
Move the actual ticket through the ledger tools. A landed ticket stays open only while
[the closing rule](#when-a-ticket-closes) names something missing.
Close verified work through the existing review and acceptance route. Supersede only when the successor
carries the full remaining ask and the reason. Keep distinct locations, failed clauses and missing views
individually traceable. Select the next ready ticket from the plan.

## Before editing

1. Search with `tools/task_index.py find "words"`. Extend the existing ask or use `new` as in
   [task commands](../manual/landing.md#task-records). Preserve the original wording, source, latest answers
   and any prior rejection. Name the goal or direct user assignment, scope, exclusions and dependencies.
2. Follow the [area row](../project-index.md), relevant contract and accepted design. Search
   `rg -i WORD docs/adr/INDEX.md` beyond direct ticket links. Read the applicable decisions and replacements.
   Record the constraint and its source once. If implementation differs, describe the gap. If two decisions
   disagree, establish which applies before changing that behavior. Only unresolved choices need a question.
3. For each requested outcome name an observable pass condition and the check or evidence that will show it.
   Name actual `test_*.py` or `*_smoke` checks under `## Validation`. Keep historical and unrelated tests
   outside that section. A ticket-only commit recording an earlier change cannot establish test-only scope.
   Include the fact owner when changing a shared rule. A small change needs only the ticket. Link a shared
   design when multiple tickets depend on the same choices. Mark proposals as proposals. Record a new lasting
   user decision [once in an ADR](../adr/INDEX.md#how-to-add-an-adr), linking it from the ticket.
4. Put the ID in the relevant Tickets cell in [goals](../plan/goals.md). Use Goal, Group or Topic as the
   name column. Link the plan for details. Keep player-visible bugs in their group and bake work on its track.
   Claims coordinate edits. An old handoff grants no ownership.

## Refine once before fixing

New tickets from either filing tool carry `verification`. An empty plan means intake only.
Use [indemma-refine](../../.claude/skills/indemma-refine/SKILL.md). Put one outcome per bullet under
`## Acceptance`. The shared plan holds `## Topic acceptance` bullets. Standalone tickets use `self`.
Link the actual plan for a track. For instance, new bake work uses `docs/plan/bake-track.md`.
Name the regression check and deeper proof or the specific reason the quick check suffices.
A visual check uses the reported room or a `Capture rooms: 123 456` line. The ticket briefing shows the plan.

```sh
tools/task_index.py route ID --topic-plan=self --fast="Check both door states on the fixture" \
  --deep="Walk both ways after reloading the room" --verify="scenario=Opening allows travel in both directions" \
  --verify="visual=The door fits its frame in both states"
tools/task_index.py pickup ID
```

Repeat `--verify` for multiple methods. `pickup` records the session ID, session name, worktree basename, branch and
sets `owner` to the picking-up session. Use the ticket's
`## Validation` section for named tools-only tests. A records-only note cannot establish test scope.
The board and `tools/ticket_review.py list` show the next check and who owns it. A `live` ticket waits
for a specific non-picture check, review or dated decision. Only a genuine live-game check requires playing.

| Method | Required result |
|---|---|
| test | Only tests, tools or documentation. A clean gate or `python3 tools/verify_tickets.py prove ID` proves every named check. |
| scenario | Reproduce the behaviour and affected caller, with the input, result and replay or log. |
| measurement | Compare before and after against the agreed target on matching inputs. |
| live | Record the observation and conditions. Existing permissions for live play still apply. |
| visual | Taken only when the request stores a camera. Capture the requested room. Judge the original view and the whole room. Ask for a retake if unclear. |
| judgement | Identify the subjective question. If the user must decide it, ask it with `block ID --question=...`; the open question keeps the ticket open. |

The plan says what to check. What closes a ticket is [one rule](#when-a-ticket-closes).

Record each scenario, measurement or live outcome in order; ticket_review.py publishes it on the records branch at once (ADR 0400). Use the exact short revision
from `landed`. Add `--failed` to return a failed check to the open backlog. The tools never execute text supplied by a ticket.

```sh
tools/ticket_review.py observe ID scenario --landed=SHA --evidence="Both directions passed in replay RUN"
```

When a tied ticket lacks a builder, verify the original branch identity and use
`tools/ticket_review.py attribute ID --session=ID`. A fresh reviewer uses
[indemma-review](../../.claude/skills/indemma-review/SKILL.md) for all criteria, tests and regressions.
Preserve evidence in the ticket and commit only the reviewed records.

## Assigned category

A record with status `open`, no pipeline stage, and a track assigned is shown, filtered and counted as `assigned`.
The category is derived and never stored as `status`: old checkouts reject an unknown status. Done and superseded stay
done or superseded; `blocked`, `needs-decision`, `needs-verification`, `needs-review` and `parked` keep their status; a
ticket with a stage keeps its stage. The track is the optional `track` field, else the track row of
`docs/plan/goals.md` or `docs/plan/bake-track.md` naming the ticket, else the assignment name or session, else the owner
when it is not `unassigned`. Record or clear a track through the tool:
`tools/task_index.py assign ID [ID...] --track="NAME"` or `assign ID --clear`. Old checkouts ignore the `track` field.
`tools/task_index.py list --status=assigned` lists this derived category.

## Who is working on a ticket

Use `tools/task_index.py pickup ID` in the working branch at pickup (sets `stage: in-progress`) and
`tools/task_index.py handover ID` when finished, gated and handed to the coordinator (sets `stage: handed-over`).
Both commands record the session ID, sanitized session name, machine, worktree folder basename, branch and start time,
and set `owner` to the picking-up session (revising ADR 0379 in part; the board shows **In progress** and **Handed over**
separately with owner, worktree and branch). Use `tools/task_index.py release ID` to relinquish work and reset
`owner: "unassigned"`. Use `tools/task_index.py supersede ID --by=OTHER --why=...` and
`tools/task_index.py note ID "..."` instead of editing frontmatter by hand. Record any hold explicitly.
After failed verification keep the finding and leave the ticket open without an assignment.

The assigned service checks changes on refresh and every 15 minutes. After a 24-hour warning,
report progress, hand over or release the ticket. At 72 hours the service releases only safe
inactive assignments. Check Issues for releases and unresolved ownership. The coordinator checks
the branch, jobs, holds and remaining work before resolving an ambiguity. The next landing
persists matching releases. See [ADR 0519](../adr/0519-records-live-on-the-ledger-branch-tools-write-every-state-and-pickup-n.md).

## Evidence and closure

Status describes remaining work. Stage locates the work in the pipeline. A ticket can need verification
without being ready for the user. Recheck the original request and later answers before reporting a pass.

| When | Who updates the record | Result |
|---|---|---|
| Work starts, then the branch is ready to land | Worker | `task_index.py pickup ID` (`in-progress`), then `task_index.py handover ID` (`handed-over`) before the final commit |
| Gate passed and branch collected, then package running | Coordinator | `package`, then `baking` where applicable |
| A change lands | Landing tools | `Fixes:` names only completed work. Related room tickets enter through the changed-room feed. The landing writes `landed`. |
| The one review is done, before `PLEASE LAND` | Reviewer or worker | `ticket_review.py record ID` with reviewer, judged SHA, verdict, named check and source. It holds for the next landing only. |
| Landed, review and check recorded | Landing tools | `done`, unless the request stores a camera or something else is missing. |
| Landed, something missing | Landing tools | `live`, and the stage note says what is missing. |
| Only tools, tests or records changed, no review yet | Landing or verifier | A gate that passed every named check proves them. Otherwise `shots` with `prove_by` waits for `python3 tools/verify_tickets.py prove ID` on clean main. Proof names the check; the review is still needed. |
| The request stores a camera | Verifier | At `shots`, judge the whole result against the request. A pass closes a reviewed ticket, a failure returns it to the open backlog, unclear pictures need a retake. |
| The user wants to judge it himself | Coordinator | Only an explicit dated user decision permits `stage ID ask-user --why=...` from landed shots or live (ADR 0294). |
| Awaiting the user at `user` | Coordinator applies acceptance | Done closes, Broken reopens with the user's words, Skip leaves it pending. |
| Waiting on a user decision | Owner | `block ID --question=...` clears the stage. Record the answer, unblock and assign the next action together. |

### When a ticket closes

One rule for every kind and age of ticket ([ADR 0521](../adr/0521-one-rule-closes-a-ticket-an-independent-review-that-names-its-check-a.md)).
`missing()` in tools/verification_routes.py answers it, and every tool that sets `done` asks it. A ticket closes when:

- it has landed, is at `needs-verification` and no work on it goes on;
- one independent review says `land`, by a reviewer who did not implement it. The record names the builder. The judged commit
  holds the work that landed; only merges and `.md` changes may follow it up to the tip of the landed branch;
- the review names a `test_*.py` or `*_smoke` that is on main. A PERF ticket needs its measured number instead, a BAKE ticket one of the two
  ([ADR 0522](../adr/0522-a-ticket-about-how-the-bake-runs-is-a-bake-ticket-and-a-former-id-find.md)). A ticket whose
  request stores a camera needs the passed picture check instead, one picture for each camera;
- for work done only in the shared C++ libraries the check may be `indemma-libs:TestName`, a suite registered on their main, and the
  landing is recorded with `tools/land_stages.py libs ID [ID...] --commit=SHA`. That commit is on their main and holds the newest
  commit there that names the ticket (subject or `Fixes:`). The judged SHA is written `indemma-libs:SHA` too. Without their
  checkout or a fetch the answer is unknown and the ticket stays open;
- a ticket with work in this repository too lands by its branch here. Its review names a check of this repository and may add the
  library suite as a second one. `libs` refuses it, and any ticket at a working stage: release a library-only ticket first;
- it is clear whose request it is. Intake writes `request_id`. A ticket filed by hand names its player request or the ticket it
  comes from with `new --request=ID`, later `tools/task_index.py set ID --request=ID`, which adds. A request that is only
  quoted, or a wrong link, goes with `set ID --drop-request=ID --note=WHY`, which names the camera it gives up. A request only named in the text, or a kept find this machine cannot read, keeps the ticket open;
- nothing is open: no question to the user, no hold, no verdict the user was asked for, no failed check or words
  of the user newer than the review.

```sh
tools/ticket_review.py record ID --reviewer=WHO --sha=JUDGED --verdict=land --check=test_x.py --source="review file or message"
tools/ticket_review.py closing            # read only: every landed ticket still open, `closes` or what is missing
tools/task_index.py close ID [ID...] --quote="the user's exact words" --day=YYYY-MM-DD --source="where he said them"
```

`record` takes `--builder=NAME` where the record does not say who built it, `--measured="before, after"` for PERF and for BAKE work on speed, and `--remaining="..."` when the ticket is not finished. A HOLD stands until its own reviewer says
`land` or `--answers="how it was met"` is recorded. A review an old
ticket already had is recorded the same way. `--from-note` reads the `## Independent review` notes of 2026-12-22.

`close` is for the user's own dated words about that ticket or a group that plainly holds it. A session's opinion, a summary,
or a general permission to close things is never the user's word. It closes once: a reopened ticket needs a new word. File a fresh recurrence if a defect returns.
Never remove a new ticket’s verification field.

Use [the board](../manual/status-board.md) for questions and acceptance. A message acknowledgment records
reading. Applying the answer writes the record on `ledger` at once. Done and superseded
records stay in place. A replacement ticket needs a link and reason for supersession.
