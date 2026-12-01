"""FEAT.424 slice 3: the release manifest is signed (tools/release/sign.py). A signature made with a key verifies with
its public half and not after the manifest changed; a key that is not the one compiled into the launcher is refused;
a key path inside a repository is refused, and tools/release/build.sh stops on it before it exports anything.

    python3 -m unittest tests.test_release_sign        (or tests/run_all.sh python_unittests)
"""
# guards: tools/release/sign.py, tools/release/build.sh
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools/release"))

import sign  # noqa: E402


@unittest.skipUnless(shutil.which("openssl"), "no openssl")
class SignTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="release-sign-")
        self.addCleanup(shutil.rmtree, self.tmp)
        self.key = os.path.join(self.tmp, "key.pem")
        subprocess.run(["openssl", "genpkey", "-algorithm", "RSA", "-pkeyopt", "rsa_keygen_bits:2048", "-out", self.key],
                       check=True, capture_output=True)
        self.pem = subprocess.run(["openssl", "pkey", "-in", self.key, "-pubout"], check=True, capture_output=True,
                                  text=True).stdout
        self.manifest = os.path.join(self.tmp, "manifest.json")
        with open(self.manifest, "w") as handle:
            handle.write('{"schema": 1, "release": "r1", "packs": []}\n')

    def test_a_signature_verifies_until_the_manifest_changes(self):
        sign.sign(self.manifest, self.key, self.pem)
        self.assertTrue(os.path.getsize(self.manifest + sign.SUFFIX) > 0)
        self.assertTrue(sign.verify(self.manifest, self.pem))
        with open(self.manifest, "a") as handle:
            handle.write(" ")
        self.assertFalse(sign.verify(self.manifest, self.pem))

    def test_a_key_that_is_not_the_launchers_is_refused(self):
        with self.assertRaises(SystemExit):
            sign.sign(self.manifest, self.key)  # checked against the public half compiled into the launcher
        self.assertFalse(os.path.exists(self.manifest + sign.SUFFIX))

    def test_a_key_inside_a_repository_is_refused(self):
        inside = os.path.join(ROOT, "storage-not-here", "key.pem")
        self.assertIn("inside the repository", sign.key_problem(inside, must_exist=False))
        with self.assertRaises(SystemExit):
            sign.keygen(inside)
        self.assertFalse(os.path.exists(inside))
        self.assertEqual(sign.key_problem(self.key), "")

    def test_the_build_refuses_a_key_inside_the_repository_before_it_exports(self):
        out = os.path.join(self.tmp, "build")
        env = dict(os.environ, RELEASE_SIGNING_KEY=os.path.join(ROOT, "tools", "release", "key.pem"))
        result = subprocess.run(["bash", os.path.join(ROOT, "tools/release/build.sh"), out], env=env,
                                capture_output=True, text=True, timeout=60)
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertIn("inside the repository", result.stderr)
        self.assertFalse(os.path.exists(out))

    def test_the_launcher_trusts_two_keys(self):
        self.assertEqual(len(sign.public_pems()), 2)  # the signing key and the spare


if __name__ == "__main__":
    unittest.main()
