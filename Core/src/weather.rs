/// Environment and Climate Change Canada, levels of the wind chill index.
#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum ColdRisk {
    Low,
    Moderate,
    High,
    VeryHigh,
    Severe,
    Extreme,
}

/// US National Weather Service, levels of the heat index.
#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum HeatRisk {
    Caution,
    ExtremeCaution,
    Danger,
    ExtremeDanger,
}

/// Degrees Celsius without rounding. The screen rounds to whole degrees, as the two services do.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Enum)]
pub enum FeltTemperature {
    /// There is no level if the air or the index is above 0 °C.
    Cold { value: f64, level: Option<ColdRisk> },
    /// The index is for shade and light wind. Full sunshine can add up to 15 °F.
    Heat {
        shade: f64,
        shade_level: Option<HeatRisk>,
        sun: f64,
        sun_level: Option<HeatRisk>,
    },
    /// The index is above the highest value of the official chart.
    AboveChart,
    /// The air is hotter than the limit of the app, so there is no value.
    TooHot,
    /// Neither index applies.
    NoIndex,
}

/// 50 °F, the limit of the wind chill index in the US.
const COLD_LIMIT: f64 = 10.;
/// °F. The service uses its equation if the simple index is 80 or more.
const HEAT_START: f64 = 80.;
/// °F. The adjustment for dry air ends here. The service gives no limit of the equation, so this limit is ours.
const HEAT_END: f64 = 112.;
/// The highest value of the chart, °F.
const CHART: f64 = 137.;
const SUN: f64 = 15.;
const MAX_WIND: f64 = 400.;

fn cold_risk(value: f64) -> Option<ColdRisk> {
    // The published examples round to the nearest degree, and the bands use whole degrees.
    match value.round() as i32 {
        1.. => None,
        -9..=0 => Some(ColdRisk::Low),
        -27..=-10 => Some(ColdRisk::Moderate),
        -39..=-28 => Some(ColdRisk::High),
        -47..=-40 => Some(ColdRisk::VeryHigh),
        -54..=-48 => Some(ColdRisk::Severe),
        _ => Some(ColdRisk::Extreme),
    }
}

/// Local offices of the service publish different limits. These are the lower ones.
fn heat_risk(fahrenheit: f64) -> Option<HeatRisk> {
    match fahrenheit.round() as i32 {
        ..80 => None,
        80..90 => Some(HeatRisk::Caution),
        90..103 => Some(HeatRisk::ExtremeCaution),
        103..125 => Some(HeatRisk::Danger),
        _ => Some(HeatRisk::ExtremeDanger),
    }
}

fn wind_chill(air: f64, wind: f64) -> f64 {
    if wind >= 5. {
        let power = wind.powf(0.16);
        13.12 + 0.6215 * air - 11.37 * power + 0.3965 * air * power
    } else {
        air + (-1.59 + 0.1345 * air) / 5. * wind
    }
}

/// The index that selects the equation, °F and percent.
fn simple_index(t: f64, r: f64) -> f64 {
    (0.5 * (t + 61. + (t - 68.) * 1.2 + r * 0.094) + t) / 2.
}

/// The algorithm of the US Weather Prediction Center, °F and percent.
fn heat_index(t: f64, r: f64) -> f64 {
    let simple = simple_index(t, r);
    if simple < HEAT_START {
        return simple;
    }
    let mut index = -42.379 + 2.049_015_23 * t + 10.143_331_27 * r
        - 0.224_755_41 * t * r
        - 0.006_837_83 * t * t
        - 0.054_817_17 * r * r
        + 0.001_228_74 * t * t * r
        + 0.000_852_82 * t * r * r
        - 0.000_001_99 * t * t * r * r;
    if r < 13. {
        index -= (13. - r) / 4. * ((17. - (t - 95.).abs()) / 17.).max(0.).sqrt();
    } else if r > 85. && t <= 87. {
        index += (r - 85.) / 10. * (87. - t) / 5.;
    }
    index
}

/// Selects the index from the air temperature in °C. The wind is in km/h at 10 m, the humidity in percent.
/// No value if the necessary wind or humidity is missing or a number is not possible.
#[uniffi::export]
pub fn felt_temperature(
    air: f64,
    wind: Option<f64>,
    humidity: Option<f64>,
) -> Option<FeltTemperature> {
    if !(-90. ..=60.).contains(&air)
        || wind.is_some_and(|wind| !(0. ..=MAX_WIND).contains(&wind))
        || humidity.is_some_and(|humidity| !(0. ..=100.).contains(&humidity))
    {
        return None;
    }
    let celsius = |fahrenheit: f64| (fahrenheit - 32.) * 5. / 9.;
    // Binary fractions must not move a converted limit out of its range.
    let fahrenheit = ((air * 9. / 5. + 32.) * 1e6).round() / 1e6;
    if air <= COLD_LIMIT + 1e-6 {
        let wind = wind?;
        // Above 0 °C, neither service defines the index for a light wind.
        if air > 0. && wind < 5. {
            return Some(FeltTemperature::NoIndex);
        }
        let value = wind_chill(air, wind).min(air);
        return Some(FeltTemperature::Cold {
            value,
            // Canada defines its levels only for air at 0 °C or colder.
            level: cold_risk(value).filter(|_| air <= 0.),
        });
    }
    if fahrenheit > HEAT_END {
        return Some(FeltTemperature::TooHot);
    }
    // Humid air slightly below 80 °F can also reach the index.
    if fahrenheit < HEAT_START && simple_index(fahrenheit, 100.) < HEAT_START {
        return Some(FeltTemperature::NoIndex);
    }
    let humidity = humidity?;
    if fahrenheit < HEAT_START && simple_index(fahrenheit, humidity) < HEAT_START {
        return Some(FeltTemperature::NoIndex);
    }
    let index = heat_index(fahrenheit, humidity);
    if index.round() > CHART {
        return Some(FeltTemperature::AboveChart);
    }
    Some(FeltTemperature::Heat {
        shade: celsius(index),
        shade_level: heat_risk(index),
        sun: celsius(index + SUN),
        sun_level: heat_risk(index + SUN),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn celsius(fahrenheit: f64) -> f64 {
        (fahrenheit - 32.) * 5. / 9.
    }

    fn cold(air: f64, wind: f64) -> (f64, Option<ColdRisk>) {
        match felt_temperature(air, Some(wind), None) {
            Some(FeltTemperature::Cold { value, level }) => (value, level),
            other => panic!("{other:?}"),
        }
    }

    fn heat(fahrenheit: f64, humidity: f64) -> (f64, Option<HeatRisk>, Option<HeatRisk>) {
        match felt_temperature(celsius(fahrenheit), None, Some(humidity)) {
            Some(FeltTemperature::Heat {
                shade,
                shade_level,
                sun,
                sun_level,
            }) => {
                assert!((sun - shade - 15. * 5. / 9.).abs() < 1e-9);
                (shade * 9. / 5. + 32., shade_level, sun_level)
            }
            other => panic!("{other:?}"),
        }
    }

    #[test]
    fn examples_of_environment_canada() {
        for (air, wind, index, level) in [
            (-15., 20., -24., ColdRisk::Moderate),
            (-20., 30., -33., ColdRisk::High),
            (-30., 40., -48., ColdRisk::Severe),
        ] {
            let (value, risk) = cold(air, wind);
            assert_eq!((value.round(), risk), (index, Some(level)));
        }
    }

    #[test]
    fn chart_of_the_national_weather_service_for_wind() {
        for (air, wind, index) in [
            (0., 15., -19.),
            (30., 10., 21.),
            (-20., 30., -53.),
            (40., 5., 36.),
            (-45., 60., -98.),
            (10., 25., -11.),
        ] {
            let value = cold(celsius(air), wind * 1.609_344).0 * 9. / 5. + 32.;
            assert!((value - index).abs() < 0.6, "{air} {wind} {value}");
        }
    }

    #[test]
    fn bands_of_the_wind_chill() {
        use ColdRisk::*;
        for (value, level) in [
            (1., None),
            (0., Some(Low)),
            (-9., Some(Low)),
            (-10., Some(Moderate)),
            (-27., Some(Moderate)),
            (-28., Some(High)),
            (-39., Some(High)),
            (-40., Some(VeryHigh)),
            (-47., Some(VeryHigh)),
            (-48., Some(Severe)),
            (-54., Some(Severe)),
            (-55., Some(Extreme)),
        ] {
            assert_eq!(cold_risk(value), level);
        }
    }

    #[test]
    fn light_wind() {
        assert_eq!(cold(-10., 0.).0, -10.);
        assert!((cold(-10., 4.).0 - (-10. - 2.935 / 5. * 4.)).abs() < 1e-9);
        assert_eq!(
            felt_temperature(5., Some(3.), None),
            Some(FeltTemperature::NoIndex)
        );
        // No level for air above 0 °C, also if the index is below it.
        let (value, level) = cold(1., 30.);
        assert!(value < -5. && level.is_none());
        assert_eq!(cold(0., 30.).1, Some(ColdRisk::Low));
    }

    #[test]
    fn chart_of_the_national_weather_service_for_heat() {
        for (air, humidity, index) in [
            (80., 40., 80.),
            (90., 50., 95.),
            (96., 65., 121.),
            (100., 55., 124.),
            (110., 40., 136.),
            (90., 100., 132.),
        ] {
            assert_eq!(heat(air, humidity).0.round(), index, "{air} {humidity}");
        }
    }

    #[test]
    fn bands_of_the_heat_index() {
        use HeatRisk::*;
        for (value, level) in [
            (79., None),
            (80., Some(Caution)),
            (89., Some(Caution)),
            (90., Some(ExtremeCaution)),
            (102., Some(ExtremeCaution)),
            (103., Some(Danger)),
            (124., Some(Danger)),
            (125., Some(ExtremeDanger)),
        ] {
            assert_eq!(heat_risk(value), level);
        }
        let (_, shade, sun) = heat(90., 50.);
        assert_eq!((shade, sun), (Some(ExtremeCaution), Some(Danger)));
    }

    #[test]
    fn adjustments_for_dry_and_humid_air() {
        // Dry air feels cooler than the thermometer shows, and the humid corner adds heat.
        assert!(heat(95., 5.).0 < 95.);
        assert!((heat(80., 100.).0 - 89.3).abs() < 0.1);
        // The simple index at 79 °F and 100 percent is 80.15 °F, so the equation applies.
        assert_eq!(heat(79., 100.).1, Some(HeatRisk::Caution));
        assert_eq!(
            felt_temperature(celsius(79.), None, Some(50.)),
            Some(FeltTemperature::NoIndex)
        );
        assert_eq!(felt_temperature(celsius(79.), None, None), None);
    }

    #[test]
    fn outside_the_official_ranges() {
        assert_eq!(
            felt_temperature(20., Some(10.), Some(50.)),
            Some(FeltTemperature::NoIndex)
        );
        assert_eq!(
            felt_temperature(celsius(110.), None, Some(60.)),
            Some(FeltTemperature::AboveChart)
        );
        assert_eq!(
            felt_temperature(46., None, Some(10.)),
            Some(FeltTemperature::TooHot)
        );
        assert!(matches!(
            felt_temperature(celsius(50.), Some(10.), None),
            Some(FeltTemperature::Cold { .. })
        ));
    }

    #[test]
    fn missing_and_invalid_input() {
        assert_eq!(felt_temperature(-10., None, Some(50.)), None);
        assert_eq!(felt_temperature(35., Some(5.), None), None);
        assert_eq!(felt_temperature(f64::NAN, Some(5.), None), None);
        assert_eq!(felt_temperature(-10., Some(-1.), None), None);
        assert_eq!(felt_temperature(35., None, Some(101.)), None);
    }
}
