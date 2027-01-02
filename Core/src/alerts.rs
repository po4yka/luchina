mod xml;

use std::collections::HashMap;
use xml::{Node, Space};

const MAX_BYTES: usize = 24 << 20;
const MAX_MESSAGES: usize = 1_000;
const MAX_INFOS: usize = 50;
const MAX_AREAS: usize = 1_000;
const MAX_REFERENCES: usize = 1_000;
const MAX_TEXT: usize = 20_000;
const RETENTION: i64 = 7 * 86_400;
const CLOCK_TOLERANCE: i64 = 3_600;

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum AlertKind {
    Alert,
    Update,
    Cancel,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, uniffi::Enum)]
pub enum AlertSeverity {
    Extreme,
    Severe,
    Moderate,
    Minor,
    Unknown,
}

#[derive(Clone, Debug, PartialEq, Eq, uniffi::Record)]
pub struct AlertReference {
    pub sender: String,
    pub identifier: String,
}

#[derive(Clone, Debug, PartialEq, Eq, uniffi::Record)]
pub struct AlertInfo {
    pub language: String,
    pub event: String,
    pub code: Option<String>,
    pub severity: AlertSeverity,
    pub onset: i64,
    pub expires: i64,
    pub sender_name: Option<String>,
    pub headline: Option<String>,
    pub description: Option<String>,
    pub instruction: Option<String>,
    pub impacts: Option<String>,
    pub web: Option<String>,
    pub areas: Vec<String>,
}

#[derive(Clone, Debug, PartialEq, Eq, uniffi::Record)]
pub struct AlertMessage {
    pub sender: String,
    pub identifier: String,
    pub sent: i64,
    pub kind: AlertKind,
    pub references: Vec<AlertReference>,
    pub infos: Vec<AlertInfo>,
    pub link: Option<String>,
}

#[derive(Clone, Debug, PartialEq, Eq, uniffi::Record)]
pub struct AlertFeed {
    pub issued: i64,
    pub messages: Vec<AlertMessage>,
    pub damaged: u32,
}

#[derive(Clone, Debug, PartialEq, Eq, uniffi::Record)]
pub struct SavedAlert {
    pub message: AlertMessage,
    pub in_latest_feed: bool,
}

#[derive(Clone, Debug, PartialEq, Eq, uniffi::Record)]
pub struct AlertBook {
    pub issued: i64,
    pub damaged: u32,
    pub alerts: Vec<SavedAlert>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, uniffi::Enum)]
pub enum AlertState {
    InEffect,
    Later,
    Cancelled { sent: i64 },
    Expired,
}

#[derive(Clone, Debug, PartialEq, Eq, uniffi::Record)]
pub struct ListedAlert {
    pub alert: SavedAlert,
    pub state: AlertState,
}

#[derive(Debug, PartialEq, Eq, uniffi::Error)]
pub enum AlertError {
    TooLarge,
    NotAFeed,
}

impl std::fmt::Display for AlertError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str(match self {
            Self::TooLarge => "The feed is too large",
            Self::NotAFeed => "The data is not a feed of alerts",
        })
    }
}

impl std::error::Error for AlertError {}

fn time(text: &str) -> Option<i64> {
    let number = |range: std::ops::Range<usize>, limit: std::ops::RangeInclusive<i64>| {
        let digits = text.get(range)?;
        digits
            .bytes()
            .all(|b| b.is_ascii_digit())
            .then(|| digits.parse().ok())?
            .filter(|value| limit.contains(value))
    };
    let mark = |index: usize, expected: u8| text.as_bytes().get(index) == Some(&expected);
    let separators = [(4, b'-'), (7, b'-'), (10, b'T'), (13, b':'), (16, b':')];
    if !separators.iter().all(|(index, byte)| mark(*index, *byte)) {
        return None;
    }
    let (year, month, day) = (
        number(0..4, 1970..=9999)?,
        number(5..7, 1..=12)?,
        number(8..10, 1..=31)?,
    );
    let (hour, minute, second) = (
        number(11..13, 0..=23)?,
        number(14..16, 0..=59)?,
        number(17..19, 0..=60)?,
    );
    let leap = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
    let length = match month {
        2 => 28 + i64::from(leap),
        4 | 6 | 9 | 11 => 30,
        _ => 31,
    };
    if day > length {
        return None;
    }
    let mut zone = text.get(19..)?;
    if let Some(fraction) = zone.strip_prefix('.') {
        let rest = fraction.trim_start_matches(|c: char| c.is_ascii_digit());
        if rest.len() == fraction.len() {
            return None;
        }
        zone = rest;
    }
    let start = text.len() - zone.len();
    let offset = match zone.as_bytes() {
        b"Z" => 0,
        [sign @ (b'+' | b'-'), _, _, b':', _, _] => {
            let seconds = number(start + 1..start + 3, 0..=14)? * 3_600
                + number(start + 4..start + 6, 0..=59)? * 60;
            if *sign == b'-' { -seconds } else { seconds }
        }
        _ => return None,
    };
    let shifted = if month <= 2 { year - 1 } else { year };
    let era_day = (153 * ((month + 9) % 12) + 2) / 5 + day - 1;
    let days = shifted * 365 + shifted / 4 - shifted / 100 + shifted / 400 + era_day - 719_468;
    Some(days * 86_400 + hour * 3_600 + minute * 60 + second - offset)
}

fn secure_link(text: &str) -> Option<String> {
    (text.starts_with("https://") && !text.contains(char::is_whitespace)).then(|| text.to_owned())
}

fn named<'a>(node: &'a Node, element: &'a str) -> impl Iterator<Item = (&'a str, &'a str)> {
    node.all(element)
        .filter_map(|item| Some((item.value("valueName")?, item.value("value")?)))
}

fn info(node: &Node, sent: i64) -> Option<AlertInfo> {
    let text = |name| node.value(name).map(str::to_owned);
    let onset = match node.value("onset").or_else(|| node.value("effective")) {
        Some(value) => time(value)?,
        None => sent,
    };
    let info = AlertInfo {
        language: text("language").unwrap_or_else(|| "en-US".to_owned()),
        event: text("event")?,
        code: named(node, "eventCode")
            .next()
            .map(|(_, value)| value.to_owned()),
        severity: match node.value("severity")? {
            "Extreme" => AlertSeverity::Extreme,
            "Severe" => AlertSeverity::Severe,
            "Moderate" => AlertSeverity::Moderate,
            "Minor" => AlertSeverity::Minor,
            _ => AlertSeverity::Unknown,
        },
        onset,
        expires: time(node.value("expires")?)?,
        sender_name: text("senderName"),
        headline: text("headline"),
        description: text("description"),
        instruction: text("instruction"),
        impacts: named(node, "parameter")
            .find(|(name, _)| *name == "typicalImpacts")
            .map(|(_, value)| value.to_owned()),
        web: node.value("web").and_then(secure_link),
        areas: node
            .all("area")
            .map(|area| area.value("areaDesc").map(str::to_owned))
            .collect::<Option<_>>()?,
    };
    let texts = [
        &info.headline,
        &info.description,
        &info.instruction,
        &info.impacts,
        &info.sender_name,
        &info.code,
        &info.web,
    ];
    let is_bounded = texts
        .into_iter()
        .flatten()
        .chain([&info.language, &info.event])
        .chain(&info.areas)
        .all(|text| text.len() <= MAX_TEXT);
    (info.onset <= info.expires && info.areas.len() <= MAX_AREAS && is_bounded).then_some(info)
}

fn reference(text: &str) -> Option<AlertReference> {
    let mut parts = text.split(',').filter(|part| !part.is_empty());
    Some(AlertReference {
        sender: parts.next()?.to_owned(),
        identifier: parts.next()?.to_owned(),
    })
}

enum Entry {
    Public(AlertMessage),
    NotForThePublic,
}

fn message(alert: &Node, link: Option<String>) -> Option<Entry> {
    if alert.space != Space::Cap {
        return None;
    }
    let (status, scope) = (alert.value("status")?, alert.value("scope")?);
    let known = ["Actual", "Exercise", "System", "Test", "Draft"].contains(&status)
        && ["Public", "Restricted", "Private"].contains(&scope);
    if !known {
        return None;
    }
    let kind = match alert.value("msgType")? {
        "Alert" => AlertKind::Alert,
        "Update" => AlertKind::Update,
        "Cancel" => AlertKind::Cancel,
        "Ack" | "Error" => return Some(Entry::NotForThePublic),
        _ => return None,
    };
    if status != "Actual" || scope != "Public" {
        return Some(Entry::NotForThePublic);
    }
    let key = |name| {
        alert
            .value(name)
            .filter(|text| text.len() <= 1_000 && !text.contains([' ', ',', '<', '&']))
            .map(str::to_owned)
    };
    let sent = time(alert.value("sent")?)?;
    let references: Vec<_> = alert
        .value("references")
        .unwrap_or_default()
        .split_ascii_whitespace()
        .take(MAX_REFERENCES)
        .filter_map(reference)
        .collect();
    let infos = alert.all("info").map(|node| info(node, sent));
    let infos: Vec<_> = match kind {
        AlertKind::Cancel => infos.flatten().take(MAX_INFOS).collect(),
        AlertKind::Alert | AlertKind::Update => infos.collect::<Option<_>>()?,
    };
    let is_complete = match kind {
        AlertKind::Cancel => !references.is_empty(),
        AlertKind::Alert | AlertKind::Update => !infos.is_empty(),
    };
    (is_complete && infos.len() <= MAX_INFOS).then_some(Entry::Public(AlertMessage {
        sender: key("sender")?,
        identifier: key("identifier")?,
        sent,
        kind,
        references,
        infos,
        link,
    }))
}

fn entry(node: &Node) -> Option<Entry> {
    let link = node
        .all("link")
        .filter(|link| link.attribute("type") == Some("application/cap+xml"))
        .find_map(|link| secure_link(link.attribute("href")?));
    let alert = node
        .all("content")
        .flat_map(|content| &content.children)
        .find(|child| child.name == "alert")?;
    message(alert, link)
}

#[uniffi::export]
pub fn alert_feed_limit() -> u64 {
    MAX_BYTES as u64
}

#[uniffi::export]
pub fn read_alerts(data: &[u8]) -> Result<AlertFeed, AlertError> {
    if data.len() > MAX_BYTES {
        return Err(AlertError::TooLarge);
    }
    let text = str::from_utf8(data).map_err(|_| AlertError::NotAFeed)?;
    let root = xml::parse(text)
        .filter(|root| root.name == "feed" && root.space == Space::Atom)
        .ok_or(AlertError::NotAFeed)?;
    let issued = root
        .value("updated")
        .and_then(time)
        .ok_or(AlertError::NotAFeed)?;
    if root.all("entry").count() > MAX_MESSAGES {
        return Err(AlertError::TooLarge);
    }
    let mut feed = AlertFeed {
        issued,
        messages: Vec::new(),
        damaged: 0,
    };
    for node in root.all("entry") {
        match entry(node) {
            Some(Entry::Public(message)) => feed.messages.push(message),
            Some(Entry::NotForThePublic) => {}
            None => feed.damaged += 1,
        }
    }
    Ok(feed)
}

fn period(message: &AlertMessage) -> Option<(i64, i64)> {
    Some((
        message.infos.iter().map(|info| info.onset).min()?,
        message.infos.iter().map(|info| info.expires).max()?,
    ))
}

fn is_kept(alerts: &[SavedAlert], now: i64) -> Vec<bool> {
    let mut order: Vec<_> = (0..alerts.len()).collect();
    order.sort_by_key(|index| {
        let message = &alerts[*index].message;
        (message.sent, message.kind != AlertKind::Alert)
    });
    let mut ends: HashMap<(&str, &str), i64> = HashMap::new();
    let mut kept = vec![true; alerts.len()];
    for index in order {
        let message = &alerts[index].message;
        let own = period(message).map_or(message.sent, |(_, expires)| expires.max(message.sent));
        let end = message
            .references
            .iter()
            .filter(|reference| reference.sender == message.sender)
            .filter_map(|reference| {
                ends.get(&(reference.sender.as_str(), reference.identifier.as_str()))
            })
            .fold(own, |end, target| end.max(*target));
        ends.insert((&message.sender, &message.identifier), end);
        kept[index] = alerts[index].in_latest_feed || end.saturating_add(RETENTION) >= now;
    }
    kept
}

#[uniffi::export]
pub fn add_alerts(book: Option<AlertBook>, feed: AlertFeed, now: i64) -> AlertBook {
    let is_newer =
        |new: i64, saved: i64| new >= saved || saved > now.saturating_add(CLOCK_TOLERANCE);
    let is_latest = book
        .as_ref()
        .is_none_or(|book| is_newer(feed.issued, book.issued));
    let mut next = book.unwrap_or(AlertBook {
        issued: feed.issued,
        damaged: feed.damaged,
        alerts: Vec::new(),
    });
    if is_latest {
        next.issued = feed.issued;
        next.damaged = feed.damaged;
        for alert in &mut next.alerts {
            alert.in_latest_feed = false;
        }
    }
    for message in feed.messages {
        let saved = next.alerts.iter_mut().find(|alert| {
            alert.message.identifier == message.identifier && alert.message.sender == message.sender
        });
        match saved {
            Some(saved) => {
                if is_newer(message.sent, saved.message.sent) {
                    saved.message = message;
                }
                saved.in_latest_feed |= is_latest;
            }
            None => next.alerts.push(SavedAlert {
                message,
                in_latest_feed: is_latest,
            }),
        }
    }
    let mut kept = is_kept(&next.alerts, now).into_iter();
    next.alerts.retain(|_| kept.next() == Some(true));
    next
}

#[uniffi::export]
pub fn list_alerts(book: &AlertBook, now: i64) -> Vec<ListedAlert> {
    let mut later: HashMap<(&str, &str), Vec<&AlertMessage>> = HashMap::new();
    for alert in &book.alerts {
        let message = &alert.message;
        if message.kind == AlertKind::Alert {
            continue;
        }
        for reference in &message.references {
            if reference.sender == message.sender && reference.identifier != message.identifier {
                later
                    .entry((&reference.sender, &reference.identifier))
                    .or_default()
                    .push(message);
            }
        }
    }
    let mut list: Vec<_> = book
        .alerts
        .iter()
        .filter(|alert| alert.message.kind != AlertKind::Cancel)
        .filter_map(|alert| {
            let message = &alert.message;
            let (_, expires) = period(message)?;
            let is_active = |info: &AlertInfo| info.onset <= now && now < info.expires;
            let key = (message.sender.as_str(), message.identifier.as_str());
            let successors = || {
                later
                    .get(&key)
                    .into_iter()
                    .flatten()
                    .filter(|successor| successor.sent >= message.sent)
            };
            if successors().any(|successor| successor.kind == AlertKind::Update) {
                return None;
            }
            let state = match successors().map(|cancel| cancel.sent).min() {
                Some(sent) => AlertState::Cancelled { sent },
                None if expires <= now => AlertState::Expired,
                None if message.infos.iter().any(is_active) => AlertState::InEffect,
                None => AlertState::Later,
            };
            Some(ListedAlert {
                alert: alert.clone(),
                state,
            })
        })
        .collect();
    list.sort_by_cached_key(|item| {
        let message = &item.alert.message;
        (
            item.state,
            message.infos.iter().map(|info| info.severity).min(),
            period(message),
            message.identifier.clone(),
        )
    });
    list
}

#[cfg(test)]
mod tests;
