---
id: "FIX.192"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.192"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.192 — bottom_bars_smoke red on main: the mode row's defaults and colours
## Goal and scope

`tests/bottom_bars_smoke.gd` (fast tier, no map) red on main: in the fast-tier runs on edf756540 (2026-10-15, aza desktop,
`tests/run_all.sh --tier=fast`) and alone on 414237e1e:

```
ERROR: a dash in each cell while nothing is said (bare words since round 3), the alertness not drawn
ERROR: the wimpy from the stat, as a share of the hit points now, kept off the line: Flee <20 · 22%
ERROR: the mood, the effort and the alertness in MUME's bare words, paranoid drawn, quick highlighted: normal quick paranoid
ERROR: Char.Vitals' own words; the alertness at normal hidden at the row's left, keeping its room: prudent paranoid normal
ERROR: an aggressive mood is highlighted
```

Log: `/home/aza/mume/storage/long-edf756540/base-fast/bottom_bars_smoke.log`. Package fast-hud of mume-da, branch `mume-da/fast-reds`.

## Acceptance

- bottom_bars_smoke green on main, its expectation updated with the superseding commit cited or the code fixed; no check weakened
  without the commit that superseded it.

## Validation

`./run.sh --headless --script tests/bottom_bars_smoke.gd`; `tools/quick_gate.sh` with the package's six tests at handoff.

## Decisions and evidence

**Bisect** (git bisect run --first-parent from 2eec44c91 (2026-10-09, the fast tier green on the aza desktop) to 414237e1e, matching the test's own failure line, each step run alone (`./run.sh --headless --script tests/<name>.gd`, nice 19)): first-parent first bad `01486d92f` (Merge origin/main into fixes-1012, a merge of main into a branch); bisected inside its second parent: first bad `abb2bbe40` (Fix stats alignment, mode colours and equipment placeholders, 2026-10-12).

**Stale expectation.** abb2bbe40 deliberately shows aggressive and normal casting as display defaults before
MUME reports, keeps the alertness cell as the word "paranoid" (grey `HudStyle.DIM` while inactive, red
`HudStyle.DANGER` while active) instead of hiding it at normal, and colours normal green (`ModeBadges.NORMAL`),
aggressive/quick red, wimpy/prudent blue. It updated status_line_smoke and hud_round3_smoke to that, not this test.

**Fix:** tests/bottom_bars_smoke.gd: only the five failing mode-row checks changed (defaults aggressive/normal/paranoid with
paranoid grey; quick and aggressive DANGER, was WARNING; paranoid active DANGER, normal mood green; at normal a grey
"paranoid" still at the row's left). The rest of the file untouched (night/occupants extends it with FIX.137).

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: 26af0f9b1 on mume-da/fast-reds
Implemented: test only; see Fix above
Validation: before: red alone on 414237e1e (5 errors, 98 checks); after: green alone, 98 checks, on the merge with origin/main
Next action: none
Blockers / unverified: none
Proposed TODO / changelog text: bottom_bars_smoke: the mode row's checks follow abb2bbe40 (display defaults, paranoid grey/red, red highlights); test only.
