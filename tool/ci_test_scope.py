"""Conservative change-based Flutter test selection. Unknown scope always runs all tests."""
import argparse
import json
import os
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
STARTUP = {
    "lib/core/widgets/startup_cover.dart", "lib/core/widgets/startup_motion.dart",
    "test/core/widgets/startup_cover_test.dart", "test/core/widgets/startup_motion_test.dart",
    "test/core/widgets/startup_logo_theme_test.dart", "assets/svg/logo.svg",
}
FOCUSED_TESTS = [
    "test/core/widgets/startup_cover_test.dart", "test/core/widgets/startup_motion_test.dart",
    "test/core/widgets/startup_logo_theme_test.dart", "test/features/ui_review/startup_session_test.dart",
]

def documentation(path):
    return ("/" not in path and path.endswith(".md")) or path.startswith("docs/") and path.endswith((".md", ".txt", ".png", ".jpg", ".jpeg", ".webp", ".gif", ".pdf"))

def select_scope(paths):
    if paths is None or not paths:
        return {"mode": "full", "tests": [], "reason": "No trustworthy changed-file range; use full coverage."}
    code = [p for p in paths if not documentation(p)]
    if not code:
        return {"mode": "docs", "tests": [], "reason": "Documentation-only change."}
    if all(p in STARTUP for p in code):
        return {"mode": "startup", "tests": FOCUSED_TESTS, "reason": "Only the mapped startup/transparent-logo boundary changed."}
    return {"mode": "full", "tests": [], "reason": "Dependencies, shared/financial behavior, infrastructure or unmapped files require full coverage."}

def changed_files(event=None, event_name=None):
    try:
        event = event if event is not None else json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text())
        name = event_name or os.environ.get("GITHUB_EVENT_NAME")
        if name == "pull_request":
            base, head = event["pull_request"]["base"]["sha"], event["pull_request"]["head"]["sha"]
            args = ["git", "diff", "--name-only", "-z", "--no-renames", base + "..." + head]
        elif name == "push":
            base, head = event["before"], event["after"]
            if not base.strip("0"):
                return None
            args = ["git", "diff", "--name-only", "-z", "--no-renames", base, head]
        else:
            return None
        if not all(len(x) == 40 and all(c in "0123456789abcdef" for c in x) for x in (base, head)):
            return None
        return subprocess.check_output(args, cwd=ROOT).decode().rstrip("\0").split("\0")
    except (KeyError, ValueError, OSError, subprocess.CalledProcessError):
        return None

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--run", action="store_true")
    parser.add_argument("--analyze", action="store_true")
    args = parser.parse_args()
    scope = select_scope(changed_files())
    if any(not (ROOT / p).is_file() for p in scope["tests"]):
        scope = select_scope(None)
    print(json.dumps(scope), flush=True)
    if args.run and scope["mode"] != "docs":
        flutter = "flutter.bat" if os.name == "nt" else "flutter"
        if args.analyze:
            subprocess.run([flutter, "analyze", "--no-fatal-infos", "--no-fatal-warnings"], cwd=ROOT, check=True)
        subprocess.run([flutter, "test", *scope["tests"], "--dart-define=COZY_ENVIRONMENT=development", "--dart-define=INTERNAL_TEST_BUILD=true"], cwd=ROOT, check=True)

if __name__ == "__main__":
    main()
