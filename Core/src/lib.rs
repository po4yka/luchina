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

/// One estimate for a category. Only the household can specify medicine coverage.
#[derive(Clone, Copy, uniffi::Record)]
pub struct Supply {
    pub resource: Resource,
    pub amount: f64,
    pub per_person: f64,
    pub per_pet: f64,
    pub valid_days: Option<u32>,
}

#[derive(Debug, PartialEq, uniffi::Record)]
pub struct Coverage {
    pub resource: Resource,
    pub days: u32,
}

#[derive(uniffi::Record)]
pub struct Readiness {
    pub known: Vec<Coverage>,
    pub missing: Vec<Resource>,
    pub minimum: Option<u32>,
}

// Use thousandths so that 0.3 litres at 0.1 litres/day gives three whole days.
fn units(value: f64) -> Option<u64> {
    let scaled = value * 1000.;
    if !(0.0..=1_000_000_000.).contains(&value) || (scaled.round() - scaled).abs() > 0.000_25 {
        return None;
    }
    Some(scaled.round() as u64)
}

fn coverage(s: Supply, people: u32, pets: u32) -> Option<Coverage> {
    if people == 0 {
        return None;
    }
    let amount = units(s.amount)?;
    let days = if s.resource == Resource::Medicine {
        if !amount.is_multiple_of(1000) {
            return None;
        }
        amount / 1000
    } else {
        let human = units(s.per_person)?.checked_mul(people.into())?;
        let animal = units(s.per_pet)?.checked_mul(pets.into())?;
        amount.checked_div(human.checked_add(animal)?)?
    };
    Some(Coverage {
        resource: s.resource,
        days: u32::try_from(days)
            .ok()?
            .min(s.valid_days.unwrap_or(u32::MAX)),
    })
}

#[uniffi::export]
pub fn readiness(supplies: Vec<Supply>, people: u32, pets: u32) -> Readiness {
    let mut known = Vec::new();
    let mut missing = Vec::new();
    for resource in Resource::ALL {
        let mut matches = supplies.iter().filter(|s| s.resource == resource);
        match (matches.next(), matches.next()) {
            (Some(&s), None) if let Some(c) = coverage(s, people, pets) => known.push(c),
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
            valid_days: None,
        }
    }

    #[test]
    fn whole_days_for_the_household_and_weakest_link() {
        let mut all = Resource::ALL.map(stock);
        all[0].amount = 12.;
        let report = readiness(all.to_vec(), 2, 1);
        assert_eq!(report.minimum, Some(2));
        assert_eq!(report.known[0].resource, Resource::Water);
        assert_eq!(report.known.last().unwrap().days, 19);
        all[2].valid_days = Some(1);
        assert_eq!(readiness(all.to_vec(), 2, 1).minimum, Some(1));
        all[2].valid_days = Some(0);
        assert_eq!(readiness(all.to_vec(), 2, 1).minimum, Some(0));
    }

    #[test]
    fn decimals_and_boundaries() {
        let mut s = stock(Resource::Water);
        s.amount = 0.3;
        s.per_person = 0.1;
        assert_eq!(coverage(s, 1, 0).unwrap().days, 3);
        s.amount = 0.299;
        assert_eq!(coverage(s, 1, 0).unwrap().days, 2);
        s.amount = 0.0001;
        assert!(coverage(s, 1, 0).is_none());
        s.amount = 1_000_000_000.;
        s.per_person = 1_000_000_000.;
        assert!(coverage(s, u32::MAX, 0).is_none());
    }

    #[test]
    fn missing_is_distinct_from_zero() {
        let mut s = stock(Resource::Water);
        s.amount = 0.;
        let report = readiness(vec![s], 1, 0);
        assert_eq!(report.minimum, None);
        assert_eq!(report.known[0].days, 0);
        assert_eq!(report.missing.len(), 4);
        assert!(readiness(vec![s, s], 1, 0).known.is_empty());
    }

    #[test]
    fn invalid_inputs_never_imply_readiness() {
        let mut s = stock(Resource::Food);
        assert!(coverage(s, 0, 1).is_none());
        for bad in [-1., f64::NAN, f64::INFINITY] {
            s.amount = bad;
            assert!(coverage(s, 1, 1).is_none());
        }
        s.amount = 1.;
        s.per_person = 0.;
        assert!(coverage(s, 1, 0).is_none());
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
