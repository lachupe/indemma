---
status: current
checked: 2026-12-22
---
# Agent workflow

[Standing rules](../AGENTS.md) · [Refinement and closure](agents/issue-tracker.md) · [Manual](manual/README.md)

## Keeping a track on course

The topic lead keeps one discussion open for questions, design and steering. The linked ledger plan holds
the outcome, constraints, order, open dependencies and next proof. The board points to the current step.
Each ticket owns the detail and evidence of its ask. Update a stale plan before dispatching from it.

**At start, resume, a change of direction, dispatch, landing or verdict**, use the
[track check](../skills/session/indemma-track-check/SKILL.md). The lead performs this coordination in the
current session. It needs no new daemon, second queue or additional authority over releases.

| Responsibility | What to hand on |
|---|---|
| Discussion lead | Capture the user's exact decision, what it changes, and what to resume. Questions can be answered without changing priorities. |
| Track check | Compare the agreed outcome with what shipped and what was actually observed. Select the next ready dependency, owner and proof. Keep blocked work visible. |
| Worker | Take one bounded ticket with original words, dependencies, owned paths, things to preserve and a short acceptance check. Return the change, evidence and gaps. |
| Fresh reviewer | Compare the result with the original ask and the track outcome. For a settlement also check the relationships its study names (ADR 0449). Pictures follow the closing rule (ADR 0521). |
| Release coordinator | Schedule shared resources, integrate gated work and identify the build available for verification. |

Independent ready work can proceed within existing worker limits. A discussion about a future family
does not interrupt a gate repair. A direction to preserve the gate's exterior changes the repair's
acceptance immediately. On return from a tangent, state the next action briefly and continue.
A small change can have one observable success condition and one thing to preserve. Keep required
review, verification and user decisions. Add checks in proportion to impact and uncertainty.

## Resume and delegate

- A session in the parent workspace needs `docs/agents/workspace-AGENTS.example.md` installed there as `AGENTS.md`; it
  points at the repository. Claims (`tools/claim.sh --list`) say scope, not whether workers are alive: never infer
  ownership from an old handover or remove a checkout just because its branch is merged.
- A topic lead publishes the [current board handover](manual/status-board.md#topic-handover). Start with
  `tools/status.py brief --topic="NAME"`. Preserve old files for evidence only.
- At a pause or provider switch, update the task handoff: branch/worktree, SHA or dirty paths, what works, next action,
  blockers, validation/log and omissions. The next session reconstructs from Git and the record, without private
  memory or transcripts.
- Delegate independent work with scope, owned paths, acceptance and checks; ask for a compact result. A bake problem goes
  to a fresh worker who changes code and hands over (workers never bake); a land problem to the coordinator. For a Claude cost investigation,
  `python3 tools/agent_cost.py` shows each session's and worker's context, turns, cache use and rebuilds
  after pauses; one over 250k is flagged.

## Agent efficiency

Run `python3 tools/agent_efficiency.py --since=7d`. Add `--json` for ticket IDs, coverage and missing data.
The report reads the local Codex index and usage events on demand, including archived project sessions.
It does not publish prompts or write to the board. The command uses the local origin/main ref without fetching.

- Input includes cache hits. Turn time sums completed turns, including waits and parallel sessions.
- Ticket counts use first-parent changes on main. A ticket reaching done counts once in the period.
  A transition from the user stage is shown separately. A failed gate is a run, not a rejected ticket.
  Gate events with no locally resolvable commit are excluded and counted separately.
- The period average divides all local project tokens by tickets reaching done across the project.
  Work in progress and bulk closures can move it sharply. It cannot establish billing or individual cost.
- The JSON breakdown matches usage timestamps to a single fixing-to-gate interval on the same session and branch.
  It looks back seven extra days for starts. Missing, unfinished or overlapping intervals leave usage unassigned.
  Use `task_index.py stage` when work starts and when ready to gate. Late updates reduce coverage.

## Fresh agents and models

[ADR 0507](adr/0507-fresh-agents-by-job-defined-once-as-typed-workers-loading-only-what-th.md) and
[ADR 0455](adr/0455-work-runs-in-opus-subsessions-and-codex-only-makes-images.md) (the user, 2026-12-22): a main session holds its
topic, the plan and the checks; the work runs in subsessions; for now Codex only makes images; DeepSeek and Sonnet workers take simpler bounded tasks, DeepSeek only after
skill indemma-deepseek's price check ([ADR 0533](adr/0533-deepseek-runs-check-the-peak-price-first.md)). Refines
AGENTS.md principles 3 and 4. Each skill's
`Runs:` line says which row it is.

| Job | Where it runs | Model |
|---|---|---|
| Short jobs that need this session's context: indemma-context-check, indemma-report, indemma-channel, indemma-deepseek, indemma-cleanup, indemma-task-records, indemma-where-files-go, indemma-gate-and-hand-over, indemma-request-model, indemma-start-session, indemma-goals, indemma-roadmap, indemma-intake-requests, indemma-prioritize (a few tickets), indemma-apply-finds (the review), indemma-manage-assets (a catalogue update), indemma-live-play (when the user asks), indemma-take-pictures (the second machine's standing job) | this session | the session's |
| The one builder's jobs: indemma-run-batch, indemma-found-and-bake, indemma-overnight, the indemma-verify-tickets capture, indemma-acceptance | the coordinator's own session; never delegated | the session's |
| An independent judgement: the indemma-verify-tickets verifier (every picture against the user's words), a review, an adviser | a fresh agent given the evidence, not your conclusion | Opus, high effort; Fable for a call that would stop a ticket, a disputed room, or a special-place prompt before money is spent |
| Briefed, checkable work: a whole-backlog prioritize pass, a large apply-finds, a map-edit batch, fix-models, blender, tripo-bodies, rig-and-animate, import-meshy-kit, place-assets, curate-rooms (a place's models), new-map-intake, profiling (a measured before/after), a known-cause test fix, records, mechanical edits | a subsession in its own worktree; it may start quick Sonnet workers | Opus, medium effort |
| Unknown-cause diagnosis, cross-system refactors, bake code | a subsession (code and hand-over; the coordinator bakes) | Opus, higher effort where it needs refinement |
| research | a fresh adviser for the design or review half; the counts and reads in this session | A fresh available reviewer (ADR 0371), never Codex. |
| picture-batches, create-models: prompts and the look of pictures (the user takes part) | this session; a Sonnet worker only for bulk mechanical steps; Codex renders the pictures | the session's / Sonnet |
| Many reads by a model (readings, write-ups, gem studies) | the Batch API (`tools/claude_batch.py`), not agents; priced first | as the run's job.json |

Rules for every row:
- Opus means `claude-opus-5-6` and Sonnet means `claude-sonnet-5-6`, reviews included (the user, 2026-12-28: "Adjust our
  internal skills to use 5.6 opus and sonnet"). The `env` block in `.claude/settings.json` binds the names `opus` and `sonnet`
  to them. Without it, older Claude Code starts a 5.5 worker when the worker's family differs from the session's.
  Raise the version there and in this line together. An API run names the full id in its job.json.
- A fresh agent only for independent work or an outside view, never for a lookup a few commands answer.
- Every launch names its model and effort. A subsession gets one bounded job, hands over and ends.
- Quick Sonnet workers do bounded reading and mechanical checks. Start only what the goal's critical path needs.
- A worker that hits a usage limit or outgrows its brief commits WIP and a state note; a fresh worker continues from it, never a resume.
- Brief like a peer: goal, what is ruled out, the files, acceptance and checks; ask for a compact result.
- The coordinator may run a few independent
  tickets in parallel, each in its own worktree and branch.
- A design call that would stop a ticket goes to a Fable adviser (model `fable`); its answer stands, recorded in the
  ticket as "decided by Fable, DATE", and the user may overturn it. Model choice is no requirement; an unavailable
  adviser never blocks.
- Optional third-party reviews (e.g. ChatGPT Instant) go through `tools/ext_review.py` (ADR 0437,
  [external-review.md](manual/external-review.md)): ask the user first before packing or relying on one, never block
  when the user is away, and require explicit `--apply` confirmation before recording a formal `external:<name>` review.

## Roles

The standing jobs, who holds them and where the procedure is. A role is assigned to a session
([ADR 0200](adr/0200-one-coordinator-session-leads-and-lands-either-machine-can-host-it.md)). A session says its role in its
first line and takes orders only from the role above it (the user, then the coordinator; a passed-on yes of the user's
needs the quote, ADR 0201). Rules common to all roles are in AGENTS.md; a role's skill adds only what is particular to it.

| Role | Does | Never | Went wrong before | Procedure |
|---|---|---|---|---|
| Coordinator (the one builder; one session, either machine) | packages, bakes, lands, pushes `main`, assigns and acknowledges workers, runs the captures, serves the user's acceptance | edits a worker's branch or lands inside its worktree, starts a second bake, does what the classifier refused a worker | ten workers made it a merge router (2026-10-17); a self-made rule carried through three compactions (2026-11-30); a landing committed a worker's open edits (2026-10-16) | [COORDINATOR.md](COORDINATOR.md), indemma-run-batch, indemma-found-and-bake, indemma-overnight, indemma-acceptance |
| Topic session (interactive, owns one goal) | one goal's features to the end with the user: design, prompts, the look; hands code to workers | lands, bakes, widens to a second goal | findings fixed at once instead of ticketed; follow-up tickets left without an owner (2026-11-07, 36 models) | indemma-start-session, the goal's rows in [goals](plan/goals.md) |
| Worker (fresh session, own worktree) | one ticket or one problem: code, tests, gate, hand-over of branch and SHA | lands, pushes `main`, bakes, touches another's files, force-pushes a handed-over branch | its own gate passed what an outside read stopped (2026-12-04: quotes in a redaction, a test that could not fail, home paths in fixtures); a red blamed on the branch was main's own; a job that outgrew its brief | indemma-gate-and-hand-over, indemma-task-records, the job's own skill |
| Asset manager | keeps the catalogues, the release set and the model requests true | places a model nothing wants, deletes in `keep/`, adds a second list | statuses drift from the code; "placed" written before a rule or hand line names the piece | indemma-manage-assets, indemma-request-model, indemma-place-assets |
| Verifier (fresh session, ADR 0371) | reads every picture itself and answers the user's exact words per ticket: pass, fail, or retake with `look_at` | passes weakly, judges a picture that is not of the place, judges from a summary or a green gate | one odd wall and a grey floor passed (MAPEDIT.800); a pass on a room the landing did not change (FIX.791) | indemma-verify-tickets |
| Picture taker (board-driven, the machine that does not run the package) | renders the views it is given on the commit it is told; delivers pictures and sheets, not judged; small tool branches | judges, lands, uses the user's screen, runs a second Godot | lost its state to compactions and rebuilt it from the channel; missed orders by watching one direction; a watcher that expired unnoticed (all 2026-12-04) | indemma-take-pictures, indemma-channel |
| Adviser (Fable or Opus, read only) | reads a complex fix, a new fact or a design before hand-over and reports blockers; decides a call that would stop a ticket | edits, lands; is given the conclusion to confirm | handed the author's verdict, it returns it confirmed; waiting for one blocked work (an unavailable adviser never blocks) | [Fresh agents and models](#fresh-agents-and-models) |

A map-edit batch has its own split of these (map-edit coordinator, Opus subsessions, a fresh Opus verifier):
[map-edit process](current/mapedit-process.md).

**Modes.** Interactive, message-driven and overnight sessions use the same record and board.
Follow indemma-channel for delivery and acknowledgment, indemma-overnight for unattended work
and indemma-start-session after any compaction.

### Fresh sub-sessions

Consider a fresh session for independent work within the role limits above. [ADR 0253](adr/0253-every-session-hands-self-contained-work-to-fresh-sub-sessions.md)
records the original request and proposed amendments. The amendments await approval.

**Hand out** a piece that is self-contained, has a result that can be checked, and whose working output this session does
not need: a tool or probe branch, a known-cause fix, a review, a bisect or an A/B on a clean worktree, a measurement, a
whole capture batch with its sheets, bulk records.

**Keep** in the session:
- a lookup a few commands answer, and a direct follow-up of what the session just built;
- what is bound to the session: the board and its acknowledgements, the user's conversation, prompts and the look of
  pictures, the coordinator's builder jobs;
- work the one Godot slot serializes: an agent adds no speed there. At most one agent for a whole batch (to keep the
  pictures and logs out of this context), never one per view, never beside another Godot;
- work whose detail is the result: the one who judges reads the pictures or the diff itself, never an agent's summary.

**How many**: the user set no number of subsessions on 2026-12-22. Open the few whose jobs are independent and need no
merge with each other; more is the user's call. Quick Sonnet workers inside one are not counted (ADR 0455). Machine limits
(Godot slots, memory, `machine.conf`) bound what all of them run.

**A brief holds**, since the agent knows nothing else: the goal with the user's or the ticket's exact words; the base
commit, worktree and branch; the paths it owns; what is ruled out; the rules it would otherwise break (no bake, no
landing, no push of `main`, Godot only through the slot, no machine paths in committed files); acceptance and the checks
to run; when to stop (outgrown or out of budget: WIP commit and a state note); what comes back: branch and SHA, the
commands run with their exit codes, paths of logs and pictures, what was not done or not checked. A reviewer or verifier
gets the evidence, never your conclusion.

**Before a result is trusted or passed on**, the receiving session checks: the SHA is on origin and the diff stays in the
owned paths; the named check on that commit (its gate record, or run again), not the word "green"; the count (N of M
pictures, rows, files) and a look at a few; the path grep of AGENTS.md principle 7; a red against a clean worktree at
origin/main before the branch is blamed (2026-12-04: a test's hand copy of a loader had drifted on main); for a complex
fix an independent read (Opus; Fable when far-reaching) before "PLEASE LAND". What was not checked is passed on as "not
checked". A refusal by the permission classifier is not retried in other words: another way that needs no refusal (a new
branch name instead of a force-push), else the user.

## Branches and integration

- Sequential provider handoffs on one branch and parallel isolated worktrees both work. Editing beside the game or other
  work uses a separate branch/worktree; reuse a checkout only when ownership is clear.
- Before staging, check for unmerged paths and the marker `git rev-parse --git-path MERGE_HEAD` (works in worktrees too).
  Never finish another session's merge. Stage named files only.
- Workers commit and push branches and hand off branch/SHA, scope, gate verdict/log, remaining checks and outcome text
  (skill indemma-gate-and-hand-over), to the coordinator (skill indemma-channel). Release
  claims before the handover check. The coordinator lands through `tools/land_package.sh` (batches) or `tools/land.sh` (one branch,
  text only), skill indemma-run-batch; no other agent removes a lock or lands concurrently. The changelog comes from the
  `Changelog:` trailer; TODO.md is generated. Old CHANGELOG entries: history/changelog-through-2026-10-11.md (git tag
  docs-archive-2026-10-21).

## Canonical task records

[One ticket](agents/issue-tracker.md) carries the request, design constraints, acceptance checks and handoff.
[Task commands](manual/landing.md#task-records) update it. Use [the board](manual/status-board.md) for
live events and [the pipeline](tasks/pipeline.md) for the generated stage view.

## Small map edits in batches

Command syntax and examples: [manual: map edits](manual/map-edits.md).
Who does what, from the inbox to the coordinator's package (map-edit coordinator, Opus subsessions, a fresh Opus
verifier): [map-edit process](current/mapedit-process.md).

Compatible small map edits are one batch: one worktree, one setup, one landing; each
ticket keeps its ID, words, room keys, undo and visual result. Complex or conflicting
edits, new rules or contracts and rebakes get their own scope.

1. **Intake.** `tools/finds.py review`, then `accept ID,ID --write` (or `reject`) from a checkout with main's
   tickets ([#createticket intake](mapedit-requests.md)); chat requests become MAPEDIT
   tickets the same way. Pick the compatible ones; note the batch in their handoffs.
2. **Spec.** Write the hand lines as one spec per place in `tools/place_by_hand/`
   (format in `tools/place_by_hand.py`). For ways in, start from the entrance census:
   `tools/entrance_census.gd` dumps every Portal, `tools/entrance_census.py report`
   writes the review list (both rooms' clue words, flags where look and words disagree);
   the user marks entries on its page, and `entrance_census.py spec` turns the marks
   into a spec, one hand line a mark.
3. **Batch tool.** Push the branch, then `tools/mapedit_batch.py remote BRANCH SPEC...` (to the `TEST_HOST` of
   `machine.sh --show`; `run` in a checkout with Godot): drift check, apply, `place_by_hand.py check`, every
   `space_dump` fixture and `room_fingerprint` against the base, arrows and ways in
   before and after, `found status` (whether a found refresh is needed; never writes
   found.json), off-screen captures before and after, and one `review.html` for the worker's own whole-room check.
4. **Hand over.** Commit the layer and the specs, one `tools/quick_gate.sh --landing` with the union of the tickets' smokes, hand
   over branch, SHA, gate line and the review page. The coordinator lands it in a package with one grouped changelog
   entry; a needed found refresh is done once by its designated writer at that point.
5. **After the landing.** The tickets reach stage `shots`; the verifier judges them on off-screen pictures (skill
   indemma-verify-tickets), then the user accepts per ticket (`accept.py`). A look before landing only when the user asks
   to see a change first (topic mode, [landing](manual/landing.md#coordinator-rules-and-lessons)).

## Machine, data and art operations

- Never relink onto an existing asset-pack link (`docs/setup.md` has the pack steps). Avoid repeated forced imports or
  manually overwriting source import metadata.
- Spatial shaders use `src/shared/world/shaders/colour_space.gdshaderinc`, `srgb_in()` and `to_output()`, and
  `cell_hash()` (`hash_noise.gdshaderinc`) rather than sine noise. Set vertex colours' sRGB flag in code-built materials.
- Cached green is only proof over recorded inputs (`tools/test_cache.py` lists what it excludes); use cold or uncached
  runs when those change. Exit 75 / NO SLOT is incomplete validation, never green.
- Tests: prefer fixture checks for contracts and keep map-wide census for integration; a check by the clock is a
  `nightly` test whose `tests/tiers.txt` line says `idle`, using `timing_check()`. Prioritize contracts, invariants,
  risky boundaries and observed bugs; no tests of trivial wrappers or exact live-map counts.
- Geometry supports mouse operations and short commands without underscores (`mincx 5`, `mdecy`, `mset X Y`).
  Deliberate hand placements stay exceptions, not new heuristics.
- Raw outputs, measurements and bundles go to `<storage>/` and its index, never root files or provider memory as their
  only copy. Keep provenance and source models intact.

## Instruction loading references

The arrangement follows [Codex's instruction discovery](https://developers.openai.com/codex/guides/agents-md/)
and [Claude's shared AGENTS import](https://code.claude.com/docs/en/memory#share-one-file-with-other-coding-tools).

## Durable status and bounded coordination

Use the [status service and coordinator contract](manual/status-board.md#persistent-service-and-coordinator).
An explicitly assigned service dispatches short-lived coordinator runs. Other topic sessions report with `session`
and `topic`; handovers stay on the board. A running service does not prove an arbitrary idle chat can be woken.
