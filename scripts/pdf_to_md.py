#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""pdf_to_md.py — PDF → markdown: текстовый слой + картинки ссылками + детектор битого слоя + опциональный OCR.

Использование:
    python scripts/pdf_to_md.py <файл.pdf> [--out-dir ДИР] [--ocr auto|always|never]
                        [--ocr-lang rus] [--cyr-ratio 0.2] [--no-images] [--dpi 250]

Результат: <имя>.md рядом с PDF (или в --out-dir) + images/ со встроенными картинками.
Вся информация — в файлах; консоль получает только краткое резюме.
"""
import argparse
import re
import shutil
import subprocess
import sys
import tempfile
from collections import Counter
from datetime import datetime
from pathlib import Path

for _s in (sys.stdout, sys.stderr):
    _s.reconfigure(encoding="utf-8", errors="replace")

import warnings
warnings.filterwarnings("ignore")

try:
    import pymupdf
except ImportError:
    import fitz as pymupdf

CYR_RE = re.compile(r"[А-Яа-яЁё]")
LETTER_RE = re.compile(r"[A-Za-zА-Яа-яЁё]")
PUA_RE = re.compile(r"[\uE000-\uF8FF]")
MIN_LETTERS = 30  # меньше букв — про «битость» по кириллице не судим


def cyr_ratio(text):
    letters = LETTER_RE.findall(text)
    return len(CYR_RE.findall(text)) / len(letters) if letters else 0.0


def page_status(text, has_images, cyr_threshold):
    """ok | suspect | image_only | empty"""
    if PUA_RE.search(text):
        return "suspect"  # шрифты без ToUnicode: юникод-мусор вместо букв
    letters = LETTER_RE.findall(text)
    if len(letters) < MIN_LETTERS:
        return "image_only" if has_images else "empty"
    if cyr_ratio(text) < cyr_threshold:
        return "suspect"  # мало кириллицы — для русскоязычного хозяйства подозрительно
    return "ok"


def ocr_page(page, dpi, lang, workdir):
    png = workdir / f"p{page.number + 1:03d}.png"
    page.get_pixmap(dpi=dpi).save(str(png))
    r = subprocess.run(
        ["tesseract", str(png), "stdout", "-l", lang],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    return r.stdout.strip()


def main():
    ap = argparse.ArgumentParser(description="PDF → markdown (текст + картинки-ссылки + детектор битого слоя)")
    ap.add_argument("pdf")
    ap.add_argument("--out-dir", help="куда положить .md (по умолчанию — рядом с PDF)")
    ap.add_argument("--ocr", choices=["auto", "always", "never"], default="auto",
                    help="auto: только suspect/image_only страницы; always: все; never: выкл.")
    ap.add_argument("--ocr-lang", default="rus")
    ap.add_argument("--cyr-ratio", type=float, default=0.2,
                    help="порог доли кириллицы; ниже — страница suspect")
    ap.add_argument("--no-images", action="store_true", help="не вытаскивать картинки")
    ap.add_argument("--no-render", action="store_true",
                    help="не рендерить целиком страницы без текста и картинок (suspect/image_only)")
    ap.add_argument("--dpi", type=int, default=250, help="DPI рендера для OCR")
    ap.add_argument("--render-dpi", type=int, default=150, help="DPI рендера страниц-заглушек")
    args = ap.parse_args()

    pdf_path = Path(args.pdf).resolve()
    if not pdf_path.is_file():
        sys.exit(f"нет такого файла: {pdf_path}")
    doc = pymupdf.open(str(pdf_path))
    if doc.page_count == 0:
        sys.exit("PDF без страниц")

    out_dir = Path(args.out_dir).resolve() if args.out_dir else pdf_path.parent
    out_dir.mkdir(parents=True, exist_ok=True)
    name = pdf_path.stem
    img_dir = out_dir / "images"
    md_path = out_dir / f"{name}.md"

    texts, statuses, page_images = [], [], {}
    extracted = {}  # xref -> имя файла
    if not args.no_images:
        img_dir.mkdir(exist_ok=True)

    for page in doc:
        text = page.get_text().strip()
        texts.append(text)
        imgs = page.get_images(full=True)
        statuses.append(page_status(text, bool(imgs), args.cyr_ratio))
        if args.no_images:
            continue
        files = []
        for n, img in enumerate(imgs, 1):
            xref = img[0]
            if xref not in extracted:
                info = doc.extract_image(xref)
                fn = f"p{page.number + 1:03d}_i{n:02d}.{info['ext']}"
                (img_dir / fn).write_bytes(info["image"])
                extracted[xref] = fn
            if extracted[xref] not in files:
                files.append(extracted[xref])
        if files:
            page_images[page.number + 1] = files

    # страницы без текста и без извлечённых картинок (векторная графика) — рендерим целиком
    rendered = {}
    if not args.no_images and not args.no_render:
        for n, st in enumerate(statuses, 1):
            if st in ("suspect", "image_only") and n not in page_images:
                fn = f"p{n:03d}_page.png"
                doc[n - 1].get_pixmap(dpi=args.render_dpi).save(str(img_dir / fn))
                rendered[n] = fn

    need_ocr = [n for n, s in enumerate(statuses, 1)
                if args.ocr == "always" or (args.ocr == "auto" and s in ("suspect", "image_only"))]
    tesseract = shutil.which("tesseract")
    ocr_texts = {}
    if need_ocr and tesseract:
        with tempfile.TemporaryDirectory() as td:
            for n in need_ocr:
                ocr_texts[n] = ocr_page(doc[n - 1], args.dpi, args.ocr_lang, Path(td))
    elif need_ocr:
        print(f"[!] tesseract не найден в PATH — OCR запрошен для {len(need_ocr)} стр., "
              f"страницы оставлены как есть (см. ocr в front matter)")

    all_text = "\n".join(texts)
    letters = LETTER_RE.findall(all_text)
    overall_ratio = len(CYR_RE.findall(all_text)) / len(letters) if letters else 0.0

    lines = ["---",
             f"source: {pdf_path.name}",
             f"pages: {doc.page_count}",
             f"generated: {datetime.now():%Y-%m-%d %H:%M}",
             f"cyr_ratio: {overall_ratio:.1%}",
             f"suspect_pages: {[n for n, s in enumerate(statuses, 1) if s == 'suspect'] or 'нет'}",
             f"images: {0 if args.no_images else len(extracted)}"
             + (f" (+{len(rendered)} рендеров страниц)" if rendered else ""),
             f"ocr: {args.ocr}" + ("" if tesseract or not need_ocr else " (движок не найден)"),
             "---"]
    for n, text in enumerate(texts, 1):
        lines.append(f"\n<!-- стр. {n} -->")
        st = statuses[n - 1]
        if n in ocr_texts:
            lines.append(f"> Распознано (OCR, lang={args.ocr_lang}), возможны ошибки:\n")
            lines.append(ocr_texts[n])
        elif st == "suspect":
            hint = ("см. рендер страницы ниже" if n in rendered
                    else "см. картинки страницы или запусти с --ocr always")
            lines.append(f"> ⚠️ Текстовый слой подозрительный (нет кириллицы / юникод-мусор), {hint}.\n")
        elif st == "image_only":
            hint = ("см. рендер страницы ниже" if n in rendered
                    else "см. картинки ниже или запусти с --ocr always")
            lines.append(f"> ⚠️ Текстового слоя нет, {hint}.\n")
        elif not text:
            lines.append("> (пустая страница)")
        else:
            lines.append(text)
        for fn in page_images.get(n, []):
            lines.append(f"\n![стр. {n}](images/{fn})")
        if n in rendered:
            lines.append(f"\n![стр. {n} — рендер целиком](images/{rendered[n]})")
    md_path.write_text("\n".join(lines) + "\n", encoding="utf-8")

    cnt = Counter(statuses)
    print(f"PDF: {pdf_path.name} ({doc.page_count} стр.)")
    print(f"страниц: ok={cnt['ok']}, suspect={cnt['suspect']}, image_only={cnt['image_only']}, empty={cnt['empty']}")
    print(f"картинок извлечено: {0 if args.no_images else len(extracted)}")
    if rendered:
        print(f"рендеров страниц (suspect без картинок): {len(rendered)} — {[n for n in rendered]}")
    if ocr_texts:
        print(f"OCR: распознано {len(ocr_texts)} стр. (lang={args.ocr_lang})")
    print(f"результат: {md_path}")


if __name__ == "__main__":
    main()
