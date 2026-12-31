import os, subprocess, sys, tempfile, unittest
from pathlib import Path


class Probe(unittest.TestCase):
    def test_count(self):
        root = Path(__file__).resolve().parent.parent
        out = tempfile.mkdtemp()
        done = subprocess.run([sys.executable, str(root / "probe_count/count.py"), out], capture_output=True, text=True)
        got = (Path(out) / "count.json").read_text()
        sys.stderr.write(done.stdout[-600:] + done.stderr[-600:] + "\nCOUNT_BEGIN\n" + got[:4000] + "\nCOUNT_END\n")
