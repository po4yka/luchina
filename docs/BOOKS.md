# Books

The offline library shows reference books in the ZIM format of Kiwix. It is in Now → Tools → Books. The user selects a set of books, downloads it and later reads and searches it without internet. It works with a locked plan.

Books are reference material. Luchina has not reviewed them. Each screen of the library says this and tells the user never to use a book to calculate a dose. Books are not in Urgent, and no calculation of the app reads them.

**No book is available now.** The [first set](#first-set) is ready, but the owner has not signed and published it. The [server](PACKAGES.md#hosting) has no book.

## Books and packages

A book is a package of the type `book` with one `.zim` file, the text of its license in `LICENSE.txt` and a notice in `NOTICE.txt`. The notice names the owners of the copyright and who changed the format. The app shows the two texts in **About this book**, also without internet. The format did not need a change.

| Point | Decision |
| --- | --- |
| Source of the list | The signed catalog of Luchina. The app does not read the Kiwix catalog. |
| Files | The owner copies a book from Kiwix to the package server and signs its manifest. |
| Reason | The Kiwix catalog has no signature that the app can check. If the app read it, a changed server could supply any content to an app for emergencies. The rules for signatures, withdrawal and versions stay the same for all packages. |
| Cost | The owner must publish each new edition. Storage and transfer are [free](PACKAGES.md#hosting), without a guarantee. |
| Alternative | The server could answer with a redirect to a Kiwix mirror, because the hash in the manifest protects the content. Kiwix deletes earlier editions, so a signed manifest would stop working after some months. Use this only for books that are too large for the server. |

The ID of a book is `book.<topic>.<language>` with an optional edition, for example `book.wikivoyage.ru` or `book.wikipedia.ru.top-mini`. The suggestion reads the topic from it. `languages` is optional in the package format, but a book needs it: the app does not show a book without a language. Use the two-letter code. The topic of a software manual starts with `manual-`, for example `book.manual-git.en`. `published` is the date of the ZIM file. `license`, `attribution` and `source` are the values that the user sees before the download.

### Prepare a book

[build-books.py](../scripts/build-books.py) makes the packages. It needs Python 3.11 or later, and `zimcheck` and `zimdump` from [zim-tools](https://download.openzim.org/release/zim-tools/) 3.8.0. The folders must be outside the repository. The tool signs and publishes nothing.

```sh
python3 scripts/build-books.py <packages> --downloads <downloads> --tools <zim-tools>
```

For each book, the tool does these steps. It stops at the first fault, and the folder of a package appears only when it is complete. Start the same command again to continue. The tool keeps the complete packages.

1. Download the ZIM file from Kiwix and compare its SHA-256 hash with the hash in the tool. A second start continues an interrupted download.
2. Run all checks of `zimcheck`. Only links to pages or pictures that the book does not contain can be wrong, and their number must be the number in the tool. The app shows a message for such a page.
3. Compare the date and the language in the file with the manifest.
4. Download the text of the license and compare its hash.
5. Write `<packages>/<id>/files/`, `<packages>/<id>/manifest.json` and, for a book under the GPL, `<packages>/sources/<id>/<version>/`.

To add a book or a new edition:

1. Put the path, the hash from the `.sha256` file of Kiwix and the date in `BOOKS`. Set the license, the attribution and the notice from the pages of the source and from the pages in the file.
2. Run the tool. If `zimcheck` reports links, read each one before you record the number.
3. Set `redistribution` to `True` only if the license permits a copy for another person and the package has all that the license requires. Without it, the user cannot [share](SHARING.md#share-nearby) the book.
4. Sign the packages with a temporary key and open each book in the simulator. See [Checks](#checks).

Kiwix deletes earlier editions. Keep the folder with the downloads, because a later run cannot get the same files again.

### Publish

Only the owner does this. `<key>` is the file of the production key, and `<output>` is a new empty folder.

1. Get the current catalog, so that the other packages stay in it. Stop if this command fails: without this file, the new catalog would remove all other packages from the app.

    ```sh
    curl -fL -o <output>/catalog.json https://huggingface.co/datasets/po4yka/luchina-packages/resolve/main/catalog.json
    ```

2. Sign each package.

    ```sh
    for book in <packages>/book.*; do ./scripts/package.sh sign <key> "$book/manifest.json" "$book/files" <output> || break; done
    ```

3. Check the signatures and the files of the books with the public key from [PackageTrust](../Luchina/Data/Packages/PackageTrust.swift).

    ```sh
    ./scripts/package.sh verify <public key> <output> $(basename -a <packages>/book.*)
    ```

4. Upload the source text of the Git manual first. It must be on the server before the book.

    ```sh
    hf upload po4yka/luchina-packages <packages>/sources sources --repo-type dataset
    ```

5. Count the packages. The number must be the number on the server and the new books, 87 for the first set on 1 January 2027.

    ```sh
    python3 -c 'import json, sys; print(len(json.load(open(sys.argv[1]))["packages"]))' <output>/catalog.json
    ```

6. Upload the books, and the catalog last. An app that reads the new catalog then finds all files.

    ```sh
    hf upload po4yka/luchina-packages <output> . --repo-type dataset --exclude catalog.json
    hf upload po4yka/luchina-packages <output>/catalog.json catalog.json --repo-type dataset
    ```

7. Add the [section about the books](../scripts/hugging-face/books.md) to the `README.md` of the dataset. Download one book in the app. Then correct the statements about the books in this file, the [README](../README.md), [Packages](PACKAGES.md) and the [roadmap](ROADMAP.md).

If another package was published after step 1, start again from step 1.

## First set

The files were downloaded on 1 January 2027, and their hashes agree with the hashes of Kiwix. The size is the size of the package with the two texts.

| Package | Content | Date | Size in bytes | License | `zimcheck` |
| --- | --- | --- | --- | --- | --- |
| `book.manual-git.en` | Git 2.98 | 2026-12-31 | 1,645,177 | GPL-2.0-only | No fault |
| `book.manual-python.en` | Python 3.15 | 2026-10-31 | 4,789,824 | PSF-2.0 | 27 links to examples and pictures of docs.python.org |
| `book.manual-bash.en` | Bash 5.3 | 2026-10-05 | 595,492 | GFDL-1.3-or-later | No fault |
| `book.manual-linux.en` | ArchWiki | 2026-10-21 | 38,334,242 | GFDL-1.3-or-later | 104 links to missing pages |
| `book.wikivoyage.en` | Wikivoyage in English without pictures | 2026-12-12 | 278,598,553 | CC-BY-SA-4.0 | 3 false reports |
| `book.wikivoyage.ru` | Викигид without pictures | 2026-12-16 | 121,969,976 | CC-BY-SA-4.0 | 2,817 false reports |
| `book.wikivoyage.de` | Wikivoyage in German without pictures | 2026-10-13 | 217,213,091 | CC-BY-SA-4.0 | No fault |
| `book.wikivoyage.fr` | Wikivoyage in French without pictures | 2026-10-22 | 68,417,508 | CC-BY-SA-4.0 | 2 links on a page that the site deleted |
| `book.wikivoyage.it` | Wikivoyage in Italian without pictures | 2026-12-16 | 120,858,445 | CC-BY-SA-4.0 | No fault |
| `book.wikivoyage.es` | Wikiviajes without pictures | 2026-12-16 | 48,036,361 | CC-BY-SA-4.0 | No fault |
| `book.wikivoyage.pl` | Wikipodróże without pictures | 2026-12-16 | 51,415,440 | CC-BY-SA-4.0 | No fault |
| `book.wikivoyage.ro` | Wikivoyage in Romanian without pictures | 2026-10-31 | 3,044,105 | CC-BY-SA-4.0 | No fault |
| `book.wikivoyage.uk` | Вікімандри without pictures | 2026-12-16 | 12,329,761 | CC-BY-SA-4.0 | 1 false report |

A false report is a link to a part of a page with a question mark in its name, such as `#How_high_is_high?`. `zimcheck` reads the question mark as the start of a query. The page is in the file.

The set has 967,247,975 bytes. The user downloads only the selected books. The source text of the Git manual has 12.6 MB more on the server. The app does not download it.

The set has no medical book and no repair manual. Each next step needs another download:

| Next books | Size | Open |
| --- | --- | --- |
| WikiMed without pictures, and the introductions in English | 94–321 MB, 1 GB in English, 174 MB for the introductions | The download and the checks of the files. The app shows that the book is not reviewed. |
| MedlinePlus in English and Spanish | 1.9 and 1.8 GB | The editions are from January 2025 and December 2024. Do not publish health information of this age. Wait for a new edition. |
| iFixit | 3.6–4.3 GB | The license does not permit commercial use, and only the English edition has an index for the text. |

## Suggested set

The user selects the language of the books and a storage limit from 1 to 100 GB. The language is independent of the interface. It starts with the interface language, then English. [BookSet](../Luchina/Data/Books/BookSet.swift) first takes the smallest edition of each topic that fits. Then it uses the rest of the storage for larger editions. The order of the topics is `wikimed`, `wikivoyage`, `medlineplus`, `ifixit`, then all others, and `wikipedia` is after them. The limit includes the books that are on the iPhone or in the download. The app does not suggest a topic that the user already has in the same language. The user can change each item. The screen shows the size, date, language, license and source of each book, the total size and the free space. The download button is off if the set does not leave 200 MB free. The package manager checks the space again and uses only Wi-Fi unless the user permits mobile data.

## Software manuals

A manual for programming or for the administration of computers does not help in an emergency. So the catalog keeps manuals apart from the reference books. The app recognizes them by the topic in the ID, and the package format did not change.

- The screen for the selection does not show manuals, and the suggested set does not include them. If the catalog has manuals, the user can turn on **Software manuals**. Then the manuals in the selected language are visible, and the suggestion gives them only the space that the other books leave. The switch does not change the books that the user selected.
- Most manuals exist only in English. If there is no manual in the selected language, the screen tells the user to change the language of the books.
- The library shows the installed manuals in their own section. The size, date, language, license and source are visible as for the other books.
- Offline packages is the technical list of all packages. It also shows the manuals, but it suggests nothing.

### Selected manuals

The data is from the [Kiwix catalog](https://library.kiwix.org) and from the files on 1 January 2027. The licenses are from the sources that the table names and from the pages in the files.

| Manual | ID | Language | Date | Size | Index for the text | License | Reason |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Git, `devdocs_en_git` | `book.manual-git.en` | English | 2026-12-31 | 1.6 MB | Yes | GPL-2.0-only, [stated by Git](https://github.com/git/git/blob/master/COPYING) and [by DevDocs](https://github.com/freeCodeCamp/devdocs/blob/main/lib/docs/scrapers/git.rb) | The full reference of all commands |
| Python, `devdocs_en_python` | `book.manual-python.en` | English | 2026-10-31 | 4.8 MB | Yes | [PSF-2.0](https://docs.python.org/3/license.html), code examples also 0BSD | The language and its standard library |
| Bash, `devdocs_en_bash` | `book.manual-bash.en` | English | 2026-10-05 | 0.6 MB | Yes | [GFDL-1.3-or-later](https://www.gnu.org/software/bash/manual/html_node/index.html) | The shell of most Linux systems |
| ArchWiki, `archlinux_en_all_maxi` | `book.manual-linux.en` | English | 2026-10-21 | 38.3 MB | Yes | [GFDL-1.3-or-later](https://wiki.archlinux.org/title/ArchWiki:Copyrights) | The best text for Linux administration for its size. Most of it applies to other distributions too. |

The four manuals need 45.3 MB together. They are in the [first set](#first-set).

The catalog gives English as the only language of ArchWiki, but the file also has translations: 665 pages in Russian, 657 in Spanish, 290 in French, 165 in Polish, 129 in Italian and 110 in Ukrainian. A package has one language, so the app shows this manual only with the English books.

The next candidates are larger. They need a check with the real file first, because they use another page format:

| Manual | Language | Date | Size | Index for the text | License |
| --- | --- | --- | --- | --- | --- |
| Unix & Linux Stack Exchange, `unix.stackexchange.com_en_all` | English | 2026-10-19 | 1.3 GB | Yes | [CC BY-SA 2.5, 3.0 and 4.0](https://stackoverflow.com/help/licensing) by the date of each text |
| Server Fault, `serverfault.com_en_all` | English | 2026-10-19 | 1.6 GB | Yes | The same |
| Stack Overflow in Russian, `ru.stackoverflow.com_mul_all` | Russian | 2026-10-19 | 2.7 GB | Yes | [CC BY-SA](https://ru.stackoverflow.com/help/licensing), the version by the date of each text |
| Stack Overflow in Spanish, `es.stackoverflow.com_mul_all` | Spanish | 2026-10-19 | 1.4 GB | Yes | [CC BY-SA](https://es.stackoverflow.com/help/licensing), the version by the date of each text |
| Gentoo Wiki, `gentoo_en_all_maxi` | English | 2026-07-03 | 96 MB | Yes | [CC BY-SA 4.0](https://wiki.gentoo.org). It has much of the same content as ArchWiki. |

DevDocs has 243 manuals in the catalog, all in English. The catalog says that they have no index for the text, but the files of Git, Python and Bash have one. PostgreSQL (2.6 MB), SQLite (3.5 MB), nginx (0.8 MB) and Rust (6.2 MB) have a clear license and can follow on request. The catalog has no selected manual in German, French, Italian, Polish, Ukrainian or Georgian.

### Duties of the owner for a hosted copy

These are the duties that the license texts name. A lawyer has not checked them.

- **All** — Host the file from Kiwix without a change. Put the authors, the license and the address of the original in `attribution`, `license` and `source`. Put the text of the license and the notice in the package. Do not suggest that a project supports Luchina.
- **Git, GPL-2.0-only** — The pages are a generated form of the AsciiDoc files of Git, so section 3 of the license applies. The source text is on the same server as the book, as easy to download as the book, and for as long as the book is there. A link to the site of another project is not sufficient. The folder `sources/book.manual-git.en/<version>/` has these files, and `attribution` and `NOTICE.txt` have its address:
  1. `git-2.98.0.tar.xz` from kernel.org, with the AsciiDoc files and the scripts of Git.
  2. The scripts of git-scm.com that made the pages from these files, from the commit of 21 December 2026.
  3. The source of DevDocs at the commit `caad8787ac`, and of devdocs2zim 0.2.1.
  4. `COPYING`, the text of the license, and `NOTICE.txt`.

  The version is known from three sources that agree. DevDocs updated Git to 2.98.0 in the commit of 21 December 2026, 23:36 UTC. The list of DevDocs gives the same version and time for the published pages. The ZIM file is from 31 December 2026 and names devdocs2zim 0.2.1. For a new edition, find these facts again. If the version stays unknown, do not publish the edition.

  The manifest has no `redistribution`. A copy from one iPhone to another would not have the source text, so the app does not share this book.
- **Python, PSF-2.0** — Keep the license text and the copyright notice of the Python Software Foundation.
- **Bash and ArchWiki, GFDL** — The footer of ArchWiki names version 1.3 or later. Its disclaimer page names only 1.3. Supply the license text and the copyright notices with the copy. Do not use technical protection against copies. The signature of a package does not prevent a copy.
- **Stack Exchange, CC BY-SA** — Name each author and link to the question. Check that the pages of the ZIM file do this.
- **License texts** — The file `licenses.txt` of a DevDocs book contains only the license of DevDocs itself, and the Git book does not have the text of its license. Thus each package has the text in `LICENSE.txt`. Each page of the Git, Python and Bash books names the authors, the license and the address of the original. Each page of ArchWiki and Wikivoyage names its license and links to its version on the site.

### Rejected manuals

| Manual | Reason |
| --- | --- |
| Linux man pages of DevDocs, 29.6 MB | Unclear license. The source of DevDocs has only `...` in place of the license. Each man page has its own license. |
| ManKier, 183 MB | The same problem: a collection of man pages, and no license for the collection was found. |
| Python documentation from docs.python.org, 3.8 GB | The DevDocs manual has the same reference in 4.8 MB. |
| freeCodeCamp, 11–12 MB, also in German, Spanish, Italian and Ukrainian | The [learning resources](https://github.com/freeCodeCamp/freeCodeCamp#license) have a copyright and no free license. |
| Wiki of ubuntuusers in German, 37–159 MB | The edition is from 2017, and the [license](https://ubuntuusers.de/lizenz/) CC BY-NC-SA does not permit commercial use. |
| Documentation of Ubuntu in French, 1.3 GB | The license page did not open for this check. The file is large for its topic. |
| OpenWrt, MDN and PHP, 33–588 MB | They are copies of web sites from the tool Zimit. Such pages can need scripts, and the reader runs none. PHP is from 2024. |
| Docker of DevDocs, 1.8 MB | The DevDocs source describes version 20.10 and a copyright of 2019. It is too old. |
| Alpine Linux Wiki, 3.2 MB | The site refused the check of its license. ArchWiki has more content. |
| Video courses, for example `coreyms_en_git-tutorials` | They contain videos and not a manual. |

## Evaluated books

The sizes are from the [Kiwix catalog](https://library.kiwix.org) on 1 January 2027. This is a check of the catalog data. The [first set](#first-set) lists the files that were checked.

| Book | Languages of the interface | Size without pictures | Result |
| --- | --- | --- | --- |
| WikiMed, the medical part of Wikipedia | English, German, French, Italian, Russian, Spanish, Ukrainian | 1 GB in English, 94–321 MB in the others | Select. The Ukrainian edition has no index for the search in the text. |
| Wikivoyage | English, German, French, Italian, Polish, Romanian, Russian, Spanish, Ukrainian | 3–279 MB | Select. All nine are in the first set. |
| MedlinePlus | English, Spanish | 1.8–1.9 GB with pictures | Wait for a new edition. The files are from about two years ago, and the site has content of other owners. |
| iFixit | English, German, Italian, Russian and others | 3.6–4.3 GB with pictures | Check first. CC BY-NC-SA does not permit commercial use. The German, Italian and Russian editions have no index for the search in the text. |
| Wikipedia, selected articles | German, Italian, Polish, Russian, Ukrainian, Georgian | 0.1–0.2 GB for introductions, 0.4–1.3 GB for full text | Select. It is the only group with a Georgian book. |
| Wikipedia, all articles | All nine | 0.4–14 GB for introductions, 1–53 GB for full text | Offer for large storage limits. |

## Reader

- **Library** — [BookReader](../Luchina/Data/Books/BookReader.swift) is the only interface to a book. Only it uses [ZimArchive](../Luchina/Data/Books/ZimArchive.h), and only `ZimArchive.mm` uses CoreKiwix. To remove the library, replace these files. The app links libzim, Xapian, ICU, Zstandard, zlib and liblzma from CoreKiwix. It does not link the server or the download code of libkiwix.
- **Build** — [fetch-corekiwix.sh](../scripts/fetch-corekiwix.sh) downloads CoreKiwix 15.0.0, compares a fixed SHA-256 hash and keeps the parts for iPhone and the ARM64 simulator in `.build/`. XcodeGen runs it before it writes the project. A build without internet works after the first download.
- **Search** — The app searches the title index and the text index of the book. Titles come first. The text index knows the word forms of its language. A book without a text index says that only titles are searched. In such a book, the app removes words from the end of the search until a title has all of them, so `git rebase --onto` finds the page `git-rebase`. A line above the results shows the words that the titles match. The search ignores the case and reads signs such as `.` and `+` as spaces: `Path` and `path` give the same result, `os.path` finds the title `os.path`, and `C++` finds the same titles as `C`.
- **Text size** — Pages follow the text size of iOS. The app sets the CSS `zoom` of the page and gives a page without a viewport the width of the iPhone. With large text, a wide table scrolls horizontally.
- **Code and tables** — A long line of code scrolls in its own block and does not wrap. The user can select and copy code. The pages of DevDocs keep an empty column for a list that their script shows. The reader removes this column, because it has two thirds of the width of an iPhone. The list is not available, so a user opens a page from the first page, from a link or from the search. The first pages of Git, Python and Bash on DevDocs have links to their chapters.
- **Long addresses and wide tables** — In a manual, a long address in the text wraps. A wide table scrolls in its own block and stays a table for VoiceOver. Thus the page itself does not scroll to the side.
- **Removal** — A swipe on a book in the library removes it after a confirmation. Offline packages can also remove it.
- **Dark appearance** — Most manuals have only light pages. In the dark appearance the app inverts the colors of such a page. Its pictures keep their colors and get a white background, because black lines on a transparent background would be invisible. A page that has its own dark colors, or colors in a form other than `rgb()`, does not change. The other books stay light: Wikipedia puts labels on pictures, and an inverted label on a picture that is not inverted is not readable.
- **Private data** — The app does not save the reading history, the search text or the position. The web view keeps its data in memory only. The library closes when the app goes to the background. After an update of an open book, the reader opens the new edition at the same page.

## Untrusted content

A signature proves the origin of a book and not that its content is safe.

| Risk | Protection |
| --- | --- |
| A page asks for content from the network | The web view gets each page through the scheme `book:` with a content policy that permits only the same book. The navigation check cancels each other address. WebKit connects to a site for `preconnect` and for a tap on a link before these checks, and it does not use the proxy. A rule list blocks the first, and a script of the app stops the second. As one more barrier, the proxy of the web view is a closed port of the iPhone. |
| A script in a page | Scripts of a page are off for all books. Only short scripts of the app run, for the text size, the layout, the dark appearance, links and a found passage. A book that needs scripts is not suitable for the catalog. |
| A link to a site | The app shows the address as text. The user can copy it. A long press does not drag the address. If the user selects text, the menu of iOS offers Look Up, Translate and Share. These functions belong to iOS and can use the network. |
| Another file format | The reader shows only HTML, plain text, images and PDF. It refuses the other formats that the web view can open, for example web archives and Office files. |
| A damaged file | The library reports an error, and the app shows it. A page that is damaged or larger than 64 MB is not shown. |
| A damaged search index | Xapian can search without an end in a damaged index. The search has its own queue and opens the file separately, so pages and other books still open. After 10 seconds the app says that the search does not work correctly. It says the same after an error of the library. A search without an end uses processor time until the app ends, but one book never has more than one. |
| An error in the memory handling of the library | The library is C++ code in the process of the app. An error can end the app. Xapian did this with a search index that had random damage at its start. Only a search opens the index, so the user can still read the pages after a new start. The signature, the hash and `zimcheck` reduce this risk. They do not remove it. |

## Limits

- The first pages of some Wikivoyage editions are wider than an iPhone, because the site gives them a fixed width: 824 points in Ukrainian, 474 in Polish, 443 in French and 399 in Spanish on a screen of 390 points. The user scrolls these pages to the side. The article pages in the check had the width of the screen.
- The app does not show a page larger than 64 MB. The library can still unpack a larger block of a damaged book in memory, and iOS can then end the app.
- The keyboard of iOS can learn words from the search. The app has no control of this.

## Checks

[BookTests](../LuchinaTests/BookTests.swift) and [BookFlowTests](../LuchinaUITests/BookFlowTests.swift) use a synthetic Russian book of 61 KB. [book-fixture.cpp](../scripts/book-fixture.cpp) writes it. They also use a synthetic English manual of 36 KB with the page structure of DevDocs. [manual-fixture.cpp](../scripts/manual-fixture.cpp) writes it in a simulator. The content is always the same, but each new file has another random identifier. One test opens a page with many network addresses in a usual web view and in the reader. The local server gets requests from the first one and no connection from the second one.

Four tests need files that are not in the repository. `TEST_RUNNER_ZIM_MANUAL` is the path of a real manual. The test prints the search results, checks the width of the text and has the same form as the command below. The [openZIM test files](https://github.com/openzim/zim-testing-suite) have no license that permits a copy here.

```sh
TEST_RUNNER_ZIM_TEST_DATA=/path/to/zim-testing-suite TEST_RUNNER_ZIM_BOOK=/path/to/wikivoyage_ru_all_nopic.zim \
  xcodebuild -project Luchina.xcodeproj -scheme Luchina -destination 'platform=iOS Simulator,name=iPhone 17e,OS=27.3' \
  -derivedDataPath .build/DerivedData -only-testing:LuchinaTests/BookReaderTests test
```

The fourth test installs the finished packages with all checks of the app, opens each book, searches in its language, opens up to five pages and compares the width of the pages of a manual with the screen. Sign the packages with a temporary key for it. Never use the production key for a test.

```sh
./scripts/package.sh create-key <folder>/test.key
for book in <packages>/book.*; do ./scripts/package.sh sign <folder>/test.key "$book/manifest.json" "$book/files" <test output> || break; done
TEST_RUNNER_BOOK_PACKAGES=<test output> TEST_RUNNER_BOOK_KEY=<public key> \
  xcodebuild -project Luchina.xcodeproj -scheme Luchina -destination 'platform=iOS Simulator,name=iPhone 17e,OS=27.3' \
  -derivedDataPath .build/DerivedData '-only-testing:LuchinaTests/BookBrowserTests/readsTheFinishedPackages()' test
```

[test_book_tool.py](../scripts/tests/test_book_tool.py) checks the builder without a download.

Results of 26 December 2026 in the iPhone 17e simulator with iOS 27.3:

| Check | Result |
| --- | --- |
| Russian Wikivoyage, 121.9 MB | It opened in 0.02 s. The slowest of six Russian searches took 0.01 s. Searches found other word forms. |
| Memory of the app | 55.7 MB before, 55.8 MB after the book opened, 79.0 MB after 127 pages and 11 searches. This does not include the web page process of iOS. |
| 74 openZIM test files | The app refused 52. It opened the other files and read them without a crash. |
| App size, Release for iPhone, not signed | 20.3 MB before, 34.1 MB with the library. The compressed size increased from 9.2 MB to 15.2 MB. |

On a Mac, the same library code read 4,500 files with random damage without a crash. In a further series, a damaged search index caused a search without an end, as the table above describes. In the simulator, 1,693 files with one changed byte in the text index gave one search without an end and no crash. During that search, a second book opened and found its pages. Damage at the start of an index ended the app.

A review with real taps, long presses and drags in the simulator found no connection and no DNS request from a page. It included links, `dns-prefetch`, a video playlist with network addresses, a PDF with a link, SVG, XML and nested frames.

The tests of software manuals use the synthetic manual. They check code that scrolls in its block, wide tables, links between pages, the dark appearance, the text size of 300% and a copy of code to another field. One page of the Git manual and the style of DevDocs were also read from the DevDocs site and put into a book that is not in the repository. Its text used the width of the iPhone, and the search for `git rebase --onto` found its page.

On 27 December 2026 the real files of Git, Python and ArchWiki were read in the iPhone 17e simulator. The test opened ten pages, also in the dark appearance and with a text size of 235%. The search found `git rebase --onto`, `os.path` and `systemd`. The Git and Python pages did not become wider than the screen. Some ArchWiki pages scroll to the side as a whole, because a long link or a table is wider than the screen. The text stays in the width of the screen.

On 1 January 2027 the 13 packages of the [first set](#first-set), signed with a temporary key, were installed and read in the iPhone 17e simulator with iOS 27.3. Each book has an index for the text, and a search in its language found pages. Five pages of each book opened. The pages of the four manuals were not wider than the screen.

Not checked: a physical iPhone, a download of the first set from the real server, a book larger than 279 MB, and VoiceOver by hand.
