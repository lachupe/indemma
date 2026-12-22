---
id: "FIX.155"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.155"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.155 — big_places_smoke red on main: Fornost is an instance of 171 rooms, not 152, and five King's Road / wall ruin rooms left the world

## Goal and scope

Split out of FIX.148 (2026-10-14, branch `opencode/fix-148`), which triaged the seven map-tier tests red on
main. Observed on main (765712b1), `--map=/home/db/mume/adra.xml`:

```
ERROR: FAIL: Fornost is an instance of 152 rooms of its own: portal, 171
ERROR: FAIL: the King's Road and the wall ruins stay in the world: ["mume:5956233", "mume:10982257", "mume:20085", "mume:4608368", "mume:13322210"]
```

Two checks: the Fornost instance holds 171 rooms where the smoke expects 152 of its own, and five rooms the
smoke expects in the world (two of the King's Road, three of the wall ruins, by their map ids) are somewhere
else. Give the case its verdict, as FIX.132 did for pandora_areas_smoke: a regression in the space rules'
nesting, or an expectation a deliberate landing superseded, citing the commit that changed the result.

## Acceptance

- The smoke green on main, or each check updated to what the game counts today with the superseding commit
  cited; no assertion weakened without that cite.
- If the nesting is genuinely wrong, the rule is fixed and a focused regression stays behind.

## Validation

`./run.sh --headless --script tests/big_places_smoke.gd -- --map=/home/db/mume/adra.xml`; the worker gate is
`tools/quick_gate.sh big_places_smoke` at handoff.

## Decisions and evidence

**Verdict (2026-10-14): both failures are expectations superseded by deliberate, user-approved landings; no regression
in the space rules' nesting.** Test-only change in `tests/big_places_smoke.gd`; nothing drawn changes.

Reproduced on main 24434e553: `tools/quick_gate.sh --no-cache --map=/home/db/mume/adra.xml big_places_smoke`, 49
checks, the same two FAIL lines as above.

Bisect: a headless probe (Fornost's member list, and `space_of`/`frame_of` of the five rooms) run in a temporary
detached worktree per commit, each removed afterwards; `git log -S` on the five keys and on `patch:mume:1685212` in
`data/overlays` named the candidates.

| commit | date | Fornost members | the five rooms | what |
|---|---|---|---|---|
| cb286602a | 2026-10-05 | 152 | world, no space | FIX.78 towns (the 152 the smoke records) |
| ebd827892 / 5e6241b2b / 719aab78e | 2026-10-10 | 152 | world | Place readings P3 and its parent: no effect |
| 835abf425 | 2026-10-10 | 152 | world | parent of the arrows |
| **b782bda34** | 2026-10-11 00:22 | 152 | **space:mume:13322210**, world frame | The arrows: 58 placements (S-2 / R.4 step 2); A077 "slot miniature" |
| b9bf23fd7 | 2026-10-11 | 152 | space:mume:13322210 | parent of FIX.134 |
| **272ded514** | 2026-10-11 01:32 | **154** | space:mume:13322210 | FIX.134: +3926 The Crown of Arnor Inn, +102616 Dining Hall of the Crown |
| **819214295** | 2026-10-11 01:41 | **171** | space:mume:13322210 | FIX.135: +17 (3906, 103261, 3898, 3932, 102589, 102590, 17888, 17889, 108500, 102587, 102588, 3917, 3916, 95679, 17890, 17891, 98654) |
| 24434e553 (main) | 2026-10-14 | 171 | space:mume:13322210 | member list identical to 819214295 |

- **Fornost 152 -> 171**: FIX.134 (272ded51; the user, 2026-10-11: "Ok, how did that happen. Just two rooms, why are
  they so split and so small?") and FIX.135 (81921429; the user, 2026-10-11, choosing: "draw them in place at full
  size, every exit in its direction") turned down S-7's inn, houses and the hand nooks and drew their rooms in the
  hand Fornost frame. The 19 rooms added are exactly the rooms those two specs place
  (`tools/place_by_hand/fornost_crown.json`, `fornost_houses.json`); nothing else entered or left. The check now
  expects 171 and a new check names the 19 rooms (by adra.xml map id) as rooms of Fornost's own frame.
- **The five rooms "left the world"**: arrow census A077 (b782bda3) made the 52 rooms of the old ruins (3933 West of
  the Wooden Gate .. 4035, the King's Road, the wall ruins, Gallows Hill, the Sloping Paths to the Old Castle) one
  hand miniature `space:mume:13322210` (anchor mume:851682 east to mume:5705338) in one free cell of the world. The
  user, 2026-10-10: "If it is possible to make a miniature, that fits into some place and the amount of arrows goes to
  0 - win."; "This shouldn't be a dynamic rule, this is very much desired movement."; "Ship the fix, skip the doubtful
  for now" (A077 was not among the held/doubtful). FIX.144 already accepted the same commit's A077 effect on
  elevation_smoke's golden. The rooms are still drawn in the world's frame and are not in Fornost's instance (what
  the 2026-09-29 check protected: Fornost's fold took only its gate, keep and Minas Brethil); only `space_of` changed.
  The check now requires each of the five to be a room of that miniature, drawn in the world frame, the miniature
  displayed as a miniature with the world as its parent.
- Every other check of the smoke unchanged (50 checks now, was 49).

## Handoff / resume

Updated: 2026-10-14 (Europe/Berlin)
Branch: opencode/fix-155 (commit: see the branch head)
Implemented: `tests/big_places_smoke.gd` fornost(): count 152 -> 171 with the cite, a check of the 19 FIX.134/135
rooms in the frame, the world check replaced by the A077-miniature check with the cite.
Validation: `tools/quick_gate.sh --no-cache --map=/home/db/mume/adra.xml big_places_smoke` PASSED, 4 of 4
(scripts_compile, architecture, overlay_source, big_places_smoke: 50 checks ok); logs /tmp/mume3d-gate-410179.
Unverified: no picture. A077's 52-room ruin miniature is the biggest look the arrows changed and was never looked
at (the 2026-10-11 landing listed it unverified); FIX.134/135 likewise had no picture. Not this fix's scope.
Proposed changelog: "FIX.155: big_places_smoke green again. Its two reds were expectations superseded by approved
landings, not a nesting regression: Fornost holds 171 rooms of its own since FIX.134/135 drew the Crown of Arnor
Inn and the small houses and nooks in place (+2, +17), and the King's Road and wall ruins are arrow census A077's
world miniature since the arrows (b782bda3). The checks cite both and keep their teeth: the 19 rooms named in the
frame, the five ruins named in that miniature in the world's frame."
