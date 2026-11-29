import importlib.util
from pathlib import Path
import unittest
from unittest.mock import patch

FILE = Path(__file__).resolve().parents[1] / "ci_test_scope.py"
spec = importlib.util.spec_from_file_location("ci_test_scope", FILE)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

class SelectionTests(unittest.TestCase):
    def test_startup_maps_to_readiness_playback_theme_and_session_tests(self):
        result = module.select_scope(["lib/core/widgets/startup_cover.dart", "assets/svg/logo.svg"])
        self.assertEqual(result["mode"], "startup")
        self.assertEqual(len(result["tests"]), 4)
        self.assertIn("test/features/ui_review/startup_session_test.dart", result["tests"])
    def test_any_unmapped_file_prevents_narrowing(self):
        for path in ["docs/example.sh", "assets/legal/terms.md", "pubspec.lock", "pubspec.yaml", "lib/features/settings/data/native_billing_service.dart", "lib/core/theme/app_theme.dart", ".github/workflows/build-android.yml", "tool/ci_test_scope.py", "test/unknown_test.dart", "android/app/build.gradle"]:
            self.assertEqual(module.select_scope(["lib/core/widgets/startup_cover.dart", path])["mode"], "full", path)
    def test_docs_only_needs_no_application_suite(self):
        self.assertEqual(module.select_scope(["README.md", "docs/review.png"])["mode"], "docs")
    def test_executable_file_under_docs_is_not_treated_as_documentation(self):
        self.assertEqual(module.select_scope(["docs/example.dart"])["mode"], "full")
    def test_missing_or_empty_range_is_full(self):
        for paths in [None, []]:
            self.assertEqual(module.select_scope(paths)["mode"], "full")
    def test_manual_runs_are_full(self):
        self.assertIsNone(module.changed_files({}, "workflow_dispatch"))
    def test_new_branch_or_missing_event_fails_closed(self):
        self.assertIsNone(module.changed_files({"before":"0"*40,"after":"a"*40}, "push"))
        self.assertIsNone(module.changed_files({}, "pull_request"))
    def test_paths_with_spaces_and_deleted_files_are_retained(self):
        with patch.object(module.subprocess, "check_output", return_value=b"lib/a b.dart\0test/deleted.dart\0"):
            paths = module.changed_files({"before":"a"*40,"after":"b"*40}, "push")
        self.assertEqual(paths, ["lib/a b.dart", "test/deleted.dart"])
    def test_pull_request_uses_merge_base_not_merge_commit_parent(self):
        with patch.object(module.subprocess, "check_output", return_value=b"assets/svg/logo.svg\0") as read:
            module.changed_files({"pull_request":{"base":{"sha":"a"*40},"head":{"sha":"b"*40}}}, "pull_request")
        self.assertIn("a"*40+"..."+"b"*40, read.call_args.args[0])

if __name__ == "__main__":
    unittest.main()
