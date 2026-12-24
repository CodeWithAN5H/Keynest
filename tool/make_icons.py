"""Dev utility: turns build/icon_render.png into Android mipmaps and the
Windows .ico. Run after `flutter test tool/icon_render_test.dart`:
    python tool/make_icons.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "build" / "icon_render.png"

ANDROID_SIZES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}
ICO_SIZES = [16, 24, 32, 48, 64, 128, 256]


def main() -> None:
    if not SRC.exists():
        raise SystemExit("build/icon_render.png not found; run the render test first")
    master = Image.open(SRC).convert("RGBA")
    if master.size != (1024, 1024):
        raise SystemExit(f"unexpected master size: {master.size}")

    res = ROOT / "android" / "app" / "src" / "main" / "res"
    for folder, size in ANDROID_SIZES.items():
        target = res / folder / "ic_launcher.png"
        master.resize((size, size), Image.LANCZOS).save(target, optimize=True)
        print("wrote", target.relative_to(ROOT), size)

    ico = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
    master.save(ico, format="ICO", sizes=[(s, s) for s in ICO_SIZES])
    print("wrote", ico.relative_to(ROOT), ICO_SIZES)


if __name__ == "__main__":
    main()
