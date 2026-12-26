// Writes LuchinaTests/Fixtures/manual.zim, a small synthetic software manual for the tests. Its text has the license of the project.
// The pages have the structure of the DevDocs books: a list that needs a script, code blocks, tables and only a title index.
// It uses the simulator part of CoreKiwix that scripts/fetch-corekiwix.sh keeps, so it runs in a started simulator:
//   xcrun -sdk iphonesimulator clang++ -std=c++20 -target arm64-apple-ios27.0-simulator -I .build/CoreKiwix.xcframework/ios-arm64-simulator/Headers \
//     scripts/manual-fixture.cpp .build/CoreKiwix.xcframework/ios-arm64-simulator/merged.a -framework CoreFoundation -o .build/make-manual
//   xcrun simctl spawn booted "$PWD/.build/make-manual" "$PWD/LuchinaTests/Fixtures/manual.zim"
// With the argument "text" after the path, the book also has a text index.
#include <string>
#include <zim/writer/creator.h>
#include <zim/writer/item.h>

using namespace zim::writer;

static std::string page(const std::string &title, const std::string &body) {
    return "<!doctype html><html lang=\"en\" class=\"_theme-default\"><head><meta charset=\"utf-8\"><title>" + title
        + "</title><link rel=\"stylesheet\" href=\"./application.css\"></head><body><div class=\"_app\"><devdocs-navbar></devdocs-navbar>"
          "<div class=\"_container\"><main class=\"_content\"><div class=\"_page\"><h1>" + title + "</h1>" + body
        + "</div></main></div></div><script src=\"./index.js\"></script></body></html>";
}

int main(int count, char **arguments) {
    Creator creator;
    creator.configIndexing(count > 2, "eng").configNbWorkers(1);
    creator.setMainPath("index");
    creator.startZimCreation(arguments[1]);
    const auto add = [&](const std::string &path, const std::string &title, const std::string &body) {
        creator.addItem(StringItem::create(path, "text/html", title, Hints{{FRONT_ARTICLE, 1}}, page(title, body)));
    };
    add("index", "Synthetic Documentation", "<p>An invented manual to test the app.</p><ul><li><a href=\"./sample-rebase\">sample-rebase</a></li>"
        "<li><a href=\"./os.path#join\">os.path</a></li><li><a href=\"https://example.com/manual\">Outside address</a></li></ul>");
    add("sample-rebase", "sample-rebase", "<p>Move commits to another base with <code>--onto</code>.</p>"
        "<pre data-language=\"shell\">git rebase --onto main topic\n    # A long line that must stay on one line and scroll to the side: --option=value --another-option=another-value\ngit log --oneline</pre>"
        "<p>See <a href=\"./os.path#join\">os.path</a>.</p>"
        "<table><tr><th>Option</th><th>Effect</th><th>Default</th><th>Example</th></tr><tr><td><code>--onto</code></td><td>Selects_the_new_base</td>"
        "<td>the_upstream_branch</td><td>--onto_main_topic_feature</td></tr></table>");
    add("sample-commit", "sample-commit", "<p>Record a change.</p><pre>git commit -m \"text\"</pre>");
    add("os.path", "os.path", "<p>Work with file names.</p><pre>import os.path\nos.path.getsize(\"file\")</pre><p style=\"height: 60em\"></p><h2 id=\"join\">os.path.join()</h2><pre>os.path.join(\"a\", \"b\")</pre>");
    add("pathlib", "pathlib.Path", "<p>A class for paths. The name Path has a capital letter.</p>");
    add("cplusplus", "C++", "<p>A language with operators such as <code>-&gt;</code>.</p>");
    creator.addItem(StringItem::create("application.css", "text/css", "", Hints{},
        "html { height: 100%; background: #fff } body { height: 100%; margin: 0; overflow: auto; background: #fff; color: #333; font-family: system-ui }"
        "body, ._app, ._container, ._content { margin: 0; padding: 0; height: initial } ._app { position: relative; height: 100%; overflow: hidden }"
        "._container { position: relative; height: 100%; margin-left: 16rem } ._content { position: relative; height: 100%; overflow-y: scroll; padding: 1rem }"
        "pre, code { font-family: ui-monospace, monospace; font-size: .8rem } table { display: inline-block; overflow-x: auto; max-width: 100% }"));
    creator.addItem(StringItem::create("index.js", "text/javascript", "", Hints{}, "document.title = 'script'"));
    creator.addMetadata("Title", "Synthetic Documentation");
    creator.addMetadata("Language", "eng");
    creator.addMetadata("Date", "2026-12-26");
    creator.finishZimCreation();
}
