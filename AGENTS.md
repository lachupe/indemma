# Working in Indemma — shared agent instructions

Rules for Codex, Claude and other coding agents; provider independent. `CLAUDE.md` imports this file. It holds the standing
rules only. Procedures are skills, commands are the manual, and task state lives in task records.

## Start

- Start in the repository or worktree root, not the parent `mume/`. Check `git status --short`, the branch and
  `git worktree list`. Read the assigned task (`tools/task_index.py show ID`) and its row of
  [the project index](docs/project-index.md); never load the whole backlog, changelog or a handover chain.
- Code and executable contracts are current truth; accepted designs explain intent; dated research and handovers are
  evidence. Report a conflict with the task, do not revive an old plan.
- Taste and standing choices: [decisions](docs/decisions/current-project-decisions.md); checkable rules:
  [contracts](docs/contracts/README.md). Old owners, pauses and proposals are not policy.
- **Record decisions (an important step).** A decision by the user that changes how something is built or judged gets
  an ADR in [docs/adr](docs/adr/INDEX.md), in the same landing as the change; before proposing a design, search the index
  (`grep -i WORD docs/adr/INDEX.md`) and read the section for your area. A newer ADR overrides an older one; the old one is marked superseded, never rewritten.
- **Skills first.** Procedures for the common jobs are skills, `.claude/skills/<name>/SKILL.md`, linked for Codex as
  `.agents/skills/<name>` (one body; `tests/test_agent_skills.py`). Claude and Codex load them by their `description`;
  any other agent reads the one that fits before starting. Each says where it runs (`Runs:`).
- **First, skill indemma-start-session**: the current goals ([docs/plan/goals.md](docs/plan/goals.md)), the
  [roadmap](docs/plan/roadmap.md), your role and where the state lives; again after every compaction.
- Steps and ownership: [agent workflow](docs/agent-workflow.md). Commands: [manual](docs/manual/README.md). Words:
  [CONTEXT.md](CONTEXT.md), on demand.
- Search with the fff MCP tools when the session has them (`fff`, `fff-mmapper`, `fff-knowledge`, `fff-store`); name
  the folder in the first query. Without them, or in a sibling worktree, use Grep with an explicit path.

## Principles

The user's rules, with the reason; each came from a day that went wrong.

The user, 2026-12-05: "Setup a general rule - no comments in the code." and "Do not quick fi, solve the root cause."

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
3. **One track at a time, priced first.** Finish a track, hand over, ask what is next. State workers, model and rough time
   before starting; at most two workers and one adviser at once; which job runs where and on which model:
   [fresh agents and models](docs/agent-workflow.md#fresh-agents-and-models) (ADR 0160). New findings become tickets; fix
   at once only what breaks main. Reason: every task exploded in tokens, time and workers.
4. **Keep a job one problem long.** A worker whose job outgrows its brief commits WIP plus a short state note and a fresh
   one continues. Reason: each step re-reads the whole context, so cost grows with the square of the job.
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
  MUME parsing lives in sibling MMapper and arrives as `MMapper.*` packages
  ([spec](docs/specs/mmapper_frontend_protocol_spec.md)); read its `AGENTS.md` before editing it.
- MMapper owns the integer grid and room graph; float coordinates and local spaces live here. Authored changes are
  reversible overlay entries with provenance; every prop keeps its reason.
- Use typed contexts, `Protocol`, `Grid`, `MaterialLibrary`, `LayoutPipeline`; `tests/architecture_smoke.gd` enforces
  `tests/architecture_allowlist.json`. Folders by who runs the code: `bake/`, `src/shared/<layer>/`,
  `src/runtime/<layer>/`, `tools/` ([architecture](docs/current/architecture.md#layers)).
- One MUME log is not a spec: MUME's output follows each player's settings, and logs carry client and mapper additions
  ([game messages](docs/current/game-messages.md#the-sources-and-the-census)). `data/mobs/mobs.json` is the mob database.
- A new kind of data from MMapper is wired end to end in the same change: the client decodes it and exposes it, with
  labelled stub handlers where nothing uses it yet, never a package the client silently drops.
- MUME community data (the wiki, player-kept lists, MumeDB) may be imported without a licence hunt (the user, "This is
  a freeware"); record the source URL and fetch date beside the data. Commercial packs are not community data.
- Record asset provenance; flag redistribution limits before committing a pack (the user checks licensing). Models:
  [model process](docs/current/model-process.md); catalogues, reuse first: [catalogue index](docs/current/assets-and-models.md#catalogues).
- Where a file goes ([ADR 0096](docs/adr/0096-knowledge-repo-is-the-shareable-study-base.md), skill indemma-where-files-go):
  what the game, bake or tools read stays in Indemma; studies go to indemma-knowledge; a command can remake it →
  `storage/`; it cost money or the user's time → `keep/` (delete nothing there).

## Verify

- Run Godot, tests, probes and imports through `run.sh` / `tools/godot_slot.sh`, `--headless`; never bypass slots,
  thermal safeguards or another session's lock. Limits and scratch: `tools/machine.sh --show` ([setup](docs/setup.md)).
- SCREEN `ask`: ask and wait before opening anything on the user's screen. CAPTURES `ask`: off-screen captures only
  when requested; `ok`: verification captures need no ask (Light jobs, never while a package runs).
- Before hand-over run `tools/quick_gate.sh` once (plain, no `--auto`), then `tools/handover_check.sh`; a text-only
  branch needs neither (ADR 0057). Exit 75 is neither pass nor failure ([tests and gates](docs/manual/tests-and-gates.md)).
- **Workers do not bake** ([ADR 0140](docs/adr/0140-one-builder-batched-bakes.md)): the landing package's bake is the
  release; a trial look before landing is the coordinator's call ([coordinator rules](docs/manual/landing.md#coordinator-rules-and-lessons)).
- A ratchet (a `tests/*ratchet*.json` ceiling, a size limit) rises only by the user's word, never to land a package.
- Wait for a job only on its record (`tools/wait_for.sh NAME`); never `pgrep -f`, `pkill -f` or a loop on a log line.
  Commit each script and shader's `.uid`; run `tools/worktree_setup.sh` before a worktree's first Godot run.

## Integrate

- Keep other sessions' dirty files intact: never stash, reset, switch the shared checkout's branch, `git add -A`, or
  remove another's worktree or lock. Use a branch/worktree beside active work, stage only your files, claim paths with
  `tools/claim.sh` ([workflow](docs/agent-workflow.md#branches-and-integration)).
- Only the designated integrator (`ROLE=integrator`) lands and pushes Indemma `main` and MMapper `mume3d` on `lachupe`,
  never MMapper `master`; always through `tools/land_package.sh` or `tools/land.sh`, never by hand. Others push their
  branch and hand over branch, SHA and gate evidence (skill indemma-gate-and-hand-over); report only when ready or blocked.
- The coordinator is the one builder: one coherent batch, one package, one bake, resumed on failure, never restarted
  (skill indemma-run-batch; [coordinator rules](docs/manual/landing.md#coordinator-rules-and-lessons); reread
  [the checklist](docs/COORDINATOR.md) after every compaction).
- No ticket reaches the user unchecked, and a ticket is judged on the WHOLE room, never only the line it names (skill
  indemma-verify-tickets). Every ticket in flight has a pipeline stage ([pipeline](docs/tasks/pipeline.md)).
- Commit as `lachupe@gmail.com`. The CHANGELOG entry comes from a `Changelog:` trailer via `land.sh`; never edit
  `CHANGELOG.md` on a branch.
- `data/overlays/found.json` has one designated writer; never write `data/world_overlay.json` from a worktree.
