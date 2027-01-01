use crate::collection::DayRange;
use crate::units::{ValueRange, whole};

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Enum)]
pub enum ToiletWater {
    /// A toilet that the user flushes with a small quantity of poured water.
    PourFlush,
    /// The user's own measurement: litres for one flush and flushes for each person each day.
    Bucket { litres: f64, flushes: f64 },
    /// A dry toilet or a working toilet with its own supply.
    NoWater,
}

/// Litres for each day, and the days that each separate stock lasts. An unknown stock gives no days.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct HygieneBudget {
    pub washing: ValueRange,
    pub toilet: ValueRange,
    pub washing_days: Option<DayRange>,
    pub toilet_days: Option<DayRange>,
}

/// WHO Technical Note 9 and Sphere 2018: basic hygiene practices, litres for each person each day.
const WASHING: ValueRange = ValueRange { low: 2., high: 6. };
/// WHO Technical Note 9 and Sphere 2018: pour-flush toilets, litres for each user each day.
const POUR_FLUSH: ValueRange = ValueRange { low: 3., high: 5. };
const MAX_PEOPLE: u32 = 1_000;
const MAX_FLUSH: f64 = 30.;
const MAX_FLUSHES: f64 = 30.;
const MAX_STOCK: f64 = 1_000_000.;

/// Does not include water for drinking or food. The two stocks are separate, because only the toilet
/// can use water that is not clean.
#[uniffi::export]
pub fn hygiene_budget(
    people: u32,
    toilet: ToiletWater,
    washing_stock: Option<f64>,
    toilet_stock: Option<f64>,
) -> Option<HygieneBudget> {
    let valid = |stock: Option<f64>| stock.is_none_or(|litres| (0. ..=MAX_STOCK).contains(&litres));
    if !(1..=MAX_PEOPLE).contains(&people) || !valid(washing_stock) || !valid(toilet_stock) {
        return None;
    }
    let one = match toilet {
        ToiletWater::PourFlush => POUR_FLUSH,
        ToiletWater::Bucket { litres, flushes } => {
            if !(litres > 0. && litres <= MAX_FLUSH) || !(flushes > 0. && flushes <= MAX_FLUSHES) {
                return None;
            }
            ValueRange {
                low: litres * flushes,
                high: litres * flushes,
            }
        }
        ToiletWater::NoWater => ValueRange { low: 0., high: 0. },
    };
    let all = |range: ValueRange| ValueRange {
        low: range.low * f64::from(people),
        high: range.high * f64::from(people),
    };
    let days = |stock: Option<f64>, need: ValueRange| {
        stock.filter(|_| need.low > 0.).map(|litres| DayRange {
            low: whole(litres / need.high),
            high: whole(litres / need.low),
        })
    };
    let (washing, toilet) = (all(WASHING), all(one));
    Some(HygieneBudget {
        washing,
        toilet,
        washing_days: days(washing_stock, washing),
        toilet_days: days(toilet_stock, toilet),
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use ToiletWater::*;

    #[test]
    fn published_ranges_for_a_household() {
        let budget = hygiene_budget(4, PourFlush, Some(100.), Some(60.)).unwrap();
        assert_eq!((budget.washing.low, budget.washing.high), (8., 24.));
        assert_eq!((budget.toilet.low, budget.toilet.high), (12., 20.));
        assert_eq!(budget.washing_days, Some(DayRange { low: 4, high: 12 }));
        assert_eq!(budget.toilet_days, Some(DayRange { low: 3, high: 5 }));
    }

    #[test]
    fn a_measured_bucket_has_no_invented_range() {
        let bucket = Bucket {
            litres: 6.,
            flushes: 3.,
        };
        let budget = hygiene_budget(2, bucket, None, Some(0.)).unwrap();
        assert_eq!((budget.toilet.low, budget.toilet.high), (36., 36.));
        // An unknown stock is not an empty stock.
        assert_eq!(budget.washing_days, None);
        assert_eq!(budget.toilet_days, Some(DayRange { low: 0, high: 0 }));
    }

    #[test]
    fn a_dry_toilet_needs_no_water_and_has_no_days() {
        let budget = hygiene_budget(1, NoWater, Some(6.), Some(10.)).unwrap();
        assert_eq!(budget.toilet.high, 0.);
        assert_eq!(budget.toilet_days, None);
        assert_eq!(budget.washing_days, Some(DayRange { low: 1, high: 3 }));
    }

    #[test]
    fn invalid_input() {
        assert_eq!(hygiene_budget(0, PourFlush, None, None), None);
        assert_eq!(hygiene_budget(1_001, PourFlush, None, None), None);
        for stock in [-1., f64::NAN, 1_000_001.] {
            assert_eq!(hygiene_budget(1, PourFlush, Some(stock), None), None);
            assert_eq!(hygiene_budget(1, PourFlush, None, Some(stock)), None);
        }
        for (litres, flushes) in [(0., 1.), (6., 0.), (31., 1.), (f64::NAN, 1.), (6., 31.)] {
            assert_eq!(
                hygiene_budget(1, Bucket { litres, flushes }, None, None),
                None
            );
        }
    }
}
