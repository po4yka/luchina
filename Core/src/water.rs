//! Emergency treatment of drinking water. `docs/WATER.md` gives the source of each value.

/// The smallest and largest volumes in litres. The smallest row in the source tables is 1 litre.
/// The largest row is 8 US gallons.
const VOLUME: std::ops::RangeInclusive<f64> = 1. ..=30.;
const LITRES_PER_US_GALLON: f64 = 3.785_411_784;
/// The CDC limit is 6,500 feet, which its page also gives as 1,981 metres.
const CDC_LIMIT_METRES: f64 = 6500. * 0.3048;
/// The EPA page gives 5,000 feet and also 1,000 metres. The lower limit is the safe one.
const EPA_LIMIT_METRES: f64 = 1000.;

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum WaterCondition {
    Clear,
    /// Also coloured or very cold water. The sources double the dose for each of these.
    Cloudy,
}

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Enum)]
pub enum BleachDose {
    Dose {
        drops: u32,
        /// From the litre row and the gallon row of the CDC table, which are rounded differently.
        millilitres_low: f64,
        millilitres_high: f64,
        wait_minutes: u32,
    },
    /// The label does not give the percentage of sodium hypochlorite.
    UnknownConcentration,
    /// The sources give no dose for this percentage.
    UnsupportedConcentration,
    UnsupportedVolume,
    Invalid,
}

/// The dose of plain household bleach. The percentage is that of sodium hypochlorite on the label.
/// Never interpolates between the concentrations in the sources.
#[uniffi::export]
pub fn bleach_dose(litres: f64, percent: Option<f64>, water: WaterCondition) -> BleachDose {
    if !(litres.is_finite() && litres > 0.) || percent.is_some_and(|p| !(p > 0. && p <= 100.)) {
        return BleachDose::Invalid;
    }
    let Some(percent) = percent else {
        return BleachDose::UnknownConcentration;
    };
    // Drops for 1 litre, then millilitres for 1 litre and for 1 US gallon.
    let (drops, litre, gallon) = if (5. ..=9.).contains(&percent) {
        (2., 0.1, 0.5)
    } else if percent == 1. {
        (10., 0.5, 2.5)
    } else {
        return BleachDose::UnsupportedConcentration;
    };
    if !VOLUME.contains(&litres) {
        return BleachDose::UnsupportedVolume;
    }
    let amount = match water {
        WaterCondition::Clear => litres,
        WaterCondition::Cloudy => litres * 2.,
    };
    BleachDose::Dose {
        // Round up to a full drop. The margin removes the error of the binary fraction.
        drops: (amount * drops - 1e-6).ceil() as u32,
        millilitres_low: amount * litre,
        millilitres_high: amount * gallon / LITRES_PER_US_GALLON,
        wait_minutes: 30,
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Record)]
pub struct BoilingTime {
    /// The CDC time, which the guide `safer-water` also uses.
    pub minutes: u32,
    /// The longest time that CDC or EPA gives for this altitude.
    pub longest: u32,
}

/// The time at a rolling boil. For an unknown altitude, use the time that is sufficient at each altitude.
/// Returns no value for an altitude outside 0 to 9,000 metres.
#[uniffi::export]
pub fn boiling_time(altitude_metres: Option<f64>) -> Option<BoilingTime> {
    let (minutes, longest) = match altitude_metres {
        None => (3, 3),
        Some(metres) if !(0. ..=9000.).contains(&metres) => return None,
        Some(metres) if metres > CDC_LIMIT_METRES => (3, 3),
        Some(metres) if metres > EPA_LIMIT_METRES => (1, 3),
        Some(_) => (1, 1),
    };
    Some(BoilingTime { minutes, longest })
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Record)]
pub struct NationalBoilingTime {
    pub minutes: u32,
    /// Is absent if the authority gives only a minimum.
    pub maximum: Option<u32>,
}

/// The longer time of a national authority, if a checked source gives one for the country.
#[uniffi::export]
pub fn national_boiling_time(country: String) -> Option<NationalBoilingTime> {
    let (minutes, maximum) = match country.as_str() {
        "RU" => (10, Some(15)),
        "UA" => (10, None),
        _ => return None,
    };
    Some(NationalBoilingTime { minutes, maximum })
}

#[cfg(test)]
mod tests {
    use super::*;
    use WaterCondition::*;

    fn dose(litres: f64, percent: f64, water: WaterCondition) -> (u32, f64, f64, u32) {
        match bleach_dose(litres, Some(percent), water) {
            BleachDose::Dose {
                drops,
                millilitres_low,
                millilitres_high,
                wait_minutes,
            } => (drops, millilitres_low, millilitres_high, wait_minutes),
            other => panic!("{other:?}"),
        }
    }

    fn close(a: f64, b: f64) -> bool {
        (a - b).abs() < 1e-9
    }

    #[test]
    fn doses_match_the_cdc_table() {
        let gallon = LITRES_PER_US_GALLON;
        for percent in [5., 6., 8.25, 9.] {
            let (drops, low, _, wait) = dose(1., percent, Clear);
            assert!(drops == 2 && close(low, 0.1) && wait == 30);
            let (drops, _, high, _) = dose(gallon, percent, Clear);
            assert!(drops == 8 && close(high, 0.5));
            assert!(close(dose(5. * gallon, percent, Clear).2, 2.5));
        }
        let (drops, low, _, wait) = dose(1., 1., Clear);
        assert!(drops == 10 && close(low, 0.5) && wait == 30);
        assert!(close(dose(gallon, 1., Clear).2, 2.5));
        assert!(close(dose(5. * gallon, 1., Clear).2, 12.5));
    }

    #[test]
    fn cloudy_water_gets_a_double_dose() {
        let clear = dose(20., 6., Clear);
        let cloudy = dose(20., 6., Cloudy);
        assert_eq!((clear.0, cloudy.0, cloudy.3), (40, 80, 30));
        assert!(close(cloudy.1, clear.1 * 2.) && close(cloudy.2, clear.2 * 2.));
    }

    #[test]
    fn drops_are_whole_and_never_below_the_source() {
        assert_eq!(dose(1.2, 5., Clear).0, 3);
        for tenths in 10..=300 {
            let litres = f64::from(tenths) / 10.;
            assert_eq!(dose(litres, 5., Clear).0, (tenths as u32 * 2).div_ceil(10));
            assert_eq!(dose(litres, 1., Clear).0, tenths as u32);
        }
    }

    #[test]
    fn other_concentrations_give_no_dose() {
        assert_eq!(
            bleach_dose(1., None, Clear),
            BleachDose::UnknownConcentration
        );
        for percent in [0.5, 0.99, 1.01, 2.6, 4.99, 9.01, 9.6, 12.5, 100.] {
            assert_eq!(
                bleach_dose(1., Some(percent), Clear),
                BleachDose::UnsupportedConcentration
            );
        }
    }

    #[test]
    fn invalid_input_gives_no_dose() {
        for value in [0., -1., f64::NAN, f64::INFINITY] {
            assert_eq!(bleach_dose(value, Some(5.), Clear), BleachDose::Invalid);
            assert_eq!(bleach_dose(value, None, Clear), BleachDose::Invalid);
            assert_eq!(bleach_dose(1., Some(value), Clear), BleachDose::Invalid);
        }
        assert_eq!(bleach_dose(1., Some(100.1), Clear), BleachDose::Invalid);
        for litres in [0.1, 0.99, 30.1, 1000.] {
            assert_eq!(
                bleach_dose(litres, Some(5.), Clear),
                BleachDose::UnsupportedVolume
            );
        }
    }

    #[test]
    fn boiling_time_depends_on_altitude() {
        let time = |metres| boiling_time(metres).map(|t| (t.minutes, t.longest));
        assert_eq!(time(Some(0.)), Some((1, 1)));
        assert_eq!(time(Some(1000.)), Some((1, 1)));
        assert_eq!(time(Some(1001.)), Some((1, 3)));
        assert_eq!(time(Some(1981.)), Some((1, 3)));
        assert_eq!(time(Some(1982.)), Some((3, 3)));
        assert_eq!(time(Some(9000.)), Some((3, 3)));
        assert_eq!(time(None), Some((3, 3)));
        for metres in [-1., 9001., f64::NAN, f64::INFINITY] {
            assert_eq!(time(Some(metres)), None);
        }
    }

    #[test]
    fn national_times_are_only_for_checked_countries() {
        let time = |country: &str| national_boiling_time(country.into());
        assert_eq!(time("UA").map(|t| (t.minutes, t.maximum)), Some((10, None)));
        assert_eq!(
            time("RU").map(|t| (t.minutes, t.maximum)),
            Some((10, Some(15)))
        );
        for country in ["GE", "US", "DE", "001", ""] {
            assert_eq!(time(country), None);
        }
    }
}
