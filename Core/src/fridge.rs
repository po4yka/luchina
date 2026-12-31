//! Time that a fridge and a freezer stay cold without power.
//! The FDA and the CDC give these limits only for doors that stay closed.

const HOUR: f64 = 3600.;
const FRIDGE: f64 = 4. * HOUR;
const FULL_FREEZER: f64 = 48. * HOUR;
const HALF_FREEZER: f64 = 24. * HOUR;

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum FreezerFill {
    Full,
    Half,
    /// Also a freezer that is less than half full. The sources give no time for it.
    Unknown,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum DoorUse {
    Closed,
    Opened,
    Unknown,
}

/// A reason why the closed-door time is not reliable.
#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum ColdDoubt {
    DoorOpened,
    DoorUnknown,
    FillUnknown,
    TimeUnknown,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum ColdStatus {
    /// The limit is not reached and no input is in doubt.
    Within,
    /// The food can already be warm. `limit` is only the latest possible time.
    Doubtful,
    Passed,
}

/// Times are in seconds. No status means that food is safe.
#[derive(Clone, Debug, PartialEq, uniffi::Record)]
pub struct ColdEstimate {
    pub status: ColdStatus,
    /// Time from the start of the power cut to the limit with a closed door.
    pub limit: f64,
    /// Zero after the limit.
    pub left: f64,
    pub doubts: Vec<ColdDoubt>,
}

fn estimate(
    elapsed: f64,
    limit: f64,
    door: DoorUse,
    fill_known: bool,
    time_known: bool,
) -> Option<ColdEstimate> {
    if !(elapsed.is_finite() && elapsed >= 0.) {
        return None;
    }
    let mut doubts = Vec::new();
    match door {
        DoorUse::Closed => {}
        DoorUse::Opened => doubts.push(ColdDoubt::DoorOpened),
        DoorUse::Unknown => doubts.push(ColdDoubt::DoorUnknown),
    }
    if !fill_known {
        doubts.push(ColdDoubt::FillUnknown);
    }
    if !time_known {
        doubts.push(ColdDoubt::TimeUnknown);
    }
    let status = if elapsed >= limit {
        ColdStatus::Passed
    } else if doubts.is_empty() {
        ColdStatus::Within
    } else {
        ColdStatus::Doubtful
    };
    Some(ColdEstimate {
        status,
        limit,
        left: (limit - elapsed).max(0.),
        doubts,
    })
}

/// Returns no value for a power cut that starts in the future.
#[uniffi::export]
pub fn fridge_cold_time(elapsed: f64, door: DoorUse, time_known: bool) -> Option<ColdEstimate> {
    estimate(elapsed, FRIDGE, door, true, time_known)
}

/// An unknown fill uses the shorter limit. Returns no value for a power cut that starts in the future.
#[uniffi::export]
pub fn freezer_cold_time(
    elapsed: f64,
    fill: FreezerFill,
    door: DoorUse,
    time_known: bool,
) -> Option<ColdEstimate> {
    let limit = match fill {
        FreezerFill::Full => FULL_FREEZER,
        FreezerFill::Half | FreezerFill::Unknown => HALF_FREEZER,
    };
    estimate(
        elapsed,
        limit,
        door,
        fill != FreezerFill::Unknown,
        time_known,
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    fn fridge(hours: f64, door: DoorUse) -> ColdEstimate {
        fridge_cold_time(hours * HOUR, door, true).unwrap()
    }

    fn freezer(hours: f64, fill: FreezerFill, door: DoorUse) -> ColdEstimate {
        freezer_cold_time(hours * HOUR, fill, door, true).unwrap()
    }

    #[test]
    fn closed_doors_use_the_limits_of_the_sources() {
        let value = fridge(1., DoorUse::Closed);
        assert_eq!(value.status, ColdStatus::Within);
        assert_eq!((value.limit, value.left), (4. * HOUR, 3. * HOUR));
        assert!(value.doubts.is_empty());
        for (fill, limit) in [(FreezerFill::Full, 48.), (FreezerFill::Half, 24.)] {
            let value = freezer(1., fill, DoorUse::Closed);
            assert_eq!(value.status, ColdStatus::Within);
            assert_eq!(
                (value.limit, value.left),
                (limit * HOUR, (limit - 1.) * HOUR)
            );
        }
    }

    #[test]
    fn the_limit_itself_has_passed() {
        for (value, passed) in [
            (fridge(3.999, DoorUse::Closed), false),
            (fridge(4., DoorUse::Closed), true),
            (freezer(23.999, FreezerFill::Half, DoorUse::Closed), false),
            (freezer(24., FreezerFill::Half, DoorUse::Closed), true),
            (freezer(47.999, FreezerFill::Full, DoorUse::Closed), false),
            (freezer(48., FreezerFill::Full, DoorUse::Closed), true),
        ] {
            assert_eq!(value.status == ColdStatus::Passed, passed);
            assert_eq!(value.left == 0., passed);
        }
        assert_eq!(fridge(1e6, DoorUse::Closed).left, 0.);
    }

    #[test]
    fn a_doubt_is_never_within_the_limit() {
        for (door, doubt) in [
            (DoorUse::Opened, ColdDoubt::DoorOpened),
            (DoorUse::Unknown, ColdDoubt::DoorUnknown),
        ] {
            for value in [
                fridge(0., door),
                freezer(0., FreezerFill::Full, door),
                freezer(0., FreezerFill::Half, door),
            ] {
                assert_eq!(value.status, ColdStatus::Doubtful);
                assert_eq!(value.doubts, [doubt]);
            }
            assert_eq!(fridge(4., door).status, ColdStatus::Passed);
        }
    }

    #[test]
    fn an_unknown_fill_uses_the_shorter_limit_and_stays_in_doubt() {
        let value = freezer(1., FreezerFill::Unknown, DoorUse::Closed);
        assert_eq!(value.limit, 24. * HOUR);
        assert_eq!(value.status, ColdStatus::Doubtful);
        assert_eq!(value.doubts, [ColdDoubt::FillUnknown]);
        assert_eq!(
            freezer(1., FreezerFill::Unknown, DoorUse::Unknown).doubts,
            [ColdDoubt::DoorUnknown, ColdDoubt::FillUnknown]
        );
    }

    #[test]
    fn an_uncertain_time_is_in_doubt() {
        let values = [
            fridge_cold_time(HOUR, DoorUse::Closed, false),
            freezer_cold_time(HOUR, FreezerFill::Full, DoorUse::Closed, false),
        ];
        for value in values.map(Option::unwrap) {
            assert_eq!(value.status, ColdStatus::Doubtful);
            assert_eq!(value.doubts, [ColdDoubt::TimeUnknown]);
        }
    }

    #[test]
    fn a_future_start_and_invalid_times_have_no_result() {
        for elapsed in [-1., f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
            assert_eq!(fridge_cold_time(elapsed, DoorUse::Closed, true), None);
            assert_eq!(
                freezer_cold_time(elapsed, FreezerFill::Full, DoorUse::Closed, true),
                None
            );
        }
    }
}
