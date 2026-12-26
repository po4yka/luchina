//! Rules for a manual connectivity check. They describe what the check observed and never name a cause.

/// A user report describes the current state for this time.
const REPORT_SECONDS: i64 = 2 * 3600;

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum NetworkPath {
    Available,
    Missing,
    /// For example a satellite link. The check sends no request.
    UltraConstrained,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum SignInCheck {
    Expected,
    /// Another page or a redirect came back from a page with a known text.
    Different,
    NoAnswer,
}

/// `expected` is true if the page has its known text.
#[uniffi::export]
pub fn sign_in_check(status: Option<u16>, expected: bool) -> SignInCheck {
    match status {
        Some(200) if expected => SignInCheck::Expected,
        // 511 tells a client that this network needs a sign-in.
        Some(200..=399 | 511) => SignInCheck::Different,
        _ => SignInCheck::NoAnswer,
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum ProbeFailure {
    Name,
    Connection,
    Security,
    TimedOut,
    Offline,
    Other,
}

/// The three stages come from the measurements of iOS, which can be absent.
#[derive(Clone, Copy, Debug, Default, uniffi::Record)]
pub struct ProbeEvidence {
    pub status: Option<u16>,
    pub failure: Option<ProbeFailure>,
    /// The search for the address started and did not end.
    pub lookup_pending: bool,
    pub name_found: bool,
    pub secured: bool,
}

/// No value if the check did not reach the stage or cannot know its result.
#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Record)]
pub struct ProbeStages {
    pub name: Option<bool>,
    pub secure: Option<bool>,
}

#[uniffi::export]
pub fn probe_stages(evidence: ProbeEvidence) -> ProbeStages {
    let known = |yes: bool, no: bool| if yes { Some(true) } else { no.then_some(false) };
    let result = site_result(evidence);
    let answered = matches!(result, SiteResult::Responded | SiteResult::ErrorAnswer);
    let refused = result == SiteResult::NotSecure;
    let connection_failed = result == SiteResult::NoConnection;
    ProbeStages {
        name: known(
            answered || refused || connection_failed || evidence.name_found,
            result == SiteResult::NameNotFound,
        ),
        secure: known(answered || (evidence.secured && !refused), refused),
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum SiteResult {
    Responded,
    /// A secure answer with an error status, or an answer that the check cannot use.
    ErrorAnswer,
    NameNotFound,
    NoConnection,
    NotSecure,
    TooSlow,
    Offline,
    Unclear,
}

#[uniffi::export]
pub fn site_result(evidence: ProbeEvidence) -> SiteResult {
    match (evidence.failure, evidence.status) {
        // The check does not follow a redirect. The redirect itself is an answer from the site.
        (None, Some(200..=399)) => SiteResult::Responded,
        (None, Some(_)) => SiteResult::ErrorAnswer,
        (Some(ProbeFailure::Name), _) => SiteResult::NameNotFound,
        (Some(ProbeFailure::TimedOut), _) if evidence.lookup_pending => SiteResult::NameNotFound,
        (Some(ProbeFailure::TimedOut), _) => SiteResult::TooSlow,
        (Some(ProbeFailure::Connection), _) => SiteResult::NoConnection,
        (Some(ProbeFailure::Security), _) => SiteResult::NotSecure,
        (Some(ProbeFailure::Offline), _) => SiteResult::Offline,
        (Some(ProbeFailure::Other), _) | (None, None) => SiteResult::Unclear,
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum Connectivity {
    AllRespond,
    SomeRespond,
    NoneRespond,
    NoPath,
    SignInPossible,
    NamesFail,
    SecurityFails,
    Inconclusive,
}

#[uniffi::export]
pub fn diagnose(path: NetworkPath, sign_in: SignInCheck, sites: Vec<SiteResult>) -> Connectivity {
    match path {
        NetworkPath::Missing => return Connectivity::NoPath,
        NetworkPath::UltraConstrained => return Connectivity::Inconclusive,
        NetworkPath::Available => {}
    }
    // One site cannot separate a problem of the site from a problem of the connection.
    if sites.len() < 2 {
        return Connectivity::Inconclusive;
    }
    let all = |result| sites.iter().all(|site| *site == result);
    if all(SiteResult::Responded) {
        return Connectivity::AllRespond;
    }
    if sign_in == SignInCheck::Different {
        return Connectivity::SignInPossible;
    }
    if sites.contains(&SiteResult::Responded) {
        return Connectivity::SomeRespond;
    }
    if all(SiteResult::Offline) {
        return Connectivity::NoPath;
    }
    // The known page came back, so the connection works at least in part and the failures need another check.
    let silent = sign_in == SignInCheck::NoAnswer;
    if all(SiteResult::NameNotFound) && silent {
        return Connectivity::NamesFail;
    }
    if all(SiteResult::NotSecure) {
        return Connectivity::SecurityFails;
    }
    let failed = |site: &SiteResult| {
        matches!(
            site,
            SiteResult::NameNotFound
                | SiteResult::NoConnection
                | SiteResult::NotSecure
                | SiteResult::TooSlow
        )
    };
    if silent && sites.iter().all(failed) {
        return Connectivity::NoneRespond;
    }
    Connectivity::Inconclusive
}

/// A report from the future means that the clock changed, so its age is unknown.
#[uniffi::export]
pub fn report_is_current(age_seconds: i64) -> bool {
    (0..=REPORT_SECONDS).contains(&age_seconds)
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum NextStep {
    SendUpdates,
    UseWorkingSites,
    CallOrText,
    CheckRadios,
    OpenSignIn,
    TryAnotherNetwork,
    CheckClock,
    FollowPlan,
    /// The user reported that calls and SMS do not work.
    OnlyPlan,
    Repeat,
}

/// `calls` and `sms` contain only current reports.
#[uniffi::export]
pub fn next_step(result: Connectivity, calls: Option<bool>, sms: Option<bool>) -> NextStep {
    let phone = calls == Some(true) || sms == Some(true);
    match result {
        Connectivity::AllRespond => NextStep::SendUpdates,
        Connectivity::SomeRespond => NextStep::UseWorkingSites,
        Connectivity::NoPath | Connectivity::NoneRespond if phone => NextStep::CallOrText,
        Connectivity::NoPath => NextStep::CheckRadios,
        Connectivity::NoneRespond if calls == Some(false) && sms == Some(false) => {
            NextStep::OnlyPlan
        }
        Connectivity::NoneRespond => NextStep::FollowPlan,
        Connectivity::SignInPossible => NextStep::OpenSignIn,
        Connectivity::NamesFail => NextStep::TryAnotherNetwork,
        Connectivity::SecurityFails => NextStep::CheckClock,
        Connectivity::Inconclusive => NextStep::Repeat,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use NetworkPath::Available;
    use SignInCheck::{Different, Expected, NoAnswer};

    fn failed(failure: ProbeFailure) -> SiteResult {
        site_result(ProbeEvidence {
            failure: Some(failure),
            ..Default::default()
        })
    }

    fn answered(status: u16) -> SiteResult {
        site_result(ProbeEvidence {
            status: Some(status),
            ..Default::default()
        })
    }

    #[test]
    fn each_failure_has_its_own_result() {
        assert_eq!(failed(ProbeFailure::Name), SiteResult::NameNotFound);
        assert_eq!(failed(ProbeFailure::Connection), SiteResult::NoConnection);
        assert_eq!(failed(ProbeFailure::Security), SiteResult::NotSecure);
        assert_eq!(failed(ProbeFailure::TimedOut), SiteResult::TooSlow);
        assert_eq!(failed(ProbeFailure::Offline), SiteResult::Offline);
        assert_eq!(failed(ProbeFailure::Other), SiteResult::Unclear);
        let pending = ProbeEvidence {
            failure: Some(ProbeFailure::TimedOut),
            lookup_pending: true,
            ..Default::default()
        };
        assert_eq!(site_result(pending), SiteResult::NameNotFound);
    }

    #[test]
    fn a_stage_without_evidence_stays_unknown() {
        let stages = |status, failure, name_found, secured| {
            let evidence = ProbeEvidence {
                status,
                failure,
                name_found,
                secured,
                ..Default::default()
            };
            let result = probe_stages(evidence);
            (result.name, result.secure)
        };
        let (yes, no) = (Some(true), Some(false));
        assert_eq!(stages(Some(200), None, false, false), (yes, yes));
        assert_eq!(
            stages(None, Some(ProbeFailure::Name), false, false),
            (no, None)
        );
        assert_eq!(
            stages(None, Some(ProbeFailure::Security), false, false),
            (yes, no)
        );
        assert_eq!(
            stages(None, Some(ProbeFailure::Connection), false, false),
            (yes, None)
        );
        let slow = Some(ProbeFailure::TimedOut);
        assert_eq!(stages(None, slow, false, false), (None, None));
        assert_eq!(stages(None, slow, true, false), (yes, None));
        assert_eq!(stages(None, slow, true, true), (yes, yes));
        assert_eq!(
            stages(None, Some(ProbeFailure::Offline), false, false),
            (None, None)
        );
    }

    #[test]
    fn a_redirect_is_an_answer_and_an_error_status_is_not_a_failed_connection() {
        assert_eq!(answered(200), SiteResult::Responded);
        assert_eq!(answered(302), SiteResult::Responded);
        assert_eq!(answered(403), SiteResult::ErrorAnswer);
        assert_eq!(answered(503), SiteResult::ErrorAnswer);
        assert_eq!(
            diagnose(Available, NoAnswer, vec![answered(503); 3]),
            Connectivity::Inconclusive
        );
    }

    #[test]
    fn only_a_changed_page_suggests_a_sign_in() {
        assert_eq!(sign_in_check(Some(200), true), Expected);
        assert_eq!(sign_in_check(Some(200), false), Different);
        assert_eq!(sign_in_check(Some(302), false), Different);
        assert_eq!(sign_in_check(Some(511), false), Different);
        assert_eq!(sign_in_check(Some(503), false), NoAnswer);
        assert_eq!(sign_in_check(None, false), NoAnswer);
    }

    #[test]
    fn a_path_without_requests_has_no_other_conclusion() {
        let sites = vec![SiteResult::Responded; 3];
        assert_eq!(
            diagnose(NetworkPath::Missing, Different, sites.clone()),
            Connectivity::NoPath
        );
        assert_eq!(
            diagnose(NetworkPath::UltraConstrained, NoAnswer, sites),
            Connectivity::Inconclusive
        );
    }

    #[test]
    fn a_restricted_router_is_not_reported_as_an_outage() {
        use SiteResult::*;
        // The router shows its own page and breaks or drops all secure connections.
        for result in [NotSecure, TooSlow, NameNotFound, NoConnection] {
            assert_eq!(
                diagnose(Available, Different, vec![result; 4]),
                Connectivity::SignInPossible
            );
        }
        // It permits one site before the sign-in.
        assert_eq!(
            diagnose(Available, Different, vec![Responded, TooSlow]),
            Connectivity::SignInPossible
        );
        // After the sign-in the changed page alone has no effect.
        assert_eq!(
            diagnose(Available, Different, vec![Responded; 4]),
            Connectivity::AllRespond
        );
        // It answers for names only.
        assert_eq!(
            diagnose(Available, NoAnswer, vec![NoConnection; 4]),
            Connectivity::NoneRespond
        );
    }

    #[test]
    fn a_conclusion_needs_the_same_evidence_from_all_sites() {
        use SiteResult::*;
        let check = |sites| diagnose(Available, NoAnswer, sites);
        assert_eq!(check(vec![Responded; 4]), Connectivity::AllRespond);
        assert_eq!(
            check(vec![Responded, TooSlow, NotSecure]),
            Connectivity::SomeRespond
        );
        assert_eq!(
            check(vec![Responded, ErrorAnswer]),
            Connectivity::SomeRespond
        );
        assert_eq!(check(vec![NameNotFound; 4]), Connectivity::NamesFail);
        assert_eq!(
            check(vec![NameNotFound, TooSlow]),
            Connectivity::NoneRespond
        );
        assert_eq!(check(vec![NotSecure; 2]), Connectivity::SecurityFails);
        assert_eq!(check(vec![TooSlow; 4]), Connectivity::NoneRespond);
        assert_eq!(check(vec![Offline; 4]), Connectivity::NoPath);
        assert_eq!(check(vec![Offline, TooSlow]), Connectivity::Inconclusive);
        assert_eq!(check(vec![TooSlow, Unclear]), Connectivity::Inconclusive);
        assert_eq!(check(vec![Responded]), Connectivity::Inconclusive);
        assert_eq!(check(vec![]), Connectivity::Inconclusive);
    }

    #[test]
    fn a_working_known_page_contradicts_a_failure_of_names_or_of_the_connection() {
        use SiteResult::*;
        for result in [NameNotFound, TooSlow, NoConnection] {
            assert_eq!(
                diagnose(Available, Expected, vec![result; 4]),
                Connectivity::Inconclusive
            );
        }
        assert_eq!(
            diagnose(Available, Expected, vec![NotSecure; 4]),
            Connectivity::SecurityFails
        );
    }

    #[test]
    fn a_report_becomes_old() {
        assert!(report_is_current(0));
        assert!(report_is_current(7200));
        assert!(!report_is_current(7201));
        assert!(!report_is_current(-1));
    }

    #[test]
    fn a_working_phone_changes_the_next_step_only_without_internet() {
        let yes = Some(true);
        for result in [Connectivity::NoPath, Connectivity::NoneRespond] {
            assert_eq!(next_step(result, yes, None), NextStep::CallOrText);
            assert_eq!(next_step(result, Some(false), yes), NextStep::CallOrText);
            assert_ne!(next_step(result, None, None), NextStep::CallOrText);
        }
        let no = Some(false);
        assert_eq!(
            next_step(Connectivity::NoneRespond, no, no),
            NextStep::OnlyPlan
        );
        assert_eq!(
            next_step(Connectivity::NoneRespond, no, None),
            NextStep::FollowPlan
        );
        assert_eq!(
            next_step(Connectivity::AllRespond, yes, yes),
            NextStep::SendUpdates
        );
        assert_eq!(
            next_step(Connectivity::SignInPossible, yes, None),
            NextStep::OpenSignIn
        );
        assert_eq!(
            next_step(Connectivity::Inconclusive, yes, yes),
            NextStep::Repeat
        );
    }
}
