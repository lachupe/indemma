---
id: "FEAT.451"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
track: "House kit track"
---

# FEAT.451 — Moria: four layout rules that need no route decision (falls-out checker, stair rule, up/down in one column, one Durin's Chimney)
## Goal and scope

The four rules the Moria layout study (FEAT.140 round 3; `indemma-knowledge/proposals/moria-layout-2026-10-28/`, METHODS,
LESSONS) holds common to both routes of FEAT.153, so they need no route decision. Main has none of them. Generic, not
Moria-only (AGENTS.md principle 1): any local space.

1. **Falls-out checker** on the live layout: rooms whose exits do not reach their neighbours' cells (a contract test /
   census). On today's layout it exposes Pandora's worst stacking (Sixth Deep, Miners' Mine, Durghash: 13-14 cells off).
2. **Stair rule:** stair and ramp rooms span between their two floors and get no storey of their own (study: all 263
   up/down exits then point the right way).
3. **Up/down in one column:** a way up or down keeps both rooms in one cell column.
4. **One Durin's Chimney:** one shaft, drawn once (`chimney_shaft_smoke` as a rule check).

Source: branch survey 2026-12-01 (`<storage>/branch-survey-1201/summary.md`; the branch proto/moria-derived is kept,
tag archive/proto/moria-derived). The user, 2026-12-01, to the coordinator: "I think moria session had a few nice
ideas, but we never returned to that one", and on this plan: "Ok." Owner: the Caves track, after its current blocks.

## Acceptance

- Each rule is a check over any map (counts are reported, not asserted as today's numbers), in one place each.
- The falls-out checker names every falling-out room on today's main; the stair rule and the up/down column hold for
  the rooms they touch without moving rooms whose exits already meet.

## Validation

quick_gate on the branch; the census numbers before/after in this record; pictures of Moria after the package bake.

## Decisions and evidence

- Route choice (derived layout vs Pandora's vs the blend) stays FEAT.153's question for the user.

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Moria plan, House kit, 24 December (parked)

One plan over all Moria tickets: storage/topics/feat-633/review-43/claude-1221/moria-plan-1224.md. Recommendation, not decided by the user: keep today's layout and mend it; FEAT.140 and FEAT.153 fold in here. New faults without a ticket: dirt tracks on 68 level floors, 13 ways with a stair into lava, one stair width everywhere. Moria's turn comes after the cities, the Blue Mountains and the outdoor places (the user, 24 December).
