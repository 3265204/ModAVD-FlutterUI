"""Share the PR diff between CI and the Manager component preview."""
import json
import os
from pathlib import Path
import subprocess


def classify(paths):
    # Keep ci.yml's documentation exclusions and release.yml's former paths
    # independent. Embedded Markdown is part of the binary, not just docs.
    docs = bool(paths) and all(
        not p.startswith(("internal/ui/web/", "internal/guest/proxyd/"))
        and (p.endswith(".md") or p.startswith("changelog.d/"))
        for p in paths
    )
    preview = not paths or any(
        p == ".github/workflows/release.yml" or p.startswith(("scripts/", "cmd/", "internal/"))
        or p.endswith(".go") or ("/" not in p and p.startswith(("build.", "go.")))
        for p in paths
    )
    return {"docs_only": docs, "skip_preview": not preview}


def changed_paths(pr):
    # checkout with fetch-depth: 2 obtains both parents. Verify them before
    # relying on HEAD^1; count both paths of a rename, including a deleted Go file.
    parents = subprocess.check_output(["git", "rev-list", "--parents", "-n", "1", "HEAD"])
    if parents.decode("ascii").split()[1:] != [pr["base"]["sha"], pr["head"]["sha"]]:
        return []
    raw = subprocess.check_output(["git", "diff", "--name-only", "--no-renames", "-z", "HEAD^1", "HEAD"])
    return [p.decode("utf-8") for p in raw.split(b"\0") if p]


def flags():
    if os.environ.get("GITHUB_EVENT_NAME") == "pull_request":
        try:
            event = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text(encoding="utf-8"))
            return classify(changed_paths(event["pull_request"]))
        except (KeyError, TypeError, OSError, ValueError, subprocess.CalledProcessError):
            print("Could not verify the PR diff. Running all checks.")
    return classify([])


if __name__ == "__main__":
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as output:
        for key, value in flags().items():
            line = f"{key}={str(value).lower()}"
            print(line)
            print(line, file=output)
