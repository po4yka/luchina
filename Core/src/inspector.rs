use std::net::{Ipv4Addr, Ipv6Addr};

use idna::{AsciiDenyList, domain_to_ascii_cow, domain_to_unicode};
use psl::{Psl, Type};
use unicode_security::{MixedScript, skeleton};

const MAX_TEXT: usize = 16_384;
const MAX_LINKS: usize = 10;
const MAX_HOST: usize = 3_072;

const SHORTENERS: [&str; 32] = [
    "adf.ly",
    "bit.do",
    "bit.ly",
    "bl.ink",
    "buff.ly",
    "clck.ru",
    "cutt.ly",
    "goo.gl",
    "goo.su",
    "is.gd",
    "lnkd.in",
    "me-qr.com",
    "ow.ly",
    "qrco.de",
    "rb.gy",
    "rebrand.ly",
    "s.id",
    "short.gy",
    "short.io",
    "shorturl.at",
    "soo.gd",
    "surl.li",
    "t.co",
    "t.ly",
    "tiny.cc",
    "tiny.one",
    "tinyurl.com",
    "tr.ee",
    "u.to",
    "v.gd",
    "vk.cc",
    "wa.link",
];

const ACTIONS: [&str; 26] = [
    "bitcoin",
    "callto",
    "data",
    "ethereum",
    "facetime",
    "facetime-audio",
    "geo",
    "intent",
    "itms-services",
    "javascript",
    "lightning",
    "mailto",
    "market",
    "mms",
    "mmsto",
    "shortcuts",
    "sip",
    "sips",
    "skype",
    "sms",
    "smsto",
    "tel",
    "tg",
    "viber",
    "whatsapp",
    "wifi",
];

#[derive(Clone, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum LinkSign {
    Imitation { official: String },
    MixedScripts { letters: Vec<String> },
    LatinLookalike { letters: Vec<String> },
    UserInfo,
    IpAddress,
    Shortener,
    SharedHosting { service: String },
    PlainHttp,
    UnusualPort { port: u16 },
}

#[derive(Clone, Debug, PartialEq, Eq, uniffi::Record)]
pub struct LinkSite {
    pub host: String,
    pub ascii_host: String,
    pub domain: Option<String>,
    pub registered: Option<String>,
    pub official: Option<String>,
    pub signs: Vec<LinkSign>,
}

#[derive(Clone, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum LinkFinding {
    Site { site: LinkSite },
    Broken { address: String },
    OtherKind { scheme: String },
    MoreLinks,
    TooLong,
}

fn split_scheme(text: &str) -> Option<(String, &str)> {
    let (scheme, rest) = text.split_once(':')?;
    let valid = scheme.starts_with(|c: char| c.is_ascii_alphabetic())
        && scheme
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b"+-.".contains(&b));
    valid.then(|| (scheme.to_ascii_lowercase(), rest))
}

fn percent_decoded(text: &str) -> Vec<u8> {
    let bytes = text.as_bytes();
    let digit = |index: usize| bytes.get(index).and_then(|b| (*b as char).to_digit(16));
    let mut result = Vec::with_capacity(bytes.len());
    let mut index = 0;
    while index < bytes.len() {
        if bytes[index] == b'%'
            && let (Some(high), Some(low)) = (digit(index + 1), digit(index + 2))
        {
            result.push((high * 16 + low) as u8);
            index += 3;
        } else {
            result.push(bytes[index]);
            index += 1;
        }
    }
    result
}

fn ipv4_number(part: &str) -> Option<u64> {
    let hex = part.strip_prefix("0x").or_else(|| part.strip_prefix("0X"));
    match hex {
        Some("") => Some(0),
        Some(digits) if !digits.starts_with('+') => u64::from_str_radix(digits, 16).ok(),
        Some(_) => None,
        None if !part.bytes().all(|b| b.is_ascii_digit()) => None,
        None if part.len() > 1 && part.starts_with('0') => u64::from_str_radix(part, 8).ok(),
        None => part.parse().ok(),
    }
}

fn ends_in_number(host: &str) -> bool {
    let last = host.rsplit('.').next().unwrap_or_default();
    !last.is_empty() && (last.bytes().all(|b| b.is_ascii_digit()) || ipv4_number(last).is_some())
}

fn ipv4(host: &str) -> Option<Ipv4Addr> {
    let parts: Vec<u64> = host.split('.').map(ipv4_number).collect::<Option<_>>()?;
    let (last, front) = parts.split_last()?;
    if front.len() > 3 || front.iter().any(|part| *part > 255) {
        return None;
    }
    if *last >= 1 << (8 * (4 - front.len())) {
        return None;
    }
    let mut address = *last;
    for (index, part) in front.iter().enumerate() {
        address |= part << (8 * (3 - index));
    }
    u32::try_from(address).ok().map(Ipv4Addr::from)
}

fn last_labels(host: &str, count: usize) -> String {
    let labels: Vec<&str> = host.split('.').collect();
    labels[labels.len().saturating_sub(count)..].join(".")
}

fn registered(host: &str) -> Option<String> {
    let mut name = host;
    let mut service = None;
    while psl::List.suffix(name.as_bytes())?.typ() == Some(Type::Private) {
        let suffix = psl::suffix_str(name)?;
        service = Some(suffix);
        name = suffix.split_once('.')?.1;
    }
    psl::domain_str(name).or(service).map(str::to_owned)
}

fn is_known(host: &str) -> bool {
    psl::List
        .suffix(host.as_bytes())
        .is_some_and(|suffix| suffix.is_known())
}

fn is_institutional(suffix: &str) -> bool {
    suffix.split_once('.').is_some_and(|(kind, country)| {
        ["edu", "gov", "int", "mil"].contains(&kind) && !country.contains('.')
    })
}

fn letters(labels: &[&str]) -> Vec<String> {
    let mut result = Vec::new();
    for letter in labels.iter().flat_map(|label| label.chars()) {
        let name = format!("{letter} (U+{:04X})", u32::from(letter));
        if !letter.is_ascii() && !result.contains(&name) {
            result.push(name);
        }
    }
    result
}

fn without_www(host: &str) -> &str {
    host.strip_prefix("www.").unwrap_or(host)
}

fn official_match(host: &str, official: &[String]) -> Option<String> {
    let domain = psl::domain_str(host);
    official
        .iter()
        .find(|known| {
            without_www(known) == without_www(host)
                || domain.is_some() && psl::domain_str(known) == domain
        })
        .cloned()
}

fn imitation(host: &str, unicode: &str, official: &[String]) -> Option<String> {
    let plain = |text: &str| format!("-{}-", skeleton(text).collect::<String>().replace('.', "-"));
    let shown = plain(unicode);
    official
        .iter()
        .find(|known| {
            [Some(without_www(known)), psl::domain_str(known)]
                .into_iter()
                .flatten()
                .any(|name| {
                    let inside = host
                        .strip_suffix(name)
                        .is_some_and(|front| front.is_empty() || front.ends_with('.'));
                    !inside && shown.contains(&plain(name))
                })
        })
        .cloned()
}

fn site(scheme: Option<&str>, rest: &str, official: &[String]) -> Option<LinkSite> {
    let slash = |c: char| c == '/' || c == '\\';
    let rest = if scheme.is_some() {
        rest.trim_start_matches(slash)
    } else {
        rest
    };
    let end = rest
        .find(|c: char| slash(c) || c == '?' || c == '#')
        .unwrap_or(rest.len());
    let (authority, path) = rest.split_at(end);
    let (user, place) = match authority.rsplit_once('@') {
        Some((_, place)) => (true, place),
        None => (false, authority),
    };
    if scheme.is_none() && user && path.is_empty() {
        return None;
    }

    let mut signs = Vec::new();
    let split = place.rfind(']').map_or(0, |index| index + 1);
    let (name, port) = match place[split..].split_once(':') {
        Some((tail, port)) => (&place[..split + tail.len()], port),
        None => (place, ""),
    };
    if !port.bytes().all(|b| b.is_ascii_digit()) {
        return None;
    }
    let port: Option<u16> = if port.is_empty() {
        None
    } else {
        Some(port.parse().ok()?)
    };
    let usual: &[u16] = match scheme {
        Some("http") => &[80],
        Some(_) => &[443],
        None => &[80, 443],
    };
    let port = port.filter(|port| !usual.contains(port));
    let common = |signs: &mut Vec<LinkSign>| {
        if scheme == Some("http") {
            signs.push(LinkSign::PlainHttp);
        }
        if let Some(port) = port {
            signs.push(LinkSign::UnusualPort { port });
        }
    };
    if user {
        signs.push(LinkSign::UserInfo);
    }

    let address = |host: String, mut signs: Vec<LinkSign>| {
        signs.push(LinkSign::IpAddress);
        common(&mut signs);
        Some(LinkSite {
            ascii_host: host.clone(),
            host,
            domain: None,
            registered: None,
            official: None,
            signs,
        })
    };
    if let Some(inner) = name.strip_prefix('[') {
        let host: Ipv6Addr = inner.strip_suffix(']')?.parse().ok()?;
        return address(format!("[{host}]"), signs);
    }
    if name.len() > MAX_HOST {
        return None;
    }
    let decoded = percent_decoded(name);
    let ascii = domain_to_ascii_cow(&decoded, AsciiDenyList::URL).ok()?;
    let host = ascii.strip_suffix('.').unwrap_or(&ascii);
    if host.is_empty() || host.len() > 253 || host.split('.').any(|l| l.is_empty() || l.len() > 63)
    {
        return None;
    }
    if ends_in_number(host) {
        if scheme.is_none() && host.split('.').count() != 4 {
            return None;
        }
        return address(ipv4(host)?.to_string(), signs);
    }
    if scheme.is_none() && !(host.contains('.') && is_known(host)) {
        return None;
    }
    let (unicode, Ok(())) = domain_to_unicode(host) else {
        return None;
    };

    let domain = psl::domain_str(host);
    let registered = registered(host);
    let matched = official_match(host, official);
    let foreign: Vec<&str> = unicode.split('.').filter(|l| !l.is_ascii()).collect();
    let (single, mixed): (Vec<&str>, Vec<&str>) =
        foreign.into_iter().partition(|l| l.is_single_script());
    let latin_ending = !host
        .rsplit('.')
        .next()
        .is_some_and(|l| l.starts_with("xn--"));
    let similar: Vec<&str> = single
        .into_iter()
        .filter(|label| latin_ending && skeleton(label).all(|c| c.is_ascii()))
        .collect();

    let mut names = Vec::new();
    if matched.is_none()
        && let Some(official) = imitation(host, &unicode, official)
    {
        names.push(LinkSign::Imitation { official });
    }
    if !mixed.is_empty() {
        names.push(LinkSign::MixedScripts {
            letters: letters(&mixed),
        });
    }
    if !similar.is_empty() {
        names.push(LinkSign::LatinLookalike {
            letters: letters(&similar),
        });
    }
    names.append(&mut signs);
    if domain.is_some_and(|domain| SHORTENERS.contains(&domain)) {
        names.push(LinkSign::Shortener);
    } else if let (Some(domain), Some(registered)) = (domain, &registered)
        && domain != registered
        && !is_institutional(registered)
    {
        names.push(LinkSign::SharedHosting {
            service: registered.clone(),
        });
    }
    common(&mut names);
    Some(LinkSite {
        domain: domain.map(|domain| last_labels(&unicode, domain.split('.').count())),
        host: unicode,
        ascii_host: host.to_owned(),
        registered,
        official: matched,
        signs: names,
    })
}

fn other_scheme(token: &str) -> Option<String> {
    let (scheme, rest) = split_scheme(token)?;
    let other = scheme != "http" && scheme != "https" && !scheme.contains('.');
    (other && scheme.len() <= 32 && !rest.trim().is_empty()).then_some(scheme)
}

fn action(token: &str) -> Option<String> {
    other_scheme(token).filter(|scheme| {
        !"https".ends_with(scheme.as_str())
            && (ACTIONS.contains(&scheme.as_str()) || token[scheme.len() + 1..].starts_with("//"))
    })
}

fn read(token: &str, official: &[String]) -> Option<LinkFinding> {
    if let Some((scheme, rest)) = split_scheme(token)
        && (scheme == "http" || scheme == "https")
    {
        return Some(match site(Some(&scheme), rest, official) {
            Some(site) => LinkFinding::Site { site },
            None => LinkFinding::Broken {
                address: token.chars().take(200).collect(),
            },
        });
    }
    if other_scheme(token).is_some() {
        return action(token).map(|scheme| LinkFinding::OtherKind { scheme });
    }
    site(None, token, official).map(|site| LinkFinding::Site { site })
}

fn undivided(text: &str, official: &[String]) -> Option<LinkFinding> {
    let (scheme, rest) = split_scheme(text)?;
    if scheme != "http" && scheme != "https" {
        return None;
    }
    site(Some(&scheme), rest, official)
        .filter(|site| {
            is_known(&site.ascii_host)
                || site
                    .signs
                    .iter()
                    .any(|sign| matches!(sign, LinkSign::IpAddress | LinkSign::UserInfo))
        })
        .map(|site| LinkFinding::Site { site })
}

fn starts(text: &str) -> Vec<usize> {
    let lower = text.to_ascii_lowercase();
    let inner = lower
        .match_indices("http")
        .map(|(index, _)| index)
        .filter(|index| {
            let rest = &lower[*index..];
            *index > 0 && (rest.starts_with("http://") || rest.starts_with("https://"))
        });
    std::iter::once(0).chain(inner).collect()
}

fn trimmed(token: &str) -> &str {
    let token = token
        .trim_start_matches(|c| "([{'„‘".contains(c))
        .trim_end_matches(|c| ")}'’,;!?.…".contains(c));
    if token.contains('[') {
        token
    } else {
        token.trim_end_matches(']')
    }
}

fn found(text: &str, official: &[String]) -> Vec<LinkFinding> {
    let joined = text.replace(['\t', '\r', '\n'], "");
    let first = text.split_whitespace().next().unwrap_or_default();
    let mut findings: Vec<LinkFinding> = other_scheme(first)
        .or_else(|| {
            action(&joined).filter(|scheme| !scheme.ends_with("http") && !scheme.ends_with("https"))
        })
        .map(|scheme| LinkFinding::OtherKind { scheme })
        .into_iter()
        .chain(undivided(&joined, official))
        .collect();
    for word in text.split_whitespace() {
        findings.extend(
            starts(word)
                .into_iter()
                .filter_map(|start| undivided(&word[start..], official)),
        );
        for token in word.split(|c: char| c.is_control() || "<>\"«»“”`".contains(c)) {
            let token = trimmed(token);
            findings.extend(
                starts(token)
                    .into_iter()
                    .filter_map(|start| read(&token[start..], official)),
            );
        }
    }
    if findings.is_empty() {
        findings.extend(other_scheme(&joined).map(|scheme| LinkFinding::OtherKind { scheme }));
    }
    findings
}

#[uniffi::export]
pub fn inspect_links(text: &str, official: &[String]) -> Vec<LinkFinding> {
    if text.len() > MAX_TEXT {
        return vec![LinkFinding::TooLong];
    }
    let text = text.trim_matches(|c: char| c.is_whitespace() || c.is_control());
    let mut findings = Vec::new();
    for finding in found(text, official) {
        if findings.contains(&finding) {
            continue;
        }
        if findings.len() == MAX_LINKS {
            findings.push(LinkFinding::MoreLinks);
            break;
        }
        findings.push(finding);
    }
    findings
}

#[cfg(test)]
mod tests {
    use super::*;
    use proptest::prelude::*;

    fn official() -> Vec<String> {
        [
            "112.gov.ge",
            "www.gov.uk",
            "mia.gov.az",
            "info.urgence114.fr",
            "commission.europa.eu",
        ]
        .map(str::to_owned)
        .to_vec()
    }

    fn only(text: &str) -> LinkSite {
        match inspect_links(text, &official()).as_slice() {
            [LinkFinding::Site { site }] => site.clone(),
            other => panic!("{text}: {other:?}"),
        }
    }

    fn broken(text: &str) {
        assert!(
            matches!(
                inspect_links(text, &[]).as_slice(),
                [LinkFinding::Broken { .. }]
            ),
            "{text}"
        );
    }

    #[test]
    fn finds_the_domain_under_multi_level_endings() {
        for (link, host, domain) in [
            (
                "https://www.example.co.uk/a?b#c",
                "www.example.co.uk",
                "example.co.uk",
            ),
            (
                "https://login.bank.example.com.ge",
                "login.bank.example.com.ge",
                "example.com.ge",
            ),
            (
                "HTTPS://Paypal.com.Secure-Login.ru/",
                "paypal.com.secure-login.ru",
                "secure-login.ru",
            ),
            ("example.com.", "example.com", "example.com"),
            (
                "https:\\\\example.com\\@bank.com",
                "example.com",
                "example.com",
            ),
            ("https:example.com", "example.com", "example.com"),
            ("https://ex%61mple.com", "example.com", "example.com"),
            ("https://ｅｘａｍｐｌｅ。com", "example.com", "example.com"),
            ("https://example.com:443/", "example.com", "example.com"),
        ] {
            let site = only(link);
            assert_eq!(
                (site.host.as_str(), site.domain.as_deref()),
                (host, Some(domain)),
                "{link}"
            );
            assert_eq!(site.registered.as_deref(), Some(domain), "{link}");
            assert!(site.signs.is_empty(), "{link}: {:?}", site.signs);
        }
        let ending = only("https://co.uk/");
        assert_eq!((ending.domain, ending.registered), (None, None));
    }

    #[test]
    fn a_page_on_shared_hosting_names_the_registered_service() {
        let site = only("https://bank-login.github.io/");
        assert_eq!(site.domain.as_deref(), Some("bank-login.github.io"));
        assert_eq!(site.registered.as_deref(), Some("github.io"));
        assert_eq!(
            site.signs,
            [LinkSign::SharedHosting {
                service: "github.io".into()
            }]
        );
        for link in ["https://16.mchs.gov.ru", "https://pay.edu.ru/"] {
            assert_eq!(only(link).signs, [], "{link}");
        }
        let service = only("https://github.io/");
        assert_eq!(service.domain, None);
        assert_eq!(service.registered.as_deref(), Some("github.io"));
        let bucket = only("https://x.s3.amazonaws.com/");
        assert_eq!(bucket.registered.as_deref(), Some("amazonaws.com"));
    }

    #[test]
    fn cyrillic_and_georgian_lookalikes_have_a_sign() {
        let mixed = only("https://pаypal.com");
        assert_eq!(
            mixed.signs,
            [LinkSign::MixedScripts {
                letters: vec!["а (U+0430)".into()]
            }]
        );
        assert!(mixed.ascii_host.starts_with("xn--"));
        let georgian = only("https://gჿჿgle.com");
        assert_eq!(
            georgian.signs,
            [LinkSign::MixedScripts {
                letters: vec!["ჿ (U+10FF)".into()]
            }]
        );
        assert!(
            matches!(only("https://аррӏе.com").signs.as_slice(), [LinkSign::LatinLookalike { letters }] if letters.len() == 4)
        );
        assert!(matches!(
            only("https://ჿჿ.com").signs.as_slice(),
            [LinkSign::LatinLookalike { .. }]
        ));
        for honest in [
            "https://пример.рф",
            "https://сор.рф",
            "https://საქართველო.გე",
            "https://café.fr",
            "https://münchen.de",
        ] {
            assert!(only(honest).signs.is_empty(), "{honest}");
        }
    }

    #[test]
    fn punycode_shows_its_letters() {
        let site = only("https://www.xn--e1afmkfd.xn--p1ai/");
        assert_eq!(site.host, "www.пример.рф");
        assert_eq!(site.domain.as_deref(), Some("пример.рф"));
        assert_eq!(site.registered.as_deref(), Some("xn--e1afmkfd.xn--p1ai"));
        assert!(matches!(
            only("https://xn--pypal-4ve.com").signs.as_slice(),
            [LinkSign::MixedScripts { .. }]
        ));
        broken("https://xn--a.com");
        broken("https://xn--\u{0430}.com");
    }

    #[test]
    fn official_hosts_match_only_their_own_domain() {
        for (link, known) in [
            ("https://112.gov.ge/help", "112.gov.ge"),
            ("https://gov.uk/", "www.gov.uk"),
            ("https://urgence114.fr", "info.urgence114.fr"),
            ("https://ec.europa.eu", "commission.europa.eu"),
        ] {
            let site = only(link);
            assert_eq!(site.official.as_deref(), Some(known), "{link}");
            assert!(site.signs.is_empty(), "{link}");
        }
        for other in ["https://hmrc.gov.uk", "https://matsne.gov.ge"] {
            let site = only(other);
            assert_eq!((site.official, site.signs), (None, vec![]), "{other}");
        }
        for (link, known) in [
            ("https://112.gov.ge.pay-fine.com", "112.gov.ge"),
            ("https://112-gov-ge.com", "112.gov.ge"),
            ("https://gov.uk.refund.info", "www.gov.uk"),
            ("https://rnia.gov.az", "mia.gov.az"),
            ("https://urgence1l4.fr", "info.urgence114.fr"),
            ("https://еurора.eu", "commission.europa.eu"),
        ] {
            let site = only(link);
            assert_eq!(site.official, None, "{link}");
            assert!(
                site.signs.contains(&LinkSign::Imitation {
                    official: known.into()
                }),
                "{link}: {:?}",
                site.signs
            );
        }
    }

    #[test]
    fn user_info_addresses_ports_shorteners_and_http_have_signs() {
        let site = only("http://www.paypal.com:pass@evil.example.com:8080/x");
        assert_eq!(site.domain.as_deref(), Some("example.com"));
        assert_eq!(
            site.signs,
            [
                LinkSign::UserInfo,
                LinkSign::PlainHttp,
                LinkSign::UnusualPort { port: 8080 }
            ]
        );
        for (link, host) in [
            ("https://192.168.1.1/", "192.168.1.1"),
            ("https://3232235777/", "192.168.1.1"),
            ("https://0xC0.0250.257", "192.168.1.1"),
            ("https://[::1]/", "[::1]"),
            ("192.168.1.1/login", "192.168.1.1"),
        ] {
            let site = only(link);
            assert_eq!((site.host.as_str(), &site.domain), (host, &None), "{link}");
            assert_eq!(site.signs, [LinkSign::IpAddress], "{link}");
        }
        assert_eq!(only("https://bit.ly/abc").signs, [LinkSign::Shortener]);
        assert_eq!(
            only("https://example.com:80").signs,
            [LinkSign::UnusualPort { port: 80 }]
        );
    }

    #[test]
    fn finds_links_in_a_message() {
        let found = inspect_links(
            "Посылка ждёт: https://evil.example.com/a, (see www.example.org). Mail a@example.net or http://[bad. Версия 3.14, т.е. новая",
            &[],
        );
        let hosts: Vec<&str> = found
            .iter()
            .filter_map(|finding| match finding {
                LinkFinding::Site { site } => Some(site.host.as_str()),
                _ => None,
            })
            .collect();
        assert_eq!(hosts, ["evil.example.com", "www.example.org"]);
        assert!(matches!(found.last(), Some(LinkFinding::Broken { .. })));
        assert_eq!(found.len(), 3);
        assert_eq!(only("Открой:https://example.com").host, "example.com");
        assert_eq!(
            only("https://example.com https://example.com").host,
            "example.com"
        );
        let many: String = (0..20).map(|i| format!("https://a{i}.com ")).collect();
        let found = inspect_links(&many, &[]);
        assert_eq!(found.len(), MAX_LINKS + 1);
        assert_eq!(found.last(), Some(&LinkFinding::MoreLinks));
    }

    #[test]
    fn other_codes_and_malformed_input_are_not_sites() {
        for (code, scheme) in [
            ("tel:+995322000000", "tel"),
            ("WIFI:S:Free Wi-Fi;T:WPA;P:12345678;;", "wifi"),
            ("javascript:alert(1)", "javascript"),
            ("intent://scan/#Intent;end", "intent"),
        ] {
            assert_eq!(
                inspect_links(code, &[]),
                [LinkFinding::OtherKind {
                    scheme: scheme.into()
                }],
                "{code}"
            );
        }
        for text in [
            "",
            "   ",
            "hello",
            "a@example.com",
            "3.14",
            "file.zzzz",
            "..",
            ":",
            "@",
        ] {
            assert_eq!(inspect_links(text, &[]), [], "{text}");
        }
        for text in [
            "https://",
            "http://@",
            "https://a..com",
            "https://example.com:99999",
            "https://example.com:8a",
            "https://256.1.1.1",
            "https://1.2.3.4.5",
            "https://[::1",
            "https://exa%00mple.com",
            "https://%ff.com",
        ] {
            broken(text);
        }
    }

    fn hosts(text: &str) -> Vec<String> {
        inspect_links(text, &official())
            .into_iter()
            .map(|finding| match finding {
                LinkFinding::Site { site } => site.host,
                LinkFinding::OtherKind { scheme } => scheme + ":",
                other => panic!("{text}: {other:?}"),
            })
            .collect()
    }

    #[test]
    fn a_second_address_is_never_hidden() {
        for (text, expected) in [
            (
                "https://112.gov.ge\n.evil.com/",
                vec!["112.gov.ge.evil.com", "112.gov.ge"],
            ),
            (
                "https://112.gov.ge\t@evil.com",
                vec!["evil.com", "112.gov.ge"],
            ),
            ("ht\ntps://evil.com", vec!["evil.com"]),
            ("https://112.gov.ge\nСпасибо", vec!["112.gov.ge"]),
            (
                "https://good.com/<https://evil.com>",
                vec!["good.com", "evil.com"],
            ),
            (
                "https://good.com/,HTTPS://evil.com",
                vec!["good.com", "evil.com"],
            ),
            (
                "intent://pay#https://112.gov.ge/",
                vec!["intent:", "112.gov.ge"],
            ),
            (
                "SMSTO:+995:Open https://evil.com",
                vec!["smsto:", "evil.com"],
            ),
            ("mailto:a@example.com?subject=x", vec!["mailto:"]),
            ("Link: https://evil.com", vec!["evil.com"]),
            ("Link:\nhttps://evil.com", vec!["evil.com"]),
            (
                "https://112.gov.ge\n.evil.com/ x",
                vec!["112.gov.ge.evil.com", "112.gov.ge"],
            ),
            (
                "https://112.gov.ge @evil.com/",
                vec!["evil.com", "112.gov.ge"],
            ),
            (
                "https://112.gov.ge/ tel:+995900",
                vec!["112.gov.ge", "tel:"],
            ),
            (
                "https://112.gov.ge/ <shortcuts://run>",
                vec!["112.gov.ge", "shortcuts:"],
            ),
            ("java\nscript:alert(1)", vec!["javascript:"]),
            ("bit\ncoin:abc", vec!["bitcoin:"]),
            (
                "bit\ncoin:abc?x=https://112.gov.ge/",
                vec!["bitcoin:", "112.gov.ge"],
            ),
            ("cus\ntom:abc", vec!["custom:"]),
            ("Hello\nhttps://evil.com", vec!["evil.com"]),
            ("Hi\nLink:\nhttps://evil.com", vec!["evil.com"]),
            (
                "https://112.gov.ge/ sip:+995900",
                vec!["112.gov.ge", "sip:"],
            ),
            ("https://112.gov.ge\n@router/", vec!["router", "112.gov.ge"]),
            ("https://112.gov.ge<@router/", vec!["router", "112.gov.ge"]),
            ("\u{1}tel:+995900", vec!["tel:"]),
            ("https://112.gov.ge/ Time:12", vec!["112.gov.ge"]),
        ] {
            assert_eq!(hosts(text), expected, "{text}");
        }
        for quote in ['"', '<', '>', '`', '“', '”', '«', '»'] {
            for before in ["", "See "] {
                let text = format!("{before}https://112.gov.ge{quote}@evil.com");
                let found = inspect_links(&text, &official());
                assert!(
                    matches!(&found[0], LinkFinding::Site { site }
                        if site.host == "evil.com" && site.signs == [LinkSign::UserInfo]),
                    "{text}: {found:?}"
                );
            }
        }
    }

    #[test]
    fn long_input_has_a_limit() {
        let long = format!("https://example.com/{}", "a".repeat(MAX_TEXT));
        assert_eq!(inspect_links(&long, &[]), [LinkFinding::TooLong]);
        assert_eq!(
            only(&format!("https://example.com/{}", "a".repeat(10_000))).host,
            "example.com"
        );
        broken(&format!("https://{}.com", "a".repeat(64)));
        broken(&format!("https://{}com", "a.".repeat(200)));
        broken(&format!("https://{}.com", "а".repeat(8_000)));
    }

    #[test]
    fn every_shortener_is_its_own_domain() {
        for name in SHORTENERS {
            assert_eq!(only(name).signs, [LinkSign::Shortener], "{name}");
        }
    }

    proptest! {
        #[test]
        fn any_text_has_bounded_findings(text in any::<String>(), prefix in "(https?:/{0,3})?") {
            let found = inspect_links(&(prefix + &text), &official());
            prop_assert!(found.len() <= MAX_LINKS + 1);
        }

        #[test]
        fn a_site_keeps_its_host(name in "[a-z]{1,20}", path in "[/?#][a-zA-Z0-9@:./?=#%-]{0,40}") {
            let site = match inspect_links(&format!("https://{name}.com{path}"), &[]).as_slice() {
                [LinkFinding::Site { site }] => site.clone(),
                other => panic!("{other:?}"),
            };
            prop_assert_eq!(site.host, format!("{name}.com"));
        }
    }
}
