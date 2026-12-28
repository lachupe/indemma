# Coordinator checklist

Reread this after every context compaction, after a restart, and before each package. It is short on purpose: the state is
in files and tools, not in the conversation. Rules live in [AGENTS.md](../AGENTS.md) and [landing](manual/landing.md); this
page is the order of the looks.

One coordinator session leads and lands; either machine can host it, and the coordinator decides where
([ADR 0200](adr/0200-one-coordinator-session-leads-and-lands-either-machine-can-host-it.md)). The landing commands
always run on the test machine (the bake keys hold its Python version); a coordinator on the edit machine drives them
over ssh with `tools/job.sh`. Use the current assignment and board for the role holder.

## Service assignment

The persistent status service can own this role and launch bounded coordinator invocations (ADR 0368).
Check `tools/status.py coordinator status`. `coordinator enable --adapter=codex` is an explicit handover to the service,
after the current human lead reports its state. `coordinator pause` stops new runs; let an existing one finish before
a human takes over. The dispatcher has one integrator lock and journals every run. Failed runs are visible, with an
explicit retry after diagnosis. Do not infer assignment from hello, a tab, a waiter or service health. Each bounded
run follows this checklist and exits after reporting progress, leaving long work in job records.

## Routed verification

Before landing, check that each `Fixes:` ticket holds its review and named check (`tools/ticket_review.py closing ID`).
After a landing `tools/ticket_review.py closing` lists what each open ticket lacks. Group those without a review for a
fresh reviewer using [indemma-review](../.claude/skills/indemma-review/SKILL.md).
Keep a pending review visible if no reviewer can run. Avoid launching a second run for work already claimed.
For optional external review of non-visual changes, ask first with `tools/ext_review.py propose --ask` and keep work moving while awaiting a reply ([ADR 0437](adr/0437-third-party-reviews-use-a-paste-and-download-bundle-and-always-ask-the.md)).
Use [the ticket procedure](agents/issue-tracker.md#when-a-ticket-closes) for the closing rule and individual next actions.

## 1. Where things stand

Start with `tools/status.py board` for shared state and `tools/status.py inbox --brief` for messages.
Resume with `tools/status.py brief --topic=coordinator`. Check origin/main before moving a ticket.
On the test machine use `tools/godot_slot.sh --package-status`, `tools/package_status.py NAME`,
`tools/job.sh list`, `tools/job.sh waiters`, `tools/verify_tickets.py queue` or `tools/verify_tickets.py debt`
only for the specific local evidence needed.

## 2. Packages: batch, always

- The loop is skill indemma-run-batch, "The loop: solo warrior" (the user, 2026-12-01): code and collect, try the bake, fix a red at
  once on the branch, resume the same package, land as soon as it is green.
- Gated branches are collected into ONE package with one bake. Queue with `tools/landing_queue.py add NAME BRANCH...`: it
  puts the branches into the line that already waits. A starting package takes every waiting line with it. `--alone` only
  for a branch you want to be able to drop by itself.
- **Bake windows (ADR 0421, the user, 2026-12-17):** a bake starts only at the 13:00 or 22:00 cut-off (the test machine's
  time), as ONE package of every gated bake branch handed over before it. Between windows land only branches that need
  no bake. A branch that misses a cut-off waits for the next window; no branch gets a bake of its own. Tell each worker
  which window takes its branch. The window's bake is run nearly by hand: a red is fixed at once and the same package
  continues from that step; nothing is thrown away or baked again from the start (the user, 2026-12-17).
- **Landing kind** of a handed-over branch: `tools/landing_kind.py BRANCH...` (needs bake, full bake (maybe), docs
  only, runtime code only; FEAT.666). The board shows bake branches apart, under *waiting for a bake*, with their window.
- Records (tickets, ADRs, plans, decisions) never land: they are written on the records branch at once (ADR 0400).
  Text only (other docs; ADR 0057): `tools/land.sh --no-tests` now, outside a package. Client-only and other
  tool branches ride with the batch. While a package is live nothing else takes the landing queue except text: never
  queue a gated single landing then (the 12-04 starvation; Fable review exits3 R2). land.sh refuses any other landing
  with tests while a package is live (exit 2; `--after-package=MIN` waits outside the queue, through packages that follow each other, for its own MIN).
- **The list freezes at the first bake** (R1). A resume takes the fix commits for its reds, started within 10 minutes of
  the fix's push. A new branch joins a resume only if it is already gated, has passed the pre-bake probes, and is there
  when the fix is; never wait for one. "More in one bake" is planned before the package starts, not during it.
- **Landing-tool branches never ride a package** (R3: tools/land*.sh, tools/lib/land_turns.sh, godot_slot.sh). Each lands
  alone, between packages, with its own proof.
- **A bake-pipeline branch rides in the next package that bakes**, once it is gated and independently reviewed (ADR 0524:
  bake/release.sh, call_cache, needs.py, recipe.py, manifest.py, the bake's perf/* branches). Never put it in a package
  without a bake: bake/needs.py does not wake for release.sh, needs.py, recipe.py or manifest.py, so the change would land
  untried. It gets no proof bake of its own. Its handover names the steps that run once and the outputs that must stay the
  same; its author compares them after the bake.
- **A wide round lands as two builds, the no-bake one first** (R6): the tickets that need no bake in one gated package
  without a bake, then the bake tickets in one package after the pre-bake probes. Client fixes never wait behind a bake.
- Send wide lanes' gates out only when no package is in its gate phases; gate tokens (FIX.899, `GATE_TOKENS`) hold the rest to one at a time while a package runs.
- On a red, at any phase (the release verify too): fix forward and `tools/land_package.sh --resume NAME` the SAME package
  (skill indemma-run-batch step 6; the release replays from the piece store what did not move). Drop a branch (a new package without it,
  `landing_queue.py add` for the rest) only when it cannot be fixed within the hour; tell its worker. The user,
  2026-11-30: "focus on fixing without rebaking and then actually landing things".
- **A red ticket is fixed, never thrown out, and the waiting bake tickets bake together.** The user, 2026-12-18 01:50:
  "If it fails again, fix the bugged ticket, do not just throw it out. Take all other tickets waiting for the bake and
  bake together." When a package goes red, fix the causing branch and resume the kept run; fold in every gated bake branch
  that waits, rather than starting a separate bake per queued line. A ticket its owner has parked as unsolved, with the
  reason in its Blockers, waits until that is solved; it is not a reason to hold the rest.
- The changelog comes from the branches' `Changelog:` trailers. Do not write changelog files for packages.
- Branches need not carry `props.json.gz`; the package bakes the layer.
queue it normally with `--bake`.

## 3. Waiting: only on job records

- `tools/wait_for.sh package-NAME` (or `preview-WORKTREE`, `props-WORKTREE`, any `tools/job.sh start NAME -- CMD`) as the
  command of ONE background task. It ends when the job ends, fails or dies, and at its timeout; for a package also with
  exit 3 (`WAITING:`) once it has waited 5 min in the landing queue or for slots: it still runs, look at what holds it,
  then wait again. Exit 75 (`NO SLOT`) is no failure: the queue is held and the package resumes by itself once there is room.
- Never `pgrep -f`, `pkill -f`, `ps | grep`, or an `until grep DONE log` loop. Never stop a job by pattern: by pid.
- A long remote job is started with `tools/job.sh start` (detached), so closing the ssh does not end it.
- Before ending a turn with "waiting": `tools/job.sh list` shows what you wait for. After the wait: `tools/job.sh waiters`
  must be empty; `--stop` ends what is left.

## 4. The status board

- The plan is on the board, not in a private file: `tools/status.py plan` for the packages to come, `tools/status.py
  landings` for open or closed, why and what to send ([Landings](manual/status-board.md#landings)).
- Use indemma-channel for all project messages including PLEASE LAND and LANDED. The tools send
  package alerts, slot interventions, main failures and acceptance submissions to the coordinator on the board.
- The other machine's agent takes the user's yes from the user, or passed on by a session of the user's with the
  user's words quoted, the date and where they were said ([ADR 0201](adr/0201-a-yes-the-user-gave-passed-on-by-another-session-of-theirs-counts.md)).
  Without that quote, tell the user to say it to that agent directly. An agent's own opinion is never approval.

## 5. Workers

- One worktree and one branch per ticket or tight package, cut from fresh origin/main. Never merge one worker branch into
  another: `handover_check.sh` names a branch that contains another (CONTAINS), and those land together or not at all.
- Two branches that will edit the same hot file (`bake/edges/accents.py`, `building_fronts.py`, a hand spec) go to ONE worker or
  one after the other, the second cut after the first landed. `tools/claim.sh` holds the paths meanwhile.
- Text-only branches skip gate and handover checks (ADR 0057). For other branches the worker runs
  `tools/quick_gate.sh --landing` once on the tip (ADR 0409), then `tools/handover_check.sh`. A green gate may list checks waiting for
  the package bake. Read those before accepting the branch. A clean merge check allows a branch behind main.
- Workers never bake. Only the package produces release evidence. Keep explicitly requested trial looks
  outside the landing workflow and respect the package locks.
- A fresh session per bug or tight package of bugs on the same files (the user, 2026-10-04: "start new sessions for every
  bug, where you can see the benefit of getting fresh context"). Reuse a running session only for a direct follow-up of
  what it just built.
- Land a branch only from its final hand-over, while its session is idle. Never merge, commit or run a landing inside a
  worker's worktree while it works there (2026-10-16 a landing committed a worker's uncommitted edits); on a conflict
  stage only the conflicted paths.
- After a session's track has landed: the landing has swept idle worktrees (`tools/worktree_sweep.py`, lines "sweep:" in its
  log); ask the owners of those named as holding work once to push or clear them. Give the user a 3-line summary,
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

- Publish the [coordinator handover](manual/status-board.md#topic-handover) on the board.
  Include the package name, next action, pending decisions and any blocked worker. Keep the queue
  in its tool and branch caveats on the ticket. Preserve exact instructions in the relevant records.
