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


if __name__ == "__main__":
    unittest.main()
