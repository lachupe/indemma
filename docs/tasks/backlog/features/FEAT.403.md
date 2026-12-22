---
id: "FEAT.403"
kind: "feature"
status: "done"
priority: "P2"
area: "editor/props"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FEAT.403 — Props editor: the Codex review's small fixes (guide, search by shown names, clear Reset room and Put back)
## Goal and scope

The user, 2026-11-29, after the Codex review of the room props editor: "Keep the props editor, retire geometry editor
and all the geometry editing commands." The geometry editor was already retired by FEAT.364, and FEAT.286 is closed
as done. This ticket takes the review's small, high-value fixes to the props editor (`src/runtime/editor/props/`).

The review, read-only, gpt-6.1-terra: `keep/reviews/props-editor-codex-2026-11-29.md` (tools/store_paths.py keep).

1. **The guide** (`docs/current/editor-and-map-edits.md`) matches the panel:
   - the "pointer takes" selector it describes no longer exists;
   - the wheel always turns 15 degrees, and Shift with the bracket keys turns 90;
   - prop ids are `baked:`, no longer `words:`;
   - it covers Replace and the up/down way chooser.
2. **Search the kinds by the names as shown:** "stone bench" finds `stone_bench`. An empty result says so.
3. **Plain words on the actions that look destructive:**
   - Reset room returns the whole room entry to the layers below;
   - Put back (Let go) keeps a changed scale.

Later, as their own tickets if the user wants them:
- show the prop's builder, rule, size, material and model;
- a responsive panel with keyboard focus;
- kind categories and previews;
- room-scoped export;
- a player edit layer that is discovery-safe.

## Acceptance

- Typing "stone bench" in the kind search lists stone_bench.
- The guide names no control the panel lacks, and every panel action is in the guide.
- Reset room and Put back say what they do before they do it, as a tooltip or the button text.

## Validation

The props editor smokes, an off-screen picture of the panel, quick_gate. No bake.

## Decisions and evidence

- The user, 2026-11-29: keep the props editor (a developer tool for now). The geometry editor stays retired.

## Handoff / resume

Updated: 2026-11-29 03:05 CET
Commit: the head of origin/feat/props-editor-fixes (the SHA is in the hand-over message)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: guide matches the panel (no pointer selector, wheel 15 degrees, Shift+bracket 90, baked: ids, Replace, Way chooser, button meanings); kind search treats spaces and underscores alike and says "No kind matches" when empty; tooltips on Reset room and Let go (Put back keeps a changed scale); Keys help lists Shift+[ ]. Note: rules.json has no stone_bench kind; the check uses weapon rack.
Validation: tests/editor_kind_search_smoke.gd green; off-screen pictures before/after in storage/feat403/ (tools/hud_capture.gd --props-editor); quick_gate at the pushed head. No bake.
Next action: verify the pictures, then land
Blockers / unverified: none; tooltips are not pictured (a hover cannot be made off-screen), their text is printed by the capture

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you try it in the game? (The user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab.")

The user's words (status board answer 41c5e150e383, 2026-12-17 23:06):

> close
