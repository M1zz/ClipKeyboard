#!/usr/bin/env python3
"""맥 앱스토어 제출본(2880×1800): shoot_mac.py 가 찍은 창에 글을 입힌다.

    python3 Mac/scripts/make_marketing_mac.py ar      # Mac/docs/screenshots/raw/ar → docs/screenshots/marketing/ar/mac-*.png

다른 언어의 그림은 예전 도구로 만들어 두었고 여기 글이 없다. 다시 만들 언어의 글을 COPY 에 더하면 된다.
배치(바탕색 · 글자 크기 · 그림자)는 그 그림들과 맞췄다.
"""
import pathlib
import shutil
import struct
import subprocess
import sys
import tempfile
import time

ROOT = pathlib.Path(__file__).resolve().parents[2]
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
RTL = {"ar"}
STORE = {}   # 앱 언어와 스토어 언어가 다르면 여기 적는다 (예: "de": "de-DE")

# (제출본 이름, 원본, 바탕색) - 스토어에 보이는 순서
SHOTS = [
    ("mac-01-panel", "03-panel", "#eceefa"),
    ("mac-02-menubar", "02-popover", "#f0ecf5"),
    ("mac-03-list", "01-list", "#edf3f4"),
    ("mac-04-clipboard", "04-clipboard", "#f2f1ec"),
    ("mac-05-shortcuts", "05-shortcuts", "#eceefa"),
    ("mac-06-icloud", "06-icloud", "#edf1f4"),
]

COPY = {
    "ar": [
        ("<bdi>⌃⇧V</bdi> في أي مكان", "تظهر فوق تطبيقك، وبنقرة واحدة تنسخ ما تريد"),
        ("من شريط القوائم مباشرة", "ابحث، أو اضغط <bdi>⌘1</bdi> إلى <bdi>⌘9</bdi> لتأخذ عبارة"),
        ("احتفظ بما تكتبه كثيرًا", "رتّبه في فئات، وميّز الأكثر استخدامًا"),
        ("لا يضيع شيء مما نسخته", "ارجع إلى ما نسخته قبل قليل"),
        ("اختصارات تحفظها يداك", "اللوحة والقائمة والسجل، كلها بيد واحدة"),
        ("العبارات نفسها على iPhone", "انسخها احتياطيًا إلى iCloud واستخدمها أينما كنت"),
    ],
}

HTML = """<!doctype html><html lang="{lang}" dir="{dir}"><head><meta charset="utf-8"><style>
* {{ margin:0; box-sizing:border-box; }}
body {{ width:2880px; height:1800px; overflow:hidden; text-align:center;
  font-family:-apple-system,"SF Pro Display","SF Arabic",sans-serif;
  background:radial-gradient(ellipse 60% 45% at 50% 0%, #fff, transparent), {tint}; }}
h1 {{ font-size:112px; line-height:140px; font-weight:700; color:#1c1c26; padding-top:140px; }}
p {{ font-size:52px; line-height:76px; color:#66667a; margin-top:26px; }}
hr {{ width:132px; height:9px; border:0; border-radius:5px; background:#61639a; margin:40px auto 70px; }}
img {{ display:block; margin:0 auto; max-width:1560px; height:1164px; object-fit:contain; border-radius:24px;
  box-shadow:0 36px 90px rgba(40,42,80,.30), 0 6px 20px rgba(40,42,80,.14); }}
</style></head><body><h1>{title}</h1><p>{sub}</p><hr><img src="{img}"></body></html>"""


def png_size(path):
    data = path.read_bytes()[:24]
    return struct.unpack(">II", data[16:24])


def render(html, out):
    """Chrome 은 그림을 다 써 놓고도 끝나지 않을 때가 있다. 크기가 멈추면 끝낸다."""
    work = pathlib.Path(tempfile.mkdtemp(prefix="clipkb-mac-"))
    page = work / "page.html"
    page.write_text(html, encoding="utf-8")
    out.unlink(missing_ok=True)
    p = subprocess.Popen([CHROME, "--headless=new", f"--screenshot={out}", f"--user-data-dir={work / 'profile'}",
                          "--window-size=2880,1800", "--force-device-scale-factor=1", "--hide-scrollbars",
                          "--disable-gpu", page.as_uri()], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    end, last = time.time() + 60, -1
    while time.time() < end and p.poll() is None:
        size = out.stat().st_size if out.exists() else -1
        if size > 0 and size == last:
            break
        last = size
        time.sleep(0.5)
    if p.poll() is None:
        p.kill()
        p.wait()
    shutil.rmtree(work, ignore_errors=True)
    if not out.exists() or png_size(out) != (2880, 1800):
        sys.exit(f"그리지 못했다: {out}")


def main(lang):
    if lang not in COPY:
        sys.exit(f"글이 없는 언어: {lang} ({' | '.join(COPY)})")
    out_dir = ROOT / "docs/screenshots/marketing" / STORE.get(lang, lang)
    out_dir.mkdir(parents=True, exist_ok=True)
    for (name, raw, tint), (title, sub) in zip(SHOTS, COPY[lang]):
        src = ROOT / "Mac/docs/screenshots/raw" / lang / f"{raw}.png"
        if not src.exists():
            sys.exit(f"원본이 없다: {src} (Mac/scripts/shoot_mac.py 로 찍는다)")
        render(HTML.format(lang=lang, dir="rtl" if lang in RTL else "ltr", tint=tint, title=title, sub=sub,
                           img=src.as_uri()), out_dir / f"{name}.png")
        print(f"✓ {lang}/{name}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    for code in sys.argv[1:]:
        main(code)
