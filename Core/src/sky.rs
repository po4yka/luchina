//! Sun, Moon, planets and stars for a time and place. All times are seconds since 1970, UTC.
//! The caller sends the limits of the local day, so changes of the clock need no rules here.

mod engine;
#[cfg(test)]
mod reference;
mod stars;

use engine::{MOON, RISE, SET, SUN, Time};

const PLANETS: [(&str, std::ffi::c_int); 5] = [
    ("Mercury", 0),
    ("Venus", 1),
    ("Mars", 3),
    ("Jupiter", 4),
    ("Saturn", 5),
];

/// Below this altitude of the Sun, the brightest stars are visible.
const DARK: f64 = -6.;
/// Polaris is weaker than the brightest stars and becomes visible later.
const DARK_FOR_POLARIS: f64 = -9.;

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum Daylight {
    /// The Sun rises or sets on this day.
    Changes,
    PolarDay,
    PolarNight,
}

#[derive(Clone, Debug, PartialEq, uniffi::Record)]
pub struct SunDay {
    pub daylight: Daylight,
    /// A day near the start or end of a polar period can have two events of one type.
    pub rises: Vec<f64>,
    pub sets: Vec<f64>,
    /// The state now and the next events, also on a later day.
    pub is_up: bool,
    pub next_rise: f64,
    pub next_set: f64,
}

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct MoonDay {
    /// Degrees from the new moon: 90 is the first quarter and 180 is the full moon.
    pub angle: f64,
    /// The lit part of the disc from 0 to 1.
    pub lit: f64,
    pub next_new: f64,
    pub next_full: f64,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum SkyKind {
    Sun,
    Moon,
    Planet,
    Star,
}

/// An object above the horizon. Azimuth is clockwise from true north. Altitude includes refraction.
#[derive(Clone, Debug, PartialEq, uniffi::Record)]
pub struct SkyObject {
    pub name: String,
    pub kind: SkyKind,
    pub azimuth: f64,
    pub altitude: f64,
    pub magnitude: f64,
}

/// Turn from the object to north. A positive angle is to the right.
#[derive(Clone, Debug, PartialEq, uniffi::Record)]
pub struct NorthReference {
    pub object: SkyObject,
    pub turn: f64,
}

#[derive(Clone, Debug, PartialEq, uniffi::Record)]
pub struct Sky {
    /// The brightest objects are first in each kind.
    pub objects: Vec<SkyObject>,
    /// The Sun is low enough to see the brightest stars.
    pub is_dark: bool,
    pub north: Option<NorthReference>,
}

fn valid(latitude: f64, longitude: f64, time: f64) -> bool {
    // From 1900 to 2100. The star positions and the length of the day are not checked outside this range.
    (-90.0..=90.).contains(&latitude)
        && (-180.0..=180.).contains(&longitude)
        && (-2_208_988_800.0..4_102_444_800.).contains(&time)
}

fn sun_events(
    place: engine::Observer,
    direction: std::ffi::c_int,
    start: f64,
    end: f64,
) -> Vec<f64> {
    let mut events = Vec::new();
    let mut from = start;
    while let Some(time) =
        engine::next_sun_event(place, direction, from, (end - from) / 86400.).filter(|t| *t < end)
    {
        events.push(time);
        from = time + 60.;
    }
    events
}

/// `start` and `end` limit the local day, which has 23 or 25 hours when the clock changes.
#[uniffi::export]
pub fn sun_day(latitude: f64, longitude: f64, start: f64, end: f64, now: f64) -> Option<SunDay> {
    if !valid(latitude, longitude, start)
        || !valid(latitude, longitude, now)
        || !(3600.0..=2. * 86400.).contains(&(end - start))
    {
        return None;
    }
    let place = engine::observer(latitude, longitude);
    let next = |direction, from| engine::next_sun_event(place, direction, from, 400.);
    let up = |from| Some(next(SET, from)? < next(RISE, from)?);
    let rises = sun_events(place, RISE, start, end);
    let sets = sun_events(place, SET, start, end);
    let daylight = if !rises.is_empty() || !sets.is_empty() {
        Daylight::Changes
    } else if up(start)? {
        Daylight::PolarDay
    } else {
        Daylight::PolarNight
    };
    let (next_rise, next_set) = (next(RISE, now)?, next(SET, now)?);
    Some(SunDay {
        daylight,
        rises,
        sets,
        is_up: next_set < next_rise,
        next_rise,
        next_set,
    })
}

#[uniffi::export]
pub fn moon_day(time: f64) -> Option<MoonDay> {
    if !valid(0., 0., time) {
        return None;
    }
    let now = Time::from_unix(time);
    Some(MoonDay {
        angle: engine::moon_angle(now)?,
        lit: engine::light(MOON, now)?.1,
        next_new: engine::next_moon_angle(0., time)?,
        next_full: engine::next_moon_angle(180., time)?,
    })
}

#[uniffi::export]
pub fn sky(latitude: f64, longitude: f64, time: f64) -> Option<Sky> {
    if !valid(latitude, longitude, time) {
        return None;
    }
    let place = engine::observer(latitude, longitude);
    let now = Time::from_unix(time);
    let sun_altitude = engine::horizontal(SUN, place, now)?.1;
    let bodies = [("Sun", SkyKind::Sun, SUN), ("Moon", SkyKind::Moon, MOON)]
        .into_iter()
        .chain(PLANETS.map(|(name, body)| (name, SkyKind::Planet, body)));
    let mut objects = Vec::new();
    for (name, kind, body) in bodies {
        let position = engine::horizontal(body, place, now)?;
        objects.push((name, kind, position, engine::light(body, now)?.0));
    }
    for &(name, ra, dec, magnitude) in stars::STARS {
        let position = engine::star(ra, dec, place, now)?;
        objects.push((name, SkyKind::Star, position, magnitude));
    }
    let mut objects: Vec<_> = objects
        .into_iter()
        .filter(|(_, _, (_, altitude), _)| *altitude > 0.)
        .map(|(name, kind, (azimuth, altitude), magnitude)| SkyObject {
            name: name.into(),
            kind,
            azimuth,
            altitude,
            magnitude,
        })
        .collect();
    objects.sort_by(|a, b| {
        (a.kind as u8)
            .cmp(&(b.kind as u8))
            .then(a.magnitude.total_cmp(&b.magnitude))
    });
    let is_dark = sun_altitude < DARK;
    Some(Sky {
        north: north(&objects, sun_altitude),
        objects,
        is_dark,
    })
}

/// Selects an object that is easy to find. A high object gives a poor direction.
/// Low objects are often behind buildings and trees.
fn north(objects: &[SkyObject], sun_altitude: f64) -> Option<NorthReference> {
    let is_dark = sun_altitude < DARK;
    let within = |o: &&SkyObject, low: f64, high: f64| (low..=high).contains(&o.altitude);
    let find = |kind, low, high| {
        objects
            .iter()
            .find(|o| o.kind == kind && within(o, low, high))
    };
    let polaris = objects
        .iter()
        .find(|o| o.name == "Polaris" && within(o, 10., 70.));
    let object = find(SkyKind::Sun, 3., 65.)
        .or(polaris.filter(|_| sun_altitude < DARK_FOR_POLARIS))
        // A thin crescent near the Sun is hard to see. In daylight, the search for it is also a danger
        // for the eyes, so about half of the disc must be lit.
        .or(find(SkyKind::Moon, 5., 65.).filter(|o| o.magnitude < if is_dark { -6. } else { -10. }))
        .or_else(|| {
            objects
                .iter()
                .filter(|o| is_dark && within(o, 10., 65.))
                .filter(|o| matches!(o.kind, SkyKind::Planet | SkyKind::Star))
                .min_by(|a, b| a.magnitude.total_cmp(&b.magnitude))
        })?;
    let turn = (-object.azimuth).rem_euclid(360.);
    Some(NorthReference {
        object: object.clone(),
        turn: if turn > 180. { turn - 360. } else { turn },
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sun_agrees_with_published_tables() {
        for day in reference::DAYS {
            let sun = sun_day(
                day.latitude,
                day.longitude,
                day.start,
                day.start + 86400.,
                day.start,
            )
            .unwrap();
            let expected = match day.always_up {
                Some(true) => Daylight::PolarDay,
                Some(false) => Daylight::PolarNight,
                None => Daylight::Changes,
            };
            assert_eq!(sun.daylight, expected, "{}", day.place);
            for (actual, published) in [(&sun.rises, day.rises), (&sun.sets, day.sets)] {
                assert_eq!(actual.len(), published.len(), "{}", day.place);
                for (time, minute) in actual.iter().zip(published) {
                    // The table rounds to one minute, so 30 seconds are its own error.
                    let difference = time - day.start - f64::from(*minute) * 60.;
                    assert!(
                        difference.abs() <= 40.,
                        "{} {minute}: {difference}",
                        day.place
                    );
                }
            }
        }
    }

    #[test]
    fn next_events_cross_a_polar_period() {
        // Tromsø has no sunset from 18 May to 25 July and no sunrise from 28 November to 14 January.
        let summer = sun_day(
            69.6492,
            18.9553,
            1_782_000_000.,
            1_782_086_400.,
            1_782_000_000.,
        )
        .unwrap();
        assert!(summer.is_up && summer.next_set < summer.next_rise);
        assert!((30.0..40.).contains(&((summer.next_set - 1_782_000_000.) / 86400.)));
        // The poles have one day in a year and must not fail.
        for latitude in [90., -90.] {
            let pole =
                sun_day(latitude, 0., 1_782_000_000., 1_782_086_400., 1_782_000_000.).unwrap();
            assert_eq!(pole.is_up, latitude > 0.);
        }
    }

    #[test]
    fn daylight_changes_at_the_events() {
        let tbilisi = &reference::DAYS[3];
        let at = |now| {
            sun_day(
                tbilisi.latitude,
                tbilisi.longitude,
                tbilisi.start,
                tbilisi.start + 86400.,
                now,
            )
            .unwrap()
        };
        let day = at(tbilisi.start);
        assert!(!day.is_up);
        let noon = at(day.rises[0] + 60.);
        assert!(noon.is_up && (noon.next_set - day.sets[0]).abs() < 1.);
        assert!(!at(day.sets[0] + 60.).is_up);
    }

    #[test]
    fn moon_agrees_with_published_phases() {
        for &(time, angle) in reference::PHASES {
            let moon = moon_day(time).unwrap();
            let difference = (moon.angle - angle + 180.).rem_euclid(360.) - 180.;
            // The Moon moves about 0.5 degrees in an hour. The table rounds to one minute.
            assert!(difference.abs() < 0.02, "{time}: {difference}");
            let next = moon_day(time - 86400.).unwrap();
            if angle == 0. {
                assert!((next.next_new - time).abs() <= 90.);
                assert!(moon.lit < 0.01);
            } else if angle == 180. {
                assert!((next.next_full - time).abs() <= 90.);
                assert!(moon.lit > 0.99);
            }
        }
    }

    #[test]
    fn positions_agree_with_published_values() {
        let mut compared = 0;
        for &(place, latitude, longitude, time, positions) in reference::POSITIONS {
            let sky = sky(latitude, longitude, time).unwrap();
            for &(name, azimuth, altitude) in positions {
                let object = sky.objects.iter().find(|o| o.name == name);
                let Some(object) = object else {
                    assert!(altitude < 0.2, "{place}: no {name}");
                    continue;
                };
                assert!(
                    (object.altitude - altitude).abs() < 0.05,
                    "{place} {name}: altitude {} {altitude}",
                    object.altitude
                );
                let turn = (object.azimuth - azimuth + 180.).rem_euclid(360.) - 180.;
                // An azimuth is not exact near the zenith, so compare the distance on the sky.
                assert!(
                    (turn * altitude.to_radians().cos()).abs() < 0.05,
                    "{place} {name}: azimuth {} {azimuth}",
                    object.azimuth
                );
                compared += 1;
            }
        }
        assert!(compared > 140, "{compared}");
    }

    #[test]
    fn north_uses_an_object_that_is_visible() {
        let at = |place: usize| {
            let (_, latitude, longitude, time, _) = reference::POSITIONS[place];
            sky(latitude, longitude, time).unwrap()
        };
        let tbilisi = at(0);
        assert!(tbilisi.is_dark);
        let north = tbilisi.north.unwrap();
        assert_eq!(north.object.name, "Polaris");
        assert!(north.turn.abs() < 1.5);
        let sydney = at(1).north.unwrap();
        assert_ne!(sydney.object.name, "Polaris");
        let berlin = at(4);
        assert!(!berlin.is_dark);
        let north = berlin.north.unwrap();
        assert_eq!(north.object.kind, SkyKind::Sun);
        // The Sun is in the south-east in the morning, so north is to the left.
        assert!((-180.0..-90.).contains(&north.turn));
        let object = |kind, name: &str, azimuth, altitude, magnitude| SkyObject {
            name: name.into(),
            kind,
            azimuth,
            altitude,
            magnitude,
        };
        let vega = object(SkyKind::Star, "Vega", 270., 40., 0.03);
        assert_eq!(
            super::north(std::slice::from_ref(&vega), -10.)
                .unwrap()
                .turn,
            90.
        );
        assert_eq!(super::north(std::slice::from_ref(&vega), -5.), None);
        // In bright twilight, Polaris is not visible yet, but Vega is.
        let polaris = object(SkyKind::Star, "Polaris", 0.5, 42., 2.02);
        let both = [vega, polaris];
        let name = |sun| super::north(&both, sun).unwrap().object.name;
        assert_eq!(
            (name(-7.), name(-10.)),
            ("Vega".to_string(), "Polaris".to_string())
        );
        let crescent = object(SkyKind::Moon, "Moon", 90., 20., -5.);
        assert_eq!(super::north(&[crescent], -10.), None);
        // A crescent that is 45 degrees from the Sun is useful at night only.
        let crescent = object(SkyKind::Moon, "Moon", 90., 20., -8.);
        assert_eq!(super::north(std::slice::from_ref(&crescent), 70.), None);
        assert!(super::north(&[crescent], -10.).is_some());
        let half = object(SkyKind::Moon, "Moon", 90., 20., -10.2);
        assert!(super::north(&[half], 70.).is_some());
    }

    /// The start of a day in 2026 in seconds. `day` is 0 on 1 January and `offset` is in hours.
    fn midnight(day: i32, offset: f64) -> f64 {
        1_767_225_600. + f64::from(day) * 86400. - offset * 3600.
    }

    #[test]
    fn local_days_agree_with_the_review_values() {
        for &(place, latitude, longitude, day, offset, end_offset, rises, sets) in
            reference::REVIEW_DAYS
        {
            let (start, end) = (midnight(day, offset), midnight(day + 1, end_offset));
            let sun = sun_day(latitude, longitude, start, end, start).unwrap();
            // Refraction decides the time near a polar period.
            let accepted = if latitude > 60. { 300. } else { 60. };
            for (actual, published) in [(&sun.rises, rises), (&sun.sets, sets)] {
                assert_eq!(actual.len(), published.len(), "{place} {day}: {sun:?}");
                for (time, &(hour, minute)) in actual.iter().zip(published) {
                    // The clock shows the new offset after the change, which is before sunrise.
                    let clock = time + end_offset * 3600.;
                    let expected =
                        midnight(day, 0.) + f64::from(hour) * 3600. + f64::from(minute) * 60.;
                    assert!(
                        (clock - expected).abs() <= accepted,
                        "{place} {day} {hour}:{minute}: {}",
                        clock - expected
                    );
                }
            }
            if rises.is_empty() && sets.is_empty() {
                assert_ne!(sun.daylight, Daylight::Changes, "{place} {day}");
            }
        }
        // 21 December in Tbilisi.
        let lit = moon_day(midnight(354, 4.) + 43200.).unwrap().lit;
        assert!((lit - 0.89).abs() < 0.02, "{lit}");
    }

    #[test]
    fn positions_agree_with_the_review_values() {
        for &(latitude, longitude, time, positions) in reference::REVIEW_POSITIONS {
            let sky = sky(latitude, longitude, time).unwrap();
            for &(name, azimuth, altitude) in positions {
                let object = sky.objects.iter().find(|o| o.name == name);
                if altitude < 0. {
                    assert_eq!(object, None);
                    continue;
                }
                let object = object.unwrap();
                // The published altitude has no refraction. This is the formula of Saemundsson.
                let angle: f64 = altitude + 10.3 / (altitude + 5.11);
                let seen = altitude + 1.02 / angle.to_radians().tan() / 60.;
                assert!(
                    (object.altitude - seen).abs() < 0.05,
                    "{name}: {} {seen}",
                    object.altitude
                );
                let turn = (object.azimuth - azimuth + 180.).rem_euclid(360.) - 180.;
                assert!(
                    (turn * altitude.to_radians().cos()).abs() < 0.05,
                    "{name}: {} {azimuth}",
                    object.azimuth
                );
            }
            // Polaris is not offered in the south.
            assert!(latitude > 0. || sky.objects.iter().all(|o| o.name != "Polaris"));
        }
    }

    #[test]
    fn parallel_calls_give_the_same_results() {
        let start = midnight(171, 0.);
        let all = || {
            [
                (0., 0.),
                (90., 0.),
                (-90., 180.),
                (0., -180.),
                (69.6492, 18.9553),
                (-77.85, 166.67),
            ]
            .map(|(latitude, longitude)| {
                (
                    sun_day(latitude, longitude, start, start + 86400., start).unwrap(),
                    sky(latitude, longitude, start).unwrap(),
                    moon_day(start).unwrap(),
                )
            })
        };
        let expected = all();
        std::thread::scope(|scope| {
            for _ in 0..8 {
                scope.spawn(|| {
                    for _ in 0..5 {
                        assert_eq!(all(), expected);
                    }
                });
            }
        });
    }

    #[test]
    fn invalid_input_has_no_result() {
        let time = 1_782_000_000.;
        for (latitude, longitude, time) in [
            (90.1, 0., time),
            (0., -180.1, time),
            (f64::NAN, 0., time),
            (0., 0., f64::INFINITY),
            (0., 0., 5e9),
        ] {
            assert_eq!(sky(latitude, longitude, time), None);
            assert_eq!(
                sun_day(latitude, longitude, time, time + 86400., time),
                None
            );
        }
        assert_eq!(moon_day(f64::NAN), None);
        assert_eq!(sun_day(0., 0., time, time, time), None);
    }
}
