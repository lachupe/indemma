import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import status_capacity as capacity


class Capacity(unittest.TestCase):
    def test_weekly_primary_does_not_invent_an_hourly_limit(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "sample"
            event = {"timestamp": "2026-03-01T10:00:00Z", "type": "event_msg",
                     "payload": {"type": "token_count", "rate_limits": {"limit_id": "codex",
                                 "primary": {"window_minutes": 10080, "used_percent": 56, "resets_at": 1800000000},
                                 "secondary": None, "metadata": "private"}}}
            path.write_text(json.dumps(event) + "\n" + json.dumps({**event, "type": "message"}) + "\n{")
            sample = capacity.codex_event(path)
            self.assertEqual(list(sample), ["weekly"])
            self.assertNotIn("private", json.dumps(sample))
            result = capacity.describe("codex", {"windows": sample}, sample["weekly"]["at"])
            self.assertIn("5h unknown", result)
            self.assertIn("weekly 56% used", result)

    def test_claude_statusline_filters_stale_and_reset_readings(self):
        data = {"private": "token", "rate_limits": {"five_hour": {"used_percentage": 100, "resets_at": 3000},
                                                   "seven_day": {"used_percentage": 53, "resets_at": 9000}}}
        with tempfile.TemporaryDirectory() as temp, patch.object(capacity, "cache", return_value=Path(temp) / "limits"):
            with patch.object(capacity.time, "time", return_value=100):
                capacity.save_claude(data)
            self.assertNotIn("private", capacity.cache().read_text())
            with patch.object(capacity, "codex", return_value={}):
                sample = capacity.snapshot(lambda cwd: False)["claude"]
            self.assertIn("5h exhausted", capacity.describe("claude", sample, 200))
            result = capacity.describe("claude", sample, 4000)
            self.assertIn("5h unknown", result)
            self.assertIn("weekly stale", result)

    def test_bad_windows_never_show_available(self):
        for used in (200, -2, None, "0", False, float("nan")):
            self.assertFalse(capacity.reading([{"window_minutes": 300, "used_percent": used, "resets_at": 100}], 1))
