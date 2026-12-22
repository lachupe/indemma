# 0417 — The game is alpha-ready when the backlog is at zero
Status: accepted, revised in part by 0521
Date: 2026-12-17   Decided by: the user
Tags: goals, stabilize, verification, alpha   Tickets: FIX (all open), MAPEDIT (all open), PERF (all open)

## Evidence
The user, 2026-12-17, to the Stabilize session:

> So, we should fix, text, verify and close all the tickets we currently have. Then we do the same with mapedits.
> And I start testing from a clean sheet.
> Until then we finish all of the unfinished work, we implement all of the perf tickets and we hopefuly generate all required models. And install them.
> This will be the "we expect the game to be ready"
> Of course ready defined as ready for the alpha testing, while looksmaxxing and bugfixing rounds are still running.
> This is the main goal of the whole stabilization

On the way to verify ("All 4 steps sound very good"), the user accepted these four steps:
1. Every open ticket gets a check: exact camera settings (room, bearing, pitch, zoom) or a named test.
2. One picture run covers every ticket that waits on a picture.
3. A ticket whose change nothing on screen shows closes on its test at landing. A visible fix closes on the verifier's
   before/after pictures. Only the doubtful ones go to the user.
4. The user's look comes in batches on one acceptance page.

Why the user asked: "Currently I file about as many bugs as I accept. And every time i do not know or remember - is there a ticket about this already?"

## Decision
- The goal of stabilization is a clean sheet: zero open FIX tickets (each fixed at its cause, tested, verified and closed),
  then zero open MAPEDIT tickets the same way. The user then tests from that clean sheet.
- Beside it, before the clean sheet is declared: the unfinished topics finished (goal 2), all PERF tickets implemented,
  and all required models generated and installed.
- That state is "ready for alpha testing". Look passes (looksmaxxing) and bug-fixing rounds go on after it.
- Verification follows the four steps above. A ticket without a camera view or a named test gets one before it is worked.

## Why
The user files about as many bugs as they accept, and cannot tell whether a ticket for a new bug already exists.
A clean sheet makes every new finding new.

## Consequences
- Goal 1 (Stabilize) in docs/plan/goals.md takes this "done looks like".
- Workers check each old ticket against today's main first (the user, 2026-12-17: "be careful with the old bugs").
- Verification of visible fixes moves to the verifier's pictures; ADRs 0222 and 0371 (independent review, verification) stand.

## Sources
docs/plan/goals.md goal 1; the Stabilize session's notes, 2026-12-17.
