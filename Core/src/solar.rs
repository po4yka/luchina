use crate::units::{MARGIN, ValueRange};
use std::f64::consts::{PI, TAU};

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Enum)]
pub enum SolarSource {
    /// Rated watts, the latitude in degrees with the south as negative, and the month from 1 to 12.
    Rating {
        watts: f64,
        latitude: f64,
        month: u32,
    },
    /// The user's own reading in watt hours for one clear day.
    Measured { watt_hours: f64 },
}

/// Watt hours for one day. The low end is an overcast day and the high end is a clear day.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct SolarDay {
    pub energy: ValueRange,
    /// FAO: the equations have limited validity above 55 degrees.
    pub limited: bool,
}

/// Whole days, rounded up. The slow end has no value if an overcast day gives no energy.
#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Record)]
pub struct ChargeDays {
    pub fast: u32,
    pub slow: Option<u32>,
}

/// FAO Irrigation and Drainage Paper 56, equation 35: the part of the radiation above the atmosphere
/// that reaches the ground on an overcast day and on a clear day.
const SKY: (f64, f64) = (0.25, 0.75);
/// PVWatts default losses of 14 percent: dirt, shade, mismatch, wiring and others.
const SYSTEM: f64 = 0.86;
const MAX_WATTS: f64 = 10_000.;
const MAX_ENERGY: f64 = 100_000.;

/// Radiation above the atmosphere on a horizontal surface, MJ/m² for one day. FAO 56, equations 21 to 25.
fn radiation(latitude: f64, day: f64) -> f64 {
    let latitude = latitude.to_radians();
    let distance = 1. + 0.033 * (TAU * day / 365.).cos();
    let declination = 0.409 * (TAU * day / 365. - 1.39).sin();
    // The limits give the polar night and the polar day.
    let sunset = (-latitude.tan() * declination.tan()).clamp(-1., 1.).acos();
    24. * 60. / PI
        * 0.082
        * distance
        * (sunset * latitude.sin() * declination.sin()
            + latitude.cos() * declination.cos() * sunset.sin())
}

/// The fifteenth day of the month, as in the FAO table.
fn middle(month: u32) -> f64 {
    const BEFORE: [u32; 12] = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    f64::from(BEFORE[month as usize - 1] + 15)
}

/// A flat panel without shade. The low end also includes our margin.
#[uniffi::export]
pub fn solar_day(source: SolarSource) -> Option<SolarDay> {
    let (overcast, clear, limited) = match source {
        SolarSource::Measured { watt_hours } => {
            if !(watt_hours > 0. && watt_hours <= MAX_ENERGY) {
                return None;
            }
            (watt_hours * SKY.0 / SKY.1, watt_hours, false)
        }
        SolarSource::Rating {
            watts,
            latitude,
            month,
        } => {
            if !(watts > 0. && watts <= MAX_WATTS)
                || !(-90. ..=90.).contains(&latitude)
                || !(1..=12).contains(&month)
            {
                return None;
            }
            // The rating is for 1000 W/m², so 1 kWh/m² is one hour at the rated power.
            let hours = radiation(latitude, middle(month)).max(0.) / 3.6;
            let energy = watts * hours * SYSTEM;
            (energy * SKY.0, energy * SKY.1, latitude.abs() > 55.)
        }
    };
    Some(SolarDay {
        energy: ValueRange {
            low: overcast / MARGIN,
            high: clear,
        },
        limited,
    })
}

/// The days to fill a power station with the stated capacity in watt hours from its present charge.
/// No value if the panel gives no energy at all or a number is not possible.
#[uniffi::export]
pub fn charge_days(day: SolarDay, capacity: f64, percent: f64) -> Option<ChargeDays> {
    if !(capacity > 0. && capacity <= MAX_ENERGY)
        || !(0. ..=100.).contains(&percent)
        || !(day.energy.low >= 0. && day.energy.high > 1e-6 && day.energy.high.is_finite())
    {
        return None;
    }
    let missing = capacity * (100. - percent) / 100.;
    let days = |energy: f64| (missing / energy - 1e-9).ceil().max(0.) as u32;
    Some(ChargeDays {
        fast: days(day.energy.high),
        slow: (missing == 0. || day.energy.low > 1e-6).then(|| days(day.energy.low)),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn rating(latitude: f64, month: u32) -> SolarSource {
        SolarSource::Rating {
            watts: 100.,
            latitude,
            month,
        }
    }

    #[test]
    fn worked_examples_and_table_of_the_fao() {
        // Example 8 is 20° S on 3 September, and example 10 is 22° 54' S on 15 May.
        assert!((radiation(-20., 246.) - 32.2).abs() < 0.05);
        assert!((radiation(-22.9, middle(5)) - 25.1).abs() < 0.05);
        for (latitude, month, value) in [
            (60., 1, 3.3),
            (60., 12, 2.2),
            (70., 12, 0.),
            (40., 7, 40.8),
            (0., 3, 37.9),
        ] {
            let result = radiation(latitude, middle(month));
            assert!((result - value).abs() < 0.06, "{latitude} {month} {result}");
        }
    }

    #[test]
    fn a_day_has_a_range_from_overcast_to_clear() {
        // 40.8 MJ/m² are 11.3 kWh/m². A clear day gives 75 percent of it, with 14 percent losses.
        let day = solar_day(rating(40., 7)).unwrap();
        assert!((day.energy.high - 100. * 40.8 / 3.6 * 0.75 * 0.86).abs() < 1.);
        assert!((day.energy.high / day.energy.low - 4.).abs() < 1e-9);
        assert!(!day.limited);
        assert!(solar_day(rating(60., 7)).unwrap().limited);
        assert!(solar_day(rating(-60., 7)).unwrap().limited);
    }

    #[test]
    fn a_reading_of_a_clear_day_is_the_high_end() {
        let day = solar_day(SolarSource::Measured { watt_hours: 400. }).unwrap();
        assert_eq!(day.energy.high, 400.);
        assert!((day.energy.low - 100.).abs() < 1e-9);
        // 1000 Wh at 20 percent need 800 Wh.
        assert_eq!(
            charge_days(day, 1000., 20.),
            Some(ChargeDays {
                fast: 2,
                slow: Some(8)
            })
        );
        assert_eq!(
            charge_days(day, 1000., 100.),
            Some(ChargeDays {
                fast: 0,
                slow: Some(0)
            })
        );
        assert_eq!(charge_days(day, 1001., 0.).unwrap().fast, 3);
    }

    #[test]
    fn the_polar_night_gives_no_energy() {
        let night = solar_day(rating(80., 12)).unwrap();
        assert!(night.energy.high < 1e-6);
        assert_eq!(charge_days(night, 500., 10.), None);
        assert!(solar_day(rating(80., 6)).unwrap().energy.low > 0.);
    }

    #[test]
    fn invalid_input() {
        for source in [
            rating(91., 1),
            rating(0., 0),
            rating(0., 13),
            rating(f64::NAN, 1),
            SolarSource::Rating {
                watts: 0.,
                latitude: 0.,
                month: 1,
            },
            SolarSource::Measured { watt_hours: 0. },
        ] {
            assert_eq!(solar_day(source), None);
        }
        let day = solar_day(rating(0., 1)).unwrap();
        assert_eq!(charge_days(day, 0., 10.), None);
        assert_eq!(charge_days(day, 100., 101.), None);
    }
}
