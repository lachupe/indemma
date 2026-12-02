"""data/services.json is the one place the project's web addresses are written (facts row service.addresses)."""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import service_addresses  # noqa: E402


class ServiceAddresses(unittest.TestCase):
    def test_every_service_is_https_and_read_back(self):
        with open(os.path.join(ROOT, "data", "services.json")) as handle:
            data = json.load(handle)
        for name, value in data.items():
            if name.startswith("_") or name == "releases_repository":
                continue
            self.assertTrue(value.startswith("https://"), name)
            self.assertEqual(service_addresses.address(name), value)

    def test_a_missing_name_is_an_error(self):
        with self.assertRaises(KeyError):
            service_addresses.address("no-such-service")


if __name__ == "__main__":
    unittest.main()
