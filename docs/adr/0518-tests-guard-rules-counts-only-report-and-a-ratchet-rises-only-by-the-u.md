# 0518 — Tests guard rules, counts only report, and a ratchet rises only by the user's word
Status: accepted
Date: merged 2026-12-21; decisions 2026-10-21 to 2026-11-28   Decided by: the user
Tags: tests, ratchets, bake, landing, process   Tickets: FEAT.357, FEAT.358

## Evidence
> If its about invariants on the map, or locked down states - better remove. (2026-10-21, 0021)
> No, they should be analyzed and raised as ticket / issue. (2026-11-28, 0149: should detector counts fail a landing when they rise)
> I dont know what you are talking about, so i gave this allowance ... unknowingly (2026-11-02, 0032)

## Context
After one overhaul about four of five red tests were stale snapshots; real bugs came from rule checks (0021). Packages
failed after 30-minute bakes on a count that moved by one (0137).

## Decision
**What a test asserts**
- A test asserts what any correct map satisfies (footing, nothing sunk, ways climb their storey), never today's bake numbers,
  room lists or goldens. A red snapshot is removed, not re-recorded (from 0021).
- Timing and load checks warn (from 0021).
- No test that a script or shader contains some text. A check that FORBIDS an old way across the tree stays (from 0021).
- A red test that is fully outdated, duplicates another, or whose setup no longer matches its original goal is deleted, with
  its tiers line, in the fix commit, saying why. Only tests whose rule is still current are repaired (from 0037). This is for
  tests only: data is never dropped (ADR 0055).

**Rule checks and counts in the release verify**
- Every check is declared in one table, `data/count_bands.json`, as `rule` or `counting`. A test fails on a check that is
  neither, so a new check must choose: a rule check lists defects, a counting check holds a total against a recorded number
  (from 0137).
- A rule check fails on its first item: hand statements, the map match (rect parity), keys and staleness (sha sums,
  manifest), and the unsaid pits, since a pit any map must avoid is a rule, not a count (from 0137, 0149).
- Counts are report-only: the bands, `cave_shell_census`, `side_closers_census`, `cave_owner_census`, `entrance_report`. A
  rise never fails a landing or a package. It is analysed (what changed, a real defect or a better detector) and, if it
  matters, filed as a ticket with the numbers (from 0149).
- Rows keep their base (the last landed value or a stated limit) and warn band as a report (from 0137, 0149). Bands widen, and
  a base moves the wrong way, only by the user's word. A landed base may be lowered after a landing (from 0137).
- The found step of `tools/land_package.sh` and the props bake's unregistered kinds use the same rows. Reading kinds without a
  registry row draw nothing until decided (`decided:unregistered` in the props bake's report; from 0137).

**Ratchets**
- A ratchet (a `tests/*ratchet*.json` ceiling, a size limit) rises only by the user's word, asked in game terms, never to get
  a package landed and never by an agent while the user is away (from 0032). For counting checks 0149 removed the
  landing-blocking half.

## Why
Geometry is edited constantly, so snapshots break on intended changes and guard nothing (0021). A count only says "look
here"; it does not say a rule is broken (0149). A ratchet quietly raised accepts more faults (0032).

## Consequences
Open since 0149: the code that fails past a fail band is still there (`bake/shared/count_bands.py`, 21 of 77 counting rows).

## Replaces
- 0021, 0032, 0037, 0149: carried whole.
- 0137: carried, except "past the fail band it fails": replaced by 0149.

## Sources
ADRs 0021, 0032, 0037, 0137, 0149.
