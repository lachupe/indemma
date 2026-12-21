# Working in Indemma — shared agent instructions

Rules for Codex, Claude and other coding agents; provider independent. `CLAUDE.md` imports this file. It holds the standing
rules only. Procedures are skills, commands are the manual, and task state lives in task records.

## Keep the goal through the discussion

- The topic lead owns the user conversation and one current plan on the ledger. Start or resume from the
  intended player outcome, constraints, active ticket and next proof. Keep the user's questions welcome.
  Answer and resume unless the user changes direction. Record new decisions, dependencies and deferred ideas
  where the next session will find them. Preserve the interrupted step.
- Run the [track check](skills/session/indemma-track-check/SKILL.md) before assigning work, after significant
  steering and after every ticket landing or review. Reconcile plan, Git, ledger and evidence. Continue with
  the next ready dependency. Keep the global coordinator responsible for integration.
- Give workers a bounded result and reviewers the original request. Keep acceptance proportionate.
  For visible changes check the whole experience on screen, including relationships across rooms and scales.
  See [session workflow](docs/agent-workflow.md#keeping-a-track-on-course) and [tickets](docs/agents/issue-tracker.md).

## Start

1. Start here on entry and after compaction. Follow [indemma-start-session](skills/session/indemma-start-session/SKILL.md).
   From the worktree root run **`tools/status.py brief`** for names, **`tools/status.py brief ID`** for a ticket
   or **`tools/status.py brief --topic="NAME"`** for the current handover. Check `tools/status.py inbox --brief`.
   Use the [status board](docs/manual/status-board.md#topic-handover) for all project messages and topic handovers.
   Check `tools/status.py service status` and `tools/status.py coordinator status`; enabled dispatch owns the coordinator assignment.
   Read the request, latest answers, acceptance and applicable [project index](docs/project-index.md) row.
2. Before proposing or editing, search `rg -i WORD docs/adr/INDEX.md` (a record on `ledger`, linked by step 1's brief or
   `python3 tools/records.py ensure`) and read the matching decisions and
   accepted design. Follow supersession links, including partial reversals. The latest explicit user decision
   governs intent. Code and [contracts](docs/contracts/README.md) show current behavior. If they differ, name
   the gap and check it against the request. A summary, handover, proposal or old owner cannot change a decision.
3. Record changed decisions in an [ADR](docs/adr/INDEX.md#how-to-add-an-adr) with the implementation.
   Cite the source and preserve exact wording where it determines scope. Keep personal commentary and raw prompts
   out of guides. Link the ticket, update the [standing summary](docs/decisions/current-project-decisions.md)
   and archive fully replaced decisions. See [ticket refinement](docs/agents/issue-tracker.md).
4. For new work use [indemma-refine](skills/tickets/indemma-refine/SKILL.md) before implementation.
   Every new ticket needs [indemma-review](skills/tickets/indemma-review/SKILL.md) by a fresh agent before completion.
   Check `tools/status.py capacity` before assigning a reviewer. Related tickets may share one review run.
5. Skills are procedures loaded only when the job needs one (ADR 0412). Groups: **session and board** (start, context,
   board, reports, goals, cleanup); **tickets and review** (records, refine, review, priorities, intake, verify,
   acceptance); **branches, landing and release** (gate and hand-over, batch and bake, store, profiling, release);
   **map and places** (map edits, map intake, curating, looks, placing models); **models and assets** (requests,
   making, fixing, rigging, catalogues, Blender); **play and pictures** (live play, picture machine, players' finds);
   **research**; **knowledge** (the knowledge repo: find, file, publish). Find the skill in
   [the skill index](docs/agents/skills.md), then read `skills/<group>/<name>/SKILL.md` (linked for Claude Code at
   `.claude/skills/<name>`, for Codex through `.agents/skills/indemma-index`; `tools/agent_types.py` writes the links).
   [Roles](docs/agent-workflow.md), [commands](docs/manual/README.md) and [terms](CONTEXT.md) are on demand.
   Use fff when available for this checkout, naming the folder, otherwise search explicit paths.

## Principles

- **No comments in the code.** Write none in code (GDScript, Python, shell, shaders, tests); delete the ones in code you
  change. The why goes in the commit message, the ticket, the ADR or `docs/`; names say the what. Only lines a tool reads
  stay (a test's `# tier:` header, a shebang, a lint or type directive).
- **No quick fixes: solve the root cause.** Find why it broke and change that; never a patch, a special case, a clamp,
  a retry or a loosened check that makes the symptom go away. Principle 1 says how.

1. **Remove a class of bug at its source.** When a kind of bug appears, change the code so it cannot occur: one API, the
   old path deleted, a contract test that forbids the old way (ratchet to 0). Never fix one case at a time with captures,
   and never leave two systems side by side. A new stage, layer or feature is a writer too: look the fact up in
   [the registry](docs/contracts/facts.json) (`tools/facts.py who`) before writing code that decides it, and add the row
   in the same branch if there is none (ADR 0212, [where things are decided](docs/architecture/where-things-are-decided.md)).
   Reason: per-case fixes leave the source alive and the user finds the next ten; every copy the 2026-12-02 audit found
   came in as a feature after this rule, never as a fix.
2. **Tests guard rules, not map state.** A test asserts what any correct map satisfies (footing, nothing sunk, ways climb
   their storey), never today's bake numbers, room lists or recorded goldens. A red snapshot is removed, not re-recorded;
   a timing or load check warns. Nor a source file's wording: no test that a script or shader contains some text (a check
   that FORBIDS an old way across the tree stays). Reason: we edit geometry a lot, and four of five reds one day were
   stale snapshots; on 2026-11-07 a landing failed on a test that land.sh still held an old sentence.
3. **One track at a time, priced first.** Finish and hand over the assigned track before starting another. State workers, model and rough time
   before starting; at most two workers and one adviser at once (board workers: the user's Workers limit, ADR 0397); which job runs where and on which model:
   [fresh agents and models](docs/agent-workflow.md#fresh-agents-and-models) (ADR 0160). New findings become tickets; fix
   at once only what breaks main. Reason: every task exploded in tokens, time and workers.
4. **Keep a job one problem long.** A worker whose job outgrows its brief commits WIP plus a short state note and a fresh
   one continues. Reason: each step re-reads the whole context, so cost grows with the square of the job.
   Start a worker as one of the agent types in `docs/agents/types/` (fixer, reviewer, reader, map-editor) with
   `tools/status_providers.py start PROVIDER TYPE ID` (the context pack as its prompt): it starts without this file and
   holds the worker card (ADR 0412). `tools/agent_types.py` writes each harness's form; never edit those by hand.
5. **Stop on any conflict a script did not resolve.** After a merge, if any path other than generated task views conflicts,
   stop and resolve by hand before adding anything; never chain `git add` or `git commit -a` after a merge, and check
   `git diff --name-only --diff-filter=U` is empty first. Reason: conflict markers were committed three times.
6. **After a landing, the user's own checkout is current.** `tools/land.sh` brings the test machine's along; after any
   other landing run `tools/sync_checkout.sh` and say it is in the user's Indemma folder. On the other machine:
   `git fetch -q origin && tools/sync_checkout.sh --to=origin/main` (without the fetch it reports "already at" a stale
   main; 2026-11-21 the edit machine sat three landings behind). Reason: a stale store or native library broke tests.
7. **No absolute paths in committed files, no machine facts in prose.** Anything that differs per machine or role is a
   `machine.conf` key (`tools/machine.sh --show`): slots, jobs, niceness, scratch, SCREEN, CAPTURES, ROLE, TEST_HOST.
   Name machines by role ("the test machine", "the edit machine"), never by host. Before hand-over,
   `git diff origin/main...HEAD | grep '^+' | grep -E '/(home|tmp)/'` must be empty (write `<storage>/...` or a
   repo path). Reason: one ticket quoting a home folder turned main red (FIX.694, 2026-11-29).

## Boundaries

- Godot 4.7.2, typed GDScript (C++ GDExtension only for optimization); Forward+, Mobile, Compatibility. No addons in what the
  game runs or ships; a tool that helps debug or test may be added if it never ships and needs no editor for any test
  ([ADR 0220](docs/adr/0220-addons-only-for-debugging-and-testing.md)).
  MUME text parsing and the protocol live in the shared C++ libraries, used by the embedded core and
  the separate MMapper fork. See the [protocol contract](docs/specs/mmapper_frontend_protocol_spec.md).
  Read the target repository's instructions before editing it.
- Indemma owns the [room and exit seed](docs/current/map-seed.md) in `data/map/` (ADR 0265).
  MMapper exports are import inputs. Keep 3D placement and visual overrides in the overlay layers with provenance.
- Use typed contexts, `Protocol`, `Grid`, `MaterialLibrary`, `LayoutPipeline`; `tests/architecture_smoke.gd` enforces
  `tests/architecture_allowlist.json`. Folders by who runs the code: `bake/`, `src/shared/<layer>/`,
  `src/runtime/<layer>/`, `tools/` ([architecture](docs/current/architecture.md#layers)).
- One MUME log is not a spec: MUME's output follows each player's settings, and logs carry client and mapper additions
  ([game messages](docs/current/game-messages.md#the-sources-and-the-census)). `data/mobs/mobs.json` is the mob database.
- A new kind of data from MMapper is wired end to end in the same change: the client decodes it and exposes it, with
  labelled stub handlers where nothing uses it yet, never a package the client silently drops.
- MUME community data (the wiki, player-kept lists, MumeDB) may be imported without a licence hunt; record the source URL and fetch date beside the data. Commercial packs are not community data.
- Record asset provenance; flag redistribution limits before committing a pack (the user checks licensing). Models:
  [model process](docs/current/model-process.md); catalogues, reuse first: [catalogue index](docs/current/assets-and-models.md#catalogues).
- Use the [repository and storage guide](docs/manual/store-and-machine.md#where-a-file-goes) and skill
  indemma-where-files-go. Preserve irreplaceable sources in `keep/` and use `storage/` for scratch.

## Verify

- Run Godot, tests, probes and imports through `run.sh` / `tools/godot_slot.sh`, `--headless`; never bypass slots,
  thermal safeguards or another session's lock. Limits and scratch: `tools/machine.sh --show` ([setup](docs/setup.md)).
- SCREEN `ask`: ask and wait before opening anything on the user's screen. CAPTURES `ask`: off-screen captures only
  when requested; `ok`: verification captures need no ask (Light jobs, never while a package runs).
- Before hand-over run `tools/quick_gate.sh` once (plain, no `--auto`), then `tools/handover_check.sh`; a text-only
  branch needs neither (ADR 0057). Exit 75 is neither pass nor failure ([tests and gates](docs/manual/tests-and-gates.md)).
- **Workers do not bake** ([ADR 0140](docs/adr/0140-one-builder-batched-bakes.md)): the landing package's bake is the
  release; any separate trial needs the coordinator's explicit scope ([coordinator rules](docs/manual/landing.md#coordinator-rules-and-lessons)).
- A ratchet (a `tests/*ratchet*.json` ceiling, a size limit) rises only by the user's word, never to land a package.
- Wait for a job only on its record (`tools/wait_for.sh NAME`); never `pgrep -f`, `pkill -f` or a loop on a log line.
  Commit each script and shader's `.uid`; run `tools/worktree_setup.sh` before a worktree's first Godot run.

## Integrate

- Keep other sessions' dirty files intact: never stash, reset, switch the shared checkout's branch, `git add -A`, or
  remove another's worktree or lock. Use a branch/worktree beside active work, stage only your files, claim paths with
  `tools/claim.sh` ([workflow](docs/agent-workflow.md#branches-and-integration)).
- Only the designated coordinator using an integrator machine (`ROLE=integrator`) lands and pushes Indemma `main` and MMapper `mume3d` on `lachupe`,
  never MMapper `master`; always through `tools/land_package.sh` or `tools/land.sh`, never by hand. Others push their
  branch and hand over branch, SHA and gate evidence (skill indemma-gate-and-hand-over); report only when ready or blocked.
- The coordinator is the one builder: one coherent batch, one package, one bake, resumed on failure, never restarted
  (skill indemma-run-batch; [coordinator rules](docs/manual/landing.md#coordinator-rules-and-lessons); reread
  [the checklist](docs/COORDINATOR.md) after every compaction).
- No ticket reaches the user unchecked. Judge room changes on the WHOLE room. New tools-only changes need proof and independent review under ADRs 0222 and 0371 (skill
  indemma-verify-tickets). Every ticket in flight has a pipeline stage ([pipeline](docs/tasks/pipeline.md)).
- Records (tickets in docs/tasks, ADRs in docs/adr, docs/plan, docs/decisions, TODO.md) live on the branch `ledger`, apart
  from main ([ADR 0400](docs/adr/0400-ticket-records-live-on-their-own-branch-apart-from-main.md)); the checkout's paths
  link to its copy in `.records`. All ticket work goes through the ticket skills (`indemma-task-records`,
  `indemma-refine`, `indemma-prioritize`, `indemma-review`, `indemma-verify-tickets`, `indemma-acceptance`,
  `indemma-intake-requests`) and underneath them through scripts (`tools/task_index.py pickup|handover|release|new|route|set|block|unblock|supersede|note`,
  `tools/ticket_review.py`, `tools/verify_tickets.py`, `tools/accept.py`, `tools/finds.py`, `tools/status.py`); never
  hand-edit ticket frontmatter or stage fields. Publish any remaining prose record edit with
  `python3 tools/records.py commit -m MSG PATH...`. Never put a record on a branch for main: a commit names the ticket it
  closes with a `Fixes: ID` trailer, and the landing writes that ticket's stage on the records branch.
- Check the project Git identity with `git config user.email` before committing. The CHANGELOG entry comes from a `Changelog:` trailer via `land.sh`; never edit
  `CHANGELOG.md` on a branch.
- `data/overlays/found.json` has one designated writer; never write `data/world_overlay.json` from a worktree.
