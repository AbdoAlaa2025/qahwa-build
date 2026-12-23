import contextlib
import io
import json
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))

from check_notes_ar import check
from verify_release_notes import verify

TAG = "v0.10.2-vc62"
NOTES = "٠.١٠.٢\nالسوق بقى فيه بحث بالاسم وفلاتر للسعر والمستوى."


class ChangelogGateTest(unittest.TestCase):
    def setUp(self):
        capture = contextlib.redirect_stdout(io.StringIO())
        capture.__enter__()
        self.addCleanup(capture.__exit__, None, None, None)

    def test_empty_and_placeholders_fail(self):
        for body in ("", "  \n", f"release {TAG}", "٠.١٠.٢", "نسخة جديدة", "إصدار ٠.١٠.٢", "بناء للتصوير", '{"notes_ar":"تحديث"}'):
            with self.subTest(body=body):
                self.assertEqual(check(body, tag=TAG), 1)

    def test_real_arabic_description_passes(self):
        self.assertEqual(check(NOTES, tag=TAG), 0)

    def test_checks_actual_body_not_json_envelope(self):
        for body in (None, "", f"release {TAG}", "اتصلّح حفظ الطلبات.", NOTES):
            with self.subTest(body=body), patch("verify_release_notes.subprocess.run") as run:
                run.return_value.stdout = json.dumps({"body": body, "isDraft": True})
                self.assertEqual(verify("test/repo", TAG, NOTES, draft=True), 0 if body == NOTES else 1)

    def test_checks_draft_state(self):
        with patch("verify_release_notes.subprocess.run") as run:
            run.return_value.stdout = json.dumps({"body": NOTES, "isDraft": True})
            self.assertEqual(verify("test/repo", TAG, NOTES, draft=False), 1)

    def test_gh_error_fails_closed(self):
        with patch("verify_release_notes.subprocess.run", side_effect=subprocess.CalledProcessError(1, "gh")):
            self.assertEqual(verify("test/repo", TAG, NOTES, draft=True), 1)

    def test_publish_path_runs_the_shared_guard_before_any_release_write(self):
        script = (TOOLS / "publish_apk.sh").read_text()
        self.assertIn("changelog_guard.py", script)
        self.assertIn("changelog_required", script)
        self.assertLess(script.index("changelog_guard.py"), script.index("gh release create"))

    def test_publish_path_checks_notes_before_upload(self):
        script = (TOOLS / "publish_apk.sh").read_text()
        self.assertLess(script.index("check_notes_ar.py"), script.index("gh release create"))


if __name__ == "__main__":
    unittest.main()
