//! Battery estimates from the readings that the app recorded. iOS rounds the level to 5 percent.

/// The largest error of a difference between two rounded levels.
const STEP: f64 = 5.;
const MIN_DROP: u8 = 10;
const MIN_SECONDS: i64 = 30 * 60;
/// An estimate for a day needs a longer measurement.
const DAY_SECONDS: i64 = 6 * 3600;
/// In a longer gap an unseen charge is too probable, for example during the night.
const MAX_GAP: i64 = 6 * 3600;
/// Small corrections of the clock change the calculated start time.
const MAX_CLOCK_CHANGE: u64 = 60;
const WINDOW: i64 = 24 * 3600;
/// The newest reading must describe the current state.
const MAX_AGE: i64 = 3600;
/// The part of the energy on the label that reaches the battery of the phone.
const DELIVERED: (f64, f64) = (0.5, 0.75);
/// The nominal voltage of the cells, which the label in mAh refers to.
const CELL_VOLTS: f64 = 3.7;

#[derive(Clone, Copy, Debug, uniffi::Record)]
pub struct BatteryReading {
    /// Seconds since 1970.
    pub time: i64,
    /// The start of the system on the same clock. It changes after a restart and with the clock.
    pub started: i64,
    pub percent: u8,
    pub on_battery: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Record)]
pub struct PercentRange {
    pub low: u32,
    pub high: u32,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Record)]
pub struct BatteryEstimate {
    pub shortest_minutes: u32,
    pub longest_minutes: u32,
    pub measured_minutes: u32,
    pub used_percent: u8,
    /// No value if the measurement is too short for a day.
    pub per_day: Option<PercentRange>,
}

/// Uses the readings since the last known charge. No value if they show too little.
#[uniffi::export]
pub fn battery_estimate(readings: Vec<BatteryReading>, now: i64) -> Option<BatteryEstimate> {
    let last = *readings.last()?;
    let age = now.checked_sub(last.time)?;
    if !last.on_battery || last.percent > 100 || !(0..=MAX_AGE).contains(&age) {
        return None;
    }
    let mut later = last;
    let mut fastest = 0f64;
    let mut whole = None;
    for reading in readings.iter().rev().skip(1) {
        // A charge, a higher level later, a changed clock, a restart or a long gap ends the measurement.
        let gap = later.time.checked_sub(reading.time)?;
        if !reading.on_battery
            || reading.percent > 100
            || reading.percent < later.percent
            || reading.started.abs_diff(last.started) > MAX_CLOCK_CHANGE
            || !(0..=MAX_GAP).contains(&gap)
            || last.time - reading.time > WINDOW
        {
            break;
        }
        later = *reading;
        let (drop, seconds) = (reading.percent - last.percent, last.time - reading.time);
        if drop < MIN_DROP || seconds < MIN_SECONDS {
            continue;
        }
        let hours = seconds as f64 / 3600.;
        // A recent period of heavy use shortens the estimate.
        fastest = fastest.max((f64::from(drop) + STEP) / hours);
        whole = Some((drop, seconds, (f64::from(drop) - STEP) / hours));
    }
    let (drop, seconds, slowest) = whole?;
    let level = f64::from(last.percent);
    let hours = seconds as f64 / 3600.;
    Some(BatteryEstimate {
        shortest_minutes: ((level - STEP / 2.).max(0.) / fastest * 60.) as u32,
        longest_minutes: ((level + STEP / 2.) / slowest * 60.).ceil() as u32,
        measured_minutes: (seconds / 60) as u32,
        used_percent: drop,
        per_day: (seconds >= DAY_SECONDS).then(|| PercentRange {
            low: (slowest * 24.) as u32,
            high: ((f64::from(drop) + STEP) / hours * 24.).ceil() as u32,
        }),
    })
}

/// Energy of a battery with a label in mAh.
#[uniffi::export]
pub fn watt_hours(milliamp_hours: f64) -> f64 {
    milliamp_hours * CELL_VOLTS / 1000.
}

#[derive(Clone, Copy, Debug, uniffi::Record)]
pub struct ExternalBattery {
    pub watt_hours: f64,
    pub percent: u8,
}

/// The charge for this phone in percent of its battery. No value if a number is not possible.
#[uniffi::export]
pub fn external_charge(batteries: Vec<ExternalBattery>, phone: f64) -> Option<PercentRange> {
    if !(1. ..=100.).contains(&phone) {
        return None;
    }
    let mut energy = 0.;
    for battery in batteries {
        if !(0.1..=100_000.).contains(&battery.watt_hours) || battery.percent > 100 {
            return None;
        }
        energy += battery.watt_hours * f64::from(battery.percent) / 100.;
    }
    Some(PercentRange {
        low: (energy * DELIVERED.0 / phone * 100.) as u32,
        high: (energy * DELIVERED.1 / phone * 100.) as u32,
    })
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum BudgetPace {
    Within,
    TooFast,
    Unclear,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Record)]
pub struct DailyBudget {
    pub percent: u32,
    pub pace: BudgetPace,
}

/// Divides the lowest expected charge by the days without power.
#[uniffi::export]
pub fn daily_budget(
    percent: u8,
    external: u32,
    days: u32,
    per_day: Option<PercentRange>,
) -> Option<DailyBudget> {
    if percent > 100 || !(1..=30).contains(&days) {
        return None;
    }
    let budget = u32::from(percent).checked_add(external)? / days;
    let pace = match per_day {
        Some(use_) if use_.high <= budget => BudgetPace::Within,
        Some(use_) if use_.low > budget => BudgetPace::TooFast,
        _ => BudgetPace::Unclear,
    };
    Some(DailyBudget {
        percent: budget,
        pace,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    const HOUR: i64 = 3600;

    fn readings(values: &[(i64, u8)]) -> Vec<BatteryReading> {
        values
            .iter()
            .map(|(hour, percent)| BatteryReading {
                time: hour * HOUR,
                started: 0,
                percent: *percent,
                on_battery: true,
            })
            .collect()
    }

    #[test]
    fn a_steady_use_gives_a_range_around_the_true_time() {
        // 5 percent in each hour, so 60 percent last 12 hours.
        let estimate = battery_estimate(readings(&[(0, 100), (4, 80), (8, 60)]), 8 * HOUR).unwrap();
        assert_eq!(
            (estimate.measured_minutes, estimate.used_percent),
            (480, 40)
        );
        assert!(estimate.shortest_minutes < 720 && 720 < estimate.longest_minutes);
        let day = estimate.per_day.unwrap();
        assert!(day.low < 120 && 120 < day.high);
    }

    #[test]
    fn recent_heavy_use_shortens_only_the_lower_limit() {
        let steady = battery_estimate(readings(&[(0, 100), (5, 70), (6, 60)]), 6 * HOUR).unwrap();
        let heavy = battery_estimate(readings(&[(0, 100), (5, 80), (6, 60)]), 6 * HOUR).unwrap();
        assert!(heavy.shortest_minutes < steady.shortest_minutes);
        assert_eq!(heavy.longest_minutes, steady.longest_minutes);
    }

    #[test]
    fn too_little_evidence_gives_no_estimate() {
        for values in [
            vec![],
            vec![(0, 90)],
            vec![(0, 90), (5, 90)],
            // One step can be a rounding effect.
            vec![(0, 90), (5, 85)],
            // The level increased, so a charge occurred in a time without a record.
            vec![(0, 90), (1, 60), (2, 80)],
            // Too long without a record.
            vec![(0, 90), (7, 60)],
            // The clock moved back.
            vec![(9, 90), (8, 60)],
        ] {
            let now = values.last().map_or(0, |(hour, _)| hour * HOUR);
            assert_eq!(battery_estimate(readings(&values), now), None, "{values:?}");
        }
        let mut short = readings(&[(0, 90), (1, 70)]);
        short[1].time = MIN_SECONDS - 1;
        assert_eq!(battery_estimate(short, MIN_SECONDS), None);
    }

    #[test]
    fn a_charge_or_an_old_reading_ends_the_estimate() {
        let mut values = readings(&[(0, 100), (1, 40), (3, 90), (8, 70)]);
        // Only the time after the charge counts.
        let estimate = battery_estimate(values.clone(), 8 * HOUR).unwrap();
        assert_eq!(
            (estimate.measured_minutes, estimate.used_percent),
            (300, 20)
        );
        assert_eq!(estimate.per_day, None);
        assert_eq!(battery_estimate(values.clone(), 9 * HOUR + 1), None);
        assert_eq!(battery_estimate(values.clone(), 7 * HOUR), None);
        values[3].on_battery = false;
        assert_eq!(battery_estimate(values, 8 * HOUR), None);
    }

    #[test]
    fn a_restart_or_a_changed_clock_ends_the_estimate() {
        let mut values = readings(&[(0, 100), (3, 80), (6, 60)]);
        // The network corrected the clock by some seconds.
        values[0].started = -20;
        assert!(battery_estimate(values.clone(), 6 * HOUR).is_some());
        // The clock moved 3 hours forward, so the time between the readings is not real.
        values[2].started = 3 * HOUR;
        assert_eq!(battery_estimate(values, 6 * HOUR), None);
    }

    #[test]
    fn external_batteries_lose_energy() {
        // 10 000 mAh are 37 Wh. A phone with 14.8 Wh gets 125 to 187 percent.
        let bank = ExternalBattery {
            watt_hours: watt_hours(10_000.),
            percent: 100,
        };
        let charge = external_charge(vec![bank], 14.8).unwrap();
        assert!((124..=125).contains(&charge.low) && (187..=188).contains(&charge.high));
        let half = ExternalBattery {
            percent: 50,
            ..bank
        };
        assert!(external_charge(vec![half], 14.8).unwrap().high < charge.low);
        assert_eq!(
            external_charge(vec![], 14.8),
            Some(PercentRange { low: 0, high: 0 })
        );
        for (battery, phone) in [
            (bank, 0.),
            (bank, f64::NAN),
            (
                ExternalBattery {
                    percent: 101,
                    ..bank
                },
                14.8,
            ),
            (
                ExternalBattery {
                    watt_hours: f64::INFINITY,
                    percent: 50,
                },
                14.8,
            ),
            (
                ExternalBattery {
                    watt_hours: -1.,
                    percent: 50,
                },
                14.8,
            ),
        ] {
            assert_eq!(external_charge(vec![battery], phone), None);
        }
    }

    #[test]
    fn a_budget_compares_only_a_measured_day() {
        let budget = |use_| daily_budget(80, 100, 3, use_).unwrap();
        assert_eq!(
            budget(None),
            DailyBudget {
                percent: 60,
                pace: BudgetPace::Unclear
            }
        );
        let range = |low, high| Some(PercentRange { low, high });
        assert_eq!(budget(range(40, 60)).pace, BudgetPace::Within);
        assert_eq!(budget(range(50, 70)).pace, BudgetPace::Unclear);
        assert_eq!(budget(range(61, 90)).pace, BudgetPace::TooFast);
        assert_eq!(daily_budget(80, 0, 0, None), None);
        assert_eq!(daily_budget(80, 0, 31, None), None);
        assert_eq!(daily_budget(101, 0, 3, None), None);
    }
}

#[derive(Clone, Copy, Debug, uniffi::Record)]
pub struct OutageLoad {
    pub watts: f64,
    /// Total at startup, including the running watts.
    pub start_watts: f64,
    pub hours_per_day: f64,
}

#[derive(Debug, uniffi::Record)]
pub struct OutageEstimate {
    pub running_watts: f64,
    pub peak_watts: f64,
    pub wh_per_day: f64,
    pub overloaded: bool,
    pub shortest_hours: Option<f64>,
    pub longest_hours: Option<f64>,
}

/// Nameplate capacity, charge and the range of delivered energy from the manual.
/// The reserve is a fraction of full capacity, not of the remaining charge.
#[derive(Clone, Copy, Debug, uniffi::Record)]
pub struct OutageSource {
    pub capacity_wh: f64,
    pub charge_percent: u8,
    pub reserve_percent: u8,
    pub rated_watts: f64,
    pub surge_watts: f64,
    pub efficiency_low: u8,
    pub efficiency_high: u8,
}

/// Assume all selected loads can start at the same time. Hours are an average
/// over a repeated day. They cannot predict the time of a particular shutdown.
#[uniffi::export]
pub fn outage_estimate(source: OutageSource, loads: Vec<OutageLoad>) -> Option<OutageEstimate> {
    let valid = |x: f64| x.is_finite() && x > 0.;
    if !valid(source.capacity_wh)
        || !valid(source.rated_watts)
        || !valid(source.surge_watts)
        || source.surge_watts < source.rated_watts
        || source.charge_percent > 100
        || source.reserve_percent > 100
        || source.efficiency_low == 0
        || source.efficiency_low > source.efficiency_high
        || source.efficiency_high > 100
        || loads.is_empty()
    {
        return None;
    }
    let (mut running, mut peak, mut daily) = (0., 0., 0.);
    for load in loads {
        if !valid(load.watts)
            || !valid(load.start_watts)
            || load.start_watts < load.watts
            || !valid(load.hours_per_day)
            || load.hours_per_day > 24.
        {
            return None;
        }
        running += load.watts;
        peak += load.start_watts;
        daily += load.watts * load.hours_per_day;
    }
    let available = source.charge_percent.saturating_sub(source.reserve_percent);
    let hours = |efficiency: u8| {
        source.capacity_wh * (f64::from(available) / 100.) * (f64::from(efficiency) / 100.) / daily
            * 24.
    };
    let (low, high) = (hours(source.efficiency_low), hours(source.efficiency_high));
    if !valid(daily)
        || !running.is_finite()
        || !peak.is_finite()
        || !low.is_finite()
        || !high.is_finite()
    {
        return None;
    }
    let overloaded = running > source.rated_watts || peak > source.surge_watts;
    Some(OutageEstimate {
        running_watts: running,
        peak_watts: peak,
        wh_per_day: daily,
        overloaded,
        shortest_hours: (!overloaded).then_some(low),
        longest_hours: (!overloaded).then_some(high),
    })
}

/// The range of fuel use must come from the manual for the selected load.
#[uniffi::export]
pub fn fuel_hours(litres: f64, litres_per_hour: f64) -> Option<f64> {
    let hours = litres / litres_per_hour;
    (litres.is_finite()
        && litres >= 0.
        && litres_per_hour.is_finite()
        && litres_per_hour > 0.
        && hours.is_finite())
    .then_some(hours)
}

#[cfg(test)]
mod outage_tests {
    use super::*;

    fn load() -> OutageLoad {
        OutageLoad {
            watts: 50.,
            start_watts: 150.,
            hours_per_day: 12.,
        }
    }

    fn source() -> OutageSource {
        OutageSource {
            capacity_wh: 1000.,
            charge_percent: 80,
            reserve_percent: 30,
            rated_watts: 100.,
            surge_watts: 300.,
            efficiency_low: 70,
            efficiency_high: 90,
        }
    }

    #[test]
    fn outage_reserve_and_duty_cycle() {
        let estimate = outage_estimate(source(), vec![load(), load()]).unwrap();
        assert_eq!(estimate.wh_per_day, 1200.);
        assert_eq!(estimate.shortest_hours, Some(7.));
        assert_eq!(estimate.longest_hours, Some(9.));
        let depleted = outage_estimate(
            OutageSource {
                charge_percent: 20,
                ..source()
            },
            vec![load()],
        )
        .unwrap();
        assert_eq!(depleted.longest_hours, Some(0.));
    }

    #[test]
    fn overload_suppresses_runtime() {
        for supply in [
            OutageSource {
                rated_watts: 99.,
                ..source()
            },
            OutageSource {
                surge_watts: 299.,
                ..source()
            },
        ] {
            let estimate = outage_estimate(supply, vec![load(), load()]).unwrap();
            assert!(estimate.overloaded);
            assert_eq!(
                (estimate.shortest_hours, estimate.longest_hours),
                (None, None)
            );
        }
    }

    #[test]
    fn incomplete_or_invalid_inputs_are_unknown() {
        assert!(outage_estimate(source(), vec![]).is_none());
        for hours in [0., -1., 25., f64::NAN, f64::INFINITY] {
            assert!(
                outage_estimate(
                    source(),
                    vec![OutageLoad {
                        hours_per_day: hours,
                        ..load()
                    }]
                )
                .is_none()
            );
        }
        assert!(
            outage_estimate(
                OutageSource {
                    efficiency_low: 91,
                    ..source()
                },
                vec![load()]
            )
            .is_none()
        );
        assert!(
            outage_estimate(
                OutageSource {
                    capacity_wh: f64::MAX,
                    ..source()
                },
                vec![OutageLoad {
                    watts: 0.01,
                    ..load()
                }]
            )
            .is_none()
        );
        assert_eq!(fuel_hours(0., 1.), Some(0.));
        assert_eq!(fuel_hours(4., 0.5), Some(8.));
        assert_eq!(fuel_hours(4., 0.), None);
        assert_eq!(fuel_hours(4., f64::INFINITY), None);
    }
}
