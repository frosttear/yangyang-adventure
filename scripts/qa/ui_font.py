"""Check UI font coverage, or add missing glyphs with --update (requires fonttools)."""
import argparse
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

root = Path(__file__).resolve().parents[2]
target = root / "assets/ui/town-ui.otf"
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--update", action="store_true")
parser.add_argument("--source", default="/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc")
args = parser.parse_args()

required = set()
for path in (root / "game").rglob("*"):
    if path.suffix in {".gd", ".tscn", ".tres", ".json", ".csv"}:
        required.update(ord(c) for c in path.read_text(encoding="utf-8") if c.isprintable())

with TTFont(target) as current:
    existing = set(current.getBestCmap())
missing = required - existing
if missing:
    print("缺少字形", "".join(map(chr, sorted(missing))))
    if not args.update:
        raise SystemExit(1)
    with TTFont(args.source, fontNumber=2) as font:
        if font["name"].getDebugName(1) != "Noto Sans CJK SC":
            raise SystemExit("需要 Noto Sans CJK SC 常规字重")
        wanted = existing | required
        builder = subset.Subsetter()
        builder.populate(unicodes=wanted)
        builder.subset(font)
        if not wanted.issubset(font.getBestCmap()):
            raise SystemExit("源字体未覆盖全部字符，保留原字体")
        font.save(target)
print(f"UI font PASS ({len(required)} characters)")
