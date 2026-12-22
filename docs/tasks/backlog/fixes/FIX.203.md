---
id: "FIX.203"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.203"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.203 — menu_smoke red on main: F5-F10 are skill cells now, not moved keys
## Goal and scope

`menu_smoke` (fast tier) is red on main (`/home/aza/mume/storage/long-6525a62f2/base-fast/menu_smoke.log`): "FAIL: and says where its work went: " three times
(F6, F7, F8) and "FAIL: and names no key that moved". Owned path: `tests/menu_smoke.gd`.

## Acceptance

- The old function keys still switch none of the developer's things; where nothing is bound to one, it still
  says once where its work went; the help names F5, F6 or F10 only as a skill cell's key.

## Validation

`./run.sh --headless --script tests/menu_smoke.gd`: 634 checks, PASS, exit 0 (was 4 failures of 628).

## Decisions and evidence

First bad commit (bisect --first-parent 2eec44c91..414237e1e, on "says where its work went"; the step logs show
"names no key that moved" failing on exactly the same commits): **030b06cc9** "Merge hud-v1-r3", inside it
**29bc37e14** (F1-F12 cells; the user, 2026-10-10: "Skill slots assigned to F1-F12 by default"). F5-F12 are now
`slot.5`-`slot.12`, so KeyMap.moved_notice() (only "while nothing is bound to it") says nothing for F6-F8, and the
help lists the cells' keys.

Verdict: **stale test**. The test now:
- presses F6, F7, F8 as shipped: they switch nothing of the editor, mob panel, collector or grid (kept), and each is
  its skill cell's (`slot.6`-`slot.8`, new);
- under the "classic" preset (which frees F5-F11, the moved keys' remaining case) presses them again: they switch
  nothing and say once where their work went (the original checks, kept), then puts the "mume3d" preset back;
- holds that every help pair naming F5, F6 or F10 is a skill cell's ("...: Slot N"), so the help still names no key
  for its old work. The original "help contains no F5/F6/F10" could not stand with the cells on those keys.

## Handoff / resume

Updated: 2026-10-15 (CEST)
Commit: on branch mume-da/fast-reds2 (the commit named "FIX.203")
Implemented: test only; no game code changed.
Validation: `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/menu_smoke.gd`: 634 checks, exit 0; the branch's quick gate.
Next action: none
Blockers / unverified: none; nothing drawn or shown changes.
Proposed TODO / changelog text: "menu_smoke green again (FIX.203): F6-F8 are skill cells since HUD round 3
(29bc37e14); the moved-key notice is checked where it still applies (the classic keys), and the help may name
F5/F6/F10 only as cells."
