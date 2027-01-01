use crate::collection::DayRange;
use crate::units::{MARGIN, ValueRange, whole};

/// The user's own stock in any measure: logs, bags, kilograms or litres. All amounts use the same measure.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct HeatingTest {
    pub before: f64,
    pub after: f64,
    pub days: f64,
}

/// Average outdoor temperatures in degrees Celsius.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct HeatingWeather {
    pub measured: f64,
    pub expected: f64,
}

/// The use for one day in the measure of the user, and whole days, rounded down.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct HeatingEstimate {
    pub per_day: ValueRange,
    pub days: DayRange,
}

/// 65 °F, the base of the heating degree days of the US National Weather Service.
const BASE: f64 = 55. / 3.;
const COLDEST: f64 = -70.;
const MAX_STOCK: f64 = 1_000_000.;
const MAX_DAYS: f64 = 365.;

/// The high use includes our margin. Colder weather increases it in proportion to the degree days.
/// Warmer weather does not decrease the use, so that the estimate does not promise more days.
#[uniffi::export]
pub fn heating_estimate(
    test: HeatingTest,
    now: f64,
    weather: Option<HeatingWeather>,
) -> Option<HeatingEstimate> {
    if !(test.before > 0. && test.before <= MAX_STOCK)
        || !(test.after >= 0. && test.after < test.before)
        || !(test.days > 0. && test.days <= MAX_DAYS)
        || !(0. ..=MAX_STOCK).contains(&now)
    {
        return None;
    }
    let colder = match weather {
        None => 1.,
        Some(weather) => {
            if !(COLDEST..BASE).contains(&weather.measured)
                || !(COLDEST..=60.).contains(&weather.expected)
            {
                return None;
            }
            ((BASE - weather.expected) / (BASE - weather.measured)).max(1.)
        }
    };
    let used = (test.before - test.after) / test.days;
    let per_day = ValueRange {
        low: used,
        high: used * colder * MARGIN,
    };
    Some(HeatingEstimate {
        per_day,
        days: DayRange {
            low: whole(now / per_day.high),
            high: whole(now / per_day.low),
        },
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    const TEST: HeatingTest = HeatingTest {
        before: 60.,
        after: 30.,
        days: 3.,
    };

    fn weather(measured: f64, expected: f64) -> Option<HeatingWeather> {
        Some(HeatingWeather { measured, expected })
    }

    #[test]
    fn a_measured_use_gives_days() {
        // 10 logs each day, and 120 logs remain.
        let estimate = heating_estimate(TEST, 120., None).unwrap();
        assert!((estimate.per_day.low - 10.).abs() < 1e-9);
        assert_eq!(estimate.days, DayRange { low: 9, high: 12 });
    }

    #[test]
    fn colder_weather_shortens_only_the_low_end() {
        // 30 °F has 35 degree days and -5 °F has 70, so the use doubles.
        let celsius = |value: f64| (value - 32.) * 5. / 9.;
        let cold = heating_estimate(TEST, 120., weather(celsius(30.), celsius(-5.))).unwrap();
        assert_eq!(cold.days, DayRange { low: 4, high: 12 });
        let warm = heating_estimate(TEST, 120., weather(0., 15.)).unwrap();
        assert_eq!(warm, heating_estimate(TEST, 120., None).unwrap());
    }

    #[test]
    fn no_stock_is_a_known_zero() {
        let estimate = heating_estimate(TEST, 0., None).unwrap();
        assert_eq!(estimate.days, DayRange { low: 0, high: 0 });
    }

    #[test]
    fn invalid_input() {
        for test in [
            HeatingTest { after: 60., ..TEST },
            HeatingTest { after: -1., ..TEST },
            HeatingTest { days: 0., ..TEST },
            HeatingTest {
                before: f64::NAN,
                ..TEST
            },
        ] {
            assert_eq!(heating_estimate(test, 10., None), None);
        }
        assert_eq!(heating_estimate(TEST, -1., None), None);
        // At the base temperature there is no heating demand to compare.
        assert_eq!(heating_estimate(TEST, 10., weather(18.4, 0.)), None);
        assert_eq!(heating_estimate(TEST, 10., weather(f64::NAN, 0.)), None);
        assert_eq!(heating_estimate(TEST, 10., weather(0., -71.)), None);
    }
}
