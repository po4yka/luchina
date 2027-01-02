# Text format

Guide steps can contain a small part of Markdown. This document is the contract for the app, the verifier, the translations and the content. [text-format.json](../scripts/tests/text-format.json) has the shared examples. The Swift tests and the script tests must read this file. If the code and this document are different, change both in the same pull request.

## Where markup is permitted

- `steps[].text` and `steps[].regional.<code>.text` of a guide, in all languages.
- The note of a ready-made checklist, the cards of the shelter and the emergency instructions of a region, after their screens use the same view.

All other fields are plain text: `title`, `scope`, `terms`, `speech`, labels, warnings, timer texts and search phrases. Interface strings are also plain.

A text without markup stays as it is, including its line breaks. The app must not parse it. A text is marked up if it contains `*`, `[`, `|` or a line that starts with `- `, `1. ` or `> `.

## Syntax

Put an empty line between two blocks. In a text with markup, a paragraph has no single line break.

| Element | Markup | Rule |
| --- | --- | --- |
| Bold | `**text**` | The key action, a prohibition or a limit. |
| Italic | `*text*` | A term or a contrast. |
| Underline | `^[text](style: 'underline')` | Rare, because a reader can think that it is a link. |
| List | `- text` | Items without an order. |
| Steps | `1. text` | Only if the order is important. Write `1.` for each item. The app shows the numbers. |
| Nested list | Indent 2 spaces below `- ` and 3 spaces below `1. ` | At most two levels. |
| Callout | `> [!WARNING]`, then lines that start with `> ` | The kinds are `WARNING`, `DONT`, `TIP` and `NOTE`. The content is paragraphs and lists. It must be complete and safe without the title, because search, answers and the list of earlier steps show the plain text: write `Do not use ice`, not only `ice`. |
| Table | A table with a header row and a divider of `---` cells | 2 to 4 columns. The first column names the row. Each row has all cells, and no cell is empty. |
| Picture | `![](Name)` in a block of its own | `Name` is in `illustrations` of the step. |
| Symbol | `![](symbol:drop)` in a text | An SF Symbol. It is decorative, so the text must be complete without it. |

Bold, italic, underline, symbols and values such as `{cooling}` can be in paragraphs, items, callouts and cells. Marks do not nest: one part of a text has at most one of bold, italic and underline. Put a space or a word between a bold part and an italic part. A symbol can be in a mark, but a mark needs a word. Put a space or a word between two symbols. Do not put a space or a no-break space directly inside a mark. A mark that touches a letter outside must not have a punctuation mark at that end inside, because Markdown then shows the signs: write `**“Leave”** now`, not `**“Leave”**now`. The same rule applies to a sign such as `°` or `€` outside the mark: write `{heat} °C` without a mark, not `**{heat}**°C`. The app reads the markup first and then puts in the values, so a value at the start of a line cannot become a list marker. A mark must not split the name of a value.

The verifier rejects all other syntax: HTML, headings, links, web and mail addresses, code, escapes with a backslash, `_`, `~`, `<`, `>` and entities such as `&amp;` in a text, a callout or table in a list, a table, picture or callout in a callout, an unknown callout kind, an unclosed mark, two adjacent lists of the same kind, a line with outer spaces and more than one empty line between two blocks. Only the spaces around the cells of a table can be different. The number in the marker `1.` is the only number that a text can contain, and a sign such as `½` is also a number. This rule includes the names of pictures and symbols.

## Plain text

Search, answers, scenes, the names of linked cards, App Intents and the speech use the plain text. Only the view of the step uses the markup.

1. Remove the marks, the list markers, the callout line, the table divider, the pictures and the symbols. Put one space in place of each group of spaces, because a symbol leaves two.
2. Put each paragraph, item and table row on its own line. Put `, ` between the cells of a row.

The **wording** is the plain text with one space in place of each group of white space. For a text without markup, the wording comes from the text itself.

`blocks` in the shared examples names each block. A list shows its number of items and its nested lists, and a table shows `rows x columns` without the header: `table(2x3)` has two rows and three columns.

The speech reads the plain text with a pause after each line. It reads the title of a callout before its content. A step with a table needs its own `speech`, because a table is not clear as a sequence of words. A regional text has no `speech`, so it cannot have a table. A picture is not read aloud.

## Pictures

`illustrations` is a list. Each entry has `name`, `label` and `sha256`. In a text with markup, each picture of the step appears exactly one time, in each language. A text without markup does not place its pictures, so the app shows them after the text. A regional text shows a picture only if it places the picture. The label is the caption and the description for VoiceOver. A picture contains no words, because the app has 28 languages, and it must be clear in the light and the dark appearance. An update package can use only the pictures of the app.

## View

- The first block of a step is the first action. It keeps the large font and comes before all other blocks. Never put a picture, a table or a callout of the kind `TIP` or `NOTE` before it.
- A callout has a symbol, a title in the language of the guide and a color. The color is never the only sign. In a discreet guide, callouts have a neutral color.
- Each block is one element for VoiceOver, but each row of a table is an element of its own. A list tells the position of each item, and a row tells the column of each cell. The step number, the scope and the focus are on the first block. In a text with markup, VoiceOver uses the blocks and not the field `speech`.
- At accessibility sizes, each table row becomes a card with the column names.
- A tap on a table row shows its values in large text. A table with more than eight rows also has sorting and a filter. All values are visible without a tap.

## Review

A change of the markup keeps the checks of the wording and the translations valid if the wording of each language is the same. The markup needs its own check, because emphasis, numbering or a split can change the meaning.

- **Wording** — The checks in `checks` count for the current wording of the guide, its values, sources, routes and the interface text around it.
- **Markup** — A guide with markup also needs checks in `formatting` by models from two vendors. They count for the exact current file, so check the markup after the codes are current. They compare the first action, the order, the conditions, the limits and the negations with the same text without markup, in English and Russian. A model check is not a professional or human review.
- **Translations** — Each language has the same blocks in the same order as English: the same kinds, number of items, levels, rows, columns, pictures and symbols. It has the same number of bold, italic and underlined parts.

A new table, a changed word or a changed order changes the wording. Then the full [content review](GUIDES.md#content-review) and the translations are necessary.

An earlier app shows the marks as text. A package with markup must set `minimumApp` to the first version that reads this format.
