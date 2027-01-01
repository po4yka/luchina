use crate::collection::DayRange;
use crate::units::{MARGIN, ValueRange, whole};

/// Weights in grams. The user weighs the same canister before and after the test.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct BoilTest {
    pub before: f64,
    pub after: f64,
    pub boils: f64,
    /// The smallest difference that the scale shows.
    pub step: f64,
    /// More wind or colder air than in the test, or snow to melt.
    pub harsher: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Enum)]
pub enum BoilUse {
    /// The difference is too near the error of the scale.
    TooSmall,
    /// Grams of fuel for one boil. The high end includes a margin.
    Measured { grams: ValueRange },
}

/// Whole boils and days, rounded down.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct BoilSupply {
    pub grams: ValueRange,
    pub boils: DayRange,
    pub days: Option<DayRange>,
}

/// MSR, a stove manufacturer: wind, cold and snow can require 3 to 4 times as much fuel.
const HARSH: f64 = 4.;
const MAX_WEIGHT: f64 = 100_000.;
const MAX_BOILS: f64 = 1_000.;
/// Ten steps limit the error of the difference to 20 percent.
const MIN_STEPS: f64 = 10.;

/// Each of the two weights can be wrong by one step of the scale.
#[uniffi::export]
pub fn boil_use(test: BoilTest) -> Option<BoilUse> {
    let weight = |value: f64| value > 0. && value <= MAX_WEIGHT;
    if !weight(test.before)
        || !weight(test.after)
        || !weight(test.step)
        || !(test.boils > 0. && test.boils <= MAX_BOILS)
        || test.after >= test.before
    {
        return None;
    }
    let used = test.before - test.after;
    if used + 1e-9 < test.step * MIN_STEPS {
        return Some(BoilUse::TooSmall);
    }
    let error = 2. * test.step;
    Some(BoilUse::Measured {
        grams: ValueRange {
            low: (used - error) / test.boils,
            high: (used + error) / test.boils * if test.harsher { HARSH } else { MARGIN },
        },
    })
}

/// The fuel in the tested canister is its weight after the test without the empty weight.
/// The spare fuel is the net weight of other canisters, and zero is a known value.
#[uniffi::export]
pub fn boil_supply(
    test: BoilTest,
    empty: f64,
    spare: f64,
    boils_per_day: Option<f64>,
) -> Option<BoilSupply> {
    let BoilUse::Measured { grams: one } = boil_use(test)? else {
        return None;
    };
    if !(empty > 0. && empty <= test.after)
        || !(0. ..=MAX_WEIGHT).contains(&spare)
        || boils_per_day.is_some_and(|boils| !(boils > 0. && boils <= MAX_BOILS))
    {
        return None;
    }
    let rest = test.after - empty;
    let grams = ValueRange {
        low: (rest - test.step).max(0.) + spare,
        high: rest + test.step + spare,
    };
    let (low, high) = (grams.low / one.high, grams.high / one.low);
    Some(BoilSupply {
        grams,
        boils: DayRange {
            low: whole(low),
            high: whole(high),
        },
        days: boils_per_day.map(|boils| DayRange {
            low: whole(low / boils),
            high: whole(high / boils),
        }),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    const TEST: BoilTest = BoilTest {
        before: 380.,
        after: 340.,
        boils: 4.,
        step: 1.,
        harsher: false,
    };

    fn grams(test: BoilTest) -> ValueRange {
        match boil_use(test) {
            Some(BoilUse::Measured { grams }) => grams,
            other => panic!("{other:?}"),
        }
    }

    #[test]
    fn a_measured_use_with_the_error_of_the_scale() {
        // 40 g for 4 boils is 10 g for one. The scale can be wrong by 2 g in total.
        let one = grams(TEST);
        assert!((one.low - 9.5).abs() < 1e-9);
        assert!((one.high - 10.5 * 4. / 3.).abs() < 1e-9);
        // Wind and cold change only the high end.
        let harsh = grams(BoilTest {
            harsher: true,
            ..TEST
        });
        assert_eq!(harsh.low, one.low);
        assert!((harsh.high - 42.).abs() < 1e-9);
    }

    #[test]
    fn boils_and_days_round_down() {
        // 340 g on the scale with an empty weight of 150 g leaves 190 g.
        let supply = boil_supply(TEST, 150., 230., Some(3.)).unwrap();
        assert_eq!((supply.grams.low, supply.grams.high), (419., 421.));
        // 419 / 14 = 29.9 and 421 / 9.5 = 44.3.
        assert_eq!(supply.boils, DayRange { low: 29, high: 44 });
        assert_eq!(supply.days, Some(DayRange { low: 9, high: 14 }));
        assert_eq!(boil_supply(TEST, 150., 230., None).unwrap().days, None);
    }

    #[test]
    fn an_empty_canister_is_a_known_zero() {
        let supply = boil_supply(TEST, 340., 0., Some(1.)).unwrap();
        assert_eq!(supply.grams.low, 0.);
        assert_eq!(supply.boils.low, 0);
    }

    #[test]
    fn a_small_difference_gives_no_estimate() {
        let coarse = BoilTest { step: 5., ..TEST };
        assert_eq!(boil_use(coarse), Some(BoilUse::TooSmall));
        assert_eq!(boil_supply(coarse, 150., 0., None), None);
        assert_ne!(
            boil_use(BoilTest { step: 4., ..TEST }),
            Some(BoilUse::TooSmall)
        );
    }

    #[test]
    fn invalid_input() {
        for test in [
            BoilTest {
                after: 380.,
                ..TEST
            },
            BoilTest {
                after: 400.,
                ..TEST
            },
            BoilTest { boils: 0., ..TEST },
            BoilTest { step: 0., ..TEST },
            BoilTest {
                before: f64::NAN,
                ..TEST
            },
        ] {
            assert_eq!(boil_use(test), None);
        }
        for (empty, spare, day) in [
            (341., 0., None),
            (0., 0., None),
            (150., -1., None),
            (150., 0., Some(0.)),
            (150., f64::NAN, None),
        ] {
            assert_eq!(boil_supply(TEST, empty, spare, day), None);
        }
    }
}
