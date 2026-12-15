"""Fills the character counts of the store kit markdown files and fails loudly when a limit is exceeded.

Markers:  `[#/30]` (or an already filled `[12/30]`) after a bold label on a one-line field `**Title** [#/30]: text`,
or at the end of a `### Heading [#/4000]` line (then the block up to the next `###`, `##` or `---` is counted).
Run: python tools/store_counts.py docs/store/listing_en.md docs/store/ads_creatives.md
"""
import re
import sys

MARK = re.compile(r"\[(?:#|\d+)/(\d+)\]")


def process(path: str) -> int:
    lines = open(path, encoding="utf-8").read().split("\n")
    bad = 0
    for i, ln in enumerate(lines):
        m = MARK.search(ln)
        if not m:
            continue
        limit = int(m.group(1))
        if ln.startswith("#"):
            block = []
            for nxt in lines[i + 1 :]:
                if nxt.startswith("#") or nxt.strip() == "---":
                    break
                block.append(nxt)
            text = "\n".join(block).strip("\n")
            n = len(text)
        else:
            tail = ln[m.end() :]
            assert tail.startswith(":"), f"{path}:{i + 1}: marker must be followed by ':'"
            n = len(tail[1:].strip())
        flag = "" if n <= limit else "  <<< OVER LIMIT"
        if n > limit:
            bad += 1
        lines[i] = ln[: m.start()] + f"[{n}/{limit}]" + ln[m.end() :]
        print(f"{path}:{i + 1}: {n}/{limit}{flag}")
    open(path, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
    return bad


if __name__ == "__main__":
    total = sum(process(p) for p in sys.argv[1:])
    sys.exit(1 if total else 0)
