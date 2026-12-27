#!/usr/bin/env python3
"""Check Barii's static product page and canonical color pairings."""
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlsplit
import re

DOCS = Path(__file__).resolve().parents[1]
ASSETS = DOCS / "assets"

class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids = set()
        self.refs = []
        self.videos = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if "id" in attrs:
            assert attrs["id"] not in self.ids, f"duplicate id: {attrs['id']}"
            self.ids.add(attrs["id"])
        self.refs.extend(attrs[k] for k in ("src", "href", "poster") if k in attrs)
        if tag == "video":
            self.videos.append(attrs)

page = Page()
page.feed((DOCS / "index.html").read_text())
for ref in page.refs:
    if ref.startswith("#"):
        assert ref[1:] in page.ids, f"missing anchor: {ref}"
    elif ref.startswith(("https://", "http://")):
        continue
    else:
        assert (DOCS / urlsplit(ref).path).exists(), f"missing local asset: {ref}"
assert len(page.videos) == 2
assert all("controls" in v and "autoplay" not in v for v in page.videos)

product_css = (ASSETS / "product.css").read_text()
imports = re.findall(r'@import\s+url\("([^"]+)"\)', product_css)
assert imports == ["./barii-colors.css"], f"wrong color token import: {imports}"
assert all((ASSETS / path).is_file() for path in imports)

tokens = dict(re.findall(r"(--[\w-]+):\s*(#[0-9a-f]{6});", (ASSETS / "barii-colors.css").read_text(), re.I))
pairs = [
    ("--ink", "--paper"), ("--secondary-ink", "--paper"),
    ("--action", "--paper"), ("--action", "--surface"),
    ("--on-action", "--action"), ("--on-sage", "--sage"),
    ("--ink", "--highlight"), ("--danger", "--paper"),
    ("--night-ink", "--night-paper"), ("--night-secondary-ink", "--night-paper"),
    ("--night-sage", "--night-paper"), ("--night-ink", "--night-surface"),
    ("--night-ink", "--night-highlight"), ("--night-paper", "--night-primary"),
    ("--night-danger", "--night-paper"), ("--night-paper", "--night-sage"),
]

def luminance(hex_value):
    channels = [int(hex_value[i:i+2], 16) / 255 for i in (1, 3, 5)]
    channels = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in channels]
    return sum(a * b for a, b in zip(channels, (0.2126, 0.7152, 0.0722)))

for fore, back in pairs:
    a, b = sorted((luminance(tokens[fore]), luminance(tokens[back])))
    ratio = (b + 0.05) / (a + 0.05)
    assert ratio >= 4.5, f"contrast failure: {fore}/{back} {ratio:.2f}:1"
    print(f"{fore}/{back}: {ratio:.2f}:1")

for name in ("barii-introduction.mp4", "barii-dictionary-workflow.mp4"):
    with (ASSETS / name).open("rb") as f:
        assert f.read(16)[4:8] == b"ftyp", f"not an MP4: {name}"
print(f"PASS: {len(page.refs)} references; two controlled MP4s; {len(pairs)} color pairs.")
