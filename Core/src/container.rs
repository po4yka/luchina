use std::f64::consts::PI;

/// All sizes are in centimetres.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Enum)]
pub enum ContainerShape {
    Box {
        length: f64,
        width: f64,
        height: f64,
    },
    Cylinder {
        diameter: f64,
        height: f64,
    },
    /// A cylinder on its side. The water level is not proportional to the volume.
    LyingCylinder {
        diameter: f64,
        length: f64,
    },
    /// A round container with different diameters at the bottom and at the top.
    Tapered {
        bottom: f64,
        top: f64,
        height: f64,
    },
}

/// Rounded litres. The low end is rounded down and the high end is rounded up.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct VolumeRange {
    pub litres: f64,
    pub low: f64,
    pub high: f64,
}

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct ContainerVolume {
    pub full: VolumeRange,
    pub water: VolumeRange,
}

const MAX_SIZE: f64 = 1000.;
const MAX_ERROR: f64 = 10.;

impl ContainerShape {
    /// The horizontal sizes and the largest possible water level.
    fn sizes(self) -> ([f64; 2], f64) {
        match self {
            Self::Box {
                length,
                width,
                height,
            } => ([length, width], height),
            Self::Cylinder { diameter, height } => ([diameter, diameter], height),
            // The first size is the only horizontal one. The second value is not used.
            Self::LyingCylinder { diameter, length } => ([length, length], diameter),
            Self::Tapered {
                bottom,
                top,
                height,
            } => ([bottom, top], height),
        }
    }

    /// Litres below `level` for the kind of this shape and the given sizes.
    fn litres(self, [a, b]: [f64; 2], height: f64, level: f64) -> f64 {
        let level = level.clamp(0., height);
        if height <= 0. {
            return 0.;
        }
        let cubic = match self {
            Self::Box { .. } => a * b * level,
            Self::Cylinder { .. } => PI * a * a / 4. * level,
            Self::LyingCylinder { .. } => {
                let radius = height / 2.;
                let depth = radius - level;
                let segment = radius * radius * (depth / radius).clamp(-1., 1.).acos()
                    - depth * (radius * radius - depth * depth).max(0.).sqrt();
                a * segment
            }
            Self::Tapered { .. } => {
                let surface = a + (b - a) * level / height;
                PI * level / 12. * (a * a + a * surface + surface * surface)
            }
        };
        cubic / 1000.
    }

    /// `level` has no value for a full container. Then the level has the same error as the height.
    fn range(self, level: Option<f64>, error: f64) -> VolumeRange {
        let (sides, height) = self.sizes();
        let at = |shift: f64, height: f64| {
            let sides = sides.map(|side| (side + shift).max(0.));
            let level = level.map_or(height, |level| level + shift);
            self.litres(sides, height, level)
        };
        // With a known water level, a taller container that widens to the top holds less below it.
        let heights = [(height - error).max(0.), height + error];
        let low = heights.map(|height| at(-error, height));
        let high = heights.map(|height| at(error, height));
        rounded(at(0., height), low[0].min(low[1]), high[0].max(high[1]))
    }
}

/// Two significant digits of the estimate, but at least 0.01 L. The values are exact thousandths.
fn rounded(litres: f64, low: f64, high: f64) -> VolumeRange {
    let step = if litres > 0. {
        10f64.powf(litres.log10().floor() - 1.).max(0.01)
    } else {
        0.01
    };
    // Without the tolerance, an exact 5.4 can become 5.3 or 5.5.
    let exact = |steps: f64| (steps * step * 1000.).round() / 1000.;
    VolumeRange {
        litres: exact((litres / step).round()),
        low: exact((low / step + 1e-6).floor()),
        high: exact((high / step - 1e-6).ceil()),
    }
}

/// `water` is the height of the water above the lowest inside point. No value means a full container.
/// `error` is the assumed error of each size. The range has the smallest and
/// the largest volume that such errors can give.
#[uniffi::export]
pub fn container_volume(
    shape: ContainerShape,
    water: Option<f64>,
    error: f64,
) -> Option<ContainerVolume> {
    let (sides, height) = shape.sizes();
    let valid = |size: &f64| (1. ..=MAX_SIZE).contains(size);
    if !sides.iter().all(valid)
        || !valid(&height)
        || !(0. ..=MAX_ERROR).contains(&error)
        || water.is_some_and(|level| !(0. ..=height).contains(&level))
    {
        return None;
    }
    let full = shape.range(None, error);
    Some(ContainerVolume {
        full,
        water: match water {
            Some(0.) => rounded(0., 0., 0.),
            Some(level) => shape.range(Some(level), error),
            None => full,
        },
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    const BOX: ContainerShape = ContainerShape::Box {
        length: 40.,
        width: 30.,
        height: 50.,
    };

    fn range(litres: f64, low: f64, high: f64) -> VolumeRange {
        VolumeRange { litres, low, high }
    }

    fn exact(shape: ContainerShape, level: f64) -> f64 {
        let (sides, height) = shape.sizes();
        shape.litres(sides, height, level)
    }

    #[test]
    fn known_volumes() {
        assert_eq!(exact(BOX, 50.), 60.);
        let barrel = ContainerShape::Cylinder {
            diameter: 60.,
            height: 90.,
        };
        assert!((exact(barrel, 90.) - 254.469).abs() < 1e-3);
        // A bucket: 28 cm at the top, 20 cm at the bottom, 25 cm high.
        let bucket = ContainerShape::Tapered {
            bottom: 20.,
            top: 28.,
            height: 25.,
        };
        assert!((exact(bucket, 25.) - 11.4145).abs() < 1e-3);
        // The same diameters give a cylinder.
        let straight = ContainerShape::Tapered {
            bottom: 60.,
            top: 60.,
            height: 90.,
        };
        assert!((exact(straight, 45.) - exact(barrel, 45.)).abs() < 1e-9);
    }

    #[test]
    fn half_the_height_is_not_always_half_the_volume() {
        let bucket = ContainerShape::Tapered {
            bottom: 20.,
            top: 40.,
            height: 30.,
        };
        // At 15 cm the diameter is 30 cm.
        assert!((exact(bucket, 15.) - 7.461).abs() < 1e-3);
        assert!(exact(bucket, 15.) < exact(bucket, 30.) * 0.4);
        let narrow = ContainerShape::Tapered {
            bottom: 40.,
            top: 20.,
            height: 30.,
        };
        assert!((exact(narrow, 15.) + exact(bucket, 15.) - exact(bucket, 30.)).abs() < 1e-9);

        let tank = ContainerShape::LyingCylinder {
            diameter: 100.,
            length: 200.,
        };
        assert!((exact(tank, 100.) - 1570.796).abs() < 1e-3);
        assert!((exact(tank, 50.) - 785.398).abs() < 1e-3);
        // A quarter of the height has 19.55 % of the volume.
        assert!((exact(tank, 25.) / exact(tank, 100.) - 0.1955).abs() < 1e-4);
        assert!((exact(tank, 25.) + exact(tank, 75.) - exact(tank, 100.)).abs() < 1e-9);
        assert_eq!(exact(tank, 0.), 0.);
    }

    #[test]
    fn range_follows_from_the_error_of_each_size() {
        let result = container_volume(BOX, None, 1.).unwrap();
        // 39 × 29 × 49 = 55.4 L and 41 × 31 × 51 = 64.8 L.
        assert_eq!(result.full, range(60., 55., 65.));
        assert_eq!(result.water, result.full);
        assert_eq!(
            container_volume(BOX, None, 0.).unwrap().full,
            range(60., 60., 60.)
        );
        // 39 × 29 × 19 = 21.5 L and 41 × 31 × 21 = 26.7 L.
        let part = container_volume(BOX, Some(20.), 1.).unwrap();
        assert_eq!(part.water, range(24., 21., 27.));
        assert_eq!(part.full, result.full);
    }

    #[test]
    fn range_contains_each_combination_of_errors() {
        let shapes = |d: [f64; 3]| {
            [
                ContainerShape::Box {
                    length: 40. + d[0],
                    width: 30. + d[1],
                    height: 50. + d[2],
                },
                ContainerShape::Cylinder {
                    diameter: 30. + d[0],
                    height: 50. + d[2],
                },
                ContainerShape::LyingCylinder {
                    diameter: 50. + d[2],
                    length: 80. + d[0],
                },
                ContainerShape::Tapered {
                    bottom: 20. + d[0],
                    top: 45. + d[1],
                    height: 50. + d[2],
                },
                ContainerShape::Tapered {
                    bottom: 45. + d[0],
                    top: 20. + d[1],
                    height: 50. + d[2],
                },
            ]
        };
        let signs = [-2., 0., 2.];
        for (index, shape) in shapes([0.; 3]).into_iter().enumerate() {
            for level in [5., 25., 49., 50.] {
                let result = container_volume(shape, Some(level), 2.).unwrap().water;
                for a in signs {
                    for b in signs {
                        for c in signs {
                            for w in signs {
                                let litres = exact(shapes([a, b, c])[index], level + w);
                                assert!(
                                    (result.low..=result.high).contains(&litres),
                                    "{shape:?} {level} {litres} {result:?}"
                                );
                            }
                        }
                    }
                }
            }
        }
    }

    #[test]
    fn rounding_never_raises_the_low_end() {
        assert_eq!(rounded(5.4, 5.4, 5.4), range(5.4, 5.4, 5.4));
        assert_eq!(rounded(254.4, 247.9, 261.1), range(250., 240., 270.));
        assert_eq!(rounded(0.456, 0.401, 0.5), range(0.46, 0.4, 0.5));
        assert_eq!(rounded(0.001, 0., 0.004), range(0., 0., 0.01));
        // Each value must be valid as a quantity in the supplies.
        for tenth in 1..2000 {
            let litres = f64::from(tenth) * 0.0537;
            let result = rounded(litres, litres * 0.9, litres * 1.1);
            for value in [result.litres, result.low, result.high] {
                assert!(crate::units(value).is_some(), "{value}");
            }
            assert!(result.low <= litres * 0.9 + 1e-6 && result.high >= litres * 1.1 - 1e-6);
            assert!(result.low <= result.litres && result.litres <= result.high);
        }
    }

    #[test]
    fn empty_and_small_containers() {
        assert_eq!(
            container_volume(BOX, Some(0.), 1.).unwrap().water,
            range(0., 0., 0.)
        );
        // The error is larger than the size, so the low end is zero and not negative.
        let cup = ContainerShape::Cylinder {
            diameter: 8.,
            height: 9.,
        };
        assert_eq!(container_volume(cup, None, 10.).unwrap().full.low, 0.);
        assert_eq!(container_volume(BOX, Some(1.), 1.).unwrap().water.low, 0.);
    }

    #[test]
    fn invalid_and_very_large_sizes() {
        for bad in [0., 0.9, -5., 1000.1, 1e300, f64::NAN, f64::INFINITY] {
            for shape in [
                ContainerShape::Box {
                    length: bad,
                    width: 30.,
                    height: 50.,
                },
                ContainerShape::Box {
                    length: 40.,
                    width: bad,
                    height: 50.,
                },
                ContainerShape::Box {
                    length: 40.,
                    width: 30.,
                    height: bad,
                },
                ContainerShape::Cylinder {
                    diameter: bad,
                    height: 50.,
                },
                ContainerShape::LyingCylinder {
                    diameter: bad,
                    length: 50.,
                },
                ContainerShape::LyingCylinder {
                    diameter: 50.,
                    length: bad,
                },
                ContainerShape::Tapered {
                    bottom: bad,
                    top: 30.,
                    height: 50.,
                },
                ContainerShape::Tapered {
                    bottom: 30.,
                    top: bad,
                    height: 50.,
                },
            ] {
                assert_eq!(container_volume(shape, None, 1.), None, "{shape:?}");
            }
        }
        for level in [-0.1, 50.1, f64::NAN, f64::INFINITY] {
            assert_eq!(container_volume(BOX, Some(level), 1.), None);
        }
        for error in [-0.1, 10.1, f64::NAN, f64::INFINITY] {
            assert_eq!(container_volume(BOX, None, error), None);
        }
        let largest = ContainerShape::Box {
            length: 1000.,
            width: 1000.,
            height: 1000.,
        };
        assert_eq!(
            container_volume(largest, None, 0.).unwrap().full,
            range(1e6, 1e6, 1e6)
        );
    }
}
