---
id: "FIX.1312"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "in the real HUD a Ctrl+T=#cycle view press and Ctrl release goes world to transcript and back; Ctrl+L the same; the chip and the menu leave Transcript mode"}
topic_plan: "self"
fast_check: "transcript key smoke"
deep_check: "user play check"
implementers: ["174c063e-383c-400e-b8fe-65f24f85a6a7", "Laptop performance and shader tracks"]
landed: "1afe53b156cd 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1312 — Transcript view stuck: Ctrl+T (#cycle view, the user's own key) opened the transcript and could not switch back
## Goal and scope

Request: the user, 2026-12-20, about the laptop run of 11:25-12:09 (log indemma-2026-12-20-112529-1446487.log in the
game's user logs): "i actually logged into the game! I tried using transcript with Ctrl+T, and it got stuck in
transcript, i couldnt switch back to log. Then i moved a few rooms and the game was stuck".
Outcome: the key that opens Transcript mode always brings the view back, and the user can always leave Transcript mode.
Known:
- Ctrl+T is the user's own binding: config/core.txt line 167, "# Added in the editor", `#bind global:Ctrl+T=#cycle
  view` (the shipped keys bind Ctrl+T to `#prompt ... target` and Ctrl+L to `#cycle view`, FEAT.670).
- `#cycle view` is KeyCycles: the press opens a session, Ctrl's release commits it (`#mode transcript`, then back to the
  partner). tests/key_cycles_smoke.gd covers that sequence with a stand-in owner and passes, so the fault is in the
  real game's path: the HUD's view owner (hud.gd attach()), the contexts in Transcript mode (command_runner
  input_contexts(): LINE and TEXT come first when the console field has the focus) or the commit's `#mode` there.
- From 12:07:59 to 12:08:38 the game drew frames of 2 to 7.7 s (input to send p95 2.2 s, output p95 3.9 s): taps
  given then reached the game seconds late, and a tap given while Ctrl was still held steps instead of toggling.
- The game was then stopped by the watchdog in features.container_view (PERF.157).
- The log records no view change, so the sequence cannot be read back.
Depends on: none (PERF.157 is the freeze after it).

## Acceptance

- In the real HUD (a smoke on Hud with the console attached and the focus in its field as Transcript mode leaves it):
  a global `Ctrl+T=#cycle view` press and Ctrl release goes world -> transcript and the same again goes back; the same
  for the shipped Ctrl+L; the Transcript chip and the menu's Transcript mode check leave it.
- `#mode` and the view switches log one line (from, to, by what), so a run's log shows the sequence.

## Validation

A smoke in the real HUD as above; a play check by the user.

## Note 2026-12-20

The user, 2026-12-20: "fix it everywhere, inclyding wizard and keyboard layouta"; asked which places, the user chose: the keys dialog and the keymap overlay, the user's own keys file (move Ctrl+T=#cycle view to the FEAT.670 scheme), and the character wizard. Not chosen: physical-position layouts.

## Left open by the review 2026-12-22

The stuck view was never reproduced and transcript_key_smoke passed before the change, so it cannot catch the user's defect. Missing: the user's play check, or the cause. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NEEDS-TEST fix: 368b1e341b, 1afe53b156; check: tests/transcript_key_smoke.gd (read only) why: the stuck view was never reproduced (commit says cause not proven); the smoke proves the key migration, not the user's "got stuck in transcript". Write: a transcript_key_smoke case where the Ctrl+T taps arrive during multi-second frames (tap while Ctrl still held) and the view still returns. Else the user's play check. not checked: user's play check.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
