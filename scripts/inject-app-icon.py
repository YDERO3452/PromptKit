#!/usr/bin/env python3
"""Materialize icons from .b64 and inject loose icons into the xtool IPA.

xtool only copies AppIcon1024.png into the .app; Info.plist points at
AppIcon60x60, so CI adds the @2x/@3x files and verifies them in the IPA.
"""
import base64, os, plistlib, sys, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "Assets")
ICONS = ["AppIcon60x60@2x.png", "AppIcon60x60@3x.png", "AppIcon1024.png"]

def materialize():
    for icon in ICONS:
        src = os.path.join(ASSETS, icon + ".b64")
        with open(src, encoding="utf-8") as f:
            data = base64.b64decode(f.read())
        with open(os.path.join(ASSETS, icon), "wb") as f:
            f.write(data)
    print("icons materialized:", ICONS)
    return 0

def main():
    if len(sys.argv) == 2 and sys.argv[1] == "--materialize":
        return materialize()
    if len(sys.argv) != 2:
        print("usage: inject-app-icon.py <ipa> | --materialize", file=sys.stderr)
        return 2
    materialize()
    ipa = os.path.abspath(sys.argv[1])
    tmp = ipa + ".tmp"
    with zipfile.ZipFile(ipa) as zin:
        names = zin.namelist()
        prefix = next((n.split(".app/")[0] + ".app/" for n in names if n.endswith(".app/Info.plist")), None)
        if prefix is None:
            print("no .app/Info.plist", file=sys.stderr); return 1
        info = plistlib.loads(zin.read(prefix + "Info.plist"))
        files = info.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon", {}).get("CFBundleIconFiles", [])
        if not files:
            print("Info.plist missing CFBundleIconFiles", file=sys.stderr); return 1
        replace = {prefix + i for i in ICONS}
        with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
            for item in zin.infolist():
                if item.filename not in replace:
                    zout.writestr(item, zin.read(item.filename))
            for icon in ICONS:
                zout.write(os.path.join(ASSETS, icon), prefix + icon)
    os.replace(tmp, ipa)
    with zipfile.ZipFile(ipa) as z:
        names = set(z.namelist())
    missing = [i for i in ICONS if prefix + i not in names]
    if missing:
        print("icons missing in IPA:", missing, file=sys.stderr); return 1
    print("IPA icons OK:", ICONS)
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
