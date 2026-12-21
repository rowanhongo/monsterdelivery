"""Apply exact (old -> new) replacements to src/ files, format with stylua, write in place.

Usage: python patch.py edits.py
edits.py defines EDITS = [(relpath, old, new), ...] and optionally NEW = {relpath: content}.
Each `old` must occur exactly once. Files are written directly (no temp file + rename: Rojo 7.7).
"""
import subprocess, sys, runpy, os

REPO = r"C:\Users\rowan\Desktop\Github\monster-delivery"
CONFIG = os.path.join(REPO, "stylua.toml")


def fmt(text, path):
    r = subprocess.run(
        ["stylua", "--config-path", CONFIG, "-"],
        input=text.encode("utf-8"), capture_output=True, cwd=REPO,
    )
    if r.returncode != 0:
        sys.exit(f"stylua failed on {path}:\n{r.stderr.decode()}")
    return r.stdout.decode("utf-8")


def main():
    spec = runpy.run_path(sys.argv[1])
    edits = spec.get("EDITS", [])
    new = spec.get("NEW", {})
    files = {}
    for rel, old, rep in edits:
        if rel not in files:
            with open(os.path.join(REPO, rel), encoding="utf-8", newline="") as f:
                files[rel] = f.read().replace("\r\n", "\n")
        text = files[rel]
        n = text.count(old)
        if n != 1:
            sys.exit(f"{rel}: expected 1 match, found {n} for:\n{old[:200]}")
        files[rel] = text.replace(old, rep)
    for rel, content in new.items():
        files[rel] = content.replace("\r\n", "\n")
    out = {rel: fmt(text, rel) for rel, text in files.items()}
    for rel, text in out.items():
        path = os.path.join(REPO, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        print("patched", rel)


main()
