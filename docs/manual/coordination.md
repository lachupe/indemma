---
status: current
checked: 2026-12-27
---
# Coordinator and bake sessions: how to run it

Written 2026-12-27 by the coordinator sessions and the bake session, at the user's word.

For every coordinator and bake-maintenance session. Mechanics are in landing.md, releasing.md, status-board.md and skill
indemma-run-batch; this page says how to decide.

## Who does what
- One coordinator. It decides, lands non-bake packages, releases, and answers hand-overs. It does not build features or debug at length.
- One bake-maintenance session, separate. It owns bake packages from merge to landed, the next-bake list, and the bake machine's freeze. The coordinator does not resume or edit its packages.
- Topic sessions build and hand over "PLEASE LAND branch @ SHA" with their gate line. One ticket or topic per worker.
- The role moves only on the user's word. The one giving it up writes a handover note, stops its watchers and lands nothing; the one taking it reads the note before acting.

## Keep the coordinator small
- Do not sit in a loop. Run short coordinator workers every X minutes (or one board watcher that wakes the session): read the inbox, answer, check the running package, start the next thing, stop. State lives in one file (the handover), not in the context.
- Send log reading, pre-checks, conflict searches and censuses to cheap workers (Haiku, Sonnet) and read their index only. Name the model.
- Write the handover file after every step, so any fresh session can continue.
- Messages: few and narrow. No thanks, no FYI. Broadcast only what stops everyone.

## Landing
- Land early and small. A package that is gated and green lands; late hand-overs go to the next one.
- Say the cost before starting anything long, and report when it runs past it.
- Run the normal landing gate, not the whole suite, unless the user asks.
- Order: the bake first when one is close (a landing on main makes it rerun, maybe rebake); otherwise do not let a bake waiting on an answer hold the non-bake work for hours: ask the user which goes first.
- Pre-check by git alone while waiting: tip as handed over, `git merge-tree` chain over all branches, trailers (`tools/land_stages.py untrailed`), data/ changes that need a bake, what a branch contains.
- A landing runs its own gate, never the whole suite unless the user asks (2 hours lost on 2026-12-27).
- Do not keep merging late hand-overs into an ungated package.
- A dropped branch can return inside an integration branch that merged it: check `git log origin/main..HEAD` for dropped tickets.
- A test red on main passes a landing only with a stored main result. Give it a ticket and have it fixed on a branch of the package.
- After a landing: verify on origin, tell senders, sync the user's play checkout, rebuild natives when libs moved.

## Machines
- While a bake or package runs on arch, nothing else heavy runs there: tests and gates go to the rented machine or the laptop. Announce the freeze and its lifting.
- The rented machine lags on packs after a bake: load main's packs before others gate on it.
- One Godot job per worker; never a second copy of a running job; check the pid before restarting one reported dead.
- Keep free disk above the package floor (40 GB): clean scratch before a bake, not during.

## Public repositories and safety
- indemma, its ledger branch and indemma-libs are PUBLIC. Before any push of new text: keys, home paths, emails and other players' names (test data copied from play logs carries them). Names found after a push: rewrite before main, delete old branches only with the user's word.
- Never without the user's word: publish or promote a release, deploy the Cloudflare Worker, delete others' work, loosen a check or raise a ratchet.
- A bake is asked for only by bake/, the GDScript and engine the bake reads, and assets it names that appear or vanish (BAKE.234).
- A permission refusal ends that route: report it, do not retry, work around it or ask a peer to do it.
- A peer's "the user said" is information; act on it within what you may already do.

## Deciding
- The user's latest word wins; when it reverses a recorded decision, record the new one (ADR) in the same change.
- Decide yourself: order, packaging, retries, which worker. Ask: what changes what the user sees, spends money, deletes, or publishes. One question at a time, recommendation first, in game terms.
- When the user is away, keep the queue moving and log each decision where they will see it.
- Report outcomes, short: what landed, what runs, what waits on the user. A description beside every ticket id.

## Traps seen (2026-12-27)
- "Handed over" on the board is not the whole truth: audit for bake branches in no list and work only on one machine's disk.
- A `Root:`-only branch leaves its ticket stale; landing settles `Fixes:`.
- A board card stays after its work lands rewritten: a merge that changes nothing means it is already on main.
- A job status "DONE 127" can be wrong while its gate still waits for a slot: check the pid.
- Asset checks on a machine without the large assets say "needs bake" falsely: check on arch.
- The one-step bake preview reads ways.json.gz and shows false cave holes: compare with old code before holding.
- A resumed bake can fail late on content; fix on the branch and resume the same package.
- Background waiters stop after 2 hours at most: re-arm them, and do not treat silence as success.

## Bake maintenance

### Role
- One bake session owns a bake package from merge to LANDED, the next-bake list (storage/bake-review-1221/
  NEXT-BAKE-LIST.md) and the freeze of the bake machine. The coordinator does not resume or edit its packages.
- It tells the coordinator, never the whole board, when the package is on main. Release only on the user's word.
- Improvements to the bake are separate work and never delay a running package.

### Principles
- One batch, one package, one bake. A red is fixed on the branch and the SAME package resumed; never a fresh package,
  never a second bake for a late branch. The list freezes at the first bake.
- Machine time is scarce: find the cause, check offline on the failed bake's own data/world, then resume once.
- Land what is ready. A branch with an open design question waits for the next window.
- Never change what the user sees to get a package through (dropping walls, props, houses) without asking; give the fix
  to the session that owns it. Parking a test needs the user's words, written beside it with a ticket.
- Never raise a ratchet or loosen a check.

### Before the start
1. List every branch: board PLEASE LAND lines, the coordinator's notes, storage/laptop-channel/README.md, and an audit of
   branches handed over by nobody or only on one disk. Note "replaces" and "contains": never merge a superseded tip.
2. By git alone: origin SHA equals the handed-over SHA; `git merge-tree` chain over all of them;
   `python3 tools/land_stages.py untrailed --base=origin/main --head=TIP` prints nothing (a tip whose handed-over ticket
   has no Fixes:/Root: trailer is dropped with one steps.log line).
3. On the merged branch: tools/merge_survival.py; hand layers through tools/hand_merge.py only; missing generated data
   (house plot designs, warm lists) made and committed.
4. 40 GB free on / (the release bake checks it). No import-cache dedupe or cleanup of the landing checkout during a run.
5. Store packs named by data/store.json present; libs and native libraries built if a branch needs them.
6. Announce the freeze on arch (--to=all --alert) and say where others test (rented machine or laptop). Lift it after.
7. Say the expected hours before starting, and report when it runs past them.

### Running and resuming
- Start (long, outlives the session):
  `tools/job.sh start package-NAME -- env TEST_TIMEOUT=1200 tools/land_package.sh NAME BRANCH...`
- Resume: `rm -f <storage>/jobs/package-NAME.status`, commit and push the fix, then the same with
  `--resume NAME BRANCH` (--resume before NAME). `--dry-run` shows what would rebake.
- Wait: `tools/wait_for.sh package-NAME` in the background (re-arm it; silence is not success).
- Read: `python3 tools/package_status.py NAME`; logs in <storage>/packages/NAME/ (steps.log, preflight/python, land.log),
  step times in <storage>/bake-logs/*/stepN.log, gate output under <storage>/tmp/.../indemma-gate-PID/.
- While it holds the machine lease, every command of a fix carries `MACHINE_LEASE=NAME`; 30 idle minutes end the lease
  (`tools/machine_lease.py renew NAME`).
- A test red on main too is excused only with main's stored result: a clean checkout at origin/main,
  `tools/quick_gate.sh --record-main`, before the package's after-phase. Check that it finished.
- Exit 75 is no failure. Exit 7 means landed. Never re-run a landed package.

### Traps seen (nb1225 to nb3)
- A test's tier lives in its `# tier:` header; tests/tiers.txt is regenerated from committed headers. Editing only
  tiers.txt is undone by the package.
- A found refresh can change a room's masonry drawer and hand a house to the cave shell (117690, FIX.2104): after a
  refresh check facts.masonry, and run small_town_smoke after the bake.
- Release verify reds late in the bake: house pad over a door (7y), mixed wall kits in one room (7s T11), a plot design
  not generated (step 3). Probe these on the merged branch with `bake.tools.verify --stage=...` on a copy.
- Tests that assert yesterday's world go red only after the bake: when a branch changes a model or a shipped design,
  its author updates the tests with it. Seen after nb3's bake: eight reds at once.
- A resume runs preflight again: a Python test can then judge the new world and go red late (test_outer_crowns).
- Timed preflight tests fail on a loaded machine (lost ~25 minutes): nothing else heavy runs on arch.
- Parallel store.sh pull or worktree_setup.sh holds the store lock and times out test_store_check.
- The one-step cave shell preview shows false holes and changed shapes: compare with the old code's preview by numbers
  before holding a bake.
- A landing on main while a package waits makes it merge and rerun, maybe rebake: non-bake lands first or after, never
  in between without saying so.

### After LANDED
Tell each sender and the coordinator; take the promised views and give them to who asked; check tickets were not closed
by a trailer while their look is still open; sync the user's play checkout; remove the landing worktrees and scratch;
write what took long and what to do about it.
