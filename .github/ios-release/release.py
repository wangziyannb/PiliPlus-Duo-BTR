"""Plan and describe iOS releases from the integrated release branch."""
import argparse
from fnmatch import fnmatchcase
import os
import re
import subprocess

APP_PATHS = ["ios", "lib", "assets", "pubspec.yaml", "pubspec.lock"]
UPSTREAMS = {
    "duo": ("ShionjiArt/PiliPlus", "duo-*"),
    "btr": ("lemonteaau/PiliPlus", "v*-fork.*"),
}


def run(*args):
    return subprocess.check_output(args, text=True).strip()


def plan(sha, prev):
    version = re.search(r"^version:\s*([\d.]+)", run("git", "show", f"{sha}:pubspec.yaml"), re.M)[1]
    build = run("git", "rev-list", "--count", sha)
    changed = not prev
    if prev and subprocess.run(["git", "merge-base", "--is-ancestor", prev, sha]).returncode == 0:
        # Publish merged releases even when the upstream tag changes only metadata.
        merged = run("git", "rev-list", "--first-parent", "--merges", "--max-count=1", f"{prev}..{sha}")
        changed = bool(merged or run("git", "diff", "--name-only", prev, sha, "--", *APP_PATHS))
    values = dict(sha=sha, prev_tag=prev, tag=f"duo-btr-{version}-{build}",
                  title=f"PiliPlus Duo + BTR {version} ({build})", version=version,
                  release=str(changed).lower())
    output = "".join(f"{key}={value}\n" for key, value in values.items())
    if "GITHUB_OUTPUT" in os.environ:
        with open(os.environ["GITHUB_OUTPUT"], "a") as dest:
            dest.write(output)
    print(output, end="")


def notes(sha):
    print(f"iPhone Duo 折叠布局与 BTR 多线程点播。源码提交 `{sha}`。\n")
    for source, (repo, pattern) in UPSTREAMS.items():
        prefix = f"refs/pili-upstreams/{source}/"
        run("git", "fetch", "--quiet", "--no-tags", f"https://github.com/{repo}.git",
            f"refs/tags/*:{prefix}*")
        refs = run("git", "for-each-ref", "--merged", sha, "--sort=-creatordate",
                   "--format=%(refname)", prefix).splitlines()
        ref = next(ref for ref in refs if fnmatchcase(ref[len(prefix):], pattern))
        tag = ref[len(prefix):]
        commit = run("git", "rev-parse", ref + "^{commit}")
        print(f"- [{repo} {tag}](https://github.com/{repo}/releases/tag/{tag}) · `{commit}`")
    print("\nSideStore 可使用同一 Apple ID 覆盖安装。普通点播可在播放信息中查看 BTR Range 请求数。")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("command", choices=["notes", "plan"])
    parser.add_argument("sha")
    parser.add_argument("--prev", default="")
    args = parser.parse_args()
    if args.command == "plan":
        plan(args.sha, args.prev)
    else:
        notes(args.sha)
