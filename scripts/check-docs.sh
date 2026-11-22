#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
python3 - <<'PY'
from collections import Counter
from functools import lru_cache
from pathlib import Path
import re
from urllib.parse import unquote, urlsplit

inline_link = re.compile(
    r"(?<!\\)\]\(\s*(?:<([^>]+)>|((?:\\.|[^\s()\\]|\([^()]*\))+))"
    r"(?:\s+[\"'][^\"']*[\"'])?\s*\)"
)
reference = re.compile(r"^ {0,3}\[[^\]]+\]:\s*(?:<([^>]+)>|(\S+))")
fence_start = re.compile(r"^ {0,3}(\x60{3,}|~{3,})([^\n]*)$")
atx_heading = re.compile(r"^ {0,3}#{1,6}\s+(.*?)\s*#*\s*$")


@lru_cache(maxsize=None)
def read_doc(path):
    lines = path.read_text(encoding="utf-8").splitlines()
    content = []
    fence = None
    for number, line in enumerate(lines, start=1):
        marker = fence_start.match(line)
        if marker:
            run, info = marker.groups()
            if fence is None:
                fence = run
            elif run[0] == fence[0] and len(run) >= len(fence) and not info.strip():
                fence = None
        elif fence is None:
            content.append((number, line))
    return len(lines), content


@lru_cache(maxsize=None)
def anchors(path):
    counts = Counter()
    found = set()
    previous = ""
    for _, line in read_doc(path)[1]:
        heading = atx_heading.match(line)
        if heading:
            title = heading.group(1)
        elif previous.strip() and re.fullmatch(r" {0,3}(=+|-+)\s*", line):
            title = previous.strip()
        else:
            previous = line
            continue
        previous = ""
        title = re.sub(r"\[([^\]]+)\]\([^)]+\)|<[^>]+>", r"\1", title)
        slug = re.sub(r"[^\w -]", "", title.lower()).replace(" ", "-")
        candidate = slug
        while candidate in found:
            counts[slug] += 1
            candidate = f"{slug}-{counts[slug]}"
        found.add(candidate)
    return found


def link_targets(line):
    line = re.sub(r"(\x60+)[^\n]*?\1", "", line)
    for link in inline_link.finditer(line):
        yield next(value for value in link.groups() if value is not None)
    label = reference.match(line)
    if label:
        yield next(value for value in label.groups() if value is not None)


def link_problem(doc, target):
    try:
        href = urlsplit(re.sub(r"\\([()])", r"\1", target))
    except ValueError:
        return "target is malformed"
    if href.scheme or href.netloc or href.path.startswith("/"):
        return None
    destination = (doc.parent / unquote(href.path)).resolve() if href.path else doc
    if not destination.is_relative_to(Path.cwd()):
        return "target is outside the workspace"
    if not destination.exists():
        return "target does not exist"
    fragment = unquote(href.fragment)
    if (fragment and destination.is_file() and destination.suffix == ".md"
            and not re.fullmatch(r"L\d+(?:-L\d+)?", fragment)
            and fragment not in anchors(destination)):
        return "heading anchor does not exist"
    return None


status = 0
documents = sorted(path.resolve() for path in Path("docs").rglob("*.md"))
for doc in documents:
    display = doc.relative_to(Path.cwd())
    line_count, content = read_doc(doc)
    if line_count > 800:
        print(f"{display}: {line_count} lines exceeds the 800-line limit")
        status = 1
    for number, line in content:
        for target in link_targets(line):
            problem = link_problem(doc, target)
            if problem:
                print(f"{display}:{number}: relative link {problem}")
                status = 1
raise SystemExit(status)
PY
