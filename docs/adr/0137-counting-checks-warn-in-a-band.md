# 0137 — Counting checks warn in a band and fail past it; rule checks stay hard
Status: accepted, revised in part by 0149
Date: 2026-11-26   Decided by: the user (via the coordinator)
Tags: tests, landing, bake, process   Tickets: FEAT.358, FEAT.357

## The user's words
> counting verify checks get a warn band + fail band (faces, pit counts, found flags, registry kinds); hand statements, map match, keys/staleness stay hard

(The user, 2026-11-25, after package s1125s failed its landing several times on small count changes after a 30-minute bake.)

## Context
A release verify check either lists defects (an unsaid pit, a door off its floor, a hand statement not held, a file that does not
match its record) or holds a total against a recorded number (water reaches, faces on cell lines, flagged found entries, reading
kinds without a registry row). Some totals already reported only (the user, 2026-11-15); others still failed a whole package on a
change of one.

## Decision
Every check is declared in one table, `data/count_bands.json`, as `rule` or `counting` (`bake/count_bands.py`; a test fails on a check
that is neither). A rule check fails on its first item: hand statements, the map match (rect parity), keys and staleness (sha sums,
manifest), and the unsaid pits stay hard, since a pit any map must avoid is a rule, not a count (s1126a, 14719). A counting check holds
its total against its row's base (the last landed value or a stated limit): within the warn band it is ok, within the fail band it
prints a `warn:` line and does not fail, past the fail band it fails; a row with no fail band only warns (the mouth census, as on
2026-11-15). The found step of `tools/land_package.sh` and the props bake's unregistered kinds use the same rows.

## Why
A count moving a little after a long bake is a thing to look at, not a reason to bake again; a listed defect is.

## Consequences
New checks must choose. Bands widen, and a base moves the wrong way, only by the user's word (0032). Reading kinds without a row draw
nothing until decided (`decided:unregistered` in the props bake's report). Bases recorded as "landed" may be lowered after a landing.

## Sources
FEAT.358; packages s1125s and s1126a (2026-11-25/26); bake/verify.py, bake/count_bands.py, data/count_bands.json.
