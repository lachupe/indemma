---
id: "FEAT.238"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-11-14, ui-tickets session (arch worktree ~/mume/indemma-ui-mono)
Commit: branch fix/ui-monospace (the interim step only)
Implemented: HudStyle.MONOSPACE_FACES names the fixed-width faces asked for, first found wins: DejaVu Sans Mono, Liberation Mono, Noto Sans Mono, Menlo, Consolas, Courier New, then the generic monospace; HudStyle.monospace() (room flow and transcript) takes them. No font file shipped: that needs the user licence yes.
Validation: tests/hud_palette_smoke.gd: the face is fixed width (80 i as wide as 80 W at BODY_SIZE).
Next action: the user picks a face to bundle (licence yes; DejaVu Sans Mono is free under the Bitstream Vera licence and is the arch face today), then ship it in assets/ui/ and reach HudStyle.embolden() too.
Blockers / unverified: the bundled face waits on the user licence yes; ThinkPad and desktop not compared.
