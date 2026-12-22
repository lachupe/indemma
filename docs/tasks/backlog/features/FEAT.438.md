---
id: "FEAT.438"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "bd1a407c0 2026-12-02"
closed: "2026-12-18"
---

# FEAT.438 — Consent and developer dialogs: lead with state, name the outcome
## Goal and scope

The user, 2026-11-30 (via the coordinator, the laptop channel): a Codex review of the UI dialogs, to be turned into tickets, one per root cause, with an order. The review: `docs/reviews/mume3d-dialogs-ux-review.pdf` (8 pages, main aa61ddb92). Order of the set: FIX.739 and FEAT.431 together (tried first on the shop, Log off and Settings, as the review proposes), then FEAT.432, FEAT.433, FEAT.434, FEAT.435, FEAT.436, FEAT.437, FEAT.438.

Review page 8. Data collection: lead with the current participation; What is sent, When it is sent and What stays
private; Not now and Join; in the joined state Leave easy to find. Request screenshot: Send without picture and Attach
picture for this request, the lasting choice a separate labelled control, Escape keeps the no-picture outcome, the
captured view named. Developer panels (props editing, the mob panel): a stable selection heading, search and count,
edit and save always visible, model, file and provenance grouped, the player windows' look. Developer dialogs: the
standard file pickers kept; confirmations name the file or overlay and the pending action; Copy visible in the props
report; recovery shows its timestamp with Restore changes and Later. Last, the review's check pass: captures at 1280 ×
800 and 1920 × 1080, default and widened room panel, empty and full lists, the largest UI scale and long text; Escape,
input focus, stale data, paging, errors and a fight while a dialog is open.

Standing references: docs/current/ui-style.md, docs/current/hud-and-input.md, ADR 0016, ADR 0165. Colours from HudStyle, never literals; no new play-mode tooltips; the room panel is never covered (the large map excepted).

## Acceptance

- Consent and the developer surfaces as on page 8; the check pass done and its captures kept.

## Validation

consent, screenshot request, props editor and mob panel smokes; captures (--props-editor, --windows); quick_gate.

## Decisions and evidence

Review page 8.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none yet (ticket from the dialogs review)
Implemented: nothing
Validation: none
Next action: build it in the order above
Blockers / unverified: none
Slice 3, developer panels (branch feat/dev-438-panels): a count under each search -- the props editor's kinds ("N of M
  kinds", "M kinds" unsearched) and the Mobs panel ("N in the room · type to search everything met", "N found",
  "Nothing met matches …"). Found already in place, so not changed: the props editor's header with the file, undo,
  redo and Save stays put while the column scrolls (edit and save always visible); its selection line always says
  what is selected or "Nothing in the room selected". Not done here: regrouping the Mobs panel's model, file and
  provenance and the player windows' look (a restyle of two developer tools; left for FIX.776's medium list).
  Tests: editor_kind_search_smoke, mob_panel_smoke (the count lines).
Slice 2, request picture (branch feat/consent-438-picture): the answers say what they do, Attach picture and Send
  without picture; the lasting choice is its own labelled check under the question ("Do the same for every later
  request (Settings › Data and logs)"): ticked, Attach is Always and Send without is Never. Escape and the close send
  this request without a picture and keep nothing. The question already names the view: the 3D view as it was at
  #createticket, no windows, chat or log. Tests: request_picture_smoke (the buttons, Send without + ticked = Never),
  mapedit_request_smoke.
Slice 1, data collection (branch feat/consent-438-data): the dialog leads with the state ("You are not in the
  program." and the ask, or "You are in the program. Thank you!"), then FEAT.281's sentences unchanged in three parts
  under the headings What is sent, When, What stays private; Not now and Join while out, Stay in and Leave while in,
  with one new line while in: "To leave the program, press Leave below." The headings and that line are the only new
  words: the user approves the program's wording (FEAT.281). FEAT.442 (the consent as the guide's last page) can
  reuse SENT/WHEN/PRIVATE. Tests: finds_share_smoke (order, state first, the leave line), window_region_smoke.
Slice 4, developer dialogs (branch feat/dev-438-dialogs): the discard confirmation names the file and the action, on
  its button too ("<file> has changes that are not saved. Discard them and quit?", [Discard and quit]); the recovery's
  button is Restore changes (it already said when the changes are from, and Later keeps them); the props report has a
  Copy button beside OK (the report to the clipboard, said with a flash). Standard file pickers kept. Checks added to
  editor_smoke (parked tier: not run by the gate; the change is wording and one button).
Slice 5, the check pass (branch feat/check-438-regions): window_region_smoke now holds every window whole inside the
  free region beside the room panel, not only on the screen, at 1280x800 and 1920x1080 (the review had the shop +68 px
  and account +118 px over at 1280x800; FIX.739's fit_room() had already closed that, and the check now keeps it). The
  rest of the review's matrix (the largest UI scale, long text, focus, stale data, paging, errors, a fight while open)
  is not automated here: it needs live windows with data, left to FIX.776's list and the verify pass.
Opt out (branch fix/438-optout; the user, 2026-12-02, on "To leave the program, press Leave below": "I dont get it -
  why leave? There should be an option to opt-out from the data capture."): while in, the button is Opt out (was
  Leave) and the line says "To opt out of data collection, press Opt out below: nothing more is sent from this
  install." Out of the program nothing is sent at all (When), with Join and Not now as before. Tests: finds_share_smoke.

## Try this (the user)

Landed (see `landed:`); recorded 2026-12-02 by the Release build session from the branches on main.

- Data collection dialog: says first whether you are in; while in, the button is Opt out.
- Request picture: Attach picture or Send without picture, and a tick to do the same every time.
- Developer: the props editor and Mobs panel show how many match under their search.
- Developer: discarding names the file (Discard and quit); recovery's button is Restore changes; the props report has Copy.
- Windows: every window fits beside the room panel at 1280x800.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you try it in the game? (The user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab.")

The user's words (status board answer 27ec4e266f19, 2026-12-17 23:07):

> close
