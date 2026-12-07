---
name: indemma-overnight
description: >-
  Run the Indemma project while the user sleeps or is away for hours, as the coordinator: narrow the parallel sessions,
  close what is nearly done, keep one bake running, shift work to the other machine, decide simple calls alone and
  leave a morning report. Use when the user says "I am off to sleep", "overnight", "I'll be away", "control the
  sessions", "decide yourself".
---

# Overnight

Runs: the coordinator's own session; never delegated ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).
Distilled from the nights of 11-03, 11-08, 11-10/11/12, 11-19/20, 11-22, 11-25, 11-28 and 11-29.

## 1. Set the night up (first 15 minutes)

1. **Write down the user's words**, verbatim, at the top of the coordinator's hand-over file,
   `<storage>/coordinator/HANDOVER.md` on the test machine (docs/COORDINATOR.md section 7; overwritten, not appended):
   the goals as said, the budget (spend, Meshy credits), what waits for them. A compaction rereads it there.
2. **Read the goals**: docs/plan/goals.md. The night works the goals in order; nothing outside them starts.
3. **Narrow the parallel work** (the user's standing ask: "look for the things to close faster and reduce the amount of
   parallel work"). List every session and the other machine's agent (`ListAgents`, the channel), and give each ONE closing instruction:
   - a session whose topic is nearly done: finish its open branch, one PLEASE LAND, then pause;
   - a session mid-topic on a goal: close open tickets (verdict, fix, or park with a reason) before its next step;
   - a study or new subtopic: pause; no new topics, no new tickets started (findings become tickets only);
   - the main goal's track (e.g. the root-cause blocks): keeps going, one block at a time, plan approved before code.
   Write the plan (who does what, in which order) into the handover file.
4. **Load the other machine** within what its `machine.conf` allows (`tools/machine.sh --show`): the edit machine bakes
   trials, takes pictures and owns subtopics (a found bug class, a map-edit area). The edit machine's trial bakes are
   looks, never releases (its Python differs, so the bake keys do; the landing bake runs on the test machine; ADR 0143,
   0200). Post its queue on the channel (`tools/channel.sh --as=SIDE post`, SIDE the machine you run on), ordered, with
   "decide simple calls yourself; log them in the tickets". It hands branches over; the one coordinator session lands
   (ADR 0200), the landing commands running on the test machine.
5. Check the channel (`tools/channel.sh --as=SIDE new`) at every loop step; a harness Monitor on that command, where the
   session has one, expires after 30 minutes: re-arm it.

## 2. The loop

- **One bake at a time on the test machine**: every bake is a batched package (skill indemma-run-batch); no preview or
  trial bakes on the test machine while one runs; trials go to the edit machine. Collect ready branches, land them
  together; text-only branches land outside packages (`land.sh --no-tests`, or `--gate` when it refuses).
- **On each PLEASE LAND**: check origin's SHA equals the handed-over one; text-only -> land now; bake-touching -> next
  package. Reply LANDED to the owner; remove worktrees the owner hands back.
- **After each package**: skill indemma-verify-tickets (`tools/verify_tickets.py capture --stage=shots`, a verifier
  judges every picture on the whole room, `apply` on a docs branch), as indemma-run-batch step 7.
- **Packages**: start each from a checkout at origin/main (land_package.sh refuses stale landing tools); resume with
  `tools/land_package.sh --resume NAME` (the flag first); no captures on the machine while a package runs.
- **Failures, at any phase, the release verify included**: skill indemma-run-batch step 6. Prove the fix on the failed
  bake's own `data/world` (landing worktree), push it, `--resume` the SAME package: the release replays from the piece store
  what did not move, and a test, band or docs fix bakes nothing (bake/needs.py). A fresh package only to drop a branch whose data is already baked.
  (The user, 2026-11-30: "batch and focus on fixing without rebaking and then actually landing things". On 11-30 a
  made-up "never resume after a verify failure" cost five full bakes.)
- **Plans before code**: a session proposes its detector/rule plan in a few lines; approve with conditions (dry-run
  numbers, ratchets at the post-fix counts, hand fixes deleted only when the rule alone covers them).
- **Never idle between steps**: after each landing pick the next goal step yourself; stop only for the user's decisions.

## 3. What to decide alone, and what waits

Decide alone (log each in the handover file with the reason): order of work, which branches share a package, approving a
plan that follows an agreed rule, closing a record with evidence, parking a ticket with a reason, fixes of tests that
assert behaviour a landed fix changed on purpose.
Consult first: a Fable adviser for a very tricky design call (the user, overnight 2026-11-30/12-01: "Be careful, if very
tricky, involve fable"; ADR 0160 and 0206), Codex (channel) for a review or second opinion.
Waits for the user (list under "WAITING FOR USER"): taste (how a place looks), spending credits or money above the given
budget, new topics, deleting assets or data, ratchet rises, anything the user has said they want to see first.
The full test suite (`tools/verifier.sh`): allowed at night (not midday unasked). The picture verifier of
indemma-verify-tickets runs after every package, day or night.

## 4. The morning report

Update the goals table (skill indemma-goals) and the handover file, then answer in the indemma-report skill's format, in game terms:
what landed (with SHAs), what the pictures show and where they are, what is being worked, what waits for the user
(each question standing on its own), and what each session is doing or why it paused.
