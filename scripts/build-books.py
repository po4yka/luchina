#!/usr/bin/env python3
"""Makes the files and the manifests of the book packages from the files of Kiwix. It signs and publishes nothing. See docs/BOOKS.md."""

import argparse
import collections
import hashlib
import json
import shutil
import subprocess
from pathlib import Path

KIWIX = "https://download.kiwix.org/zim/"
# The public address of the server. The source of a book under the GPL is there beside the book.
SERVER = "https://huggingface.co/datasets/po4yka/luchina-packages/tree/main/"
DEVDOCS = "caad8787ac357c60ab48265f43739e52eb99ef3a"
GIT_SITE = "https://raw.githubusercontent.com/git/git-scm.com/ef1f48ac2661fdb15c20df12851cc2fc45beae1c/"

LICENSES = {
    "GFDL-1.3-or-later": ("https://ftp.gnu.org/gnu/Licenses/fdl-1.3.txt", "110535522396708cea37c72a802c5e7e81391139f5f7985631c93ef242b206a4"),
    "CC-BY-SA-4.0": ("https://creativecommons.org/licenses/by-sa/4.0/legalcode.txt", "28a9529c7d0bb4dc51f4bf5c116a3d16ef247a052f7591466768ddf563fd1cf5"),
    "GPL-2.0-only": ("https://raw.githubusercontent.com/git/git/v2.98.0/COPYING", "5b2198d1645f767585e8a88ac0499b04472164c0d2da22e75ecf97ef443ab32e"),
    "PSF-2.0": ("https://raw.githubusercontent.com/python/cpython/v3.15.3/LICENSE", "b0e25a78cffb43f4d92de8b61ccfa1f1f98ecbc22330b54b5251e7b6ba010231"),
}
DEVDOCS_NOTE = (
    "DevDocs (https://devdocs.io, MPL-2.0, https://github.com/freeCodeCamp/devdocs) changed the format of the pages, "
    "and openZIM put them into one file with devdocs2zim 0.2.1. Luchina did not change the file."
)
WIKI_NOTE = "openZIM put the pages into one file with mwoffliner. The page of each text names its authors through a link to its history. Luchina did not change the file."


def wikivoyage(code, language, name, title, published, sha256, faults=None):
    return {
        "path": f"wikivoyage/wikivoyage_{code}_all_nopic_{published[:7]}.zim",
        "sha256": sha256,
        "zim_language": language,
        "faults": faults or {},
        "language": code,
        "published": published,
        "name": {code: title, "en": f"Wikivoyage, {name}"},
        "license": "CC-BY-SA-4.0",
        "attribution": f"{title}: the authors of {code}.wikivoyage.org. File: openZIM and Kiwix.",
        "source": f"https://{code}.wikivoyage.org/",
        "notice": f"{title}\nCopyright: the authors of https://{code}.wikivoyage.org/\nLicense: CC BY-SA 4.0\n{WIKI_NOTE}",
        "redistribution": True,
    }


# `faults` are the links that zimcheck reports in exactly this file: links to pages and pictures that the book does not contain. Any other fault stops the build.
BOOKS = {
    "book.manual-git.en": {
        "path": "devdocs/devdocs_en_git_2026-12.zim",
        "sha256": "9c8c4b1ab9969e545a6cb958e57400c0cbabfa30a76ffacadd902dc4c68138bc",
        "zim_language": "eng",
        "faults": {},
        "language": "en",
        "published": "2026-12-31",
        "name": {"en": "Git 2.98"},
        "license": "GPL-2.0-only",
        "attribution": "© 2005–2026 Linus Torvalds and others. Pages: DevDocs. File: openZIM and Kiwix. Source text: {sources}",
        "source": "https://git-scm.com/docs",
        "notice": "Git 2.98.0, reference manual\n© 2005–2026 Linus Torvalds and others\nLicense: GPL-2.0-only\n"
                  f"{DEVDOCS_NOTE} DevDocs made the pages on 2026-12-21, and openZIM made the file on 2026-12-31.\n"
                  "The source text and the scripts that made the pages: {sources}",
        # The user cannot give this book to another iPhone, because the source text would not go with it.
        "redistribution": False,
        "sources": {
            "git-2.98.0.tar.xz": ("https://www.kernel.org/pub/software/scm/git/git-2.98.0.tar.xz", "e47d8a27b093a7f1c3bb7dd0b11af9a9f187b14b62349033f45e7e3c7ad15725"),
            "devdocs-caad8787ac.tar.gz": (f"https://codeload.github.com/freeCodeCamp/devdocs/tar.gz/{DEVDOCS}", "b4acc3937f6d22bbb96dbc63b109f400e3a4905aed4f58cd610a1a602ec75d3c"),
            "devdocs2zim-0.2.1.tar.gz": ("https://codeload.github.com/openzim/devdocs/tar.gz/refs/tags/v0.2.1", "c76e149fcb18f3d240c245a77014719463a5c8da19395ebfd69c8374207c9be1"),
            "git-scm-update-docs.rb": (GIT_SITE + "script/update-docs.rb", "80afa9d198d135ae9ba22832557ed972d5e0b7545069f0683303329ae40ee466"),
            "git-scm-asciidoctor-extensions.rb": (GIT_SITE + "script/asciidoctor-extensions.rb", "67b205e5b5d07297f4123912eaa055d85199359bf595722a99c817367ff2a34a"),
            "git-scm-version.rb": (GIT_SITE + "script/version.rb", "4058f843c67d7c1db823104cf655b63d8c7de8b78672d29ad318f4a8bd8478fc"),
            "git-scm-docs_extra.yml": (GIT_SITE + "data/docs_extra.yml", "ce7194b99fb87d4cf1ab0aac62cc192323020e20aba085896ef2b80b3103acc4"),
        },
    },
    "book.manual-python.en": {
        "path": "devdocs/devdocs_en_python_2026-10.zim",
        "sha256": "f9ac72bb99c0b29f57ddff1c686e83b63b35568d35dc58b63bdd7ef554a83009",
        "zim_language": "eng",
        # Examples and animated pictures that only docs.python.org has.
        "faults": {"url_internal": 15, "url_external": 12},
        "language": "en",
        "published": "2026-10-31",
        "name": {"en": "Python 3.15"},
        "license": "PSF-2.0",
        "attribution": "© 2001 Python Software Foundation. Pages: DevDocs. File: openZIM and Kiwix.",
        "source": "https://docs.python.org/3.15/",
        "notice": f"Python 3.15, documentation\nCopyright © 2001 Python Software Foundation. All Rights Reserved.\nLicense: PSF License Version 2. Examples also under the Zero-Clause BSD license.\n{DEVDOCS_NOTE}",
        "redistribution": True,
    },
    "book.manual-bash.en": {
        "path": "devdocs/devdocs_en_bash_2026-10.zim",
        "sha256": "ea4afb04ddf90f31363829ef9fa2485405dc05bd1fc62b4626245fe70c24735d",
        "zim_language": "eng",
        "faults": {},
        "language": "en",
        "published": "2026-10-05",
        "name": {"en": "Bash 5.3"},
        "license": "GFDL-1.3-or-later",
        "attribution": "© Free Software Foundation, Inc. Pages: DevDocs. File: openZIM and Kiwix.",
        "source": "https://www.gnu.org/software/bash/manual/",
        "notice": f"Bash 5.3, reference manual, edition of 18 May 2025\nCopyright © Free Software Foundation, Inc.\nLicense: GNU Free Documentation License 1.3 or later, without Invariant Sections, Front-Cover Texts and Back-Cover Texts\n{DEVDOCS_NOTE}",
        "redistribution": True,
    },
    "book.manual-linux.en": {
        "path": "other/archlinux_en_all_maxi_2026-10.zim",
        "sha256": "e0cabb299ce29d7a60e0a65cab4d3e14d8e60b5995daeb60b2932bbac04e505b",
        "zim_language": "eng",
        "faults": {"url_internal": 104},
        "language": "en",
        "published": "2026-10-21",
        "name": {"en": "ArchWiki"},
        "license": "GFDL-1.3-or-later",
        "attribution": "The authors of ArchWiki. File: openZIM and Kiwix.",
        "source": "https://wiki.archlinux.org/",
        "notice": f"ArchWiki\nCopyright: the authors of https://wiki.archlinux.org/\nLicense: GNU Free Documentation License 1.3 or later\n{WIKI_NOTE}",
        "redistribution": True,
    },
    # In the English and Russian files, zimcheck reads a question mark in `#How_high_is_high?` as the start of a query. The pages exist.
    "book.wikivoyage.en": wikivoyage("en", "eng", "English", "Wikivoyage", "2026-12-12", "79a470885a0d93970c2181cdeed55915fdbb62ca9486959c60b2574371c7ee30", {"url_internal": 3}),
    "book.wikivoyage.ru": wikivoyage("ru", "rus", "русский", "Викигид", "2026-12-16", "9d7292a0d827affe89ad3022883bb8b699b57ec2829ff12e95e6d93b423e61dc", {"url_internal": 2817}),
    "book.wikivoyage.de": wikivoyage("de", "deu", "Deutsch", "Wikivoyage", "2026-10-13", "8bec5c58f10971d10e464a50a8c7cea77751f424b31cd7eabe81adaa0fc17c69"),
    # One category page is a message that the site deleted the page.
    "book.wikivoyage.fr": wikivoyage("fr", "fra", "français", "Wikivoyage", "2026-10-22", "c25c4c616f4c283508d8fea1c4b8ef9f1df8ae7d3f72354e608be97f645356ad", {"url_internal": 2}),
    "book.wikivoyage.it": wikivoyage("it", "ita", "italiano", "Wikivoyage", "2026-12-16", "9021aa73ebda76a50a907630d2037ebdfdf23d23ec801975a078a7574f9c63ef"),
    "book.wikivoyage.es": wikivoyage("es", "spa", "español", "Wikiviajes", "2026-12-16", "8198340da14ff45c41062b5c9a6ef10796f358e2bb20c7dfd6b2343668e32a92"),
    "book.wikivoyage.pl": wikivoyage("pl", "pol", "polski", "Wikipodróże", "2026-12-16", "48aa8427e13303c0e515567806d549379c332b2259aeb1b0e69535688f9fd254"),
    "book.wikivoyage.ro": wikivoyage("ro", "ron", "română", "Wikivoyage", "2026-10-31", "cff5398d80b2180800dcc8d34b9c1ce609e03190fedfe9ca1c621ad95817d904"),
    "book.wikivoyage.uk": wikivoyage("uk", "ukr", "українська", "Вікімандри", "2026-12-16", "68fe1df3886d524901cd38b3f4bdc5fbff7292f174a101a5715f3aaf98cadc8d", {"url_internal": 1}),
}


def sources_folder(name, version):
    return f"sources/{name}/{version}"


def filled(text, name, version):
    return text.replace("{sources}", SERVER + sources_folder(name, version))


def manifest(name, version):
    book = BOOKS[name]
    return {
        "format": 1,
        "id": name,
        "type": "book",
        "version": version,
        # This version has the reader and the texts of the licenses.
        "minimumApp": "0.10.0",
        "name": book["name"],
        "published": book["published"],
        "languages": [book["language"]],
        "license": book["license"],
        "attribution": filled(book["attribution"], name, version),
        "source": book["source"],
    } | ({"redistribution": True} if book["redistribution"] else {})


def has_hash(path, sha256):
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest() == sha256


def get(address, sha256, target):
    """Keeps a correct file, continues an interrupted one and refuses a changed one."""
    if target.exists() and has_hash(target, sha256):
        return
    part = target.with_name(target.name + ".part")
    command = ["curl", "-fL", "--no-progress-meter", "--proto", "=https", "--proto-redir", "=https", "--connect-timeout", "20", "--retry", "3", "-C", "-", "-o", part, address]
    # 33: the server cannot continue a file, for example an archive that GitHub makes on request. Start from the first byte.
    if part.exists() and subprocess.run(command).returncode == 33:
        part.unlink()
    if not part.exists() or not has_hash(part, sha256):
        subprocess.run(command, check=True)
    if not has_hash(part, sha256):
        part.unlink()
        raise ValueError(f"{address} does not have the expected hash")
    part.rename(target)


def check_report(name, report):
    """Every check must run. Only the recorded links can be wrong."""
    needed = {"checksum", "integrity", "empty", "metadata", "favicon", "main_page", "redundant", "url_internal", "url_external"}
    if missing := needed - set(report["checks"]):
        raise ValueError(f"zimcheck did not run: {', '.join(sorted(missing))}")
    faults = collections.Counter(log["check"] for log in report["logs"] if log["level"] == "ERROR")
    if dict(faults) != BOOKS[name]["faults"] or report["status"] != (not faults):
        raise ValueError(f"{name}: zimcheck found {dict(faults)}, expected {BOOKS[name]['faults']}")


def check(name, path, tools):
    run = subprocess.run([tools / "zimcheck", "-A", "-J", path], capture_output=True, text=True)
    # zimcheck ends with 1 if it finds a fault, and it can write other lines before the report.
    check_report(name, json.loads(run.stdout[run.stdout.index("{"):]))
    for key, value in (("Date", BOOKS[name]["published"]), ("Language", BOOKS[name]["zim_language"])):
        found = subprocess.run([tools / "zimdump", "show", "--ns=M", f"--url={key}", path], capture_output=True, text=True, check=True).stdout.strip()
        if found != value:
            raise ValueError(f"{name}: the file has {key} {found}, expected {value}")


def build(output, downloads, tools, name, version):
    """The folder of a package appears only when it is complete."""
    book, target, sources = BOOKS[name], output / name, output / sources_folder(name, version)
    if target.exists():
        if json.loads((target / "manifest.json").read_text()) != manifest(name, version):
            raise FileExistsError(f"{target} exists with another manifest")
        print(name, "is complete")
        return
    zim = downloads / Path(book["path"]).name
    get(KIWIX + book["path"], book["sha256"], zim)
    check(name, zim, tools)
    license_file = downloads / f"LICENSE-{book['license']}.txt"
    get(*LICENSES[book["license"]], license_file)
    for file, (address, sha256) in book.get("sources", {}).items():
        get(address, sha256, downloads / file)

    part = output / f".{name}.part"
    shutil.rmtree(part, ignore_errors=True)
    (part / "files").mkdir(parents=True)
    notice = filled(book["notice"], name, version) + "\n"
    shutil.copyfile(zim, part / "files/book.zim")
    shutil.copyfile(license_file, part / "files/LICENSE.txt")
    (part / "files/NOTICE.txt").write_text(notice)
    (part / "manifest.json").write_text(json.dumps(manifest(name, version), ensure_ascii=False, indent=2) + "\n")
    if "sources" in book:
        copy = output / f".{name}.sources.part"
        # Without the package, this folder is the rest of an interrupted run.
        for folder in (copy, sources):
            shutil.rmtree(folder, ignore_errors=True)
        copy.mkdir()
        for file in book["sources"]:
            shutil.copyfile(downloads / file, copy / file)
        shutil.copyfile(license_file, copy / "COPYING")
        (copy / "NOTICE.txt").write_text(notice)
        sources.parent.mkdir(parents=True, exist_ok=True)
        copy.rename(sources)
    part.rename(target)
    print(name, sum(file.stat().st_size for file in (target / "files").iterdir()), "bytes")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="the folder for the packages, outside the repository")
    parser.add_argument("books", nargs="*", metavar="book", help=f"all books, or some of: {', '.join(BOOKS)}")
    parser.add_argument("--downloads", type=Path, required=True, help="the folder for the downloaded files")
    parser.add_argument("--tools", type=Path, required=True, help="the folder with zimcheck and zimdump of zim-tools 3.8.0")
    parser.add_argument("--version", type=int, default=1, help="the version of the packages")
    options = parser.parse_args()
    if unknown := set(options.books) - set(BOOKS):
        parser.error(f"unknown book: {', '.join(sorted(unknown))}")
    for folder in (options.output, options.downloads):
        folder.mkdir(parents=True, exist_ok=True)
    for name in options.books or BOOKS:
        build(options.output, options.downloads, options.tools, name, options.version)


if __name__ == "__main__":
    main()
