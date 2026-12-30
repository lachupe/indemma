---
id: "FEAT.917"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "UX & UI"
verification: {"scenario": "Ctrl+R in the command line finds lines sent, steps, sends, takes or gives back; a plain field takes the same component"}
topic_plan: "self"
fast_check: "tests/reverse_search_smoke.gd"
deep_check: "tests/input_layer_smoke.gd"
review: {"reviewer": "independent reviewer agent", "day": "2026-12-30", "sha": "0ec242bf1e03", "verdict": "land", "check": ["reverse_search_smoke"], "source": "<storage>/topics/reverse-search-1230/review.md, Tip confirmed 2026-12-30", "topic": {}, "recorded_by": "46d34696-f2b1-5ba7-8bc7-c8618efef713"}
implementers: ["46d34696-f2b1-5ba7-8bc7-c8618efef713", "UX & UI"]
stage: "handed-over"
branch: "feat/917-reverse-search-1230@0ec242bf1e0344d57f56db76208bd3613b82532a"
worktree: "mume3d-reverse-search-1230"
assignment: {"session": "46d34696-f2b1-5ba7-8bc7-c8618efef713", "name": "UX & UI", "machine": "archalpha", "worktree": "mume3d-reverse-search-1230", "branch": "feat/917-reverse-search-1230@0ec242bf1e0344d57f56db76208bd3613b82532a", "started": "2026-12-30T15:59:32Z"}
---

# FEAT.917 — Reverse search in the command line (Ctrl+R), as a component any field can use
## Goal and scope

Request: the user, 2026-12-30 (UX & UI session): "Do the reverse search implementation in input. Try to frame it as abstract component. May be
we use it in other places." The same day, asked whether Up should open it too when something is typed, with Ctrl+R kept: "Up was the default
search key, use it too".
Outcome: Ctrl+R in the command line searches the lines sent, as a shell does. The search is a component (`ReverseSearch` over `LineSearch`)
that any text field can take. Only the command line takes it now; other places are not part of this ticket.
Depends on: none
Constraints: ADR 0613 (this decision); ADR 0483 (a component owns no key; every key is a binding); a line typed while MUME hides echo is never
shown or searched. No bake.

Fact and owner: none new; the lines sent stay with `src/runtime/features/console_panel.gd`

## Acceptance

- Ctrl+R while typing opens the matches over the command line, newest nearest; what is typed is the search; each line is listed once.
- Ctrl+R or Up goes to an older match, Down to a newer one; Enter sends the chosen line once; Tab, Right, End or a click puts it on the line to
  change; Escape gives back what was typed, with the caret where it was.
- With nothing sent, in a password line or a field without the search, Ctrl+R does nothing. With no match Enter sends nothing.
- The key can be bound to something else (`#edit search`), and a plain `LineEdit` can take the component with one call.
- Up with something typed opens the search with the newest match chosen that is not the typed line itself; Down past the newest match
  leaves it.
- On an empty line, on a line brought back unchanged, or where nothing fits, Up and Down step through the lines sent as before.
- Text put on the command line by another part (Reply in a board window, a card) or a change to a tab with other lines ends a running search.

## Validation

`tests/reverse_search_smoke.gd` (new: the search alone, a plain field, the command line), `tests/input_layer_smoke.gd` (the real keys through the
whole app), `wave4_dialogs_smoke` (Reply under a search), `client_verbs_smoke`, `client_bindings_smoke`, `input_routing_smoke`, `session_smoke`, `key_presses_smoke`, `architecture_smoke`,
`scripts_compile_smoke`; `tests/test_guide_keys.py`, `tests/test_fact_owners.py`.

## Decisions and evidence

ADR 0613. The user asked for the search and for a component; the key, the way it moves and the 500 lines kept are the interface session's.

## Handoff / resume

Updated: 2026-12-30
Implemented: code, tests and docs on the branch
Validation: review 2026-12-30 "land" @ 0ec242bf1e (`<storage>/topics/reverse-search-1230/review.md`); landing gate on the same SHA
Next action: landing by the coordinator; no bake
Blockers / unverified: none

## Independent review 2026-12-30 · 0ec242bf1e03 · independent reviewer agent

- reviewer: independent reviewer agent
- day: 2026-12-30
- sha: 0ec242bf1e03
- verdict: land
- check: reverse_search_smoke
- source: <storage>/topics/reverse-search-1230/review.md, Tip confirmed 2026-12-30
- recorded_by: 46d34696-f2b1-5ba7-8bc7-c8618efef713
