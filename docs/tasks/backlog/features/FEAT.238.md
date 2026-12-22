---
id: "FEAT.238"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FEAT.238 — Bundle a monospace font
## Goal and scope

No font file ships; the HUD uses `SystemFont("monospace")` (hud_style.gd), so other machines differ from the desktop. Bundle one monospace for the room flow and the transcript. Needs the user's licence yes before any font is added; until then name a fallback list instead of bare "monospace".
Files: assets/ui/, hud_theme.tres, hud_style.gd (`monospace()`).

## Acceptance

- The room flow and the transcript use a shipped monospace on every machine.
- The 80-character room width is the same everywhere.

## Validation

After the licence yes: a width test of the 80-character room line; compare a capture on the desktop and on the ThinkPad.

Source: Fable UI/UX review 2026-11-12, T14. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions and evidence

- The user, 2026-11-29: ship **DejaVu Sans Mono** (the licence yes). Bitstream Vera licence, with DejaVu's changes in
  the public domain: free to bundle, its LICENSE text ships beside it, and the font cannot be sold on its own. It is
  the face the desktop shows today, so the look does not change there. Regular and Bold are needed, the latter for
  HudStyle.embolden(). Source: the upstream release; the Arch package has the same files and LICENSE
  (/usr/share/fonts/TTF/DejaVuSansMono*.ttf, /usr/share/licenses/ttf-dejavu/LICENSE). Record the provenance as AGENTS.md asks.

## Handoff / resume

Updated: 2026-12-02 CET, Release build session (arch)
Commit: feat/mono-font-238
Implemented: DejaVu Sans Mono Book and Bold ship in assets/ui/fonts/ with LICENSE-DejaVu.txt and a README of provenance.
HudStyle.monospace(bold) is the one owner of the face: it loads the shipped file, with the system faces as fallback for
missing characters; the room card's name takes the Bold cut (was a SystemFont weight), the Log's bold lines take it
(were the Book face), embolden() takes it on the shipped face.
Validation: hud_palette_smoke: fixed width, the shipped face Book and Bold, Bold keeps the 80-column width.
Next action: the user looks at the room card and the Log (the face was already DejaVu on the test machine; the Log's
bold lines are new)
Blockers / unverified: the edit machine not compared by capture.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you try it in the game? (The user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab.")

The user's words (status board answer 1ad48e5444e2, 2026-12-17 23:06):

> its ok, close
