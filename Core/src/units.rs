#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum MeasureUnit {
    Millilitre,
    Litre,
    UsGallon,
    ImperialGallon,
    Centimetre,
    Metre,
    Kilometre,
    Inch,
    Foot,
    Mile,
    Gram,
    Kilogram,
    Ounce,
    Pound,
    Celsius,
    Fahrenheit,
}

/// Two ends of an estimate in the unit that the function names.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct ValueRange {
    pub low: f64,
    pub high: f64,
}

/// The factor of a worst case without a sourced value. This margin is our decision.
pub(crate) const MARGIN: f64 = 4. / 3.;

/// Whole units, rounded down. Binary fractions can put a whole number slightly below it.
pub(crate) fn whole(value: f64) -> u32 {
    (value + 1e-9).floor() as u32
}

#[derive(PartialEq)]
enum Quantity {
    Volume,
    Distance,
    Mass,
    Temperature,
}

impl MeasureUnit {
    /// The exact size in litres, metres, kilograms or kelvins, and the zero point in kelvins.
    fn scale(self) -> (Quantity, f64, f64) {
        use Quantity::*;
        match self {
            Self::Millilitre => (Volume, 0.001, 0.),
            Self::Litre => (Volume, 1., 0.),
            Self::UsGallon => (Volume, 3.785_411_784, 0.),
            Self::ImperialGallon => (Volume, 4.546_09, 0.),
            Self::Centimetre => (Distance, 0.01, 0.),
            Self::Metre => (Distance, 1., 0.),
            Self::Kilometre => (Distance, 1000., 0.),
            Self::Inch => (Distance, 0.0254, 0.),
            Self::Foot => (Distance, 0.3048, 0.),
            Self::Mile => (Distance, 1609.344, 0.),
            Self::Gram => (Mass, 0.001, 0.),
            Self::Kilogram => (Mass, 1., 0.),
            Self::Ounce => (Mass, 0.028_349_523_125, 0.),
            Self::Pound => (Mass, 0.453_592_37, 0.),
            Self::Celsius => (Temperature, 1., 273.15),
            Self::Fahrenheit => (Temperature, 5. / 9., 459.67 * 5. / 9.),
        }
    }
}

/// Returns no value for different quantities, negative amounts or a temperature below absolute zero.
#[uniffi::export]
pub fn convert(value: f64, from: MeasureUnit, to: MeasureUnit) -> Option<f64> {
    let (quantity, size, zero) = from.scale();
    let (target, target_size, target_zero) = to.scale();
    let base = value * size + zero;
    // Rounding can put absolute zero slightly below 0 K.
    if quantity != target || !base.is_finite() || base < -1e-9 {
        return None;
    }
    let result = (base - target_zero) / target_size;
    result.is_finite().then_some(result)
}

#[cfg(test)]
mod tests {
    use super::*;
    use MeasureUnit::*;

    #[test]
    fn known_values_in_both_directions() {
        for (a, from, b, to) in [
            (1., UsGallon, 3.785_411_784, Litre),
            (1., ImperialGallon, 4.546_09, Litre),
            (250., Millilitre, 0.25, Litre),
            (1., Mile, 1.609_344, Kilometre),
            (1., Mile, 5280., Foot),
            (1., Foot, 12., Inch),
            (1., Inch, 2.54, Centimetre),
            (1., Kilometre, 1000., Metre),
            (1., Pound, 0.453_592_37, Kilogram),
            (1., Pound, 16., Ounce),
            (1500., Gram, 1.5, Kilogram),
            (0., Celsius, 32., Fahrenheit),
            (100., Celsius, 212., Fahrenheit),
            (37., Celsius, 98.6, Fahrenheit),
            (-40., Celsius, -40., Fahrenheit),
            (-273.15, Celsius, -459.67, Fahrenheit),
        ] {
            assert!((convert(a, from, to).unwrap() - b).abs() < 1e-9, "{from:?}");
            assert!((convert(b, to, from).unwrap() - a).abs() < 1e-9, "{to:?}");
        }
    }

    #[test]
    fn invalid_input() {
        assert_eq!(convert(1., Litre, Metre), None);
        assert_eq!(convert(-1., Mile, Metre), None);
        assert_eq!(convert(-273.2, Celsius, Fahrenheit), None);
        assert_eq!(convert(-460., Fahrenheit, Celsius), None);
        assert_eq!(convert(f64::NAN, Gram, Ounce), None);
        assert_eq!(convert(f64::MAX, Mile, Inch), None);
        assert_eq!(convert(0., Gram, Ounce), Some(0.));
    }
}
