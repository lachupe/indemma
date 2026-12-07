---
status: evidence
checked: 2026-12-07
---
# Full edges parity comparison

Run `edges-parity-full`, commit `c26ef6e452`, returned compare exit **1**: parity was not achieved. Several sections were equal, but doors, edges, land_if and sides differed.

Goal 4: [the fast loop](../plan/goals.md). Related storage work: [FEAT.516](../tasks/backlog/features/FEAT.516.md) and [FEAT.517](../tasks/backlog/features/FEAT.517.md).

## Comparison results

**EQUAL:** `counts`, `exit_doors`, `frames`, `houses`, `kit_table`, `models`, `models_inside`, `rooms`, `schema`, `unplaced`, `world`, `said.*`.

The differing sections and reported difference counts were:

| Section | Reported differences |
|---|---:|
| doors | 7 |
| edges: bent | 91 |
| edges: closure_a | 9 |
| edges: closure_b | 11 |
| edges: door | 3 |
| edges: kit_a | 12 |
| edges: runs_a | 24+ |
| land_if | 61 |
| sides | about 150 pairs |

`24+` is a lower bound and "about 150 pairs" is approximate; neither is an exact count or a total of all mismatches.

## Godot emit timing

| Measurement | Seconds |
|---|---:|
| Emit step total | 759 |
| load | 45.3 |
| table | 287.1 |
| facts | 462.2 |
| land_if, within facts | 409.7 |

The supplied load, table and facts values sum to 794.6 s, above the reported 759 s total. Their scopes need confirmation from the log before treating them as an additive breakdown. The land_if measurement is part of facts, not an additional phase.

**Python whole-run time: not yet established.** These figures do not establish an end-to-end speedup.

## Scope and evidence

The run had **no land bake behind it**. This is a parity comparison at the named commit, not proof of a release bake or of its land inputs. The mismatch counts alone do not establish their causes.

Numbers supplied by the user in the 2026-12-07 briefing. Source log: `<storage>/jobs/edges-parity-full.log` on the test machine. This write-up preserves the supplied summary; the full log remains the source for exact mismatch pairs, timing scopes and the outstanding Python whole-run time.
