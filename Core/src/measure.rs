/// The range uses the assumed error of each input.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct HeightEstimate {
    pub metres: f64,
    pub low: f64,
    pub high: f64,
}

const DISTANCE_ERROR: f64 = 0.05;
const ANGLE_ERROR: f64 = 1.;

/// Uses the horizontal distance and the angles from the horizon to the base and the top.
/// The two angles cancel the height of the eyes.
#[uniffi::export]
pub fn object_height(distance: f64, base: f64, top: f64) -> Option<HeightEstimate> {
    // A small angle error has a very large effect near the vertical.
    let angles = -80.0..=80.;
    if !(0.1..=10_000.).contains(&distance)
        || !angles.contains(&base)
        || !angles.contains(&top)
        || top <= base
    {
        return None;
    }
    let height = |distance: f64, base: f64, top: f64| {
        distance * (top.to_radians().tan() - base.to_radians().tan())
    };
    Some(HeightEstimate {
        metres: height(distance, base, top),
        low: height(
            distance * (1. - DISTANCE_ERROR),
            base + ANGLE_ERROR,
            top - ANGLE_ERROR,
        )
        .max(0.),
        high: height(
            distance * (1. + DISTANCE_ERROR),
            base - ANGLE_ERROR,
            top + ANGLE_ERROR,
        ),
    })
}

/// Rise divided by horizontal distance, in percent. A nearly vertical surface has no useful value.
#[uniffi::export]
pub fn slope_percent(degrees: f64) -> Option<f64> {
    let degrees = degrees.abs();
    (degrees <= 80.).then(|| degrees.to_radians().tan() * 100.)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn known_heights() {
        let level = object_height(20., 0., 45.).unwrap();
        assert!((level.metres - 20.).abs() < 1e-9);
        assert!((level.low - 18.016).abs() < 1e-3 && (level.high - 22.113).abs() < 1e-3);
        // Eyes 1.6 m above the base of a 10 m object at 15 m.
        let base = (-1.6f64 / 15.).atan().to_degrees();
        let top = (8.4f64 / 15.).atan().to_degrees();
        assert!((object_height(15., base, top).unwrap().metres - 10.).abs() < 1e-9);
        // The base can be above the horizon.
        assert!((object_height(10., 45., 60.).unwrap().metres - 7.3205).abs() < 1e-3);
    }

    #[test]
    fn range_contains_the_estimate_and_never_goes_below_zero() {
        let small = object_height(100., 0., 1.).unwrap();
        assert_eq!(small.low, 0.);
        assert!(small.metres < small.high);
        let steep = object_height(5., -80., 80.).unwrap();
        assert!(steep.low < steep.metres && steep.high.is_finite());
    }

    #[test]
    fn invalid_heights() {
        for (distance, base, top) in [
            (0., 0., 45.),
            (-5., 0., 45.),
            (10_001., 0., 45.),
            (f64::NAN, 0., 45.),
            (20., 45., 45.),
            (20., 45., 0.),
            (20., 0., 80.1),
            (20., -80.1, 0.),
            (20., f64::NAN, 45.),
        ] {
            assert_eq!(object_height(distance, base, top), None);
        }
    }

    #[test]
    fn known_slopes() {
        assert_eq!(slope_percent(0.), Some(0.));
        assert!((slope_percent(45.).unwrap() - 100.).abs() < 1e-9);
        assert!((slope_percent(-30.).unwrap() - 57.735).abs() < 1e-3);
        assert_eq!(slope_percent(80.1), None);
        assert_eq!(slope_percent(f64::NAN), None);
    }
}
