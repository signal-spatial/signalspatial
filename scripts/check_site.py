#!/usr/bin/env python3
"""Check built HTML and internal links in dist/.

External http(s) links are skipped. mailto: and tel: links are skipped.
Redirects are irrelevant because this checker never fetches remote URLs.
"""

from __future__ import annotations

import argparse
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit

VOID_TAGS = {
    "area",
    "base",
    "br",
    "col",
    "embed",
    "hr",
    "img",
    "input",
    "link",
    "meta",
    "param",
    "source",
    "track",
    "wbr",
}
SKIP_SCHEMES = {"mailto", "tel", "sms", "data", "javascript"}
LINK_ATTRS = ("href", "src", "poster", "action", "cite")
REQUIRED_DIST_FILES = (
    "index.html",
    "404.html",
    "favicon.svg",
    "css/site.css",
    "images/chattanooga-service-area-sample.webp",
    "images/chattanooga-service-area-sample.jpg",
)


class PageParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.errors: list[str] = []
        self.ids: list[str] = []
        self.refs: list[tuple[str, str]] = []
        self.stack: list[str] = []
        self.has_html = False
        self.has_head = False
        self.has_body = False
        self.has_title = False
        self.lang = ""
        self.charset = ""
        self.viewport = ""
        self._in_title = False
        self.title_text = ""

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        attr = {key: (value or "") for key, value in attrs}
        if tag == "html":
            self.has_html = True
            self.lang = attr.get("lang", "")
        elif tag == "head":
            self.has_head = True
        elif tag == "body":
            self.has_body = True
        elif tag == "title":
            self.has_title = True
            self._in_title = True
        elif tag == "meta":
            if attr.get("charset"):
                self.charset = attr["charset"]
            if attr.get("name", "").lower() == "viewport":
                self.viewport = attr.get("content", "")
            if attr.get("http-equiv", "").lower() == "content-type" and "charset=" in attr.get(
                "content", ""
            ).lower():
                self.charset = attr["content"]
        if "id" in attr:
            self.ids.append(attr["id"])
        if tag == "img" and "alt" not in attr:
            self.errors.append("img is missing an alt attribute")
        for name in LINK_ATTRS:
            if name in attr and attr[name]:
                self.refs.append((name, attr[name]))
        if "srcset" in attr and attr["srcset"]:
            for candidate in attr["srcset"].split(","):
                url = candidate.strip().split()[0] if candidate.strip() else ""
                if url:
                    self.refs.append(("srcset", url))
        if tag not in VOID_TAGS:
            self.stack.append(tag)

    def handle_endtag(self, tag: str) -> None:
        if tag == "title":
            self._in_title = False
        if tag in VOID_TAGS:
            return
        if not self.stack:
            self.errors.append(f"unexpected closing tag </{tag}>")
            return
        if self.stack[-1] != tag:
            self.errors.append(f"mismatched closing tag </{tag}>, open <{self.stack[-1]}>")
            if tag in self.stack:
                while self.stack and self.stack[-1] != tag:
                    self.stack.pop()
                if self.stack:
                    self.stack.pop()
            return
        self.stack.pop()

    def handle_data(self, data: str) -> None:
        if self._in_title:
            self.title_text += data

    def close(self) -> None:
        super().close()
        if self.stack:
            self.errors.append("unclosed tags: " + ", ".join(f"<{tag}>" for tag in self.stack))


def is_external(url: str) -> bool:
    parts = urlsplit(url)
    if parts.scheme in SKIP_SCHEMES:
        return True
    if parts.scheme in {"http", "https"}:
        return True
    if url.startswith("//"):
        return True
    return False


def resolve_internal(dist: Path, page: Path, url: str) -> tuple[Path | None, str]:
    parts = urlsplit(url)
    fragment = unquote(parts.fragment)
    raw_path = unquote(parts.path)
    if raw_path == "":
        target = page
    elif raw_path.startswith("/"):
        target = dist / raw_path.lstrip("/")
    else:
        target = (page.parent / raw_path).resolve()
        try:
            target.relative_to(dist.resolve())
        except ValueError:
            return None, fragment
    if target.is_dir():
        index = target / "index.html"
        if index.exists():
            target = index
    return target, fragment


def ids_in(path: Path) -> set[str]:
    parser = PageParser()
    parser.feed(path.read_text(encoding="utf-8"))
    parser.close()
    return set(parser.ids)


def check_page(dist: Path, page: Path) -> list[str]:
    rel = page.relative_to(dist).as_posix()
    errors: list[str] = []
    parser = PageParser()
    try:
        parser.feed(page.read_text(encoding="utf-8"))
        parser.close()
    except Exception as exc:  # noqa: BLE001 - report parse failures as check errors
        return [f"{rel}: HTML parse failed: {exc}"]

    for message in parser.errors:
        errors.append(f"{rel}: {message}")
    if not parser.has_html:
        errors.append(f"{rel}: missing <html>")
    if parser.lang.lower() != "en":
        errors.append(f"{rel}: <html> lang should be en")
    if not parser.has_head:
        errors.append(f"{rel}: missing <head>")
    if not parser.has_body:
        errors.append(f"{rel}: missing <body>")
    if not parser.has_title or not parser.title_text.strip():
        errors.append(f"{rel}: missing <title>")
    if parser.charset.lower() != "utf-8":
        errors.append(f"{rel}: charset should be utf-8")
    if "width=device-width" not in parser.viewport.replace(" ", ""):
        errors.append(f"{rel}: missing viewport width=device-width")

    seen: set[str] = set()
    for value in parser.ids:
        if not value:
            errors.append(f"{rel}: empty id attribute")
        elif value in seen:
            errors.append(f"{rel}: duplicate id {value!r}")
        else:
            seen.add(value)

    page_ids = set(parser.ids)
    for attr, url in parser.refs:
        if is_external(url):
            continue
        target, fragment = resolve_internal(dist, page, url)
        if target is None:
            errors.append(f"{rel}: {attr} {url!r} escapes dist/")
            continue
        if not target.exists():
            errors.append(f"{rel}: {attr} {url!r} does not exist")
            continue
        if fragment:
            if target.suffix.lower() not in {".html", ".htm"}:
                errors.append(f"{rel}: fragment {url!r} does not point at HTML")
                continue
            target_ids = page_ids if target.resolve() == page.resolve() else ids_in(target)
            if fragment not in target_ids:
                errors.append(f"{rel}: fragment {url!r} has no matching id")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--dist",
        default="dist",
        help="Built site directory (default: dist)",
    )
    args = parser.parse_args()
    dist = Path(args.dist).resolve()
    errors: list[str] = []

    if not dist.is_dir():
        print(f"Missing build output directory: {dist}", file=sys.stderr)
        return 1

    for relative in REQUIRED_DIST_FILES:
        if not (dist / relative).is_file():
            errors.append(f"missing required file dist/{relative}")

    pages = sorted(dist.rglob("*.html"))
    if not pages:
        errors.append("no HTML files found in dist/")
    for page in pages:
        errors.extend(check_page(dist, page))

    if errors:
        print("Site checks failed:", file=sys.stderr)
        for error in errors:
            print(f"  {error}", file=sys.stderr)
        return 1

    print(f"Checked {len(pages)} HTML file(s) in {dist}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
