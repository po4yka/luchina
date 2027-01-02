const MAX_DEPTH: usize = 32;
const MAX_NODES: usize = 400_000;
const MAX_ATTRIBUTES: usize = 32;

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Space {
    Atom,
    Cap,
    #[default]
    Other,
}

impl From<&str> for Space {
    fn from(text: &str) -> Self {
        match text {
            "http://www.w3.org/2005/Atom" => Self::Atom,
            "urn:oasis:names:tc:emergency:cap:1.2" => Self::Cap,
            _ => Self::Other,
        }
    }
}

#[derive(Debug, Default)]
pub struct Node<'a> {
    raw: &'a str,
    pub name: &'a str,
    pub space: Space,
    pub attributes: Vec<(&'a str, String)>,
    pub text: String,
    pub children: Vec<Node<'a>>,
}

impl<'a> Node<'a> {
    pub fn all<'b>(&'b self, name: &'b str) -> impl Iterator<Item = &'b Node<'a>> {
        self.children
            .iter()
            .filter(move |node| node.name == name && node.space == self.space)
    }

    pub fn value<'b>(&'b self, name: &'b str) -> Option<&'b str> {
        self.all(name)
            .next()
            .map(|node| node.text.trim())
            .filter(|text| !text.is_empty())
    }

    pub fn attribute(&self, name: &str) -> Option<&str> {
        self.attributes
            .iter()
            .find(|(key, _)| *key == name)
            .map(|(_, value)| value.as_str())
    }
}

fn is_name(text: &str) -> bool {
    text.starts_with(|c: char| c.is_alphabetic() || c == '_')
        && text
            .chars()
            .all(|c| c.is_alphanumeric() || matches!(c, '_' | '-' | '.' | ':'))
}

fn is_allowed(c: char) -> bool {
    !c.is_control() || matches!(c, '\t' | '\n' | '\r')
}

fn decode(mut text: &str, out: &mut String) -> Option<()> {
    while let Some(start) = text.find('&') {
        out.push_str(&text[..start]);
        let (entity, rest) = text[start + 1..].split_once(';')?;
        out.push(match entity {
            "amp" => '&',
            "lt" => '<',
            "gt" => '>',
            "quot" => '"',
            "apos" => '\'',
            _ => {
                let number = entity.strip_prefix('#')?;
                let code = match number.strip_prefix('x') {
                    Some(hex) => u32::from_str_radix(hex, 16),
                    None => number.parse(),
                };
                char::from_u32(code.ok()?).filter(|c| is_allowed(*c))?
            }
        });
        text = rest;
    }
    out.push_str(text);
    Some(())
}

fn tag_end(text: &str) -> Option<usize> {
    let mut quote = None;
    for (index, byte) in text.bytes().enumerate() {
        match (quote, byte) {
            (None, b'>') => return Some(index),
            (_, b'<') => return None,
            (None, b'"' | b'\'') => quote = Some(byte),
            (Some(open), _) if open == byte => quote = None,
            _ => {}
        }
    }
    None
}

fn open_tag<'a>(tag: &'a str, parents: &[Node<'a>]) -> Option<Node<'a>> {
    let split = tag
        .find(|c: char| c.is_ascii_whitespace())
        .unwrap_or(tag.len());
    let (raw, mut rest) = tag.split_at(split);
    if !is_name(raw) {
        return None;
    }
    let mut attributes: Vec<(&str, String)> = Vec::new();
    loop {
        let trimmed = rest.trim_ascii_start();
        if trimmed.is_empty() {
            break;
        }
        let (key, after) = trimmed.split_once('=')?;
        let key = key.trim_ascii_end();
        let after = after.trim_ascii_start();
        let quote = after.chars().next().filter(|c| matches!(c, '"' | '\''))?;
        let (value, next) = after[1..].split_once(quote)?;
        if trimmed.len() == rest.len()
            || !is_name(key)
            || attributes.len() == MAX_ATTRIBUTES
            || attributes.iter().any(|(known, _)| *known == key)
        {
            return None;
        }
        let mut decoded = String::new();
        decode(value, &mut decoded)?;
        attributes.push((key, decoded));
        rest = next;
    }
    let (prefix, name) = raw.split_once(':').unwrap_or(("", raw));
    let declares = |key: &str| match key.strip_prefix("xmlns") {
        Some("") => prefix.is_empty(),
        Some(rest) => !prefix.is_empty() && rest.strip_prefix(':') == Some(prefix),
        None => false,
    };
    let space = attributes
        .iter()
        .chain(parents.iter().rev().flat_map(|node| &node.attributes))
        .find(|(key, _)| declares(key))
        .map(|(_, value)| Space::from(value.as_str()));
    if space.is_none() && !prefix.is_empty() {
        return None;
    }
    Some(Node {
        raw,
        name,
        space: space.unwrap_or_default(),
        attributes,
        ..Node::default()
    })
}

pub fn parse(text: &str) -> Option<Node<'_>> {
    if !text.chars().all(is_allowed) {
        return None;
    }
    let mut rest = text.strip_prefix('\u{feff}').unwrap_or(text);
    let mut open: Vec<Node> = Vec::new();
    let mut root: Option<Node> = None;
    let mut count = 0;
    while !rest.is_empty() {
        let Some(after) = rest.strip_prefix('<') else {
            let (text, next) = rest.split_at(rest.find('<').unwrap_or(rest.len()));
            match open.last_mut() {
                Some(node) => decode(text, &mut node.text)?,
                None if text.trim_ascii().is_empty() => {}
                None => return None,
            }
            rest = next;
            continue;
        };
        if let Some(comment) = after.strip_prefix("!--") {
            rest = comment.split_once("-->")?.1;
        } else if let Some(section) = after.strip_prefix("![CDATA[") {
            let (text, next) = section.split_once("]]>")?;
            open.last_mut()?.text.push_str(text);
            rest = next;
        } else if let Some(instruction) = after.strip_prefix('?') {
            rest = instruction.split_once("?>")?.1;
        } else if let Some(close) = after.strip_prefix('/') {
            let (name, next) = close.split_once('>')?;
            let node = open.pop()?;
            if node.raw != name.trim_ascii_end() {
                return None;
            }
            match open.last_mut() {
                Some(parent) => parent.children.push(node),
                None => root = Some(node),
            }
            rest = next;
        } else {
            let end = tag_end(after)?;
            let (tag, empty) = match after[..end].strip_suffix('/') {
                Some(tag) => (tag, true),
                None => (&after[..end], false),
            };
            count += 1;
            if root.is_some() || open.len() == MAX_DEPTH || count > MAX_NODES {
                return None;
            }
            let node = open_tag(tag, &open)?;
            match (empty, open.last_mut()) {
                (false, _) => open.push(node),
                (true, Some(parent)) => parent.children.push(node),
                (true, None) => root = Some(node),
            }
            rest = &after[end + 1..];
        }
    }
    root.filter(|_| open.is_empty())
}

#[cfg(test)]
mod tests {
    use super::*;
    use proptest::prelude::*;

    #[test]
    fn elements_namespaces_entities_and_sections() {
        let text = "\u{feff}<?xml version=\"1.0\"?><!-- a --><a xmlns='http://www.w3.org/2005/Atom' xmlns:b=\"urn:oasis:names:tc:emergency:cap:1.2\"><b:c d='x &gt; y'>1 &amp; 2 &#x41;&#66;</b:c><e/><![CDATA[<raw>]]></a>\n";
        let root = parse(text).unwrap();
        assert_eq!(
            (root.name, root.space, root.text.as_str()),
            ("a", Space::Atom, "<raw>")
        );
        let child = &root.children[0];
        assert_eq!(
            (child.name, child.space, child.text.as_str()),
            ("c", Space::Cap, "1 & 2 AB")
        );
        assert_eq!(child.attribute("d"), Some("x > y"));
        assert!(root.value("c").is_none());
        assert_eq!(root.all("e").count(), 1);
    }

    #[test]
    fn refuses_declarations_and_broken_structure() {
        for text in [
            "",
            "text",
            "<a>",
            "<a></b>",
            "</a>",
            "<a/><b/>",
            "<a/>text",
            "<a b='1' b='2'/>",
            "<a b=1/>",
            "<a b='<'/>",
            "<a b='1'c='2'/>",
            "<x:a/>",
            "<a>&unknown;</a>",
            "<a>&#0;</a>",
            "<a>& b</a>",
            "<a>\u{0}</a>",
            "<a><!-- </a>",
            "<!DOCTYPE a><a/>",
            "<!DOCTYPE a [<!ENTITY b SYSTEM \"file:///etc/passwd\">]><a>&b;</a>",
            "<a><!ENTITY b 'c'></a>",
        ] {
            assert!(parse(text).is_none(), "{text}");
        }
    }

    #[test]
    fn depth_is_bounded() {
        let nested = |depth| "<a>".repeat(depth) + &"</a>".repeat(depth);
        assert!(parse(&nested(MAX_DEPTH)).is_some());
        assert!(parse(&nested(MAX_DEPTH + 1)).is_none());
    }

    proptest! {
        #[test]
        fn any_text_returns(text in "[<>/&;a-c='\"!?\\[\\]# é-]{0,80}") {
            let _ = parse(&text);
        }

        #[test]
        fn escaped_text_survives(value in "[ -~é]{0,40}") {
            let escaped = value.replace('&', "&amp;").replace('<', "&lt;");
            prop_assert_eq!(parse(&format!("<a>{escaped}</a>")).unwrap().text, value);
        }
    }
}
