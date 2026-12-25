---
name: indemma-run-batch
disable-model-invocation: true
description: >-
  Run a Indemma landing batch as the coordinator, the one builder (the solo warrior loop): collect a coherent batch of
  handed-over branches, try the bake as one package, fix a red on the branch and resume the same package, land, and get
  its tickets checked on the whole room. Use for "solo warrior", "collect a batch", "land these", "try the bake",
  "PLEASE LAND" queues, "the package failed", "resume s1128x", "what is the package doing". Workers use
  gate-and-hand-over instead.
---

# Run a batch

Runs: the coordinator's own session; never delegated ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

This skill is the one statement of the batch loop and its recovery (ADR 0140 one builder). Commands and the coordinator's lessons: docs/manual/landing.md; the checklist to reread after every compaction and before each package: docs/COORDINATOR.md; why recovery works as it does, with the pilot's timings: docs/tasks/batch-resume/spec.md. One coordinator session leads and lands; either machine can host it, the coordinator decides where, and the landing commands run on the test machine (ADR 0200).

## The loop: solo warrior (the user, 2026-12-01)

"You work in a solo warrior mode, write code (collect batches), try bake, if it fails, fix isntantly without throwing stuff
out, retry, land asap." (Also 2026-11-30: "focus on fixing without rebaking and then actually landing things".) In order:

1. **Code and collect.** Branches are coded and gated on their worktrees (yours or a worker's); gated ones go into ONE
   batch (`tools/landing_queue.py add`). A bake starts only at the 13:00 or 22:00 cut-off (the test
   machine's time), as one package of every gated bake branch handed over before it (ADR 0421). Between the windows
   land only branches that need no bake.
2. **Try the bake.** `tools/land_package.sh NAME BRANCH...` (Commands 4). One bake per batch.
3. **It fails: fix at once, on the branch, yourself.** Read the evidence (Commands 5), fix the cause in the branch (or a fix
   branch), commit, push. Never drop the batch, never start a new package, never throw a bake away, never hand the red
   back to a worker and wait. Drop a branch only when it cannot be fixed within the hour (docs/COORDINATOR.md "2. Packages:
   batch, always").
4. **Retry the same package.** `tools/land_package.sh --resume NAME` (Commands 6): bake/needs.py decides whether the fix needs a bake; the release replays what did not move;
   a test or docs fix bakes nothing.
5. **Land as soon as it is green.** A trial bake before it: `python3 tools/room_changes.py trial NAME --world=OUT BRANCH...` keeps the tied and Fixes: tickets' prints on the trial by ticket; verdicts on the trial's pictures (`verify_tickets.py apply --trial`) stand after the landing where the landed print equals the trial's.
   Landing: No extra look, no second bake; pictures come after the landing (Commands 7). A later bake branch waits
   for the next window.

## Commands

The loop's steps refer to these by number ("Commands 4"); "step N" elsewhere in the docs means this list.

1. **Where things stand first**: `tools/status.py board` for shared state and indemma-channel for messages. For local diagnostics see docs/COORDINATOR.md section 1. A package already running: wait with `tools/wait_for.sh package-NAME` (exit 3 `WAITING:` = it has waited 5 min in the landing queue or for slots: look at what holds it, then wait again); start nothing else on the test machine meanwhile, and land nothing but text beside it (land.sh refuses, R2).
2. **Choose the batch**: the gated branches handed over via `tools/task_index.py handover ID` (`handed-over`) and "PLEASE LAND branch @ SHA" (`tools/landing_queue.py`), one topic, several branches together. Put it on the board at once: `tools/status.py plan NAME [--bake] [--window=…] BRANCH@SHA...`, and `tools/status.py landings open|closed --why=… --send=…` when what sessions may send changes. Move each queued branch's tickets to `package` (`python3 tools/task_index.py stage ID package --branch=BRANCH@SHA`) when scheduling it for a later bake window. Check each: origin's SHA is the one handed over, the hand-over line (handover_check) is there, CONTAINS branches go together or not at all. For a bake, `tools/bake_candidates.py add BRANCH...` on entry and `list` before the start say which were tested at exactly their commit (BAKE.189). Text-only branches land with `tools/land.sh --no-tests` (ADR 0057), outside a package. Freeze the list at the first bake; landing-tool branches land alone, never in a package; a gated and reviewed bake-pipeline branch rides in the next package that bakes, never in one without a bake (ADR 0524); a wide round goes as a no-bake build first, then one bake build (docs/COORDINATOR.md section 2). Two branches that edit the same hot file go to one worker, not one package.
3. **Before the package**, on the merged integration branch: `tools/merge_survival.py BRANCH...` (every added line survives); a conflicted hand layer goes through `tools/hand_merge.py`, never by hand.
4. **Run it**: `tools/land_package.sh NAME BRANCH...` in the background with a long timeout (two hours). It merges, marks the package's `Fixes:` tickets `baking` on `ledger` (`tools/land_stages.py mark`), applies specs, refreshes found, runs the preflight, then `land.sh --gate --bake`: bake/needs.py decides the bake, the gate runs once before it, the release verifies, the store push, the landing. The tool records package steps and notifies the coordinator on the board. Start it from a checkout at origin/main (`git -C CHECKOUT checkout --detach origin/main` first): it refuses a checkout whose tools/ or bake/ are behind main (exit 5, once at the start; `--allow-stale-tools` only when you mean it). No captures on that machine while a package runs.
5. **Read the result, never steps.log by hand**: `python3 tools/package_status.py NAME` (attempts, the failed phase and check, each attempt's own evidence file, the next supported command). UNKNOWN means the run is not visible from here (another host or sandbox): ask where it runs; never resume on it.
6. **A failure**: a gate red that only some branches reach has already dropped them and queued `--resume NAME` first (FIX.791 9c; steps.log says DROPPED, the board names them): tell their sessions and let it run. Otherwise read the evidence it names, fix on the branch (or a new fix branch), commit, push, then `tools/land_package.sh --resume NAME [--dry-run] [BRANCH...]` (the flag FIRST, before NAME) on the SAME package, never a new one. bake/needs.py decides: a test, ticket or docs fix bakes nothing; a data or bake-code fix bakes, continuing the kept failed bake from its failed step (refused, naming the step, when the fix changed an earlier step's code: `--resume NAME --bake-from=TAG`). Observed: s1128g failed at the gate on an untracked `.uid` 87 s in, before any bake; the fix branch and `--resume` landed it with one bake across both attempts (land.attempt-1.log, land.log).
   A package that ends `NO SLOT` (exit 75) is no failure: nothing is red, every branch and the bake are kept, the line names what held the slots or the memory. The queue is held with this package first and goes on by itself once there is room (`tools/landing_queue.py show` says until when); do not start another package into the same shortage. After a notice that it no longer asks: free the memory, then `tools/landing_queue.py start` (asks afresh) or `start --now`.
   From its bake on the package has the machine until it lands (BAKE.189, [the machine lease](../../../docs/manual/landing.md#the-machine-lease)): run each fix's single tests with `MACHINE_LEASE=NAME` before the command, `tools/machine_lease.py renew NAME` while you work without one (30 idle minutes end it), `release NAME` when you give the package up.
   A red at the release verify: prove the fix offline on the failed bake's own `data/world` in the landing worktree first.
   A land job that ends with exit 7 is landed (pushed; only the shared checkout stayed behind): follow its `land.sh: RED:` lines, never re-run or resume it.
   A failed store push: since FIX.686 the package publishes only a world that passed release verify and stops on exit 2 (never verified) or 3 (pushed, record not committed); read publish.log, fix, then `--resume`.
7. **After LANDED**: `land.sh` ran `tools/land_stages.py` on the records branch `ledger` (ADR 0400) to record `landed:` and close its `Fixes:` tickets that hold a review and a named check, or stage them `shots` (a stored request camera) or `live` with what is missing (ADR 0521), and the package's tied feed staged its tied ones: `land_package.sh` prints the rooms of every active ticket "Covered by" a root its branches name (the root: a `Root: FIX.NNN` trailer and the `Fixes:` tickets; `land_stages.roots()`; a branch handed over for a ticket no such trailer names is dropped before its merge, FIX.1189) before and after, and `tools/land_stages.py feed` stages those whose print changed (`landed:`, shots) and lists the unchanged directly on `ledger`, and sends the package's own `Fixes:` tickets whose rooms printed unchanged in a new bake their work feeds (`land_stages.not_baked()`) back to the pool with a `## Verification DAY: failed` section (`feed: held`) (steps.log `feed:` lines; on `feed: failed (feed.log)`, rerun `python3 tools/land_stages.py feed --judged=<storage>/packages/NAME/feed.json`). The per-root report (tied edits changed / pictured / passed / failed / unchanged) is in steps.log (`report:`) and `<storage>/packages/NAME/feed-report.txt`; `python3 tools/room_changes.py report --package=NAME` counts again after the verdicts. `tools/ticket_review.py closing` lists what the open ones lack. Then run indemma-verify-tickets (off-screen pictures, a verifier judges each on the WHOLE room). Reply LANDED to each branch's owner so it removes its worktree. Then clean the test machine's disk after every landing: skill indemma-cleanup, "The coordinator, after every landing" (all landed idle worktrees, scratch, temp files, tool logs, the import cache).
8. **Record**: what the user decided goes into an ADR on `ledger` at once (ADR 0400); new findings become tickets (indemma-task-records); report with the indemma-report skill when asked.
