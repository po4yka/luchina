use crate::units::{MeasureUnit, convert};
use std::f64::consts::FRAC_PI_4;

/// Selects m², mm, cm and litres, or ft², in and gallons.
#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum CollectionUnits {
    Metric,
    Us,
    Imperial,
}

impl CollectionUnits {
    fn volume(self) -> MeasureUnit {
        match self {
            Self::Metric => MeasureUnit::Litre,
            Self::Us => MeasureUnit::UsGallon,
            Self::Imperial => MeasureUnit::ImperialGallon,
        }
    }

    /// Converts a small length, in centimetres or inches, to decimetres. One cubic decimetre is one litre.
    fn decimetres(self, value: f64) -> Option<f64> {
        let unit = match self {
            Self::Metric => MeasureUnit::Centimetre,
            Self::Us | Self::Imperial => MeasureUnit::Inch,
        };
        Some(convert(value, unit, MeasureUnit::Metre)? * 10.)
    }
}

/// Litres.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct CollectedVolume {
    pub low: f64,
    pub high: f64,
}

/// Litres. The maximum has no losses, so no roof can supply it.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct RainEstimate {
    pub range: CollectedVolume,
    pub maximum: f64,
}

/// Inside dimensions in centimetres or inches. The depth is the depth of the water, not of the container.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Enum)]
pub enum WaterContainer {
    Rectangular { length: f64, width: f64, depth: f64 },
    Cylinder { diameter: f64, depth: f64 },
    Bath { length: f64, width: f64, depth: f64 },
}

/// Whole days, rounded down.
#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Record)]
pub struct DayRange {
    pub low: u32,
    pub high: u32,
}

/// Typical system efficiency, U.S. Department of Energy. It includes the roof material, the first flush,
/// evaporation, spillage from gutters and leaks.
const EFFICIENCY: (f64, f64) = (0.75, 0.9);
/// Assumed error of each container dimension, in decimetres.
const DIMENSION_ERROR: f64 = 0.1;
const MAX_AREA: f64 = 10_000.;
/// More than the highest rainfall recorded in one day.
const MAX_RAIN: f64 = 2_000.;
const MAX_DIMENSION: f64 = 100.;
const MAX_PEOPLE: u32 = 1_000;
const MAX_RATE: f64 = 1_000.;

/// Uses the horizontal area of the roof. One millimetre of rain on one square metre is one litre.
/// The area is in m² or ft² and the rainfall in mm or in. Zero rainfall gives a known zero.
#[uniffi::export]
pub fn rain_collection(area: f64, rainfall: f64, units: CollectionUnits) -> Option<RainEstimate> {
    let (area, rainfall) = match units {
        CollectionUnits::Metric => (area, rainfall),
        CollectionUnits::Us | CollectionUnits::Imperial => {
            let foot = convert(1., MeasureUnit::Foot, MeasureUnit::Metre)?;
            let inch = convert(1., MeasureUnit::Inch, MeasureUnit::Metre)?;
            (area * foot * foot, rainfall * inch * 1000.)
        }
    };
    if !(area > 0. && area <= MAX_AREA && (0. ..=MAX_RAIN).contains(&rainfall)) {
        return None;
    }
    let maximum = area * rainfall;
    Some(RainEstimate {
        range: CollectedVolume {
            low: maximum * EFFICIENCY.0,
            high: maximum * EFFICIENCY.1,
        },
        maximum,
    })
}

/// The range allows an error of 1 cm in each dimension. A bath has rounded corners, so its low value
/// uses an ellipse and its high value uses a rectangle.
#[uniffi::export]
pub fn collected_volume(
    container: WaterContainer,
    units: CollectionUnits,
) -> Option<CollectedVolume> {
    use WaterContainer::*;
    let (length, width, depth, low_shape, high_shape) = match container {
        Rectangular {
            length,
            width,
            depth,
        } => (length, width, depth, 1., 1.),
        Cylinder { diameter, depth } => (diameter, diameter, depth, FRAC_PI_4, FRAC_PI_4),
        Bath {
            length,
            width,
            depth,
        } => (length, width, depth, FRAC_PI_4, 1.),
    };
    let sides = [units.decimetres(length)?, units.decimetres(width)?];
    let depth = units.decimetres(depth)?;
    if sides
        .iter()
        .any(|side| !(*side > 0. && *side <= MAX_DIMENSION))
        || !(0. ..=MAX_DIMENSION).contains(&depth)
    {
        return None;
    }
    if depth == 0. {
        return Some(CollectedVolume { low: 0., high: 0. });
    }
    let volume = |error: f64| {
        [sides[0], sides[1], depth]
            .iter()
            .map(|side| (side + error).max(0.))
            .product::<f64>()
    };
    Some(CollectedVolume {
        low: volume(-DIMENSION_ERROR) * low_shape,
        high: volume(DIMENSION_ERROR) * high_shape,
    })
}

/// Uses the daily rate for one person in litres or gallons. This is not a supply estimate of the household.
#[uniffi::export]
pub fn collection_days(
    volume: CollectedVolume,
    people: u32,
    rate: f64,
    units: CollectionUnits,
) -> Option<DayRange> {
    let rate = convert(rate, units.volume(), MeasureUnit::Litre)?;
    if !(1..=MAX_PEOPLE).contains(&people)
        || !(rate > 0. && rate <= MAX_RATE)
        || !(volume.low >= 0. && volume.low <= volume.high && volume.high.is_finite())
    {
        return None;
    }
    // Binary fractions can put a whole number of days slightly below it. The cast limits a very large value.
    let days = |litres: f64| (litres / (f64::from(people) * rate) + 1e-9).floor() as u32;
    Some(DayRange {
        low: days(volume.low),
        high: days(volume.high),
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use CollectionUnits::*;
    use WaterContainer::*;

    fn close(a: f64, b: f64) -> bool {
        (a - b).abs() < 1e-3
    }

    #[test]
    fn known_rain() {
        let metric = rain_collection(100., 10., Metric).unwrap();
        assert!(close(metric.maximum, 1000.));
        assert!(close(metric.range.low, 750.) && close(metric.range.high, 900.));
        // The Department of Energy uses 0.62 US gallons for one inch on one square foot.
        for units in [Us, Imperial] {
            let inch = rain_collection(1000., 1., units).unwrap();
            assert!((inch.maximum / 3.785_411_784 / 1000. - 0.623).abs() < 1e-3);
        }
    }

    #[test]
    fn no_rain_is_a_known_zero() {
        let dry = rain_collection(100., 0., Metric).unwrap();
        assert_eq!((dry.range.low, dry.range.high, dry.maximum), (0., 0., 0.));
    }

    #[test]
    fn invalid_rain() {
        for (area, rain) in [
            (0., 10.),
            (-1., 10.),
            (10_001., 10.),
            (100., -1.),
            (100., 2_001.),
            (f64::NAN, 10.),
            (100., f64::NAN),
            (f64::INFINITY, 0.),
        ] {
            assert_eq!(rain_collection(area, rain, Metric), None);
        }
        // The limits apply after the conversion.
        assert!(rain_collection(100_000., 1., Us).is_some());
        assert_eq!(rain_collection(108_000., 1., Us), None);
        assert_eq!(rain_collection(100., 79., Us), None);
    }

    #[test]
    fn known_containers() {
        let rectangular = |length, width, depth| Rectangular {
            length,
            width,
            depth,
        };
        let tank = collected_volume(rectangular(50., 40., 30.), Metric).unwrap();
        assert!(close(tank.low, 4.9 * 3.9 * 2.9) && close(tank.high, 5.1 * 4.1 * 3.1));
        assert!(tank.low < 60. && 60. < tank.high);

        let drum = collected_volume(
            Cylinder {
                diameter: 60.,
                depth: 80.,
            },
            Metric,
        )
        .unwrap();
        assert!(drum.low < 226.195 && 226.195 < drum.high);
        assert!(close(drum.low, FRAC_PI_4 * 5.9 * 5.9 * 7.9));

        let bath = collected_volume(
            Bath {
                length: 150.,
                width: 60.,
                depth: 30.,
            },
            Metric,
        )
        .unwrap();
        assert!(close(bath.low, FRAC_PI_4 * 14.9 * 5.9 * 2.9));
        assert!(close(bath.high, 15.1 * 6.1 * 3.1));

        // 231 cubic inches are one US gallon.
        let gallon = collected_volume(rectangular(11., 7., 3.), Us).unwrap();
        assert!(gallon.low < 3.785_411_784 && 3.785_411_784 < gallon.high);
        assert_eq!(
            collected_volume(rectangular(11., 7., 3.), Imperial),
            Some(gallon)
        );
    }

    #[test]
    fn small_and_empty_containers() {
        let small = collected_volume(
            Cylinder {
                diameter: 10.,
                depth: 0.5,
            },
            Metric,
        )
        .unwrap();
        assert_eq!(small.low, 0.);
        assert!(small.high > 0.);
        let empty = Cylinder {
            diameter: 10.,
            depth: 0.,
        };
        assert_eq!(
            collected_volume(empty, Metric),
            Some(CollectedVolume { low: 0., high: 0. })
        );
    }

    #[test]
    fn invalid_containers() {
        for (length, width, depth) in [
            (0., 40., 30.),
            (50., -1., 30.),
            (50., 40., -1.),
            (1_001., 40., 30.),
            (50., 40., 1_001.),
            (f64::NAN, 40., 30.),
            (50., 40., f64::INFINITY),
        ] {
            for container in [
                Rectangular {
                    length,
                    width,
                    depth,
                },
                Bath {
                    length,
                    width,
                    depth,
                },
            ] {
                assert_eq!(collected_volume(container, Metric), None);
            }
        }
        let thin = Cylinder {
            diameter: 0.,
            depth: 30.,
        };
        assert_eq!(collected_volume(thin, Metric), None);
    }

    #[test]
    fn whole_days() {
        let days = |low, high, people, rate, units| {
            collection_days(CollectedVolume { low, high }, people, rate, units)
                .map(|days| (days.low, days.high))
        };
        assert_eq!(days(750., 900., 4, 15., Metric), Some((12, 15)));
        assert_eq!(days(0.3, 0.3, 1, 0.1, Metric), Some((3, 3)));
        assert_eq!(days(2.9, 3., 1, 3., Metric), Some((0, 1)));
        assert_eq!(days(0., 0., 1, 3., Metric), Some((0, 0)));
        assert_eq!(days(37.854_117_84, 45.460_9, 1, 1., Us), Some((10, 12)));
        assert_eq!(
            days(37.854_117_84, 45.460_9, 1, 1., Imperial),
            Some((8, 10))
        );
    }

    #[test]
    fn invalid_days() {
        let volume = CollectedVolume {
            low: 10.,
            high: 20.,
        };
        for (people, rate) in [
            (0, 3.),
            (1_001, 3.),
            (1, 0.),
            (1, -3.),
            (1, 1_001.),
            (1, f64::NAN),
        ] {
            assert_eq!(collection_days(volume, people, rate, Metric), None);
        }
        for (low, high) in [(-1., 2.), (3., 2.), (f64::NAN, 2.), (1., f64::INFINITY)] {
            assert_eq!(
                collection_days(CollectedVolume { low, high }, 1, 3., Metric),
                None
            );
        }
    }
}
