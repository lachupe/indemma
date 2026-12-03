---
id: "FIX.857"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.857 — UI package polish: the 13 minor points of the picture verdict of 2026-12-03
## Goal and scope

The picture verdict on the UI package (FEAT.475), 2026-12-03 (`<storage>/ux-1203/VERDICT2.md`; pictures in
`<storage>/ux-1203/pictures/after2/` and `after4/`), listed 13 minor points. None blocked the landing; each is fixed here,
judged on the whole window, not the line named. The verdict's minimap blocker is void: the user ruled "Dialogs may cover
minimap" (ADR 0235).

| # | Window (picture) | Point |
|---|---|---|
| 1 | Shop (after4/windows/window-shop.png) | No purse and no count or total in the foot; 450 px of empty body offline |
| 2 | Characters (after2/account/account-chars.png) | Sits hard against the right edge |
| 3 | Characters, long list (account-long.png) | "Class and level" shows bare numbers (29, 41) where the class is missing |
| 4 | Creation (after2/startup/creation.png) | "Discovery and settings" ragged: heading cut at the foot, "Minimap" label floating, a full-height scrollbar beside a short form |
| 5 | Creation (creation.png) | Portrait cards captioned 2/2/1 unevenly |
| 6 | In game (after2/startup/in-game.png) | Avatar HP bars show empty dashes offline |
| 7 | Character sheet (after2/sheet/sheet-filled.png) | The purse's last coin half hidden by the scrollbar |
| 8 | Character sheet, unknown (sheet-unknown.png) | Name line "o --" |
| 9 | Settings › Interface (after2/settings/settings-interface.png) | "Reset palette" alone in the label column |
| 10 | Effects (after2/effects/effects.png) | Trouble words (Hungry, Poisoned, "Wounds 2") tight against their rings |
| 11 | Effects (effects.png) | Two troubles show only an icon, no word (a red limb, "NQ") |
| 12 | Effects frame (effects-frame.png) | "70/120" sits on the bar's edge, half on red, half on dark |
| 13 | Trophies (after4/windows/window-trophies.png) | Refresh shown dim beside "No trophies listed yet · Refresh" (two Refresh) |

## Acceptance

- Each point is gone in a fresh capture of its window at 1280x1040; nothing else in those windows got worse.

## Validation

quick_gate; the capture sets named above, judged by a verifier against this table.

## Handoff / resume

Updated: 2026-12-03 (CET)
Commit: none yet
Implemented: nothing yet; ticket filed from the verdict.
Validation: none
Next action: one branch, the 13 points in order, then the capture sets.
Blockers / unverified: none
