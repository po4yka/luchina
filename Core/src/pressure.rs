#[derive(Clone, Copy, uniffi::Record)]
pub struct PressureReading {
    /// Seconds since a fixed date.
    pub time: f64,
    pub hpa: f64,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum PressureTrend {
    Falling,
    Steady,
    Rising,
}

#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct PressureChange {
    pub from: f64,
    pub to: f64,
    pub hpa: f64,
    pub trend: PressureTrend,
}

fn valid(hpa: f64) -> bool {
    (300.0..=1100.).contains(&hpa)
}

/// Compares the first and last readings. It says nothing about a time without readings.
#[uniffi::export]
pub fn pressure_change(readings: Vec<PressureReading>) -> Option<PressureChange> {
    let usable = || {
        readings
            .iter()
            .filter(|r| r.time.is_finite() && valid(r.hpa))
    };
    let first = usable().min_by(|a, b| a.time.total_cmp(&b.time))?;
    let last = usable().max_by(|a, b| a.time.total_cmp(&b.time))?;
    if last.time - first.time < 600. {
        return None;
    }
    let hpa = last.hpa - first.hpa;
    // Sensor noise and one or two floors of a building stay below 1 hPa.
    let trend = if hpa <= -1. {
        PressureTrend::Falling
    } else if hpa >= 1. {
        PressureTrend::Rising
    } else {
        PressureTrend::Steady
    };
    Some(PressureChange {
        from: first.time,
        to: last.time,
        hpa,
        trend,
    })
}

/// Altitude in metres in the International Standard Atmosphere below 11 km.
#[uniffi::export]
pub fn pressure_altitude(hpa: f64, sea_level_hpa: f64) -> Option<f64> {
    if !valid(hpa) || !(870.0..=1085.).contains(&sea_level_hpa) {
        return None;
    }
    Some(288.15 / 0.0065 * (1. - (hpa / sea_level_hpa).powf(0.190_263)))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn change(values: &[(f64, f64)]) -> Option<PressureChange> {
        pressure_change(
            values
                .iter()
                .map(|&(time, hpa)| PressureReading { time, hpa })
                .collect(),
        )
    }

    #[test]
    fn altitude_matches_the_standard_atmosphere() {
        for (hpa, metres) in [
            (1013.25, 0.),
            (898.746, 1000.),
            (701.085, 3000.),
            (540.199, 5000.),
            (1074.78, -500.),
        ] {
            let result = pressure_altitude(hpa, 1013.25).unwrap();
            assert!((result - metres).abs() < 2., "{hpa}: {result}");
        }
        assert_eq!(pressure_altitude(990., 990.), Some(0.));
    }

    #[test]
    fn altitude_rejects_impossible_pressure() {
        for (hpa, sea) in [
            (299., 1013.),
            (1101., 1013.),
            (f64::NAN, 1013.),
            (1000., 0.),
            (1000., 869.),
            (1000., 1086.),
            (1000., f64::INFINITY),
        ] {
            assert_eq!(pressure_altitude(hpa, sea), None);
        }
    }

    #[test]
    fn change_covers_only_the_recorded_period() {
        let result = change(&[(4000., 1008.), (100., 1012.), (1000., 1015.)]).unwrap();
        assert_eq!((result.from, result.to, result.hpa), (100., 4000., -4.));
        assert_eq!(result.trend, PressureTrend::Falling);
        assert_eq!(change(&[]), None);
        assert_eq!(change(&[(0., 1000.)]), None);
        assert_eq!(change(&[(0., 1000.), (599., 990.)]), None);
        assert_eq!(change(&[(0., 1000.), (600., f64::NAN)]), None);
    }

    #[test]
    fn trend_limits() {
        for (last, trend) in [
            (999., PressureTrend::Falling),
            (999.1, PressureTrend::Steady),
            (1000.9, PressureTrend::Steady),
            (1001., PressureTrend::Rising),
        ] {
            assert_eq!(change(&[(0., 1000.), (600., last)]).unwrap().trend, trend);
        }
    }
}
