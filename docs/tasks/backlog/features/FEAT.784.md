---
id: "FEAT.784"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
worker_size: "medium"
fast_check: "tests/last_teller_smoke.gd"
deep_check: "tests/window_front_smoke.gd"
verification: {"test": "last_teller_smoke: typing filters and selects names by freshness score (tell > narrate > same-side seen), Space confirms name and moves to message, Enter sends"}
topic_plan: "self"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "pro", "day": "2026-12-25", "sha": "e2da182b65f9", "verdict": "land", "check": ["last_teller_smoke", "window_front_smoke", "client_bindings_smoke", "client_verbs_smoke"], "source": "storage/small-fixes-1225/review-784.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "feat/tell-prompt-1225@e2da182b65f90053ac03596c7e9a4a7a5b64d77f"
worktree: "mume3d-tell-prompt"
stage_note: "reviewed LAND, quick_gate --landing PASSED (4/4 + 3 extra smokes + 11 Python modules)"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-tell-prompt", "branch": "feat/tell-prompt-1225@e2da182b65f90053ac03596c7e9a4a7a5b64d77f", "started": "2026-12-25T15:20:32Z"}
---

# FEAT.784 — Tell prompt: type-to-filter name selector with Space confirm and freshness-ranked session names
## Goal and scope

Request: User (2026-12-25): "I expect the following, i hit T, prompt appears where I can type. There is a name selector, when i just start typing, it quickly searches in the list of names. Best case, it noticed a name or remembered names from BEFORE and offers me based on freshness (we just spoke, someone just narrated. telling has greater score over narrates, we just saw same side person etc, or we know from before someone like that exists (skip last one for now, just current session). Soi type a few letters, each letter selects someone from the list, i press space -> this confirms selection and i can type my message, enter confirms and it goes out."
Outcome: Upgrade `#prompt -pick=...` (`PromptField`) and session-level tell candidates (`$tellers` / tell candidate tracker) so pressing `T` opens the prompt with a live type-to-filter name selector ranked by freshness and source priority (tells > narrates > same-side players seen in the current session; cross-session persistence explicitly excluded for now). Each typed letter narrows and highlights the best match; pressing Space confirms the selected name and moves focus to the message field; pressing Enter sends the tell.
Depends on: none.
Constraints: Keep `R` (`#prompt -pick=tellers -value=$tell tell: tell $0`) and generic `#prompt -pick=VAR` working; keep `$tell` strictly as the last private teller; follow GDScript style (`skills/gdscript/indemma-gdscript/SKILL.md`), no comments in code, no absolute paths.

Fact and owner: `src/runtime/app/command_runner.gd` (session tell/narrate/player name tracking) and `src/runtime/hud/prompt_field.gd` (prompt pick UI).

## Acceptance

- Pressing `T` opens the tell prompt with focus in the name selector; typing filters the candidate list live (prefix match preferred over substring, case-insensitive) and selects the top matching name.
- Candidates in the current session are ranked by freshness weighted by source: private tells (received or sent) outrank narrates, which outrank same-side players seen in rooms/group; no cross-session persistence yet.
- Pressing `Space` in the name selector confirms the currently selected candidate (or the typed text if no candidate matches) and moves focus to the message field; `Up`/`Down` still step through matching candidates.
- Pressing `Enter` in the message field sends `tell <name> <message>` and closes the prompt; `Escape` cancels.
- Existing `R` (reply to `$tell`) and arbitrary `#prompt -pick=VAR` bindings keep working.

## Validation

- check: last_teller_smoke
- check: window_front_smoke
- check: client_bindings_smoke
- check: client_verbs_smoke

## Decisions and evidence

Current session only; cross-session name memory explicitly deferred by the user (2026-12-25).

## Handoff / resume

Next action: build in dedicated worktree `mume3d-tell-prompt` (`feat/tell-prompt-1225`), test on `vast-3990x` via `rented.sh`, then one fresh independent review.

## User request 2026-12-25

User (2026-12-25): "I expect the following, i hit T, prompt appears where I can type. There is a name selector, when i just start typing, it quickly searches in the list of names. Best case, it noticed a name or remembered names from BEFORE and offers me based on freshness (we just spoke, someone just narrated. telling has greater score over narrates, we just saw same side person etc, or we know from before someone like that exists (skip last one for now, just current session). Soi type a few letters, each letter selects someone from the list, i press space -> this confirms selection and i can type my message, enter confirms and it goes out."

## Independent review 2026-12-25 · e2da182b65f9 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: pro
- day: 2026-12-25
- sha: e2da182b65f9
- verdict: land
- check: last_teller_smoke, window_front_smoke, client_bindings_smoke, client_verbs_smoke
- source: storage/small-fixes-1225/review-784.md
- recorded_by: unregistered
