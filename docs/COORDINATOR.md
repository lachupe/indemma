# Coordinator checklist

Reread this after every context compaction, after a restart, and before each package. It is short on purpose: the state is
in files and tools, not in the conversation. Rules live in [AGENTS.md](../AGENTS.md) and [landing](manual/landing.md); this
page is the order of the looks.

One coordinator session leads and lands; either machine can host it, and the coordinator decides where
([ADR 0200](adr/0200-one-coordinator-session-leads-and-lands-either-machine-can-host-it.md)). The landing commands
always run on the test machine (the bake keys hold its Python version); a coordinator on the edit machine drives them
over ssh with `tools/job.sh`. Which session holds the role is to be printed by `tools/coordinator_status.sh` (FEAT.449).

## 1. Where things stand (one command, on the test machine)

    tools/coordinator_status.sh

It prints the running package, the landing queue, the last packages' last lines, the recorded jobs, wait loops older than
3 h, and the pipeline's gate/package/baking rows. Do not rebuild this picture from memory or from old messages.

## 2. Packages: batch, always

- The loop is skill indemma-run-batch, "The loop: solo warrior" (the user, 2026-12-01): code and collect, try the bake, fix a red at
  once on the branch, resume the same package, land as soon as it is green.
- Gated branches are collected into ONE package with one bake. Queue with `tools/landing_queue.py add NAME BRANCH...`: it
  puts the branches into the line that already waits. A starting package takes every waiting line with it. `--alone` only
  for a branch you want to be able to drop by itself.
- A package of one or two baked branches is fine when nothing else is gated; never hold a green batch to collect more,
  never start a second bake for a branch that could have ridden the first.
- Text only (docs, ticket records; ADR 0057): `tools/land.sh --no-tests` now, outside a package. Client-only and other
  tool branches ride with the batch. While a package is live nothing else takes the landing queue except text: never
  queue a gated single landing then (the 12-04 starvation; Fable review exits3 R2). land.sh refuses any other landing
  with tests while a package is live (exit 2; `--after-package=MIN` waits outside the queue).
- **The list freezes at the first bake** (R1). A resume takes the fix commits for its reds, started within 10 minutes of
  the fix's push. A new branch joins a resume only if it is already gated, has passed the pre-bake probes, and is there
  when the fix is; never wait for one. "More in one bake" is planned before the package starts, not during it.
- **Bake-pipeline and landing-tool branches never ride a fix package** (R3: bake/release.sh, call_cache, stale.py,
  recipe.py, manifest.py, the bake's perf/* branches, tools/land*.sh, godot_slot.sh). Each lands alone, between packages,
  with its own proof (for the bake: one cold and one warm release bake).
- **A wide round lands as two builds, the no-bake one first** (R6): the tickets that need no bake in one gated package
  without a bake, then the bake tickets in one package after the pre-bake probes. Client fixes never wait behind a bake.
- Send wide lanes' gates out only when no package is in its gate phases; stagger them by hand until gate tokens exist (R5).
- On a red, at any phase (the release verify too): fix forward and `tools/land_package.sh --resume NAME` the SAME package
  (skill indemma-run-batch step 6; bake/stale.py rebakes only stale stages). Drop a branch (a new package without it,
  `landing_queue.py add` for the rest) only when it cannot be fixed within the hour; tell its worker. The user,
  2026-11-30: "focus on fixing without rebaking and then actually landing things".
- The changelog comes from the branches' `Changelog:` trailers. Do not write changelog files for packages.
- Branches need not carry `props.json.gz`; the package bakes the layer.
- Topic mode (the user, 2026-11-18): a branch the coordinator previewed and verified alone lands on that bake, no second one:
  `tools/land_package.sh NAME --bake-from=OUT BRANCH` (one branch, alone; [landing](manual/landing.md)). Exit 5 means OUT cannot
  stand (other head, dirty, not verified, or main moved a bake input): queue it normally with `--bake`.

## 3. Waiting: only on job records

- `tools/wait_for.sh package-NAME` (or `preview-WORKTREE`, `props-WORKTREE`, any `tools/job.sh start NAME -- CMD`) as the
  command of ONE background task. It ends when the job ends, fails or dies, and at its timeout; for a package also with
  exit 3 (`WAITING:`) once it has waited 5 min in the landing queue or for slots: it still runs, look at what holds it,
  then wait again.
- Never `pgrep -f`, `pkill -f`, `ps | grep`, or an `until grep DONE log` loop. Never stop a job by pattern: by pid.
- A long remote job is started with `tools/job.sh start` (detached), so closing the ssh does not end it.
- Before ending a turn with "waiting": `tools/job.sh list` shows what you wait for. After the wait: `tools/job.sh waiters`
  must be empty; `--stop` ends what is left.

## 4. The channel

- `tools/channel.sh --as=laptop|desktop post TEXT` and `... new`. You say who you are; the file follows. Never open
  TO-LAPTOP.md or FROM-LAPTOP.md to write by hand, never read them whole.
- The other machine's agent takes the user's yes from the user, or passed on by a session of the user's with the
  user's words quoted, the date and where they were said ([ADR 0201](adr/0201-a-yes-the-user-gave-passed-on-by-another-session-of-theirs-counts.md)).
  Without that quote, tell the user to say it to that agent directly. An agent's own opinion is never approval.

## 5. Workers

- One worktree and one branch per ticket or tight package, cut from fresh origin/main. Never merge one worker branch into
  another: `handover_check.sh` names a branch that contains another (CONTAINS), and those land together or not at all.
- Two branches that will edit the same hot file (`edge_rules.gd`, `building_fronts.py`, a hand spec) go to ONE worker or
  one after the other, the second cut after the first landed. `tools/claim.sh` holds the paths meanwhile.
- A worker stops at the gate: plain `quick_gate.sh`, then `handover_check.sh`. "NEEDS BAKE: N checks wait for the package's
  bake" is a pass, not a red to argue about. A branch behind main needs no merge when the check says it merges cleanly.
- Workers never run `preview_bake.sh`; a trial look is the coordinator's ([landing](manual/landing.md#coordinator-rules-and-lessons)).
  Preview and props bakes wait for a package by themselves; nobody restarts them by hand while a package runs.
- A fresh session per bug or tight package of bugs on the same files (the user, 2026-10-04: "start new sessions for every
  bug, where you can see the benefit of getting fresh context"). Reuse a running session only for a direct follow-up of
  what it just built.
- Land a branch only from its final hand-over, while its session is idle. Never merge, commit or run a landing inside a
  worker's worktree while it works there (2026-10-16 a landing committed a worker's uncommitted edits); on a conflict
  stage only the conflicted paths.
- After a session's track has landed: remove its worktree and branch (local and on GitHub), give the user a 3-line summary,
  and archive the session (the user, 2026-10-21). Keep it while it is the parent of a working session, or while follow-up
  tickets it filed have no other owner (2026-11-07: 36 Dunland models were left without an owner).

- Every PLEASE LAND carries an **Owner:** block (ADR 0212; skill indemma-gate-and-hand-over step 9). Read it for every
  branch that touches a row of docs/contracts/facts.json; a branch that adds a new fact, bake stage or mirror gets one
  architecture review (Opus; Fable for long-reaching ones) against ADR 0212 and
  [where things are decided](architecture/where-things-are-decided.md) before it lands (the user asked for these
  reviews, 2026-12-02). A branch that patches one writer and leaves another standing goes back to its session.

## 6. Ratchets and refusals

- A ratchet number is never set on a branch from an old preview. When a ceiling must move, ask the user once, with the
  number measured on the package's own bake, and set it in that package.
- What the permission classifier refused a worker is not done by the coordinator either: it goes to the user.

## 7. Hand-over (when the user restarts the coordinator, or the context is full)

- Overwrite the one hand-over file, `<storage>/coordinator/HANDOVER.md` on the test machine (reach it like the channel:
  ssh from the edit machine): running package, queue, workers (branch, worktree, what they wait
  for), what waits on the user. Process rules do not go there: a new rule goes into AGENTS.md or a script the same day.
- No running notes file as a log (`NEXT-BAKED-PACKAGE.md` grew into one): a branch's caveats go into its ticket record
  (`task_index.py stage ID gate --note=...`), which the pipeline view shows.
