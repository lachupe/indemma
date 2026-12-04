---
status: current
checked: 2026-12-01
---
# Agent workflow

What only this page holds: who runs which job on which model, the task records' statuses and stages, the map-edit
batch steps and a few engine, test and data rules. Rules are in [AGENTS.md](../AGENTS.md), procedures in the skills, commands in the
[manual](manual/README.md) ([tests and gates](manual/tests-and-gates.md), [landing](manual/landing.md),
[store and machine](manual/store-and-machine.md), [found and bake](manual/found-and-bake.md)).

## Resume and delegate

- A session in the parent workspace needs `docs/agents/workspace-AGENTS.example.md` installed there as `AGENTS.md`; it
  points at the repository. Claims (`tools/claim.sh --list`) say scope, not whether workers are alive: never infer
  ownership from an old handover or remove a checkout just because its branch is merged.
- At a pause or provider switch, update the task handoff: branch/worktree, SHA or dirty paths, what works, next action,
  blockers, validation/log and omissions. The next session reconstructs from Git and the record, without private
  memory or transcripts.
- Delegate independent work with scope, owned paths, acceptance and checks; ask for a compact result. A bake problem goes
  to a fresh worker who changes code and hands over (workers never bake); a land problem to the coordinator. At each
  status update `python3 tools/agent_cost.py` shows each session's and worker's context, turns, cache use and rebuilds
  after pauses; one over 250k is flagged.

## Fresh agents and models

The user, 2026-11-28 ([ADR 0160](adr/0160-fresh-agents-and-models-by-job.md)); refines AGENTS.md principles 3 and 4. Each skill's
`Runs:` line says which row it is.

| Job | Where it runs | Model |
|---|---|---|
| Short jobs that need this session's context: indemma-context-check, indemma-report, indemma-channel, indemma-cleanup, indemma-task-records, indemma-where-files-go, indemma-gate-and-hand-over, indemma-request-model, indemma-start-session, indemma-goals, indemma-roadmap, indemma-intake-requests, indemma-prioritize (a few tickets), indemma-apply-finds (the review), indemma-manage-assets (a catalogue update), indemma-live-play (when the user asks), indemma-take-pictures (the second machine's standing job) | this session | the session's |
| The one builder's jobs: indemma-run-batch, indemma-found-and-bake, indemma-overnight, the indemma-verify-tickets capture, indemma-acceptance | the coordinator's own session; never delegated | the session's |
| An independent judgement: the indemma-verify-tickets verifier (every picture against the user's words), a review, an adviser | a fresh agent given the evidence, not your conclusion | Opus, high effort; Fable for a call that would stop a ticket, a disputed room, or a special-place prompt before money is spent |
| Briefed, checkable work: a whole-backlog prioritize pass, a large apply-finds, a map-edit batch, fix-models, blender, tripo-bodies, rig-and-animate, import-meshy-kit, place-assets, curate-rooms (a place's models), new-map-intake, profiling (a measured before/after), a known-cause test fix, records, mechanical edits | a fresh worker in its own worktree | Sonnet |
| Unknown-cause diagnosis, cross-system refactors, bake code | a fresh worker (code and hand-over; the coordinator bakes) | Opus |
| research | a fresh adviser for the design or review half; the counts and reads in this session | Opus, high effort (Fable as above) |
| picture-batches, create-models: prompts and the look of pictures (the user takes part) | this session; a fresh Sonnet worker only for bulk mechanical steps | the session's / Sonnet |
| Many reads by a model (readings, write-ups, gem studies) | the Batch API (`tools/claude_batch.py`), not agents; priced first | as the run's job.json |

Rules for every row:
- A fresh agent only for independent work or an outside view, never for a lookup a few commands answer.
- Every launch names its model; Sonnet is the default.
- At most two workers and one adviser at once ([how it is counted](#fresh-sub-sessions)), each on the goal's critical path; permission to use more CPU is no reason for more.
- A worker that hits a usage limit or outgrows its brief commits WIP and a state note; a fresh worker continues from it, never a resume.
- Brief like a peer: goal, what is ruled out, the files, acceptance and checks; ask for a compact result.
- Exception (the user, 2026-11-14: "most fixes and mapedits covered asap"): the coordinator may run a few independent
  tickets in parallel, each in its own worktree and branch.
- A design call that would stop a ticket goes to a Fable adviser (model `fable`); its answer stands, recorded in the
  ticket as "decided by Fable, DATE", and the user may overturn it. Model choice is no requirement; an unavailable
  adviser never blocks.

## Roles

The standing jobs, who holds them and where the procedure is. A role is a session's job, not a machine
([ADR 0200](adr/0200-one-coordinator-session-leads-and-lands-either-machine-can-host-it.md)). A session says its role in its
first line and takes orders only from the role above it (the user, then the coordinator; a passed-on yes of the user's
needs the quote, ADR 0201). Rules common to all roles are in AGENTS.md; a role's skill adds only what is particular to it.

| Role | Does | Never | Went wrong before | Procedure |
|---|---|---|---|---|
| Coordinator (the one builder; one session, either machine) | packages, bakes, lands, pushes `main`, assigns and acknowledges workers, runs the captures, serves the user's acceptance | edits a worker's branch or lands inside its worktree, starts a second bake, does what the classifier refused a worker | ten workers made it a merge router (2026-10-17); a self-made rule carried through three compactions (2026-11-30); a landing committed a worker's open edits (2026-10-16) | [COORDINATOR.md](COORDINATOR.md), indemma-run-batch, indemma-found-and-bake, indemma-overnight, indemma-acceptance |
| Topic session (interactive, owns one goal) | one goal's features to the end with the user: design, prompts, the look; hands code to workers | lands, bakes, widens to a second goal | findings fixed at once instead of ticketed; follow-up tickets left without an owner (2026-11-07, 36 models) | indemma-start-session, the goal's rows in [goals](plan/goals.md) |
| Worker (fresh session, own worktree) | one ticket or one problem: code, tests, gate, hand-over of branch and SHA | lands, pushes `main`, bakes, touches another's files, force-pushes a handed-over branch | its own gate passed what an outside read stopped (2026-12-04: quotes in a redaction, a test that could not fail, home paths in fixtures); a red blamed on the branch was main's own; a job that outgrew its brief | indemma-gate-and-hand-over, indemma-task-records, the job's own skill |
| Asset manager | keeps the catalogues, the release set and the model requests true | places a model nothing wants, deletes in `keep/`, adds a second list | statuses drift from the code; "placed" written before a rule or hand line names the piece | indemma-manage-assets, indemma-request-model, indemma-place-assets |
| Verifier (a fresh Opus or Fable agent) | reads every picture itself and answers the user's exact words per ticket: pass, fail, or retake with `look_at` | passes weakly, judges a picture that is not of the place, judges from a summary or a green gate | one odd wall and a grey floor passed (MAPEDIT.800); a pass on a room the landing did not change (FIX.791) | indemma-verify-tickets |
| Picture taker (channel-driven, the machine that does not run the package) | renders the views it is given on the commit it is told; delivers pictures and sheets, not judged; small tool branches | judges, lands, uses the user's screen, runs a second Godot | lost its state to compactions and rebuilt it from the channel; missed orders by watching one direction; a watcher that expired unnoticed (all 2026-12-04) | indemma-take-pictures, indemma-channel |
| Adviser (Fable or Opus, read only) | reads a complex fix, a new fact or a design before hand-over and reports blockers; decides a call that would stop a ticket | edits, lands; is given the conclusion to confirm | handed the author's verdict, it returns it confirmed; waiting for one blocked work (an unavailable adviser never blocks) | [Fresh agents and models](#fresh-agents-and-models) |

A map-edit batch has its own split of these (map-edit coordinator, Sonnet workers, Opus verifier):
[map-edit process](current/mapedit-process.md).

**Modes.** A session is *interactive* (the user talks to it), *channel-driven* (it takes orders from the file channel,
indemma-channel: acknowledge every order in a line, read both directions with `channel.sh new`, and re-arm the watch with a
recurring check, since a watcher expires after about half an hour) or *overnight* (indemma-overnight). A long-lived session
of any mode keeps its state in files (the ticket record, the channel, the one hand-over file), never only in the
conversation, and comes back through indemma-start-session after every compaction.

### Fresh sub-sessions

The user, 2026-12-04 ([ADR 0253](adr/0253-every-session-hands-self-contained-work-to-fresh-sub-sessions.md)): "all sessions
should look for creation of fresh agent subsessions with clean context (fresh initialized), which can work on a task for
some time and then pass the results back. Workers model should be well selected." It makes the table above a duty of every
role, a long-lived one included, and keeps principles 3 and 4: a fresh agent starts small, so the piece costs its own
length, not the parent's.

**Hand out** a piece that is self-contained, has a result that can be checked, and whose working output this session does
not need: a tool or probe branch, a known-cause fix, a review, a bisect or an A/B on a clean worktree, a measurement, a
whole capture batch with its sheets, bulk records.

**Keep** in the session:
- a lookup a few commands answer, and a direct follow-up of what the session just built;
- what is bound to the session: the channel and its acknowledgements, the user's conversation, prompts and the look of
  pictures, the coordinator's builder jobs;
- work the one Godot slot serializes: an agent adds no speed there. At most one agent for a whole batch (to keep the
  pictures and logs out of this context), never one per view, never beside another Godot;
- work whose detail is the result: the one who judges reads the pictures or the diff itself, never an agent's summary.

**The cap counts the project, not the session**: two workers and one adviser in all (the coordinator's 2026-11-14
exception stays). A session other than the coordinator runs one sub-session at a time and names it in its
acknowledgement; more is the coordinator's call. (Fable's reading of principle 3, 2026-12-04; the user has not yet said.)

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

**Model**, named in every launch, by the job's row above and never by the parent's model: Sonnet for briefed, checkable
work (capture runs, sheets, records, a known-cause fix, a tool with a clear spec); Opus for an unknown cause, a bisect
that needs judgement, cross-system or bake code, and a review or verdict; Fable for a call that would stop a ticket, a
disputed room, a prompt before money is spent, a far-reaching architecture read, and reviews the user orders. A better
brief comes before a bigger model.

## Branches and integration

- Sequential provider handoffs on one branch and parallel isolated worktrees both work. Editing beside the game or other
  work uses a separate branch/worktree; reuse a checkout only when ownership is clear.
- Before staging, check for unmerged paths and the marker `git rev-parse --git-path MERGE_HEAD` (works in worktrees too).
  Never finish another session's merge. Stage named files only.
- Workers commit and push branches and hand off branch/SHA, scope, gate verdict/log, remaining checks and outcome text
  (skill indemma-gate-and-hand-over), to the coordinator by SendMessage or the channel (skill indemma-channel); release
  claims after handoff. The coordinator lands through `tools/land_package.sh` (batches) or `tools/land.sh` (one branch,
  text only), skill indemma-run-batch; no other agent removes a lock or lands concurrently. The changelog comes from the
  `Changelog:` trailer; TODO.md is generated. Old CHANGELOG entries: history/changelog-through-2026-10-11.md (git tag
  docs-archive-2026-10-21).

## Canonical task records

- `TODO.md` is a compact generated priority view. The stable queues are
  `docs/tasks/backlog/mapedits/`, `fixes/` and `features/`; status changes do not move paths.
- Task frontmatter and remaining scope are the source of truth. Edit a record, then
  `python3 tools/task_index.py rebuild`; `check` finds rule breaks (`land.sh` rebuilds `TODO.md`
  after the merge). `list` filters metadata, `find TEXT` searches the records, `show ID` reads
  one scope, and `new --kind=mapedit --title=...` uses the geometry/undo/acceptance template;
  `new` reserves the ID through origin (offline: `--provisional`, then `assign`).
- Where each ticket in flight stands: the optional `stage` field (`fixing`, `gate`, `package`, `baking`, `shots`,
  `live`, `user`; with `branch` name@sha and a one-line `stage_note`), set by
  `python3 tools/task_index.py stage FIX.1 FIX.2 shots [--branch=B@sha] [--note=TEXT]` (`stage ID none` clears) and shown
  in the generated [pipeline](tasks/pipeline.md). Stage is independent of status and not shown for done or superseded.
  Workers set `fixing` and `gate`; the coordinator sets `package` and `baking` at hand-over and package start; the landing
  sets `shots` (tools/land_stages.py); `tools/verify_tickets.py apply` moves `shots` to `user` or back to `fixing` from a
  verifier's verdicts on off-screen pictures ([screenshot check](manual/landing.md#screenshot-check)); the user's OK sets `done`.
- The user's OK comes through `python3 tools/accept.py` (on the test machine, where the user plays): it serves one local
  page of the tickets at stage `user` (named ids must be at `user` too, unless `--unchecked`), the user marks each Done, Broken (with a
  comment) or Skip and submits; the results go to `<storage>/acceptance/` and an `ACCEPTANCE` line to the laptop
  channel. The coordinator then runs `python3 tools/accept.py apply RESULTS.json` on a branch: Done sets `done` and
  clears the stage, Broken sets `open`, stage `fixing` and appends the user's words to the record, Skip changes nothing.
- `open`, `needs-review`, `needs-verification`, `needs-decision`, `blocked`, `parked`,
  `done` and `superseded` distinguish remaining implementation, uncertainty and acceptance.
  Do not turn a historical proposed choice into a fresh user blocker without reconciliation.
- A task is `done` only when its commit is on `main`: record the branch and the landed SHA in the record, and keep
  `open` or `needs-verification` while the work sits on an unlanded branch (the entrances epic read finished for weeks
  while most of it was unlanded).
- Prioritize geometry/editor/presentation readiness. A map edit records room keys,
  authoring/display frames, before/after, provenance, undo, focused checks, designated
  found refresh and visual acceptance. A passing headless layout is not visual acceptance.
- Each migrated task retains dated scope/evidence and source lines/hash. Current triage
  explains superseded subcases. Exact source archives remain unchanged. The one-time
  importer is not a daily workflow; it refuses to overwrite the maintained backlog.

## Small map edits in batches

Command syntax and examples: [manual: map edits](manual/map-edits.md).
Who does what, from the inbox to the coordinator's package (map-edit coordinator, Sonnet workers, Opus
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
4. **Hand over.** Commit the layer and the specs, one `tools/quick_gate.sh` with the union of the tickets' smokes, hand
   over branch, SHA, gate line and the review page. The coordinator lands it in a package with one grouped changelog
   entry; a needed found refresh is done once by its designated writer at that point.
5. **After the landing.** The tickets reach stage `shots`; the verifier judges them on off-screen pictures (skill
   indemma-verify-tickets), then the user accepts per ticket (`accept.py`). A look before landing only when the user asks
   to see a change first (topic mode, [landing](manual/landing.md#coordinator-rules-and-lessons)).

## Machine, data and art operations

- Never relink onto an existing asset-pack link (`docs/setup.md` has the pack steps). Avoid repeated forced imports or
  manually overwriting source import metadata.
- Spatial shaders use `src/runtime/world/shaders/colour_space.gdshaderinc`, `srgb_in()` and `to_output()`, and
  `road_hash` rather than sine noise. Set vertex colours' sRGB flag in code-built materials.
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
