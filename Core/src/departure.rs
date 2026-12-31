//! The time of a walk and the latest time to start it. All times are seconds since 1970, UTC,
//! so changes of the clock and midnight need no rules here.
//!
//! The fast end uses the rule of Mountaineering Scotland: the pace and 1 minute for each 10 m of ascent.
//! The slow end uses the height rule of the New Zealand Mountain Safety Council: 20 minutes for each
//! 100 m of ascent and 15 minutes for each 100 m of descent. It also uses `SLOWER` for the pace.

use crate::sky::{Daylight, sun_day};

/// Seconds for each metre of height.
const FAST_ASCENT: f64 = 6.;
const SLOW_ASCENT: f64 = 12.;
const SLOW_DESCENT: f64 = 9.;
/// Our own margin, not a value from a source: a person with a pace of 4 km/h walks at 3 km/h.
const SLOWER: f64 = 4. / 3.;
const DAY: f64 = 86400.;

/// The distance and heights are for the way to the destination, also if the walk returns.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct Walk {
    pub kilometres: f64,
    /// `None` is an unknown height and not zero.
    pub ascent: Option<f64>,
    pub descent: Option<f64>,
    /// The pace of the slowest person on level ground in km/h.
    pub pace: f64,
    /// Minutes for the full walk.
    pub breaks: f64,
    pub reserve: f64,
    /// The walk goes back on the same way.
    pub returns: bool,
}

/// Seconds, with the breaks and without the reserve.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct WalkTime {
    pub shortest: f64,
    pub longest: f64,
    /// The times do not include an unknown ascent or descent.
    pub excludes_height: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum DepartureState {
    InTime,
    /// The latest departure is before the present time.
    Past,
    /// The latest departure is before the start of the daylight.
    LongerThanDaylight,
}

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct Departure {
    pub time: WalkTime,
    pub latest: f64,
    /// The latest time to start the way back. It includes half of the breaks after it.
    pub turnaround: Option<f64>,
    pub state: DepartureState,
}

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Enum)]
pub enum DaylightWindow {
    Light {
        from: f64,
        until: f64,
    },
    /// The Sun stays up for more than a day.
    NoSunset,
    NoSunrise,
}

/// Seconds for one direction: fast and slow.
fn leg(walk: &Walk, ascent: Option<f64>, descent: Option<f64>) -> (f64, f64) {
    let level = walk.kilometres / walk.pace * 3600.;
    let (ascent, descent) = (ascent.unwrap_or(0.), descent.unwrap_or(0.));
    (
        level + ascent * FAST_ASCENT,
        level * SLOWER + ascent * SLOW_ASCENT + descent * SLOW_DESCENT,
    )
}

fn valid(walk: &Walk) -> bool {
    let height = |value: Option<f64>| value.is_none_or(|v| (0.0..=10_000.).contains(&v));
    walk.kilometres > 0.
        && walk.kilometres <= 100.
        && height(walk.ascent)
        && height(walk.descent)
        && (0.5..=8.).contains(&walk.pace)
        && (0.0..=1440.).contains(&walk.breaks)
        && (0.0..=1440.).contains(&walk.reserve)
}

fn legs(walk: &Walk) -> ((f64, f64), (f64, f64)) {
    let back = if walk.returns {
        leg(walk, walk.descent, walk.ascent)
    } else {
        (0., 0.)
    };
    (leg(walk, walk.ascent, walk.descent), back)
}

/// Returns no value for input outside the limits.
#[uniffi::export]
pub fn walk_time(walk: Walk) -> Option<WalkTime> {
    valid(&walk).then(|| {
        let (out, back) = legs(&walk);
        let breaks = walk.breaks * 60.;
        WalkTime {
            shortest: out.0 + back.0 + breaks,
            longest: out.1 + back.1 + breaks,
            excludes_height: walk.ascent.is_none() || walk.descent.is_none(),
        }
    })
}

/// Uses the slow end of the range. `light` is the start of the daylight if it is known.
/// The times are rounded down to 5 minutes, because an earlier time is safer.
#[uniffi::export]
pub fn departure(walk: Walk, deadline: f64, light: Option<f64>, now: f64) -> Option<Departure> {
    if !deadline.is_finite() || !now.is_finite() || light.is_some_and(|l| !l.is_finite()) {
        return None;
    }
    let time = walk_time(walk)?;
    let early = |t: f64| (t / 300.).floor() * 300.;
    let end = deadline - walk.reserve * 60.;
    let latest = early(end - time.longest);
    let state = if light.is_some_and(|l| latest < l) {
        DepartureState::LongerThanDaylight
    } else if latest < now {
        DepartureState::Past
    } else {
        DepartureState::InTime
    };
    let back = legs(&walk).1.1;
    Some(Departure {
        time,
        latest,
        turnaround: walk
            .returns
            .then(|| early(end - back - walk.breaks * 60. / 2.)),
        state,
    })
}

/// The daylight that starts on a local day. Its end can be after midnight.
/// Near a polar day, the Sun can also set shortly before the first sunrise. The result does not include that earlier light.
/// `start` and `end` limit the local day, as for `sun_day`.
#[uniffi::export]
pub fn daylight_window(
    latitude: f64,
    longitude: f64,
    start: f64,
    end: f64,
) -> Option<DaylightWindow> {
    let day = sun_day(latitude, longitude, start, end, start)?;
    Some(match (day.daylight, day.rises.first(), day.sets.first()) {
        (Daylight::PolarNight, ..) => DaylightWindow::NoSunrise,
        (Daylight::PolarDay, ..) => DaylightWindow::NoSunset,
        (Daylight::Changes, Some(&from), _) => {
            let until = sun_day(latitude, longitude, start, end, from + 60.)?.next_set;
            if until - from > DAY {
                DaylightWindow::NoSunset
            } else {
                DaylightWindow::Light { from, until }
            }
        }
        // The Sun is up at the start of the day and does not rise again.
        (Daylight::Changes, None, Some(&until)) => DaylightWindow::Light { from: start, until },
        (Daylight::Changes, None, None) => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    const HOUR: f64 = 3600.;

    fn walk() -> Walk {
        Walk {
            kilometres: 8.,
            ascent: Some(600.),
            descent: Some(0.),
            pace: 4.,
            breaks: 0.,
            reserve: 0.,
            returns: false,
        }
    }

    #[test]
    fn published_rules() {
        // Mountaineering Scotland: 2 h for 8 km at 4 km/h and 1 h for 600 m.
        let time = walk_time(walk()).unwrap();
        assert!((time.shortest - 3. * HOUR).abs() < 1e-6);
        // 8 km at 3 km/h and, from New Zealand, 2 h for 600 m of ascent.
        assert!((time.longest - (8. / 3. + 2.) * HOUR).abs() < 1e-6);
        // New Zealand: 15 minutes for each 100 m of descent.
        let down = walk_time(Walk {
            ascent: Some(0.),
            descent: Some(400.),
            ..walk()
        })
        .unwrap();
        assert!((down.shortest - 2. * HOUR).abs() < 1e-6);
        assert!((down.longest - (8. / 3. + 1.) * HOUR).abs() < 1e-6);
    }

    #[test]
    fn return_swaps_the_heights() {
        let out = walk_time(Walk {
            descent: Some(100.),
            ..walk()
        })
        .unwrap();
        let back = walk_time(Walk {
            ascent: Some(100.),
            descent: Some(600.),
            ..walk()
        })
        .unwrap();
        let both = walk_time(Walk {
            descent: Some(100.),
            returns: true,
            breaks: 30.,
            ..walk()
        })
        .unwrap();
        assert!((both.shortest - out.shortest - back.shortest - HOUR / 2.).abs() < 1e-6);
        assert!((both.longest - out.longest - back.longest - HOUR / 2.).abs() < 1e-6);
    }

    #[test]
    fn unknown_height_is_reported() {
        for (ascent, descent, excluded) in [
            (None, None, true),
            (Some(600.), None, true),
            (None, Some(0.), true),
            (Some(0.), Some(0.), false),
        ] {
            let time = walk_time(Walk {
                ascent,
                descent,
                ..walk()
            })
            .unwrap();
            assert_eq!(time.excludes_height, excluded);
        }
    }

    #[test]
    fn invalid_input() {
        let bad = [f64::NAN, f64::INFINITY, -1.];
        for value in bad.into_iter().chain([0., 100.1]) {
            assert_eq!(
                walk_time(Walk {
                    kilometres: value,
                    ..walk()
                }),
                None
            );
        }
        for value in bad.into_iter().chain([0., 0.4, 8.1]) {
            assert_eq!(
                walk_time(Walk {
                    pace: value,
                    ..walk()
                }),
                None
            );
        }
        for value in bad.into_iter().chain([10_001.]) {
            for changed in [
                Walk {
                    ascent: Some(value),
                    ..walk()
                },
                Walk {
                    descent: Some(value),
                    ..walk()
                },
                Walk {
                    breaks: value,
                    ..walk()
                },
                Walk {
                    reserve: value,
                    ..walk()
                },
            ] {
                assert_eq!(walk_time(changed), None);
            }
        }
        assert_eq!(departure(walk(), f64::NAN, None, 0.), None);
        assert_eq!(departure(walk(), 0., Some(f64::NAN), 0.), None);
        assert_eq!(departure(walk(), 0., None, f64::INFINITY), None);
    }

    #[test]
    fn departure_uses_the_slow_end() {
        // 4 h 40 min on the way, 30 min of breaks and 60 min of reserve.
        let walk = Walk {
            breaks: 30.,
            reserve: 60.,
            ..walk()
        };
        let deadline = 100. * HOUR;
        let latest = deadline - 6. * HOUR - 600.;
        let result = departure(walk, deadline, None, 0.).unwrap();
        assert_eq!(result.latest, latest);
        assert_eq!(result.turnaround, None);
        assert_eq!(result.state, DepartureState::InTime);
        // An uneven time goes down to 5 minutes.
        let uneven = departure(walk, deadline + 299., None, 0.).unwrap();
        assert_eq!(uneven.latest, latest);
        let earlier = departure(walk, deadline - 1., None, 0.).unwrap();
        assert_eq!(earlier.latest, latest - 300.);
    }

    #[test]
    fn states() {
        let deadline = 100. * HOUR;
        let latest = departure(walk(), deadline, None, 0.).unwrap().latest;
        let state = |light, now| departure(walk(), deadline, light, now).unwrap().state;
        assert_eq!(state(Some(latest), latest), DepartureState::InTime);
        assert_eq!(state(None, latest + 1.), DepartureState::Past);
        assert_eq!(state(Some(0.), latest + 1.), DepartureState::Past);
        // Another day does not help, so this state is first.
        assert_eq!(
            state(Some(latest + 1.), latest + 1.),
            DepartureState::LongerThanDaylight
        );
    }

    #[test]
    fn turnaround_leaves_the_way_back() {
        let walk = Walk {
            returns: true,
            breaks: 60.,
            reserve: 60.,
            ..walk()
        };
        let deadline = 100. * HOUR;
        let result = departure(walk, deadline, None, 0.).unwrap();
        // The way back goes down 600 m: 2 h 40 min and 1 h 30 min. Then half of the breaks and the reserve.
        assert_eq!(result.turnaround, Some(deadline - 5. * HOUR - 2400.));
        assert!(result.latest < result.turnaround.unwrap());
    }

    fn window(latitude: f64, longitude: f64, start: f64) -> DaylightWindow {
        daylight_window(latitude, longitude, start, start + DAY).unwrap()
    }

    #[test]
    fn daylight_on_a_usual_day() {
        // Berlin, 29 March 2026, 23 hours. The U.S. Naval Observatory: 04:48 and 17:35 UTC.
        let start = 1_774_738_800.;
        let DaylightWindow::Light { from, until } =
            daylight_window(52.52, 13.405, start, start + 23. * HOUR).unwrap()
        else {
            panic!("no daylight");
        };
        let day = 1_774_742_400.;
        assert!((from - day - 4. * HOUR - 48. * 60.).abs() < 90.);
        assert!((until - day - 17. * HOUR - 35. * 60.).abs() < 90.);
    }

    #[test]
    fn polar_day_and_night() {
        // Tromsø, UTC+2 in summer and UTC+1 in winter.
        assert_eq!(
            window(69.6492, 18.9553, 1_781_992_800.),
            DaylightWindow::NoSunset
        );
        assert_eq!(
            window(69.6492, 18.9553, 1_797_807_600.),
            DaylightWindow::NoSunrise
        );
    }

    #[test]
    fn daylight_can_end_after_midnight() {
        // Tromsø has sunsets after midnight in the days before and after the polar day.
        let mut late = 0;
        let mut endless = 0;
        for day in 0..100 {
            // From 1 May 2026, local midnight in UTC+2.
            let start = 1_777_586_400. + f64::from(day) * DAY;
            match window(69.6492, 18.9553, start) {
                DaylightWindow::Light { from, until } => {
                    assert!(from >= start && from < start + DAY);
                    assert!(until > from && until - from <= DAY);
                    late += i32::from(until >= start + DAY);
                }
                DaylightWindow::NoSunset => endless += 1,
                DaylightWindow::NoSunrise => panic!("night in summer"),
            }
        }
        assert!(late > 0);
        assert!((55..75).contains(&endless), "{endless}");
    }

    #[test]
    fn invalid_place_has_no_daylight() {
        assert_eq!(daylight_window(91., 0., 0., DAY), None);
        assert_eq!(daylight_window(0., 0., 0., 0.), None);
    }
}
