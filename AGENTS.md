# BAKE IS EXPENSIVE. TRY TO SAVE TIME AND NOT REBAKE

**The strictest rule here, above everything below** (the user, 2026-12-30: "Add the most strict rule at the very top").
A bake with its checks costs 30-60 minutes or more of the one bake machine, however small the change.

- **Before any fix while a package or bake is running or has just run, answer: does it make the bake run again?** Changes to
  hand layers (`data/overlays/layout_hand.json` and the like), bake code or bake inputs do. A changed hand layer also makes
  `data/overlays/found.json` out of date.
- **Find out what a red actually does before fixing it.** If nothing the player sees changes (a stale record, a warning,
  a bookkeeping value), do not merge it into the running package: it goes with the next bake, and the user is asked
  whether to let the check through for this one.
- **If a rebake seems needed, tell the user first:** what changes on screen, which steps rerun, the minutes it costs, and
  the way without it.
- **Catch it before the bake:** run the checks on each branch and each merge, not for the first time after the bake.
- **Never restart from nothing** when an earlier good bake's results can be used; check which run a resume continues.

How to recover a failed package without starting over: `docs/manual/landing.md`, "A failed package is not lost".

# Working in Indemma — shared agent instructions

Rules for every coding agent, whatever the provider; `CLAUDE.md` imports this file. It holds the standing rules only.
Procedures are skills, commands are the manual, and task state lives in task records.

## Keep the goal through the discussion

- The topic lead owns the user conversation and one current plan on the ledger. Answer questions and resume. Only the
  user's explicit change of goal or priority changes the order. Record steering at once, with the step it displaced.
- Run the [track check](skills/session/indemma-track-check/SKILL.md) at resume, after steering, before assigning work and
  after every landing or review. Keep acceptance short and proportionate
  ([session workflow](docs/agent-workflow.md#keeping-a-track-on-course)).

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
   Every ticket needs one [indemma-review](skills/tickets/indemma-review/SKILL.md) by a fresh agent before it lands.
   Related tickets may share one review run.
5. Skills are procedures, loaded only when the job needs one (ADR 0507). Find the skill in
   [the skill index](docs/agents/skills.md), then read `skills/<group>/<name>/SKILL.md` (`tools/agent_types.py` writes each
   harness's links). [Roles](docs/agent-workflow.md), [commands](docs/manual/README.md) and [terms](CONTEXT.md) are on
   demand. Use fff when available for this checkout, naming the folder, otherwise search explicit paths.

## Principles

- **No comments in the code.** Write none (GDScript, Python, shell, shaders, tests); delete the ones in code you change.
  The why goes in the commit message, the ticket, the ADR or `docs/`; names say the what. Only lines a tool reads
  stay (a test's `# tier:` header, a shebang, a lint or type directive).
- **GDScript follows [the style page](docs/current/gdscript-style.md).** Read skill indemma-gdscript before writing or
  reviewing a `.gd` file: Godot 4.7.2 only, typed, signals and calls by reference never by name, engine names from the
  class reference never from memory. New code adds no old-way idiom.
- **No quick fixes: solve the root cause.** Never a patch, a special case, a clamp, a retry or a loosened check that
  makes the symptom go away.

1. **Remove a class of bug at its source.** Change the code so that kind of bug cannot occur: one API, the
   old path deleted, a contract test that forbids the old way (ratchet to 0). Never fix one case at a time with captures,
   and never leave two systems side by side. A new stage, layer or feature is a writer too: look the fact up in
   [the registry](docs/contracts/facts.json) (`tools/facts.py who`) before writing code that decides it, and add the row
   in the same branch if there is none (ADR 0212, [where things are decided](docs/architecture/where-things-are-decided.md)).
2. **Tests guard rules, not map state.** A test asserts what any correct map satisfies (footing, nothing sunk, ways climb
   their storey), never today's bake numbers, room lists or recorded goldens. A red snapshot is removed, not re-recorded;
   a timing or load check warns. No test that a source file, script or shader contains some text (a check that FORBIDS an
   old way across the tree stays).
3. **One track at a time, priced first.** Finish and hand over the assigned track before starting another. State workers,
   model and rough time before starting. A main session holds topic, plan and checks; the work runs in bounded subsessions
   on Opus at medium effort, which may start quick Sonnet workers (ADR 0455); the user sets how many run at once; for now
   Codex only makes images. Which job runs where and on which model:
   [fresh agents and models](docs/agent-workflow.md#fresh-agents-and-models) (ADR 0507). New findings become tickets; fix
   at once only what breaks main.
4. **Keep a job one problem long.** A worker whose job outgrows its brief commits WIP plus a short state note and a fresh
   one continues: each step re-reads the whole context, so cost grows with the square of the job. Start a worker as one of
   the agent types in `docs/agents/types/` (fixer, reviewer, reader, map-editor) with
   `tools/status_providers.py start PROVIDER TYPE ID` (the context pack as its prompt): it starts without this file and
   holds the worker card (ADR 0507). `tools/agent_types.py` writes each harness's form; never edit those by hand.
5. **Stop on any conflict a script did not resolve.** After a merge, if any path other than generated task views conflicts,
   stop and resolve by hand before adding anything; never chain `git add` or `git commit -a` after a merge, and check
   `git diff --name-only --diff-filter=U` is empty first.
6. **After a landing, the user's own checkout is current.** `tools/land.sh` brings the test machine's along; after any
   other landing run `tools/sync_checkout.sh` and say it is in the user's Indemma folder. On the other machine:
   `git fetch -q origin && tools/sync_checkout.sh --to=origin/main` (without the fetch it reports "already at" a stale main).
7. **No absolute paths in committed files, no machine facts in prose.** Anything that differs per machine or role is a
   `machine.conf` key (`tools/machine.sh --show`): slots, jobs, niceness, scratch, SCREEN, CAPTURES, ROLE, TEST_HOST.
   Name machines by role ("the test machine", "the edit machine"), never by host. Before hand-over,
   `git diff origin/main...HEAD | grep '^+' | grep -E '/(home|tmp)/'` must be empty (write `<storage>/...` or a
   repo path).

## Boundaries

- Godot 4.7.2, typed GDScript (C++ GDExtension only for optimization; see [GDScript style](docs/current/gdscript-style.md));
  Forward+, Mobile, Compatibility. No addons in what the
  game runs or ships; a tool that helps debug or test may be added if it never ships and needs no editor for any test
  ([ADR 0220](docs/adr/0220-addons-only-for-debugging-and-testing.md)).
- MUME text parsing and the protocol live in the shared C++ libraries, used by the embedded core and
  the separate MMapper fork. See the [protocol contract](docs/specs/mmapper_frontend_protocol_spec.md).
  Read the target repository's instructions before editing it.
- Indemma owns the [room and exit seed](docs/current/map-seed.md) in `data/map/` (ADR 0265).
  MMapper exports are import inputs. Keep 3D placement and visual overrides in the overlay layers with provenance.
- Use typed contexts, `Protocol`, `Grid`, `MaterialLibrary`, `BakedMapLoad`; `tests/architecture_smoke.gd` enforces
  `tests/architecture_allowlist.json`. Folders by who runs the code: `bake/`, `src/shared/<layer>/`,
  `src/runtime/<layer>/`, `tools/` ([architecture](docs/current/architecture.md#layers)).
- Before you change bake code, a step's row in `bake/recipe.py` or a file the bake writes, read
  [the rules of the bake](docs/contracts/bake-rules.md). They are exact and numbered, and each names what holds it.
  `python3 -m bake.tools.step_contract TAG` prints what a step may read and must write.
- One MUME log is not a spec: MUME's output follows each player's settings, and logs carry client and mapper additions
  ([game messages](docs/current/game-messages.md#the-sources-and-the-census)). `data/mobs/mobs.json` is the mob database.
- A new kind of data from MMapper is wired end to end in the same change: the client decodes it and exposes it, with
  labelled stub handlers where nothing uses it yet, never a package the client silently drops.
- MUME community data (the wiki, player-kept lists, MumeDB) may be imported without a licence hunt; record the source URL
  and fetch date beside the data. Commercial packs are not community data.
- A house's inside is sized by its use, not by its outside: [the rule](docs/current/house-parts.md#inside-and-outside-are-two-sizes).
- Record asset provenance; flag redistribution limits before committing a pack (the user checks licensing). Models:
  [model process](docs/current/model-process.md); catalogues, reuse first: [catalogue index](docs/current/assets-and-models.md#catalogues).
- Use the [repository and storage guide](docs/manual/store-and-machine.md#where-a-file-goes) and skill
  indemma-where-files-go. Preserve irreplaceable sources in `keep/` and use `storage/` for scratch.

## Verify

- Run Godot, tests, probes and imports through `run.sh` / `tools/godot_slot.sh`, `--headless`; never bypass slots,
  thermal safeguards or another session's lock. Limits and scratch: `tools/machine.sh --show` ([setup](docs/setup.md)).
- SCREEN `ask`: ask and wait before opening anything on the user's screen. CAPTURES `ask`: off-screen captures only
  when requested; `ok`: verification captures need no ask (Light jobs, never while a package runs).
- Before hand-over run `tools/quick_gate.sh --landing` once on the branch's tip (ADR 0513; the plain `tools/quick_gate.sh`
  is feedback while working, never `--auto`), then `tools/handover_check.sh`; a text-only
  branch needs neither (ADR 0515). Exit 75 is neither pass nor failure ([tests and gates](docs/manual/tests-and-gates.md)).
- **Workers do not bake** ([ADR 0515](docs/adr/0515-sessions-code-one-coordinator-bakes-and-lands-in-batches-bakes-run-at.md)): the landing package's bake is the
  release; any separate trial needs the coordinator's explicit scope ([coordinator rules](docs/manual/landing.md#coordinator-rules-and-lessons)).
- A ratchet (a `tests/*ratchet*.json` ceiling, a size limit) rises only by the user's word, never to land a package.
- Wait for a job only on its record (`tools/wait_for.sh NAME`); never `pgrep -f`, `pkill -f` or a loop on a log line.
- Commit each script and shader's `.uid`; run `tools/worktree_setup.sh` before a worktree's first Godot run.

## Integrate

- Keep other sessions' dirty files intact: never stash, reset, switch the shared checkout's branch, `git add -A`, or
  remove another's worktree or lock (only `tools/worktree_sweep.py` clears landed, clean, idle ones). After LANDED remove
  your own with it; push work that has not landed before you stop. Use a branch/worktree beside active work, stage only your files, claim paths with
  `tools/claim.sh` ([workflow](docs/agent-workflow.md#branches-and-integration)).
- Only the designated coordinator using an integrator machine (`ROLE=integrator`) lands and pushes Indemma `main` and MMapper
  `mume3d` on `lachupe`, never MMapper `master`; always through `tools/land_package.sh` or `tools/land.sh`, never by hand.
  Others push their branch and hand over branch, SHA and gate evidence (skill indemma-gate-and-hand-over); report only
  when ready or blocked.
- The coordinator is the one builder: one coherent batch, one package, one bake, resumed on failure, never restarted
  (skill indemma-run-batch; [coordinator rules](docs/manual/landing.md#coordinator-rules-and-lessons); reread
  [the checklist](docs/COORDINATOR.md) after every compaction).
- **One rule closes a ticket** ([ADR 0521](docs/adr/0521-one-rule-closes-a-ticket-an-independent-review-that-names-its-check-a.md), `missing()` in tools/verification_routes.py):
  one independent review from before the landing, which names the check that proves the fix (a PERF ticket: its measured
  number), or the user's own dated words. Pictures only where the request stored a camera. Without them the ticket stays open and
  says what is missing (skills indemma-review, indemma-verify-tickets). Never record your own opinion as the user's word.
- No ticket reaches the user unchecked (skill indemma-verify-tickets). Judge room changes on the WHOLE room. Every ticket in flight has a pipeline stage ([pipeline](docs/tasks/pipeline.md)).
- Records (tickets in docs/tasks, ADRs in docs/adr, docs/plan, docs/decisions, TODO.md) live on the branch `ledger`, apart
  from main ([ADR 0519](docs/adr/0519-records-live-on-the-ledger-branch-tools-write-every-state-and-pickup-n.md)); the checkout's paths
  link to its copy in `.records`. All ticket work goes through the ticket skills
  ([skill index](docs/agents/skills.md)) and underneath them through scripts (`tools/task_index.py pickup|handover|release|new|route|set|block|unblock|supersede|note`,
  `tools/ticket_review.py`, `tools/verify_tickets.py`, `tools/accept.py`, `tools/finds.py`, `tools/status.py`); never
  hand-edit ticket frontmatter or stage fields. Publish any remaining prose record edit with
  `python3 tools/records.py commit -m MSG PATH...`. Never put a record on a branch for main: a commit names the ticket it
  closes with a `Fixes: ID` trailer, and the landing writes that ticket's stage on the records branch.
- Check the project Git identity with `git config user.email` before committing. The CHANGELOG entry comes from a
  `Changelog:` trailer via `land.sh`; never edit `CHANGELOG.md` on a branch.
- `data/overlays/found.json` has one designated writer; never write `data/world_overlay.json` from a worktree.
