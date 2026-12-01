"""Checks tools/weather_logs.py on a small made-up recording, without the real logs.

    python3 -m unittest discover -s tests -p 'test_*.py'
"""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import weather_logs  # noqa: E402

# A player walks from a clear field into a cloudy one, stands still while it starts to rain,
# sees the sun set, and walks into fog. Powwow writes a `line` per line, a `prompt` per
# prompt and a `sleep` for each pause, in milliseconds.
MOVIE = """line \x1b[32mA Field\x1b[0m
line Exits: north, south.
prompt *. CRW>
sleep 2000
line north
line \x1b[32mAnother Field\x1b[0m
line Exits: north, south.
line \x1b[34mYou begin to see some clouds.\x1b[0m
prompt *.~ CRW>
sleep 60000
line \x1b[34mIt starts to rain.\x1b[0m
prompt *.' CRW>
sleep 1000
line \x1b[34mThe sun slowly disappears in the west.\x1b[0m
prompt *.' CRW>
sleep 60000
line \x1b[34mThe night has begun.\x1b[0m
prompt !.' CRW>
sleep 1000
line north
line \x1b[32mA Third Field\x1b[0m
line Exits: south.
line \x1b[34mYou see some fog coming from the north.\x1b[0m
prompt !.'- CRW>
"""


class WeatherLogsTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.mkdtemp()
        self.path = os.path.join(folder, "log-2006.01.01-00.00.00.mov")
        with open(self.path, "w", encoding="latin-1") as movie:
            movie.write(MOVIE)

    def test_movie_records_are_timed_and_cleaned(self):
        records = weather_logs.parse_mov(self.path)
        self.assertEqual(records[0], (0, "line", "A Field"))
        self.assertEqual(records[2], (0, "prompt", "*. CRW>"))
        self.assertEqual(records[7][0], 2000)
        self.assertIn((62000, "line", "It starts to rain."), records)

    def test_prompt_symbols(self):
        self.assertEqual(weather_logs.parse_prompt("*+~- CRW Mana:Burning>"), ("*", "road", "cloudy", "light"))
        self.assertEqual(weather_logs.parse_prompt('o<*= CW>'), ("o", "mountains", "snow", "dense"))
        self.assertEqual(weather_logs.parse_prompt("![ CW>"), ("!", "indoors", "clear", "none"))
        self.assertIsNone(weather_logs.parse_prompt("By what name do you wish to be known?"))

    def test_moving_into_weather_and_weather_changing_in_place(self):
        movies = weather_logs.Movies({"A Field": "the Shire", "Another Field": "the Shire",
                                      "A Third Field": "Bree"})
        movies.read(self.path)
        self.assertEqual(movies.moves, 2)
        # Walked into clouds and into fog; the rain came while standing still.
        self.assertEqual(movies.move_changes[("clear/none", "cloudy/none")], 1)
        self.assertEqual(movies.move_changes[("rain/none", "rain/light")], 1)
        self.assertEqual(movies.idle_changes[("cloudy/none", "rain/none")], 1)
        self.assertEqual(movies.change_lines["You begin to see some clouds."]["after room"], 1)
        self.assertEqual(movies.change_lines["It starts to rain."]["standing"], 1)
        self.assertEqual(movies.change_lines["You see some fog coming from the …"]["after room"], 1)
        # The fog came from the way the player walked.
        self.assertEqual(movies.fog_direction["the way walked"], 1)
        # One move inside the Shire, one across its border into Bree, which changed the fog.
        self.assertEqual(movies.borders[("inside", True)], 1)
        self.assertEqual(movies.borders[("border", True)], 1)
        # Sunset to night is one MUME hour, a real minute.
        self.assertEqual(movies.timings[("sunset", "night")], [60.0])
        # Standing still outdoors on the same terrain: 60 s, then 1 s, then 60 s.
        self.assertAlmostEqual(movies.idle_outdoor_seconds, 121.0)
        self.assertEqual(movies.idle_outdoor_changes, 1)
        # The light symbols after the sun set are counted as night: the `*` of the dusk hour
        # and the two `!` prompts after it.
        self.assertEqual(movies.light_by_phase["night"]["*"], 1)
        self.assertEqual(movies.light_by_phase["night"]["!"], 2)


if __name__ == "__main__":
    unittest.main()
