import json
import os
import shlex
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import status_service


class Service(unittest.TestCase):
    def test_dead_reused_or_malformed_process_cannot_report_healthy(self):
        with tempfile.TemporaryDirectory() as home, mock.patch.object(status_service, "health_path", return_value=Path(home) / "health"):
            self.assertEqual(status_service.health()["state"], "unmanaged")
            for pid, start in ((os.getpid(), "old"), ("broken", "1"), (-1, "1")):
                status_service.publish({"pid": pid, "start": start, "state": "online"})
                self.assertEqual(status_service.health()["state"], "offline")
            status_service.publish({"pid": os.getpid(), "start": status_service.started(os.getpid()), "state": "online"})
            self.assertEqual(status_service.health()["state"], "online")

    def test_unit_executes_the_same_landed_tool_with_no_inherited_agent_identity(self):
        root, store = Path("/workspace/with space"), Path("/state/with space")
        fields = dict(line.split("=", 1) for line in status_service.unit(root, store, "/python").splitlines() if "=" in line)
        self.assertEqual(shlex.split(fields["ExecStart"]), ["/python", str(root / "tools/status.py"), "serve", "--port=8583"])
        self.assertEqual(fields["Restart"], "always")
        self.assertIn("INDEMMA_SESSION_ID", fields["UnsetEnvironment"].split())
        self.assertEqual(fields["WantedBy"], "default.target")

    @unittest.skipUnless(shutil.which("systemd-analyze"), "systemd parser is unavailable")
    def test_generated_unit_is_accepted_by_the_service_manager_parser(self):
        with tempfile.TemporaryDirectory() as home:
            root = Path(home) / "checkout with spaces"
            root.mkdir()
            unit = Path(home) / status_service.UNIT
            unit.write_text(status_service.unit(root, Path(home) / "state", sys.executable))
            checked = subprocess.run(["systemd-analyze", "--user", "verify", str(unit)], capture_output=True, text=True)
            self.assertEqual(checked.returncode, 0, checked.stderr)

    def test_refresh_settles_the_store_before_writing_the_snapshot(self):
        order = []
        with mock.patch.object(status_service.status_store, "sync", side_effect=lambda: order.append("sync") or (True, "")), \
                mock.patch.object(status_service.status_store, "put_machine", side_effect=lambda *a, **k: order.append("put")), \
                mock.patch.object(status_service.status_store, "git", return_value=mock.Mock(returncode=1)), \
                mock.patch.object(status_service, "publish"):
            status_service.refresh({}, lambda: {"machine": "test"})
        self.assertEqual(order, ["sync", "put"])

    def test_sync_failure_preserves_a_readable_snapshot_and_reports_degraded(self):
        with mock.patch.object(status_service.status_store, "put_machine") as put, \
                mock.patch.object(status_service.status_store, "sync", return_value=(False, "offline")), \
                mock.patch.object(status_service.status_store, "git", return_value=mock.Mock(returncode=1)), \
                mock.patch.object(status_service, "publish") as publish:
            result = status_service.refresh({}, lambda: {"machine": "test"})
            self.assertEqual(result["state"], "degraded")
            self.assertEqual(put.call_args.args[0]["machine"], "test")
            publish.assert_called_once()
