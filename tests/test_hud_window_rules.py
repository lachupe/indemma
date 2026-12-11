"""Every window takes its ground from the palette and stands where Hud places it (FEAT.232, FIX.451).

- No window sets a ground colour of its own: a `panel` style box made from a numeric colour literal, and the old cool
  blue-black window ground `Color(0.035, 0.05, 0.065, ...)`, are forbidden across src/. A window's ground is the
  palette's `surface_window` through HudStyle.window_ground(), which follows a palette change.
- One window button helper and one close: no `setup_button()` copy, no button that says "Close" (FEAT.234).
- No window centres itself on the full screen: Hud.add_popup() places every window it takes in inside
  Hud.dialog_region() (the room panel is never covered); a CenterContainer round a popup is the old path.
- No in-game Godot Window pops up centred on the full screen: WindowPlace.popup() stands it in the same region
  (FEAT.256); `popup_centered` is left only to the developer's file pickers and the overlay editor's props report.

    python3 -m unittest tests.test_hud_window_rules
"""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

OLD_GROUND = re.compile(r"Color\(\s*0\.035\s*,\s*0\.05\s*,\s*0\.065\b")
OWN_GROUND = re.compile(r"add_theme_stylebox_override\(\s*&?\"panel\"\s*,\s*HudStyle\.panel\(\s*Color\(\s*[0-9.]")
BUTTON_COPY = re.compile(r"^func setup_button\(")
CLOSE_WORD = re.compile(r"(\.text\s*=\s*|framed_button\([^,]+,\s*|small_button\(|window_button\([^,]+,\s*)\"Close\"")
CENTRED_POPUP = re.compile(r"CenterContainer\.new\(\)|as CenterContainer\b")
CENTRED_WINDOW = re.compile(r"\bpopup_centered\w*\(")
## Developer windows, not in-game ones: the file pickers and the overlay editor's props report (FEAT.256).
CENTRED_WINDOW_ALLOWED = re.compile(r"_picker\.popup_centered_ratio\(|props_report\.popup_centered\(")


def lines(pattern, folders, code_only=False):
    found = []
    for folder in folders:
        for path in glob.glob(os.path.join(ROOT, folder, "**", "*.gd"), recursive=True):
            with open(path, encoding="utf-8") as handle:
                for number, line in enumerate(handle, 1):
                    if pattern.search(line.split("#", 1)[0] if code_only else line):
                        found.append("%s:%d: %s" % (os.path.relpath(path, ROOT), number, line.strip()))
    return found


class HudWindowRules(unittest.TestCase):
    def test_no_old_window_ground(self):
        self.assertEqual(lines(OLD_GROUND, ["src"]), [],
                         "the window ground is the palette's surface_window token, not a colour literal")

    def test_no_window_sets_its_own_ground(self):
        self.assertEqual(lines(OWN_GROUND, ["src"]), [],
                         "a window takes HudStyle.window_ground(), not a panel of its own colour")

    def test_no_window_centres_on_the_screen(self):
        self.assertEqual(lines(CENTRED_POPUP, ["src/runtime/hud", "src/runtime/app"]), [],
                         "windows stand in Hud.dialog_region() through Hud.add_popup(), never in a centring box")

    def test_no_godot_window_centres_on_the_screen(self):
        found = [line for line in lines(CENTRED_WINDOW, ["src/runtime/hud", "src/runtime/app", "src/runtime/features"],
                                        code_only=True)
                 if not CENTRED_WINDOW_ALLOWED.search(line)]
        self.assertEqual(found, [], "an in-game Window pops up through WindowPlace.popup(), in the dialog region (FEAT.256)")

    def test_one_window_button_helper(self):
        self.assertEqual(lines(BUTTON_COPY, ["src/runtime"]), [],
                         "window buttons come from HudStyle.window_button(), not a setup_button() copy (FEAT.234)")

    def test_no_close_button_words(self):
        self.assertEqual(lines(CLOSE_WORD, ["src/runtime"]), [],
                         "a window closes by the head's x (HudStyle.window_head()), not a Close button (FEAT.234)")

    def test_one_owner_orders_windows(self):
        found = lines(re.compile(r"move_to_front\(|\.layer\s*=\s*\w*FOREGROUND"), ["src/runtime/hud", "src/runtime/app", "src/runtime/features"],
                      code_only=True)
        self.assertEqual(found, [], "windows are ordered by DialogStack.front() alone (FIX.920): no move_to_front, no layer of its own")


if __name__ == "__main__":
    unittest.main()
