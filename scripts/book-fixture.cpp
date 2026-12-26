// Writes LuchinaTests/Fixtures/book.zim, a small synthetic book for the tests. Its text has the license of the project.
// It needs the macOS part of the CoreKiwix archive that scripts/fetch-corekiwix.sh names:
//   clang++ -std=c++17 -I macos-arm64_x86_64/Headers scripts/book-fixture.cpp macos-arm64_x86_64/merged.a -framework CoreFoundation -o make-book
//   ./make-book LuchinaTests/Fixtures/book.zim
#include <string>
#include <zim/archive.h>
#include <zim/writer/creator.h>
#include <zim/writer/item.h>

using namespace zim::writer;

static std::string page(const std::string &title, const std::string &body) {
    return "<!doctype html><html lang=\"ru\"><head><meta charset=\"utf-8\"><title>" + title
        + "</title><link rel=\"stylesheet\" href=\"./style.css\"></head><body><h1>" + title + "</h1>" + body + "</body></html>";
}

int main(int, char **arguments) {
    Creator creator;
    creator.configIndexing(true, "rus").configNbWorkers(1);
    creator.setMainPath("index");
    creator.startZimCreation(arguments[1]);
    const auto add = [&](const std::string &path, const std::string &title, const std::string &body) {
        creator.addItem(StringItem::create(path, "text/html", title, Hints{{FRONT_ARTICLE, 1}}, page(title, body)));
    };
    add("index", "Учебная книга", "<p>Это выдуманная книга для проверки программы.</p><ul>"
        "<li><a href=\"./Горное_озеро\">Горное озеро</a></li><li><a href=\"./Старое_название\">Старое название</a></li>"
        "<li><a href=\"https://example.com/page?q=1\">Внешний адрес</a></li><li><a href=\"./Нет_страницы\">Нет страницы</a></li></ul>");
    add("Горное_озеро", "Горное озеро", "<p>Тропинка ведёт к берегу. Рядом стоят деревянные домики.</p><img src=\"./dot.svg\" alt=\"Точка\">");
    add("Старый_маяк", "Старый маяк", "<p>Смотритель зажигал фонарь каждый вечер.</p>");
    creator.addItem(StringItem::create("style.css", "text/css", "", Hints{}, "h1 { color: rgb(1, 2, 3); }"));
    creator.addItem(StringItem::create("dot.svg", "image/svg+xml", "", Hints{},
        "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"20\" height=\"20\"><circle cx=\"10\" cy=\"10\" r=\"9\"/></svg>"));
    creator.addRedirection("Старое_название", "Старое название", "Горное_озеро");
    creator.addMetadata("Title", "Учебная книга");
    creator.addMetadata("Language", "rus");
    creator.addMetadata("Date", "2026-12-26");
    creator.finishZimCreation();
}
