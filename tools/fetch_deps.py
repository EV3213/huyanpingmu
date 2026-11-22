# -*- coding: utf-8 -*-
"""
护眼管家 · 依赖获取
从 PyPI 镜像直接下载 wheel 并解压到目标目录，不依赖 pip
（WorkBuddy 内置的 pip 只认内部源，装不了外部包，所以自己拉）

用法：python tools/fetch_deps.py [目标目录]
默认目标：platforms/windows/libs
"""
import io
import os
import re
import sys
import zipfile
import urllib.request
from urllib.parse import urljoin

MIRROR = "https://pypi.tuna.tsinghua.edu.cn/simple"
PY_TAG = "cp313"

# 依赖清单（含传递依赖）：(包名, 允许的最高主版本号)
# opencv 5.x 移除了 CascadeClassifier 等旧 API，必须锁在 4.x
DEPS = [
    ("numpy", None),
    ("opencv-python-headless", 4),
    ("pillow", None),
    ("six", None),
    ("pystray", None),
]

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_DEST = os.path.join(os.path.dirname(HERE), "platforms", "windows", "libs")


def log(msg):
    print(msg, flush=True)


def http_get(url, timeout=180):
    req = urllib.request.Request(url, headers={"User-Agent": "EyeGuard-Setup/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()


def py_tag_ok(py, abi):
    if py in ("py2.py3", "py3"):
        return True
    if "abi3" in abi:
        return True          # abi3 向后兼容 cp313
    return py == PY_TAG


def ver_key(ver):
    nums = tuple(int(x) for x in re.findall(r"\d+", ver))
    return (nums, len(nums))


def pick_wheel(html, max_major=None):
    links = re.findall(r'href="([^"#]+\.whl)', html)
    best = None
    for href in links:
        fn = href.split("/")[-1]
        parts = fn[:-4].split("-")
        if len(parts) < 5:
            continue
        ver, py, abi, plat = parts[1], parts[-3], parts[-2], parts[-1]
        if re.search(r"(rc|a\d|b\d)", ver, re.I):
            continue
        if max_major is not None:
            nums = re.findall(r"\d+", ver)
            if not nums or int(nums[0]) > max_major:
                continue
        if plat != "any" and "win_amd64" not in plat:
            continue
        if not py_tag_ok(py, abi):
            continue
        rank = 0 if "win_amd64" in plat else 2
        cand = (ver_key(ver), -rank, fn, href)
        if best is None or cand > best:
            best = cand
    return best


def install_wheel(href, dest):
    data = http_get(href)
    z = zipfile.ZipFile(io.BytesIO(data))
    z.extractall(dest)
    return len(data)


def main():
    dest = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_DEST
    os.makedirs(dest, exist_ok=True)
    log("目标目录：%s" % dest)
    total = 0
    for name, max_major in DEPS:
        log("[*] 查询 %s ..." % name)
        try:
            html = http_get("%s/%s/" % (MIRROR, name)).decode("utf-8", "ignore")
            best = pick_wheel(html, max_major)
            if not best:
                log("    [x] 没找到匹配的 wheel（%s / win_amd64）" % PY_TAG)
                return 1
            _, _, fn, href = best
            href = urljoin("%s/%s/" % (MIRROR, name), href)
            size = install_wheel(href, dest)
            total += size
            log("    [OK] %s  (%.1f MB)" % (fn, size / 1048576.0))
        except Exception as e:
            log("    [x] %s 失败：%s" % (name, e))
            return 1
    log("")
    log("完成，共下载 %.1f MB → %s" % (total / 1048576.0, dest))
    return 0


if __name__ == "__main__":
    sys.exit(main())
