---
id: "FIX.658"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.658 — Keys dialog: binding F5 to Open door fails; F5 not taken and the Press a key button does nothing
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: 2026-11-26 (Europe/Paris)
Commit: 27ffa9a59 (branch fix/batch-b)
Implemented: KeysDialog capture (src/runtime/hud/keys_dialog.gd) never drops a press: a key with no keycode is read
by its place (physical_keycode), one with no bindable name says so and the capture waits on (before: the capture
ended silently, "Press…" came back, the field stayed empty: the user's "press button did not work"). A caught input
is taken: free and with a command in the field (a row picked) it is saved at once ("F5 now does: ..."); another's
(F5 is the fifth cell's by default, or a binding's) is named in the note and Save becomes "Move it here", which moves
it (a Character binding over a Core save is unbound too, else it kept the key). Every key table action without a key
is listed now, not only the slots: the door row's "Open the current door" (door.open.current) was not in the list.
Cause, as far as headless shows: the capture itself starts and takes F5 in a fresh explorer (clicked through the
GUI, map loaded or not, any window size); the failing paths were the silent drop of an unnamed key, the caught key
not being stored until Save with nothing said, F5's owner taken over without a word, and the door row's action not
listed. The exact live failure was not reproduced headless.
Validation: tests/keys_capture_smoke.gd (new, fast; real clicks on Press… and Save, InputEventKey F5, F5 in play
sends "open exit"); fails on the old dialog (5 checks), passes now. tests/run_all.sh --no-cache keys_capture_smoke
slot_bindings_smoke key_layers_smoke input_layer_smoke menu_smoke alias_buttons_smoke architecture_smoke: 7 of 7.
No quick_gate (not asked of this job).
Next action: the user's live check: Settings > Keys and aliases, pick "Open the door" (or "Open the current door"),
Press…, F5: the note says F5 is taken by the fifth cell and Save reads "Move it here"; click it, close, F5 at a door.
If Press… still does nothing live, note the window system (Wayland or X11) and what the note says after the press.
Blockers / unverified: the live keyboard path (a real F5 under Hyprland) is unverified.

## Goal and scope

The user, 2026-11-26: "i failed to bind F5 to open door, key did not react and press button in the dialog did not work".
In the keys dialog (src/runtime/hud/keys_dialog.gd, the "Press a key…" capture button) the user tried to bind F5 to the
open-door action: pressing F5 did nothing, and clicking the press button in the dialog did not start a capture either.
Find why the capture never starts or never takes the key (F-keys reserved by the fight bar? focus? input handled
before the dialog?) and fix it at the source, for every action and key, not only F5.

## Acceptance

- In the keys dialog, "Press a key…" starts a capture; pressing F5 binds it to Open door and the door opens on F5 in play.
- A key already used elsewhere is shown as taken with the choice to move it, never silently ignored.
- A smoke test drives the dialog: press button, send a key event, the binding is stored.

## Validation

Smoke test; the user's live check.

## Note 2026-11-26 (the user, live check)

The user found Press… greyed out and took it for the bug: it was on a tab other than Bindings. Follow-up (small, client only): hide Press… and the context picker on tabs that take no key (Aliases, Variables, Buttons, Mouse and more) instead of greying them out, like icon_picker (keys_dialog.gd refresh()).
