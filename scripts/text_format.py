"""Read the markup of guide steps. See docs/TEXT_FORMAT.md."""

import re
import string
import unicodedata
from collections import Counter
from typing import NamedTuple

MARKED = re.compile(r"[*\[|]|^(?:- |1\. |> )", re.M)
CALLOUT = re.compile(r"\[!(WARNING|DONT|TIP|NOTE)\]")
PICTURE = re.compile(r"!\[\]\(([A-Za-z]+)\)")
SYMBOL = re.compile(r"!\[\]\(symbol:([a-z]+(?:\.[a-z]+)*)\)")
MARK = re.compile(r"\^\[([^*\[\]]+)\]\(style: 'underline'\)|\*\*([^*\[\]]+)\*\*|\*([^*\[\]]+)\*")
STYLES = "underline", "bold", "italic"
FORBIDDEN = re.compile(r"[*\[\]|<>`\\~_]|&#?\w+;|://|@|(?i:www\.)")
BLOCK_START = re.compile(r"#{1,6}(?:\s|$)|[+-](?:\s|$)|[-=]+$")
ITEM = re.compile(r"( *)(- |1\. )(.+)")
VALUE = re.compile(r"\{[a-z-]+\}")
HOLDER = "\ue000"


class Text(NamedTuple):
    plain: str
    wording: str
    blocks: list
    structure: tuple
    pictures: list


class Block(NamedTuple):
    lines: list
    name: str
    structure: tuple


def require(condition, message):
    if not condition:
        raise ValueError(message)


def is_marked(text):
    return bool(MARKED.search(text))


def wording(text):
    return read(text).wording


def stable(text):
    """Return a text without markup as it is, because most of the recorded codes use these bytes."""
    return wording(text) if is_marked(text) else text


def read(text):
    """Raise ValueError if the markup is not in the contract. A text without markup has no syntax."""
    if not is_marked(text):
        return Text(text, " ".join(text.split()), ["paragraph"], ((("paragraph",),), (), ()), [])
    marks, symbols = Counter(), Counter()
    blocks = read_blocks(text, marks, symbols)
    plain = "\n".join(line for block in blocks for line in block.lines)
    require(Counter(VALUE.findall(plain)) == Counter(VALUE.findall(text)), "A mark splits a value name")
    structure = tuple(block.structure for block in blocks), tuple(sorted(marks.items())), tuple(sorted(symbols.items()))
    return Text(plain, " ".join(plain.split()), [block.name for block in blocks], structure,
                [block.structure[1] for block in blocks if block.structure[0] == "picture"])


def read_blocks(text, marks, symbols, callout=False):
    blocks = []
    for chunk in text.split("\n\n"):
        lines = chunk.split("\n")
        require(all(line.strip() for line in lines), "Put exactly one empty line between two blocks")
        require(all(line == line.rstrip() for line in lines) and lines[0] == lines[0].lstrip(), "A line has an outer space")
        if lines[0].startswith(">"):
            require(not callout, "A callout cannot contain a callout")
            block = read_callout(lines, marks, symbols)
        elif lines[0].startswith("|"):
            require(not callout, "A callout cannot contain a table")
            block = read_table(lines, marks, symbols)
        elif ITEM.match(lines[0]):
            block = read_list(lines, marks, symbols)
            require(not blocks or blocks[-1].structure[0] != block.structure[0], "Two lists of the same kind need a text between them")
        elif picture := PICTURE.fullmatch(chunk):
            require(not callout, "A callout cannot contain a picture")
            block = Block([], f"picture({picture[1]})", ("picture", picture[1]))
        else:
            require(len(lines) == 1, "A paragraph has a single line break")
            block = Block([read_line(chunk, marks, symbols)], "paragraph", ("paragraph",))
        blocks.append(block)
    return blocks


def read_callout(lines, marks, symbols):
    require(all(line == ">" or line.startswith("> ") for line in lines), "Start each line of a callout with '> '")
    kind = CALLOUT.fullmatch(lines[0][2:])
    require(kind, "A callout needs a known kind on its first line")
    require(len(lines) > 1, "A callout has no content")
    inner = read_blocks("\n".join(line[2:] for line in lines[1:]), marks, symbols, callout=True)
    return Block([line for block in inner for line in block.lines], f"callout({kind[1]})[{','.join(block.name for block in inner)}]",
                 ("callout", kind[1], tuple(block.structure for block in inner)))


def read_table(lines, marks, symbols):
    require(all(line.startswith("|") and line.endswith("|") for line in lines), "Start and end each table row with '|'")
    rows = [[cell.strip() for cell in line[1:-1].split("|")] for line in lines]
    columns = len(rows[0])
    require(2 <= columns <= 4, "A table needs 2 to 4 columns")
    require(len(rows) > 2 and rows[1] == ["---"] * columns, "A table needs a header, a divider and a row")
    require(all(len(row) == columns and all(row) for row in rows), "A table has a missing or empty cell")
    body = [", ".join(read_line(cell, marks, symbols) for cell in row) for index, row in enumerate(rows) if index != 1]
    return Block(body, f"table({len(body) - 1}x{columns})", ("table", len(body) - 1, columns))


def read_list(lines, marks, symbols):
    kinds = {"- ": "list", "1. ": "steps"}
    marker = ITEM.match(lines[0])[2]
    texts, items = [], []
    for line in lines:
        item = ITEM.fullmatch(line)
        require(item, "Start each line of a list with '- ' or '1. '")
        indent, own, text = item.groups()
        if indent:
            require(len(indent) == len(marker), "A list has a wrong indent or a third level")
            nested = items[-1]
            require(not nested or nested[0] == kinds[own], "A nested list has two kinds of markers")
            items[-1] = (kinds[own], nested[1] + 1 if nested else 1)
        else:
            require(own == marker, "A list has two kinds of markers")
            items.append(())
        texts.append(read_line(text, marks, symbols))
    nested = ",".join(f"{kind}({count})" for kind, count in filter(None, items))
    return Block(texts, f"{kinds[marker]}({len(items)})" + (f"[{nested}]" if nested else ""), (kinds[marker], tuple(items)))


def read_line(text, marks, symbols):
    """Return one line without its marks."""
    require(HOLDER not in text, "A text has a private character")
    require(text == text.strip() and not BLOCK_START.match(text), "A text has unknown markup at its start")
    found = Counter(SYMBOL.findall(text))
    text = SYMBOL.sub(HOLDER, text)
    parts, end = [], 0
    for mark in MARK.finditer(text):
        content = mark[mark.lastindex]
        before, after = text[mark.start() - 1:mark.start()], text[mark.end():mark.end() + 1]
        require(content == content.strip() and content.strip(HOLDER + " "), "A mark has an outer space or no text")
        if mark.lastindex > 1:
            require(before != "*" and after != "*", "Two marks touch")
            require(not (is_word(before) and is_sign(content[0])) and not (is_sign(content[-1]) and is_word(after)),
                    "A mark between a letter and a sign has no effect")
        marks[STYLES[mark.lastindex - 1]] += 1
        parts += [text[end:mark.start()], content]
        end = mark.end()
    plain = "".join(parts) + text[end:]
    require(HOLDER * 2 not in plain, "Two symbols touch")
    require(not any(character.isnumeric() for character in plain), "A text has a number")
    wrong = FORBIDDEN.search(plain)
    require(not wrong, f"A text has unknown markup, an unclosed mark or an address: {wrong and wrong[0]}")
    plain = re.sub(" {2,}", " ", plain.replace(HOLDER, "")).strip()
    require(plain, "A text has only symbols")
    symbols += found
    return plain


def is_sign(character):
    return character == HOLDER or unicodedata.category(character)[0] in "PS"


def is_word(character):
    """Markdown reads a sign outside ASCII, such as the degree sign, as a letter if it is not punctuation."""
    return bool(character) and not character.isspace() and not (is_sign(character) and (character in string.punctuation + HOLDER or unicodedata.category(character)[0] == "P"))
