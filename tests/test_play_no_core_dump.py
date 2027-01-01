"""FIX.826: the release's play.sh starts the game with core dumps off (a crash closes the window at once; the log keeps
Godot's backtrace), unless INDEMMA_CORE_DUMPS=1. Runs the play.sh that tools/release/build.sh writes, with a stand-in game
that reports its core limit."""
import os
import re
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def play_script():
    with open(os.path.join(ROOT, "tools", "release", "build.sh")) as handle:
        text = handle.read()
    found = re.search(r"cat > \"\$out/play.sh\" <<'PLAY'\n(.*?)\nPLAY\n", text, re.S)
    assert found, "build.sh writes no play.sh"
    return found.group(1) + "\n"


class PlayCoreDumps(unittest.TestCase):
    def run_play(self, env_extra):
        with tempfile.TemporaryDirectory() as folder:
            play = os.path.join(folder, "play.sh")
            with open(play, "w") as handle:
                handle.write(play_script())
            game = os.path.join(folder, "indemma.x86_64")
            with open(game, "w") as handle:
                handle.write("#!/bin/sh\necho \"core=$(ulimit -c)\"\n")
            os.chmod(play, 0o755)
            os.chmod(game, 0o755)
            env = {key: value for key, value in os.environ.items() if key != "INDEMMA_CORE_DUMPS"}
            env.update(env_extra)
            done = subprocess.run(["bash", "-c", "ulimit -c unlimited 2>/dev/null; exec \"$0\"", play],
                                  capture_output=True, text=True, env=env, timeout=30)
            return done.stdout.strip()

    def test_the_game_writes_no_core(self):
        self.assertEqual(self.run_play({}), "core=0")

    def test_a_developer_can_keep_them(self):
        self.assertNotEqual(self.run_play({"INDEMMA_CORE_DUMPS": "1"}), "core=0")


STAND_IN = """#!/bin/bash
echo "saves=$INDEMMA_AFTER_SAVES restarted=${INDEMMA_RESTARTED:-0} codes=$INDEMMA_RELAUNCH_CODE,$INDEMMA_AFTER_SAVE_CODE" >> starts
n=$(wc -l < starts)
codes=(CODES)
exit "${codes[n-1]:-${codes[-1]}}"
"""


class PlayStartsAgain(unittest.TestCase):
    def play(self, *codes):
        with tempfile.TemporaryDirectory() as folder:
            for name, text in (("play.sh", play_script()),
                               ("indemma.x86_64", STAND_IN.replace("CODES", " ".join(map(str, codes))))):
                path = os.path.join(folder, name)
                with open(path, "w") as handle:
                    handle.write(text)
                os.chmod(path, 0o755)
            env = {key: value for key, value in os.environ.items() if not key.startswith("INDEMMA_")}
            done = subprocess.run([os.path.join(folder, "play.sh")], capture_output=True, text=True, env=env, timeout=30)
            with open(os.path.join(folder, "starts")) as handle:
                starts = [line.rsplit(" ", 1)[0] for line in handle.read().splitlines()]
            return done.returncode, starts, done.stderr

    def test_a_start_after_the_save_is_no_renderer_switch(self):
        code, starts, said = self.play(76, 3)
        self.assertEqual((code, starts), (3, ["saves=0 restarted=0", "saves=1 restarted=0"]))
        self.assertIn("finished saving", said)
        self.assertNotIn("renderer", said)

    def test_a_renderer_switch_still_due_is_made(self):
        self.assertEqual(self.play(76, 75, 0)[:2],
                         (0, ["saves=0 restarted=0", "saves=1 restarted=0", "saves=1 restarted=1"]))
        self.assertEqual(self.play(75, 76, 0)[:2],
                         (0, ["saves=0 restarted=0", "saves=0 restarted=1", "saves=1 restarted=1"]))

    def test_the_starts_have_an_end(self):
        self.assertEqual(len(self.play(76)[1]), 3)
        self.assertEqual(len(self.play(75)[1]), 2)


if __name__ == "__main__":
    unittest.main()
