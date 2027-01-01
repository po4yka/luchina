use crate::units::{MeasureUnit, ValueRange, convert};

/// Kilometres, litres, litres for 100 km and hours. Zero is a known value for the detour, the reserve and the delay.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct Drive {
    pub distance: f64,
    pub detour: f64,
    pub fuel: f64,
    pub reserve: f64,
    pub consumption: f64,
    pub delay: f64,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum DriveVerdict {
    /// The fuel also covers the worst case, and the reserve stays in the tank.
    Covers,
    /// The fuel covers only a free road without the detour.
    Doubtful,
    NotEnough,
}

/// The low need is a free road without a detour. The high need has the detour, the delay and slow traffic.
/// The range is the distance in kilometres with the fuel above the reserve, from the worst case to the best case.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct DriveEstimate {
    pub need: ValueRange,
    pub range: ValueRange,
    pub verdict: DriveVerdict,
    /// Litres to add for the worst case with the reserve. Zero if the fuel covers it.
    pub missing: f64,
}

/// US DOE and EPA: stop-and-go driving can lower the distance for each gallon by 10 to 40 percent.
const SLOWEST: f64 = 0.6;
/// US DOE and EPA: a stationary engine uses a quarter to a half US gallon each hour.
const IDLE_GALLONS: f64 = 0.5;
const MAX_DISTANCE: f64 = 5_000.;
const MAX_FUEL: f64 = 1_000.;
const MAX_CONSUMPTION: f64 = 100.;
const MAX_DELAY: f64 = 72.;

/// Litres for 100 km from miles for one US gallon. NIST SP 811 gives the rounded factor 235.215.
#[uniffi::export]
pub fn litres_per_100_km(miles_per_gallon: f64) -> Option<f64> {
    let litres = convert(1., MeasureUnit::UsGallon, MeasureUnit::Litre)?;
    let kilometres = convert(1., MeasureUnit::Mile, MeasureUnit::Kilometre)?;
    (1. ..=300.)
        .contains(&miles_per_gallon)
        .then_some(100. * litres / kilometres / miles_per_gallon)
}

#[uniffi::export]
pub fn drive_estimate(drive: Drive) -> Option<DriveEstimate> {
    if !(drive.distance > 0. && drive.distance <= MAX_DISTANCE)
        || !(0. ..=MAX_DISTANCE).contains(&drive.detour)
        || !(0. ..=MAX_FUEL).contains(&drive.fuel)
        || !(0. ..=MAX_FUEL).contains(&drive.reserve)
        || !(1. ..=MAX_CONSUMPTION).contains(&drive.consumption)
        || !(0. ..=MAX_DELAY).contains(&drive.delay)
    {
        return None;
    }
    let best = drive.consumption / 100.;
    let worst = best / SLOWEST;
    let idle = drive.delay * convert(IDLE_GALLONS, MeasureUnit::UsGallon, MeasureUnit::Litre)?;
    let need = ValueRange {
        low: drive.distance * best,
        high: (drive.distance + drive.detour) * worst + idle,
    };
    let available = (drive.fuel - drive.reserve).max(0.);
    let missing = (need.high + drive.reserve - drive.fuel).max(0.);
    Some(DriveEstimate {
        need,
        range: ValueRange {
            low: ((available - idle) / worst).max(0.),
            high: available / best,
        },
        verdict: if missing < 1e-9 {
            DriveVerdict::Covers
        } else if need.low <= available + 1e-9 {
            DriveVerdict::Doubtful
        } else {
            DriveVerdict::NotEnough
        },
        missing: if missing < 1e-9 { 0. } else { missing },
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    const DRIVE: Drive = Drive {
        distance: 100.,
        detour: 50.,
        fuel: 40.,
        reserve: 5.,
        consumption: 6.,
        delay: 2.,
    };

    #[test]
    fn worst_and_best_cases() {
        let estimate = drive_estimate(DRIVE).unwrap();
        assert!((estimate.need.low - 6.).abs() < 1e-9);
        // 150 km at 10 L for 100 km and one US gallon for two hours without movement.
        assert!((estimate.need.high - 18.785_411_784).abs() < 1e-9);
        assert!((estimate.range.low - (35. - 3.785_411_784) * 10.).abs() < 1e-6);
        assert!((estimate.range.high - 3500. / 6.).abs() < 1e-6);
        assert_eq!(
            (estimate.verdict, estimate.missing),
            (DriveVerdict::Covers, 0.)
        );
    }

    #[test]
    fn the_reserve_stays_in_the_tank() {
        let verdict = |fuel| drive_estimate(Drive { fuel, ..DRIVE }).unwrap().verdict;
        assert_eq!(verdict(23.786), DriveVerdict::Covers);
        assert_eq!(verdict(23.785), DriveVerdict::Doubtful);
        assert_eq!(verdict(11.), DriveVerdict::Doubtful);
        assert_eq!(verdict(10.9), DriveVerdict::NotEnough);
        let low = drive_estimate(Drive { fuel: 10., ..DRIVE }).unwrap();
        assert!((low.missing - 13.785_411_784).abs() < 1e-9);
    }

    #[test]
    fn an_empty_tank_is_a_known_zero() {
        let empty = drive_estimate(Drive { fuel: 0., ..DRIVE }).unwrap();
        assert_eq!((empty.range.low, empty.range.high), (0., 0.));
        assert_eq!(empty.verdict, DriveVerdict::NotEnough);
    }

    #[test]
    fn miles_per_gallon() {
        assert!((litres_per_100_km(1.).unwrap() - 235.215).abs() < 1e-3);
        assert!((litres_per_100_km(30.).unwrap() - 7.8405).abs() < 1e-4);
        for value in [0., 0.9, 301., f64::NAN] {
            assert_eq!(litres_per_100_km(value), None);
        }
    }

    #[test]
    fn invalid_input() {
        for drive in [
            Drive {
                distance: 0.,
                ..DRIVE
            },
            Drive {
                detour: -1.,
                ..DRIVE
            },
            Drive { fuel: -1., ..DRIVE },
            Drive {
                reserve: f64::NAN,
                ..DRIVE
            },
            Drive {
                consumption: 0.,
                ..DRIVE
            },
            Drive {
                delay: 73.,
                ..DRIVE
            },
        ] {
            assert_eq!(drive_estimate(drive), None);
        }
    }
}
