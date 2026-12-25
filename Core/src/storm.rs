/// Distance in kilometres from the delay between lightning and thunder.
/// Uses the speed of sound in dry air at 20 °C. Thunder is not audible after a longer delay.
#[uniffi::export]
pub fn storm_distance(seconds: f64) -> Option<f64> {
    (seconds > 0. && seconds <= 120.).then_some(seconds * 0.343)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn known_delays() {
        assert!((storm_distance(10.).unwrap() - 3.43).abs() < 1e-9);
        assert!((storm_distance(1.).unwrap() - 0.343).abs() < 1e-9);
        assert!(storm_distance(120.).is_some());
    }

    #[test]
    fn invalid_delays() {
        for seconds in [0., -1., 120.1, f64::NAN, f64::INFINITY] {
            assert_eq!(storm_distance(seconds), None);
        }
    }
}
