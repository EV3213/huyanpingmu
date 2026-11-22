# -*- coding: utf-8 -*-
"""
护眼管家 · Windows 安装包打包
把 platforms/windows（含 libs 自带依赖）打成 dist/EyeGuard-<版本>-windows.zip
用法：python tools/build_win_zip.py
"""
import os
import re
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, "platforms", "windows")
DIST = os.path.join(ROOT, "dist")

SKIP_DIRS = {"__pycache__", "Profile", ".idea"}
SKIP_EXT = {".pyc", ".log", ".zip"}


def read_version():
    p = os.path.join(SRC, "EyeGuard.pyw")
    with open(p, encoding="utf-8") as fp:
        m = re.search(r'APP_VERSION\s*=\s*"([^"]+)"', fp.read())
    return m.group(1) if m else "0.0"


def main():
    ver = read_version()
    top = "EyeGuard-%s-windows" % ver
    os.makedirs(DIST, exist_ok=True)
    out = os.path.join(DIST, top + ".zip")
    if os.path.exists(out):
        os.remove(out)

    count = 0
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for base, dirs, files in os.walk(SRC):
            dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
            for fn in files:
                if os.path.splitext(fn)[1].lower() in SKIP_EXT:
                    continue
                full = os.path.join(base, fn)
                rel = os.path.relpath(full, SRC)
                z.write(full, os.path.join(top, rel).replace("\\", "/"))
                count += 1

    size = os.path.getsize(out) / 1048576.0
    print("打包完成：%s" % out)
    print("文件数 %d，体积 %.1f MB" % (count, size))
    return 0


if __name__ == "__main__":
    sys.exit(main())
