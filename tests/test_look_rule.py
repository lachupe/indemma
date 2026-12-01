"""tools/look_rule.py (FIX.685): a prompt that asks for low-poly, faceted or Kenney/Quaternius-like models is refused where it
leaves the tools (Meshy, Tripo, the ChatGPT batch file); the house preamble's own "not low-poly, not faceted" passes. No request
is made: the network is stubbed to fail the test if anything calls it."""
import importlib.util
import json
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import look_rule  # noqa: E402

OLD = "A battlement. Hand-painted low-poly game art, sober and weathered, flat colours and hard edges like a Kenney or Quaternius kit piece."


def no_network(*_args, **_kwargs):
    raise AssertionError("a request was sent")


class LookRule(unittest.TestCase):
    def test_the_old_preamble_is_refused_and_names_the_rule(self):
        with self.assertRaises(SystemExit) as stop:
            look_rule.check_text(OLD, "test")
        self.assertIn("2026-11-19", str(stop.exception))
        self.assertEqual(len(look_rule.faults(OLD)), 3)

    def test_the_house_preamble_passes(self):
        family = json.load(open(os.path.join(ROOT, "tools", "meshy", "family.json")))
        texts = [v for v in json.dumps(family).split('"') if "low-poly" in v and "hand-painted" in v]
        self.assertTrue(texts, "family.json still says the rule")
        for text in texts:
            self.assertEqual(look_rule.faults(text), [], text[:120])

    def test_the_light_versions_ask_for_low_poly_by_the_users_word(self):
        self.assertEqual(look_rule.faults("Redraw the object as a very light low-poly version of the same object."), [])
        self.assertEqual(look_rule.faults("Very light low-poly game art: built from a small number of faces."), [])
        self.assertTrue(look_rule.faults("A very light Kenney kit piece."))

    def test_negative_prompts_and_settings_pass(self):
        look_rule.check_body({"prompt": "a barn, stylised hand-painted", "negative_prompt": "low-poly, faceted",
                              "smart_low_poly": True}, "test")

    def test_meshy_refuses_before_any_request(self):
        sys.path.insert(0, os.path.join(ROOT, "tools", "meshy"))
        spec = importlib.util.spec_from_file_location("meshy_look", os.path.join(ROOT, "tools", "meshy", "meshy.py"))
        meshy = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(meshy)
        with mock.patch.object(meshy.urllib.request, "urlopen", no_network), mock.patch.object(meshy, "key", lambda: "msy_x"):
            with self.assertRaises(SystemExit):
                meshy.call("POST", "/v1/text-to-image", {"prompt": OLD})


if __name__ == "__main__":
    unittest.main()
