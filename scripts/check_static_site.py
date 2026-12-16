from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlparse


ROOT = Path(__file__).resolve().parent.parent


class AssetParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.assets: list[str] = []
        self.title = ""
        self.in_title = False

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        if tag == "title":
            self.in_title = True
        for name, value in attrs:
            if value and name in {"src", "href"}:
                self.assets.append(value)

    def handle_endtag(self, tag: str) -> None:
        if tag == "title":
            self.in_title = False

    def handle_data(self, data: str) -> None:
        if self.in_title:
            self.title += data


def check_document(path: Path) -> None:
    if not path.is_file():
        raise SystemExit(f"Missing required file: {path.relative_to(ROOT)}")

    parser = AssetParser()
    parser.feed(path.read_text(encoding="utf-8"))

    if "Santas Tannenfabrik" not in parser.title:
        raise SystemExit(f"Missing expected title in {path.relative_to(ROOT)}")

    for asset in parser.assets:
        parsed = urlparse(asset)
        if parsed.scheme or parsed.netloc or asset.startswith(("#", "mailto:", "data:", "javascript:", "http:", "https:")):
            continue

        asset_path = unquote(parsed.path)
        if not asset_path:
            continue

        if not (path.parent / asset_path).resolve().is_file():
            raise SystemExit(
                f"Missing local asset '{asset}' referenced from {path.relative_to(ROOT)}"
            )


for document in (ROOT / "index.html", ROOT / "MVP.html"):
    check_document(document)

print("Static site validation passed")
