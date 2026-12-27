import os
import subprocess
import sys
import unittest

sys.path.insert(0, os.getcwd())
from tests import test_side_kits as t

real = t.laid


def shown(*a, **k):
    made, result = real(*a, **k)
    ps = result["pieces"].get("h:north|n:south", [])
    print("CASE")
    for p in ps:
        if p.role == "kit_wall":
            print(" u %.2f v %.2f yaw %.2f z %.2f %.2f wr %.2f" % (p.u, p.v, p.yaw, p.z, p.z + p.h, p.wr))
    return made, result


t.laid = shown
for name in ("test_beside_a_higher_room_with_no_wall_of_its_own_it_stands_on_both_floors", "test_under_a_higher_house_the_street_wall_is_whole_from_the_street_floor"):
    unittest.TextTestRunner(failfast=True).run(t.LoneWallBesideHigherLand(name))
sys.stdout.flush()
subprocess.run([sys.executable, "-m", "unittest", "tests.test_side_kits", "tests.test_side_frames", "tests.test_side_pieces", "tests.test_side_compose", "tests.test_file_sizes", "tests.test_tools_conventions"])
