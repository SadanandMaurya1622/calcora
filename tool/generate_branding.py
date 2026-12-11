"""Export the circular artwork for Android, iOS, and splash assets.

The supplied original stays in design/app-icon-source.png. The circular
master is design/app-icon-circular.png. Android and splash exports preserve
its transparency; iOS app icons use the required opaque white background.
Run from any directory with Python 3 and Pillow installed.
"""

import json
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "design/app-icon-circular.png"


def main():
    with Image.open(SOURCE) as original:
        if original.width != original.height:
            raise ValueError("App icon source must be square; artwork is not cropped.")
        if original.mode != "RGBA":
            raise ValueError("The circular master must include a transparent alpha channel.")
        artwork = original.copy()

    def export(path, size, *, opaque=False):
        path.parent.mkdir(parents=True, exist_ok=True)
        scaled = artwork.resize((size, size), Image.Resampling.LANCZOS)
        if opaque:
            background = Image.new("RGB", (size, size), "white")
            background.paste(scaled, mask=scaled.getchannel("A"))
            scaled = background
        scaled.save(path)

    export(ROOT / "assets/branding/app-icon.png", 1024)

    for density, size in (
        ("mdpi", 48),
        ("hdpi", 72),
        ("xhdpi", 96),
        ("xxhdpi", 144),
        ("xxxhdpi", 192),
    ):
        export(
            ROOT / f"android/app/src/main/res/mipmap-{density}/ic_launcher.png",
            size,
        )
        export(
            ROOT / f"android/app/src/main/res/mipmap-{density}/ic_launcher_round.png",
            size,
        )
        export(
            ROOT / f"android/app/src/main/res/drawable-{density}/splash_logo.png",
            size * 3,
        )

    catalog = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    entries = json.loads((catalog / "Contents.json").read_text())["images"]
    for item in entries:
        if "filename" in item:
            points = float(item["size"].split("x")[0])
            scale = float(item["scale"].removesuffix("x"))
            export(catalog / item["filename"], round(points * scale), opaque=True)

    launch = ROOT / "ios/Runner/Assets.xcassets/LaunchImage.imageset"
    for scale in (1, 2, 3):
        suffix = "" if scale == 1 else f"@{scale}x"
        export(launch / f"LaunchImage{suffix}.png", 144 * scale)


if __name__ == "__main__":
    main()
