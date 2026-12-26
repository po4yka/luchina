mod codes;
mod exchange;
mod link;
mod measure;
mod morse;
mod pressure;
mod search;
mod sky;
mod storm;
mod units;

uniffi::setup_scaffolding!();

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum Resource {
    Water,
    Food,
    Medicine,
    Cash,
    Power,
}

impl Resource {
    const ALL: [Self; 5] = [
        Self::Water,
        Self::Food,
        Self::Medicine,
        Self::Cash,
        Self::Power,
    ];
}

#[derive(Clone, Copy, uniffi::Record)]
pub struct Lot {
    pub amount: f64,
    pub valid_days: Option<u32>,
}

/// One estimate for a category. Only the household can specify medicine coverage.
#[derive(Clone, uniffi::Record)]
pub struct Supply {
    pub resource: Resource,
    pub amount: f64,
    pub per_person: f64,
    pub per_pet: f64,
    pub lots: Vec<Lot>,
    pub individual: Vec<f64>,
    pub valid_days: Option<u32>,
}

#[derive(Debug, PartialEq, uniffi::Record)]
pub struct Coverage {
    pub resource: Resource,
    pub days: u32,
    pub shortfall_milli: u64,
}

#[derive(uniffi::Record)]
pub struct Readiness {
    pub known: Vec<Coverage>,
    pub missing: Vec<Resource>,
    pub minimum: Option<u32>,
}

// Use thousandths so that 0.3 litres at 0.1 litres/day gives three whole days.
fn units(value: f64) -> Option<u64> {
    let scaled = (value * 1000.).round();
    if !(0.0..=1_000_000_000.).contains(&value) || scaled / 1000. != value {
        return None;
    }
    Some(scaled as u64)
}

fn coverage(s: &Supply, people: u32, pets: u32, target_days: u32) -> Option<Coverage> {
    if people == 0 || !(1..=365).contains(&target_days) {
        return None;
    }
    let daily = if s.resource == Resource::Medicine {
        if !s.lots.is_empty() || !s.individual.is_empty() || !units(s.amount)?.is_multiple_of(1000)
        {
            return None;
        }
        1000
    } else if s.individual.is_empty() {
        let human = units(s.per_person)?.checked_mul(people.into())?;
        let animal = units(s.per_pet)?.checked_mul(pets.into())?;
        human.checked_add(animal)?
    } else {
        if s.individual.len() != people.checked_add(pets)? as usize {
            return None;
        }
        s.individual
            .iter()
            .try_fold(0u64, |sum, rate| sum.checked_add(units(*rate)?))?
    };
    let mut lots = s.lots.clone();
    if lots.is_empty() {
        lots.push(Lot {
            amount: s.amount,
            valid_days: s.valid_days,
        });
    } else if s.resource == Resource::Cash || s.amount != 0. || s.valid_days.is_some() {
        return None;
    }
    // A lot can only fill the unused part of demand up to its last valid day.
    // Keep partial days until all lots have been applied.
    lots.sort_unstable_by_key(|lot| lot.valid_days.unwrap_or(u32::MAX));
    let mut usable = 0u64;
    for lot in lots {
        usable = usable.checked_add(units(lot.amount)?)?;
        if let Some(days) = lot.valid_days {
            usable = usable.min(daily.saturating_mul(days.into()));
        }
    }
    let required = daily.checked_mul(target_days.into())?;
    Some(Coverage {
        resource: s.resource,
        days: u32::try_from(usable.checked_div(daily)?).ok()?,
        shortfall_milli: required.saturating_sub(usable),
    })
}

#[uniffi::export]
pub fn readiness(supplies: Vec<Supply>, people: u32, pets: u32, target_days: u32) -> Readiness {
    let mut known = Vec::new();
    let mut missing = Vec::new();
    for resource in Resource::ALL {
        let mut matches = supplies.iter().filter(|s| s.resource == resource);
        match (matches.next(), matches.next()) {
            (Some(s), None) if let Some(c) = coverage(s, people, pets, target_days) => {
                known.push(c)
            }
            _ => missing.push(resource),
        }
    }
    known.sort_by_key(|c| c.days);
    let minimum = known.first().filter(|_| missing.is_empty()).map(|c| c.days);
    Readiness {
        known,
        missing,
        minimum,
    }
}

#[derive(Debug, PartialEq, Eq, uniffi::Enum)]
pub enum Connectivity {
    BothReachable,
    LocalOnly,
    ForeignOnly,
    CallsOnly,
    PossibleOutage,
    Inconclusive,
}

// A failed HTTPS check alone says nothing about voice service or the cause.
#[uniffi::export]
pub fn diagnose(local: Option<bool>, foreign: Option<bool>, calls: Option<bool>) -> Connectivity {
    match (local, foreign, calls) {
        (Some(true), Some(true), _) => Connectivity::BothReachable,
        (Some(true), Some(false), _) => Connectivity::LocalOnly,
        (Some(false), Some(true), _) => Connectivity::ForeignOnly,
        (Some(false), Some(false), Some(true)) => Connectivity::CallsOnly,
        (Some(false), Some(false), Some(false)) => Connectivity::PossibleOutage,
        _ => Connectivity::Inconclusive,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn stock(resource: Resource) -> Supply {
        Supply {
            resource,
            amount: 19.,
            per_person: 2.,
            per_pet: 1.,
            lots: vec![],
            individual: vec![],
            valid_days: None,
        }
    }

    #[test]
    fn whole_days_for_the_household_and_weakest_link() {
        let mut all = Resource::ALL.map(stock);
        all[0].amount = 12.;
        let report = readiness(all.to_vec(), 2, 1, 3);
        assert_eq!(report.minimum, Some(2));
        assert_eq!(report.known[0].resource, Resource::Water);
        assert_eq!(report.known.last().unwrap().days, 19);
        all[2].valid_days = Some(1);
        assert_eq!(readiness(all.to_vec(), 2, 1, 3).minimum, Some(1));
        all[2].valid_days = Some(0);
        assert_eq!(readiness(all.to_vec(), 2, 1, 3).minimum, Some(0));
    }

    #[test]
    fn fractional_shortfall_for_three_days() {
        let mut s = stock(Resource::Water);
        s.amount = 5.875;
        assert_eq!(readiness(vec![s], 1, 0, 3).known[0].shortfall_milli, 125);
    }

    #[test]
    fn expiry_first_keeps_fractional_units_and_ignores_expired_lots() {
        let mut s = stock(Resource::Water);
        s.amount = 0.;
        s.individual = vec![1.25, 0.5, 0.25];
        s.lots = vec![
            Lot {
                amount: 1.75,
                valid_days: None,
            },
            Lot {
                amount: 40.,
                valid_days: Some(1),
            },
            Lot {
                amount: 12.,
                valid_days: Some(0),
            },
            Lot {
                amount: 0.75,
                valid_days: Some(2),
            },
        ];
        let result = coverage(&s, 2, 1, 7).unwrap();
        assert_eq!((result.days, result.shortfall_milli), (2, 9500));
        s.lots.reverse();
        assert_eq!(coverage(&s, 2, 1, 1).unwrap().shortfall_milli, 0);
        assert_eq!(coverage(&s, 2, 1, 7).unwrap(), result);
        assert!(coverage(&s, 1, 1, 7).is_none());
        assert!(coverage(&s, 2, 1, 0).is_none());
        assert!(coverage(&s, 2, 1, 366).is_none());
        s.lots[0].amount = f64::NAN;
        assert!(coverage(&s, 2, 1, 7).is_none());
    }

    #[test]
    fn medicines_are_whole_household_days_only() {
        let mut s = stock(Resource::Medicine);
        s.amount = 1.5;
        assert!(coverage(&s, 1, 0, 3).is_none());
        s.amount = 8.;
        s.valid_days = Some(1);
        assert_eq!(coverage(&s, 1, 0, 3).unwrap().shortfall_milli, 2000);
        s.lots.push(Lot {
            amount: 1.,
            valid_days: None,
        });
        assert!(coverage(&s, 1, 0, 3).is_none());
    }

    #[test]
    fn current_quantities_require_exact_thousandths() {
        assert_eq!(units(1.000_000_1), None);
        assert_eq!(units(0.000_000_1), None);
        assert_eq!(units(1.001), Some(1001));
        assert_eq!(units(999_999_999.999), Some(999_999_999_999));
    }

    #[test]
    fn decimals_and_boundaries() {
        let mut s = stock(Resource::Water);
        s.amount = 0.3;
        s.per_person = 0.1;
        assert_eq!(coverage(&s, 1, 0, 3).unwrap().days, 3);
        s.amount = 0.299;
        assert_eq!(coverage(&s, 1, 0, 3).unwrap().days, 2);
        s.amount = 0.0001;
        assert!(coverage(&s, 1, 0, 3).is_none());
        s.amount = 1_000_000_000.;
        s.per_person = 1_000_000_000.;
        assert!(coverage(&s, u32::MAX, 0, 3).is_none());
    }

    #[test]
    fn missing_is_distinct_from_zero() {
        let mut s = stock(Resource::Water);
        s.amount = 0.;
        let report = readiness(vec![s.clone()], 1, 0, 3);
        assert_eq!(report.minimum, None);
        assert_eq!(report.known[0].days, 0);
        assert_eq!(report.missing.len(), 4);
        assert!(readiness(vec![s.clone(), s], 1, 0, 3).known.is_empty());
    }

    #[test]
    fn invalid_inputs_never_imply_readiness() {
        let mut s = stock(Resource::Food);
        assert!(coverage(&s, 0, 1, 3).is_none());
        for bad in [-1., f64::NAN, f64::INFINITY] {
            s.amount = bad;
            assert!(coverage(&s, 1, 1, 3).is_none());
        }
        s.amount = 1.;
        s.per_person = 0.;
        assert!(coverage(&s, 1, 0, 3).is_none());
    }

    #[test]
    fn only_observed_results_support_a_conclusion() {
        use Connectivity::*;
        let yes = Some(true);
        let no = Some(false);
        assert_eq!(diagnose(yes, yes, None), BothReachable);
        assert_eq!(diagnose(yes, no, None), LocalOnly);
        assert_eq!(diagnose(no, yes, None), ForeignOnly);
        assert_eq!(diagnose(no, no, yes), CallsOnly);
        assert_eq!(diagnose(no, no, no), PossibleOutage);
        assert_eq!(diagnose(no, no, None), Inconclusive);
        assert_eq!(diagnose(None, no, no), Inconclusive);
    }
}
