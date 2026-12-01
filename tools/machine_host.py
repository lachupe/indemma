"""The test machine's ssh name for Python tools that reach it from another machine (verify_tickets.py,
mapedit_batch.py): `test_host` in tools/lib/machine.sh, through `tools/machine.sh --test-host` (TEST_HOST, else its one
fallback; orga review 9, 2026-12-01). Never a host written into a tool. Kept out of bake/ so that it is no bake input."""
import os
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))


def test_host():
    try:
        return subprocess.run(["bash", os.path.join(HERE, "machine.sh"), "--test-host"], capture_output=True, text=True,
                              check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError) as error:
        raise SystemExit("tools/machine.sh --test-host failed: %s" % error)
