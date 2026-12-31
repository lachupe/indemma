"""tools/pipeline_cache_check.py: the verdicts on Godot's pipeline cache files, and --mend."""
import json
import os
import re
import struct
import sys
import tempfile
import threading
import time
import unittest
import unittest.mock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import pipeline_cache_check as check  # noqa: E402


def cache(path: str, data: bytes, named: int | None = None, extra: bytes = b"") -> None:
    size = len(data) if named is None else named
    header = struct.pack("<IIQ", 869, size, check.murmur3(data[:size])) + bytes(check.HEADER - 16)
    with open(path, "wb") as file:
        file.write(header + data + extra)


class PipelineCacheCheckTest(unittest.TestCase):
    def setUp(self) -> None:
        self.dir = tempfile.TemporaryDirectory()
        self.vulkan = os.path.join(self.dir.name, "godot", "vulkan")
        os.makedirs(self.vulkan)

    def tearDown(self) -> None:
        self.dir.cleanup()

    def path(self, name: str) -> str:
        return os.path.join(self.vulkan, name)

    def test_murmur3_known_values(self) -> None:
        # Godot's hash_murmur3_buffer is MurmurHash3 x86_32: the reference values with seed 0.
        self.assertEqual(check.murmur3(b"", 0), 0)
        self.assertEqual(check.murmur3(b"hello", 0), 0x248BFA47)
        self.assertEqual(check.murmur3(b"The quick brown fox jumps over the lazy dog", 0), 0x2E4FF723)

    def test_verdicts(self) -> None:
        data = bytes(range(256)) * 4
        cache(self.path("whole.cache"), data)
        cache(self.path("long.cache"), data, named=700)
        cache(self.path("short.cache"), data[:500], named=1024)
        cache(self.path("hash.cache"), data)
        with open(self.path("hash.cache"), "r+b") as file:
            file.seek(check.HEADER + 3)
            file.write(b"\xff")
        verdicts = {os.path.basename(p): check.state(p)[0] for p in check.cache_files([self.dir.name])}
        self.assertEqual(verdicts, {"whole.cache": "whole", "long.cache": "LONG", "short.cache": "SHORT",
                                    "hash.cache": "BAD HASH"})

    def test_mend_cuts_a_long_file_to_a_whole_one(self) -> None:
        data = bytes(range(256)) * 4
        cache(self.path("long.cache"), data, named=700)
        self.assertEqual(check.main([self.path("long.cache"), "--mend"]), 0)
        self.assertEqual(check.state(self.path("long.cache")), ("whole", check.HEADER + 700, 700))

    def test_mend_leaves_bad_headers_and_links_untouched(self) -> None:
        path = self.path("pipelines.invalid.cache")
        for magic, size in [(0, 64), (869, 0)]:
            data = bytes(range(128))
            header = struct.pack("<IIQ", magic, size, check.murmur3(data[:size])) + bytes(check.HEADER - 16)
            with open(path, "wb") as file:
                file.write(header + data)
            self.assertEqual(check.main([path, "--mend"]), 1)
            with open(path, "rb") as file:
                self.assertEqual(file.read(), header + data)
        cache(path, data, named=64)
        link = self.path("pipelines.link.cache")
        os.symlink(path, link)
        self.assertEqual(check.main([link, "--mend"]), 1)
        self.assertEqual(check.state(path)[0], "LONG")

    def test_nothing_found(self) -> None:
        self.assertEqual(check.main([os.path.join(self.dir.name, "nowhere")]), 2)

    def test_being_written_filters_candidates(self) -> None:
        data = bytes(range(128))
        cache(self.path("pipelines.whole.cache"), data)
        cache(self.path("pipelines.long.cache"), data, named=64)
        short = self.path("pipelines.short.cache")
        cache(short, data[:32], named=128)
        old = self.path("pipelines.old.cache")
        cache(old, data[:32], named=128)
        os.utime(old, (time.time() - 120, time.time() - 120))
        cache(self.path("other.cache"), data[:32], named=128)
        os.symlink(short, self.path("pipelines.link.cache"))
        empty = self.path("pipelines.empty.cache")
        open(empty, "wb").close()
        self.assertEqual(check.being_written(self.vulkan), [empty, short])
        self.assertEqual(check.being_written(os.path.join(self.dir.name, "nowhere")), [])

    def test_header_state_skips_body_hash(self) -> None:
        data = bytes(range(128))
        path = self.path("pipelines.badhash.cache")
        cache(path, data)
        with open(path, "r+b") as file:
            file.seek(check.HEADER)
            file.write(b"\xff")
        self.assertEqual(check.header_state(path), ("whole", check.HEADER + len(data), len(data)))

    def test_wait_returns_at_once_when_nothing_is_short_and_recent(self) -> None:
        data = bytes(range(128))
        cache(self.path("pipelines.whole.cache"), data)
        old = self.path("pipelines.old.cache")
        cache(old, data[:16], named=128)
        os.utime(old, (time.time() - 120, time.time() - 120))
        started = time.monotonic()
        self.assertEqual(check.main(["--wait", self.vulkan]), 0)
        self.assertEqual(check.main(["--wait", os.path.join(self.dir.name, "nowhere")]), 0)
        self.assertLess(time.monotonic() - started, 0.2)

    def test_wait_follows_growing_cache_until_whole(self) -> None:
        data = bytes(range(128))
        path = self.path("pipelines.growing.cache")
        cache(path, data[:16], named=len(data))

        def finish() -> None:
            for chunk in (data[16:64], data[64:]):
                time.sleep(0.08)
                with open(path, "ab") as file:
                    file.write(chunk)

        writer = threading.Thread(target=finish)
        writer.start()
        try:
            self.assertEqual(check.main(["--wait", self.vulkan]), 0)
        finally:
            writer.join()
        self.assertEqual(check.header_state(path), ("whole", check.HEADER + len(data), len(data)))

    def test_wait_follows_empty_file_until_whole(self) -> None:
        data = bytes(range(128))
        path = self.path("pipelines.empty.cache")
        open(path, "wb").close()
        header = struct.pack("<IIQ", check.MAGIC, len(data), check.murmur3(data)) + bytes(check.HEADER - 16)

        def finish() -> None:
            for chunk in (header, data):
                time.sleep(0.06)
                with open(path, "ab") as file:
                    file.write(chunk)

        writer = threading.Thread(target=finish)
        writer.start()
        try:
            self.assertEqual(check.wait_for_caches([path], most_ms=2000, still_ms=300, poll_s=0.01), [])
        finally:
            writer.join()
        self.assertEqual(check.state(path), ("whole", check.HEADER + len(data), len(data)))

    def test_wait_stops_when_stalled_or_past_cap(self) -> None:
        data = bytes(range(128))
        stalled = self.path("pipelines.stalled.cache")
        cache(stalled, data[:16], named=len(data))
        started = time.monotonic()
        self.assertEqual(check.main(["--wait", self.vulkan]), 1)
        elapsed = time.monotonic() - started
        self.assertGreaterEqual(elapsed, 0.45)
        self.assertLess(elapsed, 2.0)

        growing = self.path("pipelines.slow.cache")
        cache(growing, data[:16], named=1024)
        stop = threading.Event()

        def drip() -> None:
            while not stop.is_set():
                time.sleep(0.02)
                with open(growing, "ab") as file:
                    file.write(b"x")

        writer = threading.Thread(target=drip)
        writer.start()
        try:
            left = check.wait_for_caches([growing], most_ms=120, still_ms=1000, poll_s=0.01)
        finally:
            stop.set()
            writer.join()
        self.assertEqual(left, [growing])

    def test_waits_for_a_game_that_is_still_saving(self) -> None:
        with tempfile.TemporaryDirectory() as home:
            vulkan = os.path.join(home, "vulkan")
            marks = os.path.join(home, "still-saving")
            self.assertEqual(check.games_saving(vulkan), [])
            os.makedirs(marks)
            mark = os.path.join(marks, "1-2.json")

            def beat(at: float) -> None:
                with open(mark, "w") as file:
                    json.dump({"beat": at}, file)

            beat(time.time() - 60.0)
            self.assertEqual(check.games_saving(vulkan), [], "an old mark holds nobody up, its process alive or not")
            beat(time.time() + 3600.0)
            self.assertEqual(check.games_saving(vulkan), [], "nor does one from a clock set back")
            with open(mark, "w") as file:
                file.write("{")
            self.assertEqual(check.games_saving(vulkan), [])
            beat(time.time())
            self.assertEqual(check.games_saving(vulkan), [mark])
            self.assertFalse(check.wait_for_games(vulkan, most_s=0.05, poll_s=0.01))
            ending = threading.Timer(0.1, os.remove, [mark])
            ending.start()
            self.assertTrue(check.wait_for_games(vulkan, most_s=5.0, poll_s=0.01))
            ending.join()

    def test_run_sh_waits_only_on_game_starts(self) -> None:
        run_sh = os.path.join(os.path.dirname(__file__), "..", "run.sh")
        with open(run_sh) as file:
            text = file.read()
        self.assertRegex(text, r"(?m)--headless\|.*game=0")
        non_game = text.find("if (( ! game )); then")
        self.assertGreater(non_game, 0)
        game_body = text[text.find("\nfi\n", non_game):]
        launches = [m.start() for m in re.finditer(r'"\$engine" --path "\$PWD" "\$@"', game_body)]
        waits = [m.start() for m in re.finditer(r"(?m)^ +INDEMMA_SAVE_WAITED_S=\$waited wait_pipeline_cache$", game_body)]
        self.assertEqual(len(launches), 1)
        self.assertEqual(len(waits), 1)
        self.assertLess(game_body.index("while :; do"), waits[0])
        self.assertLess(waits[0], launches[0])

    def test_the_mark_is_the_games(self) -> None:
        source = os.path.join(os.path.dirname(__file__), "..", "src/runtime/core/saving_mark.gd")
        with open(source) as file:
            consts = dict(re.findall(r"(?m)^const (\w+): \w+ = (.+)$", file.read()))
        self.assertEqual(json.loads(consts["DIR"]), "user://" + check.SAVING_FOLDER)
        self.assertEqual(float(consts["FRESH_S"]), check.SAVING_FRESH_S)
        self.assertEqual(float(consts["WAIT_MOST_S"]), check.SAVING_WAIT_MOST_S)
        self.assertEqual(json.loads(consts["WORDS"]), check.SAVING_WORDS)
        self.assertEqual(json.loads(consts["WAITED_ENV"]), check.SAVING_WAITED_ENV)

    def test_waits_do_not_add_up(self) -> None:
        for waited, left in (("", 150.0), ("0", 150.0), ("100", 50.0), ("400", 0.0), ("-5", 150.0)):
            with unittest.mock.patch.dict(os.environ, {check.SAVING_WAITED_ENV: waited}):
                self.assertEqual(check.wait_left_s(), left, waited)


if __name__ == "__main__":
    unittest.main()
