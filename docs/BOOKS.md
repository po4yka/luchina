# Books

The offline library shows reference books in the ZIM format of Kiwix. It is in Now → Tools → Books. The user selects a set of books, downloads it and later reads and searches it without internet. It works with a locked plan.

Books are reference material. Luchina has not reviewed them. Each screen of the library says this and tells the user never to use a book to calculate a dose. Books are not in Urgent, and no calculation of the app reads them.

**No book is available now.** Books use the [package format](PACKAGES.md), which has no production key and no server. The Books screen says this.

## Books and packages

A book is a package of the type `book` with one `.zim` file. The format did not need a change.

| Point | Decision |
| --- | --- |
| Source of the list | The signed catalog of Luchina. The app does not read the Kiwix catalog. |
| Files | The owner copies a book from Kiwix to the package server and signs its manifest. |
| Reason | The Kiwix catalog has no signature that the app can check. If the app read it, a changed server could supply any content to an app for emergencies. The rules for signatures, withdrawal and versions stay the same for all packages. |
| Cost | The owner must publish each new edition. Storage has a [low price](PACKAGES.md#recommended-hosting) and transfer is free. |
| Alternative | The server could answer with a redirect to a Kiwix mirror, because the hash in the manifest protects the content. Kiwix deletes earlier editions, so a signed manifest would stop working after some months. Use this only for books that are too large for the server. |

The ID of a book is `book.<topic>.<language>` with an optional edition, for example `book.wikivoyage.ru` or `book.wikipedia.ru.top-mini`. The suggestion reads the topic from it. `languages` is optional in the package format, but a book needs it: the app does not show a book without a language. Use the two-letter code. `published` is the date of the ZIM file. `license`, `attribution` and `source` are the values that the user sees before the download.

### Prepare a book

1. Download the ZIM file and its `.sha256` file from Kiwix. Compare the hash.
2. Run `zimcheck` from [zim-tools](https://github.com/openzim/zim-tools). Do not publish a file with an error.
3. Open the book in the app from a test server. Read some pages without scripts, search in its language and check its license.
4. Sign the package as [Packages](PACKAGES.md#create-a-key-and-sign) describes.

## Suggested set

The user selects the language of the books and a storage limit from 1 to 100 GB. The language is independent of the interface. It starts with the interface language, then English. [BookSet](../Luchina/Data/Books/BookSet.swift) first takes the smallest edition of each topic that fits. Then it uses the rest of the storage for larger editions. The order of the topics is `wikimed`, `wikivoyage`, `medlineplus`, `ifixit`, then all others, and `wikipedia` is last. The limit includes the books that are on the iPhone or in the download. The app does not suggest a topic that the user already has in the same language. The user can change each item. The screen shows the size, date, language, license and source of each book, the total size and the free space. The download button is off if the set does not leave 200 MB free. The package manager checks the space again and uses only Wi-Fi unless the user permits mobile data.

## Evaluated books

The sizes are from the [Kiwix catalog](https://library.kiwix.org) on 26 December 2026. This is a check of the catalog data. Only the Russian Wikivoyage was opened in the app.

| Book | Languages of the interface | Size without pictures | Result |
| --- | --- | --- | --- |
| WikiMed, the medical part of Wikipedia | English, German, French, Italian, Russian, Spanish, Ukrainian | 1 GB in English, 94–321 MB in the others | Select. The Ukrainian edition has no index for the search in the text. |
| Wikivoyage | English, German, French, Italian, Polish, Russian, Spanish, Ukrainian | 12–279 MB | Select. The first book to publish. |
| MedlinePlus | English, Spanish | 1.8–1.9 GB with pictures | Check first. The edition is from about two years ago, and the site has content of other owners. |
| iFixit | English, German, Italian, Russian and others | 3.6–4.3 GB with pictures | Check first. CC BY-NC-SA does not permit commercial use. The German, Italian and Russian editions have no index for the search in the text. |
| Wikipedia, selected articles | German, Italian, Polish, Russian, Ukrainian, Georgian | 0.1–0.2 GB for introductions, 0.4–1.3 GB for full text | Select. It is the only group with a Georgian book. |
| Wikipedia, all articles | All nine | 0.4–14 GB for introductions, 1–53 GB for full text | Offer for large storage limits. |

## Reader

- **Library** — [BookReader](../Luchina/Data/Books/BookReader.swift) is the only interface to a book. Only it uses [ZimArchive](../Luchina/Data/Books/ZimArchive.h), and only `ZimArchive.mm` uses CoreKiwix. To remove the library, replace these files. The app links libzim, Xapian, ICU, Zstandard, zlib and liblzma from CoreKiwix. It does not link the server or the download code of libkiwix.
- **Build** — [fetch-corekiwix.sh](../scripts/fetch-corekiwix.sh) downloads CoreKiwix 15.0.0, compares a fixed SHA-256 hash and keeps the parts for iPhone and the ARM64 simulator in `.build/`. XcodeGen runs it before it writes the project. A build without internet works after the first download.
- **Search** — The app searches the title index and the text index of the book. Titles come first. The text index knows the word forms of its language. A book without a text index says that only titles are searched.
- **Text size** — Pages follow the text size of iOS. The app sets the CSS `zoom` of the page and gives a page without a viewport the width of the iPhone. With large text, a wide table scrolls horizontally.
- **Private data** — The app does not save the reading history, the search text or the position. The web view keeps its data in memory only. The library closes when the app goes to the background. After an update of an open book, the reader opens the new edition at the same page.

## Untrusted content

A signature proves the origin of a book and not that its content is safe.

| Risk | Protection |
| --- | --- |
| A page asks for content from the network | The web view gets each page through the scheme `book:` with a content policy that permits only the same book. The navigation check cancels each other address. WebKit connects to a site for `preconnect` and for a tap on a link before these checks, and it does not use the proxy. A rule list blocks the first, and a script of the app stops the second. As one more barrier, the proxy of the web view is a closed port of the iPhone. |
| A script in a page | Scripts of a page are off for all books. Only two short scripts of the app run, for the text size and for links. A book that needs scripts is not suitable for the catalog. |
| A link to a site | The app shows the address as text. The user can copy it. A long press does not drag the address. If the user selects text, the menu of iOS offers Look Up, Translate and Share. These functions belong to iOS and can use the network. |
| Another file format | The reader shows only HTML, plain text, images and PDF. It refuses the other formats that the web view can open, for example web archives and Office files. |
| A damaged file | The library reports an error, and the app shows it. A page that is damaged or larger than 64 MB is not shown. |
| A damaged search index | Xapian can search without an end in a damaged index. The search has its own queue and opens the file separately, so pages and other books still open. After 10 seconds the app says that the search does not work correctly. It says the same after an error of the library. A search without an end uses processor time until the app ends, but one book never has more than one. |
| An error in the memory handling of the library | The library is C++ code in the process of the app. An error can end the app. Xapian did this with a search index that had random damage at its start. Only a search opens the index, so the user can still read the pages after a new start. The signature, the hash and `zimcheck` reduce this risk. They do not remove it. |

## Limits

- The app does not show a page larger than 64 MB. The library can still unpack a larger block of a damaged book in memory, and iOS can then end the app.
- The keyboard of iOS can learn words from the search. The app has no control of this.

## Checks

[BookTests](../LuchinaTests/BookTests.swift) and [BookFlowTests](../LuchinaUITests/BookFlowTests.swift) use a synthetic Russian book of 61 KB. [book-fixture.cpp](../scripts/book-fixture.cpp) writes it. One test opens a page with many network addresses in a usual web view and in the reader. The local server gets requests from the first one and no connection from the second one.

Two tests need files that are not in the repository. The [openZIM test files](https://github.com/openzim/zim-testing-suite) have no license that permits a copy here.

```sh
TEST_RUNNER_ZIM_TEST_DATA=/path/to/zim-testing-suite TEST_RUNNER_ZIM_BOOK=/path/to/wikivoyage_ru_all_nopic.zim \
  xcodebuild -project Luchina.xcodeproj -scheme Luchina -destination 'platform=iOS Simulator,name=iPhone 17e,OS=27.3' \
  -derivedDataPath .build/DerivedData -only-testing:LuchinaTests/BookReaderTests test
```

Results of 26 December 2026 in the iPhone 17e simulator with iOS 27.3:

| Check | Result |
| --- | --- |
| Russian Wikivoyage, 121.9 MB | It opened in 0.02 s. The slowest of six Russian searches took 0.01 s. Searches found other word forms. |
| Memory of the app | 55.7 MB before, 55.8 MB after the book opened, 79.0 MB after 127 pages and 11 searches. This does not include the web page process of iOS. |
| 74 openZIM test files | The app refused 52. It opened the other files and read them without a crash. |
| App size, Release for iPhone, not signed | 20.3 MB before, 34.1 MB with the library. The compressed size increased from 9.2 MB to 15.2 MB. |

On a Mac, the same library code read 4,500 files with random damage without a crash. In a further series, a damaged search index caused a search without an end, as the table above describes. In the simulator, 1,693 files with one changed byte in the text index gave one search without an end and no crash. During that search, a second book opened and found its pages. Damage at the start of an index ended the app.

A review with real taps, long presses and drags in the simulator found no connection and no DNS request from a page. It included links, `dns-prefetch`, a video playlist with network addresses, a PDF with a link, SVG, XML and nested frames.

Not checked: a physical iPhone, a book larger than 122 MB, a book in another language than Russian, and VoiceOver by hand.
