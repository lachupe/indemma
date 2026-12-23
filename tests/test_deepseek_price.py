"""tools/deepseek_price.py: peak hours, the skill's tables and the daily page comparison.

    python3 -m unittest tests/test_deepseek_price.py
"""
import datetime as dt
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import deepseek_price as price  # noqa: E402

TABLE = price.read_skill(price.SKILL.read_text())


def page(table: price.Table) -> str:
    hours = " and ".join(f"{w.start:%H:%M} - {w.end:%H:%M}" for w in table.windows)
    cells = "".join(f"<td>${value}</td>" for value in table.prices)
    return (f"<tr><td>1M INPUT TOKENS</td>{cells}</tr><td>Concurrency Limit</td>"
            f"<p>Peak hours are {hours} UTC, Monday through Friday, excluding holidays.</p>")


def at(day: int, hour: int, minute: int = 0) -> dt.datetime:
    return dt.datetime(2026, 12, day, hour, minute, tzinfo=price.UTC)


class DeepSeekPrice(unittest.TestCase):
    def test_weekday_window_is_peak_until_its_end(self):
        start, end = TABLE.windows[0]
        moment = dt.datetime.combine(at(22, 0).date(), start, price.UTC)
        self.assertEqual(price.peak_end(TABLE, moment).time(), end)
        self.assertIsNone(price.peak_end(TABLE, dt.datetime.combine(moment.date(), end, price.UTC)))

    def test_weekend_is_never_peak(self):
        for hour in range(24):
            self.assertIsNone(price.peak_end(TABLE, at(26, hour)))

    def test_next_peak_skips_the_weekend(self):
        self.assertEqual(price.next_peak(TABLE, at(25, 23)).date(), at(28, 0).date())

    def test_peak_refuses_unless_the_caller_chose_it(self):
        moment = dt.datetime.combine(at(22, 0).date(), TABLE.windows[0].start, price.UTC)
        self.assertEqual(price.verdict(TABLE, moment, False)[0], price.PEAK)
        self.assertEqual(price.verdict(TABLE, moment, True)[0], price.OK)
        self.assertEqual(price.verdict(TABLE, at(26, 2), False)[0], price.OK)

    def test_page_is_compared_once_a_day(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch.object(price, "fetch", return_value=page(TABLE)) as fetch:
            stamp = Path(folder) / "stamp"
            self.assertIsNone(price.check_page(TABLE, at(22, 5), stamp))
            self.assertIsNone(price.check_page(TABLE, at(22, 9), stamp))
            self.assertEqual(fetch.call_count, 1)
            self.assertIsNone(price.check_page(TABLE, at(23, 5), stamp))
            self.assertEqual(fetch.call_count, 2)

    def test_changed_page_is_reported_every_time(self):
        changed = price.Table(TABLE.windows, (9.0, *TABLE.prices[1:]))
        for text in (page(changed), "<p>new layout</p>"):
            with tempfile.TemporaryDirectory() as folder, mock.patch.object(price, "fetch", return_value=text):
                stamp = Path(folder) / "stamp"
                self.assertIsNotNone(price.check_page(TABLE, at(22, 5), stamp))
                self.assertFalse(stamp.exists())

    def test_unreachable_page_does_not_block(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch.object(price, "fetch", side_effect=OSError("offline")):
            stamp = Path(folder) / "stamp"
            self.assertIsNone(price.check_page(TABLE, at(22, 5), stamp))
            self.assertFalse(stamp.exists())


if __name__ == "__main__":
    unittest.main()
