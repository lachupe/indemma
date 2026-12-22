---
id: "FEAT.431"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-30"
---

# FEAT.431 — One decision footer and type scale for every window: Cancel left of one brass primary, outcome-named actions, errors at the field
## Goal and scope

The user, 2026-11-30 (via the coordinator, the laptop channel): a Codex review of the UI dialogs, to be turned into tickets, one per root cause, with an order. The review: `docs/reviews/mume3d-dialogs-ux-review.pdf` (8 pages, main aa61ddb92). Order of the set: FIX.739 and FEAT.431 together (tried first on the shop, Log off and Settings, as the review proposes), then FEAT.432, FEAT.433, FEAT.434, FEAT.435, FEAT.436, FEAT.437, FEAT.438.

Windows put their actions in different places and words, so the next action is hard to find (review pages 1, 2: "Put
the decision beside its result", "Actions and input", "Type and targets"). One shared pattern for every window:
- a stable footer: Cancel left of one primary action in brass; a distinct style for irreversible actions;
- the primary action named for its outcome, beside what it acts on: "Buy 1" beside quantity and total, "Rent and log
  off" beside the equipment consequence, "Send without picture";
- errors shown at the field or row that can fix them, not in a far corner;
- one type scale at 100 %: 18 title, 14 body, 13 controls, 12 metadata; 16 px edge padding, 8 px between controls,
  16–24 px between groups; 28–32 px click targets, 32 px action rows; visible focus and selection;
- Escape closes the top surface; Enter stays with the command line except in an explicit field; sign-in and other
  dedicated forms have keyboard focus and a default action.
Owned: HudStyle (sizes), the shared footer helper, then each window adopting it.

Standing references: docs/current/ui-style.md, docs/current/hud-and-input.md, ADR 0016, ADR 0165. Colours from HudStyle, never literals; no new play-mode tooltips; the room panel is never covered (the large map excepted).

## Acceptance

- A footer helper in HudStyle/SheetHost used by the shop, Log off and Settings first (the review's slice), then by every window.
- No window has two primary actions; every primary names its outcome.
- The sizes come from HudStyle constants, nowhere else.

## Validation

The windows' smokes check the footer order and the primary's name; captures (--windows); quick_gate.

## Decisions and evidence

Review pages 1, 2, 8. Goes with FIX.739 (same first slice).

The user, 2026-11-30, in the UI fixes session, asked where the review's sizes apply against the approved 16/12/11/10
scale and the rule that screen text stays restrained: "Windows only" (dialogs and windows take 18/14/13/12 and 28 px;
the in-play HUD keeps its small text). Recorded as ADR 0195. The footer order and roles were already FEAT.239's
(HudStyle.window_foot(), window_button()).

## Handoff / resume

Updated: 2026-11-30 CET
Commit: slice 1 landed (9f1249148); slice 2 feat/window-actions-431 (7eeb7e90a); slice 3 branch feat/window-keys-431
Implemented: slice 1: the windows' type scale (ADR 0195), the shared scrolling body, the shop's "Buy N" with its total,
  Log off's "Rent and log off". Slice 2: primaries named for their outcome; no window shows two primaries at once
  (window_fit_smoke). Slice 3: Escape closes the top surface for every window the HUD takes in
  (tests/window_escape_smoke.gd; the start screen the one named exception, with its reason). Found already in place
  and kept: the footer order and roles (FEAT.239), Escape as Dismiss through DialogStack and Enter left with the
  command line except in a field (TODO 9.7, input_layer_smoke), the forms' focus and Enter default (login, account
  and profile creation, the rule and gag editors) and their errors beside the field. Errors beside a row or an action
  in the trade windows are FEAT.433's receipts.
Validation: window_escape_smoke, input_layer_smoke, window_fit_smoke; quick_gate
Next action: none (FEAT.432 next in the review's order)
Blockers / unverified: no captures of slices 2 and 3
