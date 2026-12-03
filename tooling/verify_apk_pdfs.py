#!/usr/bin/env python3
"""Check that every generated PDF is packaged inside a built Fahmino APK.

Usage:
    python tooling/verify_apk_pdfs.py build/app/outputs/flutter-apk/app-arm64-v8a-release.apk

It compares the PDFs in assets/generated_pdfs with the PDFs inside the APK:
none may be missing, none may be extra, every packaged file must have exactly
the size of its generated source, start with %PDF- and end with %%EOF.

The CI workflow does not call this script yet; adding the call needs a token
that is allowed to edit workflow files.
"""

import argparse
import sys
import zipfile
from pathlib import Path

APK_PREFIX = "assets/flutter_assets/assets/generated_pdfs/"


def verify(apk, pdf_dir, expected_count):
    """Returns a list of problems; an empty list means the APK is complete."""
    expected = {
        path.name: path.stat().st_size
        for path in Path(pdf_dir).glob("Fahmino-*-FA.pdf")
    }
    problems = []
    if len(expected) != expected_count:
        problems.append(
            f"expected {expected_count} generated PDFs, found {len(expected)}"
        )

    with zipfile.ZipFile(apk) as archive:
        packaged = {
            name[len(APK_PREFIX):]: archive.getinfo(name).file_size
            for name in archive.namelist()
            if name.startswith(APK_PREFIX) and name.endswith(".pdf")
        }
        for name in sorted(set(expected) - set(packaged)):
            problems.append(f"missing from the APK: {name}")
        for name in sorted(set(packaged) - set(expected)):
            problems.append(f"in the APK but not generated: {name}")
        for name in sorted(set(expected) & set(packaged)):
            if packaged[name] != expected[name]:
                problems.append(
                    f"size differs for {name}: generated {expected[name]}, "
                    f"APK {packaged[name]}"
                )
                continue
            data = archive.read(APK_PREFIX + name)
            if data[:5] != b"%PDF-":
                problems.append(f"no PDF header in the APK: {name}")
            if b"%%EOF" not in data[-1024:]:
                problems.append(f"cut off in the APK: {name}")
    return problems


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("apk", help="path of the built APK")
    parser.add_argument("--pdf-dir", default="assets/generated_pdfs")
    parser.add_argument("--expected", type=int, default=70)
    args = parser.parse_args(argv)

    problems = verify(args.apk, args.pdf_dir, args.expected)
    if problems:
        print("APK PDF check FAILED:")
        for problem in problems:
            print(f"  - {problem}")
        return 1
    print(f"APK PDF check passed: {args.expected} PDFs packaged, sizes identical.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
