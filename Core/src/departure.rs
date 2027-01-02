use crate::sky::{Daylight, sun_day};

const FAST_ASCENT: f64 = 6.;
const SLOW_ASCENT: f64 = 12.;
const SLOW_DESCENT: f64 = 9.;
const SLOWER: f64 = 4. / 3.;
const DAY: f64 = 86400.;

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct Walk {
    pub kilometres: f64,
    pub ascent: Option<f64>,
    pub descent: Option<f64>,
    pub pace: f64,
    pub breaks: f64,
    pub reserve: f64,
    pub returns: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct WalkTime {
    pub shortest: f64,
    pub longest: f64,
    pub excludes_height: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum DepartureState {
    InTime,
    Past,
    LongerThanDaylight,
}

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct Departure {
    pub time: WalkTime,
    pub latest: f64,
    pub turnaround: Option<f64>,
    pub state: DepartureState,
}

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Enum)]
pub enum DaylightWindow {
    Light { from: f64, until: f64 },
    NoSunset,
    NoSunrise,
}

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
        let time = walk_time(walk()).unwrap();
        assert!((time.shortest - 3. * HOUR).abs() < 1e-6);
        assert!((time.longest - (8. / 3. + 2.) * HOUR).abs() < 1e-6);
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
        assert_eq!(result.turnaround, Some(deadline - 5. * HOUR - 2400.));
        assert!(result.latest < result.turnaround.unwrap());
    }

    fn window(latitude: f64, longitude: f64, start: f64) -> DaylightWindow {
        daylight_window(latitude, longitude, start, start + DAY).unwrap()
    }

    #[test]
    fn daylight_on_a_usual_day() {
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
        let mut late = 0;
        let mut endless = 0;
        for day in 0..100 {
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
