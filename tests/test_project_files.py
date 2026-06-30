from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]


class ProjectFileTests(unittest.TestCase):
    def read(self, relative_path: str) -> str:
        return (ROOT / relative_path).read_text(encoding="utf-8")

    def test_watchdog_distribution_files_exist(self):
        expected_files = [
            "scripts/codex-proxy-watchdog.ps1",
            "scripts/codex-proxy-watchdog-launcher.vbs",
            "scripts/install-codex-watchdog.ps1",
            "CHANGELOG.md",
            "VERSION",
        ]

        for relative_path in expected_files:
            with self.subTest(relative_path=relative_path):
                self.assertTrue((ROOT / relative_path).is_file())

    def test_watchdog_script_follows_codex_lifecycle(self):
        content = self.read("scripts/codex-proxy-watchdog.ps1")

        self.assertIn("$env:USERPROFILE", content)
        self.assertIn("Get-NetTCPConnection", content)
        self.assertIn("Start-Process", content)
        self.assertIn("Stop-Process", content)
        self.assertIn("pythonw.exe", content)
        self.assertIn("Codex", content)

    def test_watchdog_installer_uses_limited_task_principal(self):
        content = self.read("scripts/install-codex-watchdog.ps1")

        self.assertIn("YYAPI Codex Proxy Watchdog", content)
        self.assertIn("New-ScheduledTaskPrincipal", content)
        self.assertIn("-RunLevel Limited", content)
        self.assertIn("Disable-ScheduledTask", content)
        self.assertIn("Stop-ExistingProxyProcesses", content)
        self.assertIn("codex-proxy-watchdog.ps1", content)
        self.assertIn("codex-proxy-watchdog-launcher.vbs", content)
        self.assertIn("wscript.exe", content)

    def test_watchdog_launcher_starts_powershell_hidden(self):
        content = self.read("scripts/codex-proxy-watchdog-launcher.vbs")

        self.assertIn("WScript.Shell", content)
        self.assertIn("powershell.exe", content)
        self.assertIn("-WindowStyle Hidden", content)
        self.assertIn(", 0, True", content)
        self.assertIn("codex-proxy-watchdog.ps1", content)

    def test_docs_describe_lifecycle_mode_and_current_user_paths(self):
        combined = "\n".join(
            [
                self.read("README.md"),
                self.read("docs/codex-deploy-prompt.md"),
                self.read("CHANGELOG.md"),
            ]
        )

        self.assertIn("lifecycle", combined.lower())
        self.assertIn("$env:USERPROFILE", combined)
        fixed_user_path = "C:" + "\\Users" + "\\M" + "LTZ"
        self.assertNotIn(fixed_user_path, combined)

    def test_version_is_021(self):
        self.assertEqual(self.read("VERSION").strip(), "0.2.1")


if __name__ == "__main__":
    unittest.main()
