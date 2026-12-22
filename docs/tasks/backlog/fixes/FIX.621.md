---
id: "FIX.621"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.621 — Harsh snow stripes on icon roofs above the snow line
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

Cause: palette.gdshaderinc dusting(), roof branch (detail thatch/shingles/slate: MapRoof roofs and PortalIcon hut/house roofs) laid a near-white coat with a hard noise edge (0.2 wide) over a very dark covering. Fixed: edge 0.65 wide, coat 85% at most. Class: every thatch/shingle/slate roof in a snowy room (icons: 355 house + 62 hut sites). Shader only, no bake. Pictures: scratchpad before_sheet.png / after_sheet.png (17900 east).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 26159349d (2026-11-22) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Cause fixed in palette.gdshaderinc dusting(), landed 26159349d (2026-11-22) per the record; nothing reopened it; a picture of the terrain bands and snow is left.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: Cause fixed in palette.gdshaderinc dusting(); landed 26159349d 2026-11-22 per record; nothing reopened.
