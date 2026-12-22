---
id: "FIX.61"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.61"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2747-2755"
closed: "2026-10-16"
---

# FIX.61 The account menu's other choices per character

## Current triage

Closed by the user, 2026-10-15 ("close fix 61"). Built 2026-10-04 (0a49cdb6b): Info beside Play sends
`info <name>` for the selected character and shows MUME's reply in a panel; a click selects for Play.
tests/account_profiles_smoke.gd covers it. The proposal's other choices (card, Move, sorts) were not picked.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2747–2755

- **FIX.61 The account menu's other choices per character** (F M · U H · I M · C M) *the user, 2026-10-03, via the
  Coordinator: "Study the account menu possibilities. It is for example possible to get char info (option for char
  menu, or extra button), may be something else, i do not remember. Study, make proposal for menu or other
  changes"*. The study and the proposal: archive: hud/account-menu-proposal.md (git tag docs-archive-2026-10-21) (`info <name> -- <format>` read by MMapper
  from a client-chosen format, `practice <name>` through the prac reader, `move`, the list's rent and delete
  columns, sorts, `account import` in the game). No building before the user picks. FIX.23 stays closed.
  **The user's pick, 2026-10-03 (via the Coordinator): "info button, click on char selects for play".** So: an
  Info button that shows the selected character's `info <name> -- <format>`; a click selects for Play (built). No
  card, right-click menu, Move, sort chooser, Create/Add or time/link/lag for now. Being built.
