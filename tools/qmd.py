#!/usr/bin/env python3
"""Turn a readable .qmd into the hashed form qt-resource-rebuilder loads.

Each name inside [[...]] (split on dots) is replaced by its hash. The name
must exist in the device's hash table, so a typo or a name that a new
reMarkable version dropped fails here instead of on the tablet.

    qmd.py HASHTAB SOURCE.qmd > OUT.qmd
    qmd.py --decode HASHTAB FILE.qmd     (the reverse, for reading other mods)
"""
import re
import struct
import sys

MASK = 0xFFFFFFFFFFFFFFFF


def name_hash(text: str) -> int:
    """djb2 with qt-resource-rebuilder's seed (5381 + 100)."""
    h = 5481
    for byte in text.encode():
        h = (h * 33 + byte) & MASK
    return h


def load_table(path: str) -> dict[int, str]:
    data = open(path, "rb").read()
    table, i = {}, 0
    while i + 12 <= len(data):
        h, n = struct.unpack(">QI", data[i:i + 12])
        i += 12
        table[h] = data[i:i + n].decode("utf-8", "replace")
        i += n
    return table


def encode(text: str, table: dict[int, str]) -> str:
    known = set(table.values())
    missing = []

    def hashed(part: str) -> str:
        if part.isdigit() and len(part) > 6 and part not in known:
            return part  # already a hash (an unresolved name from another mod)
        if part not in known:
            missing.append(part)
        return str(name_hash(part))

    def one(match, whole: bool):
        name = match.group(1)
        parts = [name] if whole else name.split(".")
        return "[[" + ".".join(hashed(p) for p in parts) + "]]"

    lines = []
    for line in text.split("\n"):
        # A file path after AFFECT is one name; elsewhere dots separate names.
        whole = line.lstrip().startswith("AFFECT")
        lines.append(re.sub(r"\[\[([^\[\]]+)\]\]", lambda m: one(m, whole), line))
    out = "\n".join(lines)
    if missing:
        raise SystemExit("not in this reMarkable version's names: " + ", ".join(sorted(set(missing))))
    return out


def decode(text: str, table: dict[int, str]) -> str:
    text = re.sub(r'~&"(\d+)&~', lambda m: '"' + table.get(int(m.group(1)), m.group(1)) + '"', text)
    text = re.sub(r"~&(\d+)&~", lambda m: table.get(int(m.group(1)), m.group(0)), text)
    return re.sub(r"\[\[([\d.]+)\]\]",
                  lambda m: "[[" + ".".join(table.get(int(x), x) for x in m.group(1).split(".")) + "]]", text)


def main(argv):
    if argv[:1] == ["--decode"]:
        print(decode(open(argv[2]).read(), load_table(argv[1])), end="")
    elif len(argv) == 2:
        print(encode(open(argv[1]).read(), load_table(argv[0])), end="")
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
