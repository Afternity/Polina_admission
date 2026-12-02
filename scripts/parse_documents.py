#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""Разобрать оба исходных PDF в Markdown с изображениями страниц."""
import argparse
import getpass
import os
import subprocess
import sys
import tempfile
from pathlib import Path

try:
    import pymupdf
except ImportError:
    import fitz as pymupdf

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / "parent"
JOBS = [
    ("Пример базовый 2026.pdf", "basic_2026", None),
    ("SQL_Server3_1.pdf", "sql_server3_1", "password"),
]

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--password", help="пароль зашифрованного SQL PDF; если не указан, запросить интерактивно")
    args = parser.parse_args()
    password = args.password or os.environ.get("SQL_PDF_PASSWORD")
    if not password:
        password = getpass.getpass("Пароль для SQL_Server3_1.pdf: ")
    converter = Path(__file__).with_name("pdf_to_md.py")
    for filename, out_name, needs_password in JOBS:
        source = SOURCES / filename
        output = ROOT / "parse" / out_name
        output.mkdir(parents=True, exist_ok=True)
        doc = pymupdf.open(str(source))
        if doc.is_encrypted:
            if not doc.authenticate(password):
                raise SystemExit(f"Неверный пароль: {filename}")
            with tempfile.TemporaryDirectory(prefix="exam_pdf_") as td:
                unlocked = Path(td) / source.name
                doc.save(str(unlocked), encryption=pymupdf.PDF_ENCRYPT_NONE, garbage=3, deflate=True)
                subprocess.run([sys.executable, str(converter), str(unlocked), "--out-dir", str(output), "--ocr", "never"], check=True)
        else:
            subprocess.run([sys.executable, str(converter), str(source), "--out-dir", str(output), "--ocr", "never"], check=True)

if __name__ == "__main__":
    main()
