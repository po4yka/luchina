use super::*;
use proptest::prelude::*;

const RECORDED: &str = include_str!("../../../LuchinaTests/Fixtures/fmi-alerts.xml");
const SYNTHETIC_CANCEL: &str = include_str!("../../../LuchinaTests/Fixtures/synthetic-cancel.xml");
const NOW: i64 = 1_798_887_600;
const HOUR: i64 = 3_600;
const DAY: i64 = 86_400;

fn recorded() -> AlertFeed {
    read_alerts(RECORDED.as_bytes()).unwrap()
}

fn message(identifier: &str, kind: AlertKind, sent: i64, replaces: &[&str]) -> AlertMessage {
    let mut message = recorded().messages.remove(0);
    message.identifier = identifier.to_owned();
    message.kind = kind;
    message.sent = sent;
    message.references = replaces
        .iter()
        .map(|identifier| AlertReference {
            sender: message.sender.clone(),
            identifier: (*identifier).to_owned(),
        })
        .collect();
    for info in &mut message.infos {
        (info.onset, info.expires) = (NOW - HOUR, NOW + HOUR);
    }
    message
}

fn feed(issued: i64, messages: Vec<AlertMessage>) -> AlertFeed {
    AlertFeed {
        issued,
        messages,
        damaged: 0,
    }
}

fn states(book: &AlertBook, now: i64) -> Vec<(String, AlertState)> {
    list_alerts(book, now)
        .into_iter()
        .map(|item| (item.alert.message.identifier, item.state))
        .collect()
}

#[test]
fn recorded_feed() {
    let feed = recorded();
    assert_eq!(feed.issued, 1_798_881_064);
    assert_eq!((feed.messages.len(), feed.damaged), (5, 0));
    let first = &feed.messages[0];
    assert_eq!(first.kind, AlertKind::Update);
    assert_eq!(first.sent, 1_798_881_064);
    assert!(!first.references.is_empty());
    assert!(
        first
            .references
            .iter()
            .all(|item| item.sender == first.sender && item.identifier != first.identifier)
    );
    assert!(
        first
            .link
            .as_ref()
            .unwrap()
            .starts_with("https://alerts.fmi.fi/cap/2027/")
    );
    let languages: Vec<_> = first
        .infos
        .iter()
        .map(|info| info.language.as_str())
        .collect();
    assert_eq!(languages, ["fi-FI", "sv-FI", "en-GB"]);
    let english = &first.infos[2];
    assert_eq!(english.code.as_deref(), Some("trafficWeather"));
    assert_eq!(english.severity, AlertSeverity::Moderate);
    assert_eq!(english.areas, ["Lapland"]);
    assert_eq!(
        english.headline.as_deref(),
        Some("Yellow traffic weather warning: Lapland, Sat 11.11 - 14.00")
    );
    assert!(english.impacts.is_some());
    assert!(
        english
            .web
            .as_ref()
            .unwrap()
            .starts_with("https://en.ilmatieteenlaitos.fi/")
    );
}

#[test]
fn list_follows_the_clock() {
    let book = add_alerts(None, recorded(), NOW);
    let order: Vec<_> = list_alerts(&book, NOW)
        .iter()
        .map(|item| item.state)
        .collect();
    assert_eq!(
        order,
        [
            AlertState::InEffect,
            AlertState::Later,
            AlertState::Later,
            AlertState::Later,
            AlertState::Later
        ]
    );
    assert!(
        list_alerts(&book, NOW + 30 * DAY)
            .iter()
            .all(|item| item.state == AlertState::Expired)
    );
    let end = book.alerts[0].message.infos[0].expires;
    let state = |now| {
        states(&book, now)
            .into_iter()
            .find(|(id, _)| *id == book.alerts[0].message.identifier)
            .unwrap()
            .1
    };
    assert_eq!(state(end - 1), AlertState::InEffect);
    assert_eq!(state(end), AlertState::Expired);
}

#[test]
fn synthetic_cancellation_ends_the_recorded_message() {
    let book = add_alerts(None, recorded(), NOW);
    let cancel = read_alerts(SYNTHETIC_CANCEL.as_bytes()).unwrap();
    assert_eq!(cancel.messages[0].kind, AlertKind::Cancel);
    let target = cancel.messages[0].references[0].identifier.clone();
    let sent = cancel.messages[0].sent;
    let book = add_alerts(Some(book), cancel, NOW + HOUR);
    let list = states(&book, NOW + HOUR);
    assert_eq!(list.len(), 5);
    assert!(list.contains(&(target, AlertState::Cancelled { sent })));
    assert_eq!(
        list.iter()
            .filter(|(_, state)| matches!(state, AlertState::Cancelled { .. }))
            .count(),
        1
    );
}

#[test]
fn update_replaces_and_a_late_original_stays_replaced() {
    let old = message("old", AlertKind::Alert, NOW - 20, &[]);
    let new = message("new", AlertKind::Update, NOW - 10, &["old"]);
    let in_order = add_alerts(
        Some(add_alerts(None, feed(NOW - 20, vec![old.clone()]), NOW)),
        feed(NOW - 10, vec![new.clone()]),
        NOW,
    );
    let late = add_alerts(
        Some(add_alerts(None, feed(NOW - 10, vec![new]), NOW)),
        feed(NOW - 20, vec![old]),
        NOW,
    );
    for book in [in_order, late] {
        assert_eq!(
            states(&book, NOW),
            [("new".to_owned(), AlertState::InEffect)]
        );
        assert_eq!(book.issued, NOW - 10);
    }
}

#[test]
fn cancelled_update_does_not_revive_the_original() {
    let messages = vec![
        message("cancel", AlertKind::Cancel, NOW, &["old", "new"]),
        message("new", AlertKind::Update, NOW - 10, &["old"]),
        message("old", AlertKind::Alert, NOW - 20, &[]),
    ];
    let book = add_alerts(None, feed(NOW, messages), NOW);
    assert_eq!(
        states(&book, NOW),
        [("new".to_owned(), AlertState::Cancelled { sent: NOW })]
    );
}

#[test]
fn a_cancelled_or_replaced_warning_never_returns() {
    let mut old = message("old", AlertKind::Alert, NOW - 20, &[]);
    for info in &mut old.infos {
        info.expires = NOW + 30 * DAY;
    }
    let mut cancel = message("cancel", AlertKind::Cancel, NOW - 10, &["old"]);
    cancel.infos.clear();
    let book = add_alerts(None, feed(NOW, vec![old.clone(), cancel]), NOW);
    let middle = message("middle", AlertKind::Update, NOW - 15, &["old"]);
    let last = message("last", AlertKind::Update, NOW - 10, &["middle"]);
    let chain = add_alerts(None, feed(NOW, vec![last, old, middle]), NOW);
    for day in [8, 20, 29] {
        let now = NOW + day * DAY;
        let book = add_alerts(Some(book.clone()), feed(now, vec![]), now);
        assert_eq!(
            states(&book, now),
            [("old".to_owned(), AlertState::Cancelled { sent: NOW - 10 })]
        );
        let chain = add_alerts(Some(chain.clone()), feed(now, vec![]), now);
        assert_eq!(
            states(&chain, now),
            [("last".to_owned(), AlertState::Expired)]
        );
    }
    let now = NOW + 38 * DAY;
    for book in [book, chain] {
        assert!(
            add_alerts(Some(book), feed(now, vec![]), now)
                .alerts
                .is_empty()
        );
    }
}

#[test]
fn a_cancellation_with_damaged_details_still_works() {
    let period = "<expires>2027-01-03T04:00:00+02:00</expires>";
    let sent = ",2027-01-02T11:11:04+02:00</references>";
    for (from, to) in [
        (period, "<expires>2027-01-02T14:00:00+02:00</expires>"),
        (period, ""),
        (sent, ",2027</references>"),
    ] {
        let text = SYNTHETIC_CANCEL.replace(from, to);
        assert_ne!(text, SYNTHETIC_CANCEL);
        let cancel = read_alerts(text.as_bytes()).unwrap();
        assert_eq!((cancel.messages.len(), cancel.damaged), (1, 0), "{to}");
        let book = add_alerts(None, recorded(), NOW);
        let book = add_alerts(Some(book), cancel, NOW + HOUR);
        assert!(
            states(&book, NOW + HOUR)
                .iter()
                .any(|(_, state)| matches!(state, AlertState::Cancelled { .. }))
        );
    }
    let text = SYNTHETIC_CANCEL.replace(sent, "</references>").replace(
        "<references>urn:oid:2.49.0.0.246.0,",
        "<references>urn:oid:2.49.0.0.246.0 ",
    );
    let feed = read_alerts(text.as_bytes()).unwrap();
    assert_eq!((feed.messages.len(), feed.damaged), (0, 1));
}

#[test]
fn a_warning_is_in_effect_only_during_one_of_its_periods() {
    let mut warning = message("a", AlertKind::Alert, NOW, &[]);
    warning.infos.truncate(2);
    (warning.infos[0].onset, warning.infos[0].expires) = (NOW, NOW + HOUR);
    (warning.infos[1].onset, warning.infos[1].expires) = (NOW + 3 * HOUR, NOW + 4 * HOUR);
    let book = add_alerts(None, feed(NOW, vec![warning]), NOW);
    let state = |hours| states(&book, NOW + hours * HOUR)[0].1;
    assert_eq!(
        [state(0), state(1), state(3), state(4)],
        [
            AlertState::InEffect,
            AlertState::Later,
            AlertState::InEffect,
            AlertState::Expired
        ]
    );
}

#[test]
fn another_sender_or_an_older_message_cannot_cancel() {
    let old = message("old", AlertKind::Alert, NOW - 20, &[]);
    let mut foreign = message("cancel", AlertKind::Cancel, NOW, &["old"]);
    foreign.sender = "another".to_owned();
    let early = message("early", AlertKind::Cancel, NOW - 30, &["old"]);
    let book = add_alerts(None, feed(NOW, vec![old, foreign, early]), NOW);
    assert_eq!(
        states(&book, NOW),
        [("old".to_owned(), AlertState::InEffect)]
    );
}

#[test]
fn repeated_messages_are_kept_once() {
    let book = add_alerts(None, recorded(), NOW);
    let again = add_alerts(Some(book.clone()), recorded(), NOW);
    assert_eq!(again, book);
    let mut twice = recorded();
    twice.messages.extend(recorded().messages);
    assert_eq!(add_alerts(None, twice, NOW), book);
}

#[test]
fn missing_message_stays_until_it_expires_and_is_marked() {
    let book = add_alerts(None, recorded(), NOW);
    let empty = add_alerts(Some(book.clone()), feed(NOW, vec![]), NOW);
    assert_eq!(empty.alerts.len(), 5);
    assert!(empty.alerts.iter().all(|alert| !alert.in_latest_feed));
    let late = add_alerts(Some(book.clone()), feed(0, vec![]), NOW);
    assert_eq!(late, book);
    let much_later = add_alerts(Some(book), feed(NOW + 60 * DAY, vec![]), NOW + 60 * DAY);
    assert!(much_later.alerts.is_empty());
}

#[test]
fn time_in_the_future_does_not_block_the_next_list() {
    let future = message("a", AlertKind::Alert, NOW + 400 * DAY, &[]);
    let book = add_alerts(None, feed(NOW + 400 * DAY, vec![future]), NOW);
    let next = message("a", AlertKind::Alert, NOW, &[]);
    let book = add_alerts(Some(book), feed(NOW, vec![next.clone()]), NOW);
    assert_eq!(book.issued, NOW);
    assert_eq!(book.alerts[0].message, next);
}

#[test]
fn damaged_messages_are_counted_and_the_others_stay() {
    for (from, to) in [
        ("<status>Actual</status>", "<status>Real</status>"),
        ("<msgType>Update</msgType>", "<msgType>New</msgType>"),
        ("<sent>2027-01-02T11:11:04+02:00</sent>", ""),
        (
            "<expires>2027-01-02T14:00:00+02:00</expires>",
            "<expires>tomorrow</expires>",
        ),
        (
            "<expires>2027-01-02T14:00:00+02:00</expires>",
            "<expires>2027-01-01T14:00:00+02:00</expires>",
        ),
        ("<severity>Moderate</severity>", ""),
        ("cap:1.2\"", "cap:9.9\""),
    ] {
        let text = RECORDED.replacen(from, to, 1);
        assert_ne!(text, RECORDED, "{from}");
        let feed = read_alerts(text.as_bytes()).unwrap();
        assert_eq!((feed.messages.len(), feed.damaged), (4, 1), "{to}");
    }
}

#[test]
fn tests_and_restricted_messages_are_not_shown() {
    for (from, to) in [
        ("<status>Actual</status>", "<status>Test</status>"),
        ("<status>Actual</status>", "<status>Exercise</status>"),
        ("<scope>Public</scope>", "<scope>Private</scope>"),
        ("<msgType>Update</msgType>", "<msgType>Ack</msgType>"),
    ] {
        let feed = read_alerts(RECORDED.replacen(from, to, 1).as_bytes()).unwrap();
        assert_eq!((feed.messages.len(), feed.damaged), (4, 0), "{to}");
    }
}

#[test]
fn refuses_other_data() {
    for data in [
        &b""[..],
        b"\xff\xfe",
        b"<!DOCTYPE html><html></html>",
        b"<feed/>",
        &RECORDED.as_bytes()[..RECORDED.len() / 2],
        b"<feed xmlns=\"http://www.w3.org/2005/Atom\"></feed>",
    ] {
        assert_eq!(read_alerts(data), Err(AlertError::NotAFeed));
    }
    assert_eq!(
        read_alerts(&vec![b' '; MAX_BYTES + 1]),
        Err(AlertError::TooLarge)
    );
    let empty =
        "<feed xmlns=\"http://www.w3.org/2005/Atom\"><updated>2027-01-02T09:11:04Z</updated>";
    let text = |count| format!("{empty}{}</feed>", "<entry/>".repeat(count));
    assert_eq!(read_alerts(text(0).as_bytes()).unwrap().messages, []);
    assert_eq!(
        read_alerts(text(MAX_MESSAGES + 1).as_bytes()),
        Err(AlertError::TooLarge)
    );
}

#[test]
fn links_must_be_secure() {
    let text = RECORDED
        .replace("href=\"https://alerts", "href=\"javascript:alerts")
        .replace("<web>https:", "<web>http:");
    let first = &read_alerts(text.as_bytes()).unwrap().messages[0];
    assert_eq!(first.link, None);
    assert!(first.infos.iter().all(|info| info.web.is_none()));
}

#[test]
fn times() {
    for (text, expected) in [
        ("1970-01-01T00:00:00Z", Some(0)),
        ("2000-02-29T12:00:00+00:00", Some(951_825_600)),
        ("2027-01-02T11:11:04+02:00", Some(1_798_881_064)),
        ("2027-01-02T09:11:04.250Z", Some(1_798_881_064)),
        ("2027-01-02T09:11:04-00:00", Some(1_798_881_064)),
        ("2027-01-01T23:41:04-09:30", Some(1_798_881_064)),
        ("2027-02-29T00:00:00Z", None),
        ("2027-13-01T00:00:00Z", None),
        ("2027-01-02T24:00:00Z", None),
        ("2027-01-02T11:11:04", None),
        ("2027-01-02T11:11:04+2:00", None),
        ("2027-01-02T11:11:04.Z", None),
        ("2027-01-02 11:11:04Z", None),
        ("2027-01-02T11:11:0éZ", None),
        ("", None),
    ] {
        assert_eq!(time(text), expected, "{text}");
    }
}

proptest! {
    #[test]
    fn changed_bytes_never_panic(index in 0..RECORDED.len(), byte: u8) {
        let mut data = RECORDED.as_bytes().to_vec();
        data[index] = byte;
        let _ = read_alerts(&data);
    }

    #[test]
    fn any_time_returns(text in "[0-9TZ:+.é-]{0,30}") {
        let _ = time(&text);
    }
}
