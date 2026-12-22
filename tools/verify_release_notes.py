#!/usr/bin/env python3
"""Verify the actual GitHub release body and draft state before a release write."""
import argparse
import json
from pathlib import Path
import subprocess

from check_notes_ar import check


def verify(repo: str, tag: str, expected: str, draft: bool) -> int:
    try:
        result = subprocess.run(
            ["gh", "release", "view", tag, "--repo", repo, "--json", "body,isDraft"],
            check=True, capture_output=True, text=True, timeout=30,
        )
        release = json.loads(result.stdout)
    except (OSError, ValueError, subprocess.SubprocessError):
        print("NOTES_FAIL: مش قادر أتحقق من وصف الإصدار على GitHub")
        return 1
    if not isinstance(release, dict) or release.get("isDraft") is not draft:
        print("NOTES_FAIL: حالة الإصدار على GitHub مش مطابقة")
        return 1
    body = release.get("body")
    if not isinstance(body, str) or check(body, "وصف GitHub", tag):
        return 1
    if body.strip().replace("\r\n", "\n") != expected:
        print("NOTES_FAIL: وصف GitHub مش نفس وصف الفيد")
        return 1
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--repo", required=True)
    parser.add_argument("--tag", required=True)
    parser.add_argument("--file", required=True, type=Path)
    state = parser.add_mutually_exclusive_group(required=True)
    state.add_argument("--draft", dest="draft", action="store_true")
    state.add_argument("--published", dest="draft", action="store_false")
    args = parser.parse_args()
    try:
        expected = args.file.read_text(encoding="utf-8").strip()
    except (OSError, UnicodeError):
        print("NOTES_FAIL: ملف وصف الإصدار مش مقروء")
        return 1
    return verify(args.repo, args.tag, expected, args.draft)


if __name__ == "__main__":
    raise SystemExit(main())
