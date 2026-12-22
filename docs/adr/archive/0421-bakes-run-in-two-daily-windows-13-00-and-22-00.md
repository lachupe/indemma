# 0421 — Bakes run in two daily windows, 13:00 and 22:00
Status: superseded by 0515
Date: 2026-12-17   Decided by: the user
Tags: bake, landing, process   Tickets: FIX.943, FIX.950

## Evidence
On 2026-12-17 the landing chain held eight packages of one or two branches each (bake1217za..zh), about ten hours of bakes for
eleven branches. A full release package took 67-84 minutes (bake1217v 67, y 78, w 84), nearly all of it the release bake,
almost independent of how many branches it carries. Worker gates waited behind it: FIX.950's gate waited over an hour for
an exclusive Godot slot.

The user, 2026-12-17, to the Stabilize session:

> Align with coordinator to gather some 10 tickets for the big, wide bake round.
> If we have a ticket for long bake, collect more similat tickets.
> Or rather, schedule a bake, like twice a day, when full rebake happens.
> Can we do that?

The coordinator agreed and proposed the cut-offs. The user chose "13:00 and 22:00 (Recommended)".

Then, the same evening:

> And the bake should be nearly manual - if it fails, instantly fix and continue. No throwing away, no re-baking

## Decision
- Two bake windows a day, cut-offs at 13:00 and 22:00 (the test machine's local time). At each cut-off the coordinator
  starts ONE package holding every gated branch that needs a bake and was handed over before the cut-off; one full release
  bake. It lands about 14:30 and 23:30; the verifier's pictures of the evening window run overnight.
- Between windows the coordinator lands only branches that need no bake (text, tools, tests, client code with no bake
  stamp), so gates do not queue behind bakes.
- A branch handed over after a cut-off waits for the next window. No branch gets a bake of its own.
- The window's bake is run nearly by hand. On a red at any step the coordinator fixes it at once (on the branch, or by
  hand in the package) and continues the same package from that step (`tools/land_package.sh --resume NAME`; the release
  replays from the piece store what did not move). Nothing is thrown away and nothing is baked again from the start; a
  branch is dropped only when it cannot be fixed at once, and the package still resumes.
- Bake-pipeline and landing-tool branches keep landing alone, between packages, with their own proof (checklist R3).

## Why
The bake's cost barely grows with the number of branches, so one wide package per window gives the same tickets in a
fraction of the machine time, and leaves the machine free for gates the rest of the day.

## Consequences
- Revises ADR 0051 and ADR 0140 in part: "a package of one or two baked branches is fine when nothing else is gated" no
  longer holds; a bake waits for its window.
- docs/COORDINATOR.md section 2 says so. The coordinator folds the queued chain into the next window's package.
- Workers hand over bake branches as before; the coordinator tells them which window takes them.

## Sources
The Stabilize session and the coordinator on the status board, 2026-12-17 (messages dd373b2ee91d, 105dbcbe3e3f).
