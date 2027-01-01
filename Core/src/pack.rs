/// The part of the body weight that one pack may have.
#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum PackPerson {
    Adult,
    Child,
}

/// One litre of water weighs one kilogram. The container is not included.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Enum)]
pub enum PackAmount {
    Kilograms { value: f64 },
    Litres { value: f64 },
}

/// The carrier is a position in the list of limits. A fixed item stays with its carrier.
/// An item without an amount has an unknown weight.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct PackItem {
    pub amount: Option<PackAmount>,
    pub carrier: u32,
    pub fixed: bool,
}

/// Kilograms. The excess has no value if the limit is unknown, and zero if the load is within the limit.
/// A load with an item of unknown weight is not complete, so the true weight and excess can be higher.
#[derive(Clone, Copy, Debug, PartialEq, uniffi::Record)]
pub struct PackLoad {
    pub weight: f64,
    pub limit: Option<f64>,
    pub excess: Option<f64>,
    pub complete: bool,
}

/// Positions in the lists of items and limits.
#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Record)]
pub struct PackMove {
    pub item: u32,
    pub from: u32,
    pub to: u32,
}

#[derive(Clone, Debug, PartialEq, uniffi::Record)]
pub struct PackPlan {
    pub before: Vec<PackLoad>,
    pub moves: Vec<PackMove>,
    pub after: Vec<PackLoad>,
}

/// American Academy of Pediatrics: not more than 15 percent of the weight of the child.
const CHILD: f64 = 0.15;
/// Scouting America gives 20 to 25 percent for backpacking. This is the lower value.
const ADULT: f64 = 0.2;
const MAX_BODY: f64 = 400.;
const MAX_ITEM: f64 = 200.;
const MAX_PEOPLE: usize = 20;
const MAX_ITEMS: usize = 200;
/// In one kilogram. A pound is a whole number of micrograms.
const MICROGRAMS: f64 = 1e9;
/// Removes the error of the floating point conversion before the rounding.
const TOLERANCE: f64 = 0.15;

/// The suggested limit in kilograms for a body weight in kilograms.
#[uniffi::export]
pub fn pack_limit(body: f64, person: PackPerson) -> Option<f64> {
    let part = match person {
        PackPerson::Adult => ADULT,
        PackPerson::Child => CHILD,
    };
    (body > 0. && body <= MAX_BODY).then_some(body * part)
}

/// Sums the load of each person and suggests moves until nobody is above the limit or no item fits.
/// A move never puts another person above the limit. A person with an unknown
/// limit or an incomplete load receives nothing.
#[uniffi::export]
pub fn pack_plan(limits: Vec<Option<f64>>, items: Vec<PackItem>) -> Option<PackPlan> {
    if limits.is_empty() || limits.len() > MAX_PEOPLE || items.len() > MAX_ITEMS {
        return None;
    }
    // Whole micrograms keep the sums exact, also for pounds. Loads round up and limits round down.
    let limits = limits
        .into_iter()
        .map(|limit| match limit {
            Some(value) if !(0. ..=MAX_ITEM).contains(&value) => None,
            value => Some(value.map(|value| (value * MICROGRAMS + TOLERANCE).floor() as i64)),
        })
        .collect::<Option<Vec<_>>>()?;
    let mut carriers = Vec::with_capacity(items.len());
    let mut weights = Vec::with_capacity(items.len());
    let mut loads = vec![0i64; limits.len()];
    let mut complete = vec![true; limits.len()];
    for item in &items {
        let carrier = item.carrier as usize;
        if carrier >= limits.len() {
            return None;
        }
        let weight = match item.amount {
            None => {
                complete[carrier] = false;
                0
            }
            Some(PackAmount::Kilograms { value } | PackAmount::Litres { value }) => {
                if !(value > 0. && value <= MAX_ITEM) {
                    return None;
                }
                (value * MICROGRAMS - TOLERANCE).ceil() as i64
            }
        };
        loads[carrier] += weight;
        carriers.push(carrier);
        weights.push(weight);
    }
    let describe = |loads: &[i64]| -> Vec<PackLoad> {
        loads
            .iter()
            .zip(&limits)
            .zip(&complete)
            .map(|((load, limit), complete)| PackLoad {
                weight: *load as f64 / MICROGRAMS,
                limit: limit.map(|limit| limit as f64 / MICROGRAMS),
                excess: limit.map(|limit| (load - limit).max(0) as f64 / MICROGRAMS),
                complete: *complete,
            })
            .collect()
    };
    let before = describe(&loads);
    let mut moves = Vec::new();
    // Each move lowers the total excess, so the loop ends. An item moves only once.
    let mut moved = vec![false; items.len()];
    loop {
        let excess = |person: usize| limits[person].map_or(0, |limit| loads[person] - limit);
        let mut people: Vec<usize> = (0..limits.len()).filter(|p| excess(*p) > 0).collect();
        people.sort_by_key(|person| -excess(*person));
        let receiver = (0..limits.len())
            .filter(|person| limits[*person].is_some() && complete[*person])
            .max_by_key(|person| (-excess(*person), -(*person as i64)));
        let Some(to) = receiver else { break };
        let spare = -excess(to);
        let next = people.into_iter().find_map(|from| {
            let over = excess(from);
            (0..items.len())
                .filter(|item| carriers[*item] == from && !items[*item].fixed && !moved[*item])
                .filter(|item| items[*item].amount.is_some())
                .filter(|item| weights[*item] <= spare)
                // The lightest item that is sufficient, or else the heaviest item that fits.
                .min_by_key(|item| {
                    let weight = weights[*item];
                    if weight >= over {
                        (0, weight)
                    } else {
                        (1, -weight)
                    }
                })
                .map(|item| (item, from))
        });
        let Some((item, from)) = next else { break };
        loads[from] -= weights[item];
        loads[to] += weights[item];
        carriers[item] = to;
        moved[item] = true;
        moves.push(PackMove {
            item: item as u32,
            from: from as u32,
            to: to as u32,
        });
    }
    Some(PackPlan {
        before,
        moves,
        after: describe(&loads),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn item(kilograms: f64, carrier: u32) -> PackItem {
        PackItem {
            amount: Some(PackAmount::Kilograms { value: kilograms }),
            carrier,
            fixed: false,
        }
    }

    fn excess(loads: &[PackLoad]) -> Vec<Option<f64>> {
        loads.iter().map(|load| load.excess).collect()
    }

    #[test]
    fn limits_from_the_body_weight() {
        assert!((pack_limit(70., PackPerson::Adult).unwrap() - 14.).abs() < 1e-9);
        assert!((pack_limit(30., PackPerson::Child).unwrap() - 4.5).abs() < 1e-9);
        for body in [0., -1., 401., f64::NAN] {
            assert_eq!(pack_limit(body, PackPerson::Adult), None);
        }
    }

    #[test]
    fn one_move_removes_the_excess() {
        // 12 kg with a limit of 10 kg. The 3 kg item is the lightest that is sufficient.
        let items = vec![item(8., 0), item(1., 0), item(3., 0), item(2., 1)];
        let plan = pack_plan(vec![Some(10.), Some(9.)], items).unwrap();
        assert_eq!(excess(&plan.before), [Some(2.), Some(0.)]);
        assert_eq!(
            plan.moves,
            [PackMove {
                item: 2,
                from: 0,
                to: 1
            }]
        );
        assert_eq!((plan.after[0].weight, plan.after[1].weight), (9., 5.));
        assert_eq!(excess(&plan.after), [Some(0.), Some(0.)]);
    }

    #[test]
    fn water_counts_as_one_kilogram_for_each_litre() {
        let water = PackItem {
            amount: Some(PackAmount::Litres { value: 1.5 }),
            carrier: 0,
            fixed: true,
        };
        let plan = pack_plan(vec![Some(1.)], vec![water]).unwrap();
        assert_eq!(plan.before[0].weight, 1.5);
        assert_eq!(excess(&plan.after), [Some(0.5)]);
        assert!(plan.moves.is_empty());
    }

    #[test]
    fn a_move_never_overloads_another_person() {
        let items = vec![item(6., 0), item(5., 0), item(4., 1)];
        let plan = pack_plan(vec![Some(5.), Some(8.), Some(0.)], items).unwrap();
        assert!(plan.moves.is_empty());
        assert_eq!(excess(&plan.after), [Some(6.), Some(0.), Some(0.)]);
    }

    #[test]
    fn an_unknown_limit_is_not_zero_and_receives_nothing() {
        let plan = pack_plan(vec![Some(1.), None], vec![item(3., 0), item(30., 1)]).unwrap();
        assert!(plan.moves.is_empty());
        assert_eq!(excess(&plan.before), [Some(2.), None]);
        assert_eq!(plan.before[1].limit, None);
    }

    #[test]
    fn an_item_of_unknown_weight_blocks_its_carrier() {
        let mut tent = item(1., 1);
        tent.amount = None;
        let plan = pack_plan(vec![Some(1.), Some(10.)], vec![item(3., 0), tent]).unwrap();
        assert!(plan.moves.is_empty());
        assert_eq!(
            (plan.before[1].weight, plan.before[1].complete),
            (0., false)
        );
        assert!(plan.before[0].complete);
    }

    #[test]
    fn fixed_items_stay() {
        let mut medicine = item(3., 0);
        medicine.fixed = true;
        let plan = pack_plan(vec![Some(1.), Some(10.)], vec![medicine]).unwrap();
        assert!(plan.moves.is_empty());
    }

    #[test]
    fn decimal_weights_at_the_limit_are_within_it() {
        let items = vec![item(0.1, 0), item(0.2, 0)];
        let plan = pack_plan(vec![Some(0.3)], items).unwrap();
        assert_eq!(excess(&plan.before), [Some(0.)]);
    }

    #[test]
    fn whole_pounds_at_the_limit_are_within_it() {
        const POUND: f64 = 0.45359237;
        for body in 50..=400 {
            let limit = pack_limit(f64::from(body) * POUND, PackPerson::Adult);
            let load = f64::from(body) * POUND / 5.;
            let plan =
                pack_plan(vec![limit], vec![item(load / 2., 0), item(load / 2., 0)]).unwrap();
            assert_eq!(plan.before[0].excess, Some(0.), "{body} lb");
        }
        let plan = pack_plan(vec![Some(30. * POUND)], vec![item(30.1 * POUND, 0)]).unwrap();
        assert!((plan.before[0].excess.unwrap() - 0.1 * POUND).abs() < 1e-8);
    }

    #[test]
    fn every_result_keeps_the_total_and_the_limits() {
        // Fixed pseudorandom cases.
        let mut seed = 7u64;
        let mut next = |limit: u64| {
            seed = seed.wrapping_mul(6_364_136_223_846_793_005).wrapping_add(1);
            (seed >> 33) % limit
        };
        for _ in 0..300 {
            let people = 1 + next(5) as usize;
            let limits: Vec<_> = (0..people).map(|_| Some(next(200) as f64 / 10.)).collect();
            let items: Vec<_> = (0..next(20))
                .map(|_| item(0.1 + next(60) as f64 / 10., next(people as u64) as u32))
                .collect();
            let plan = pack_plan(limits, items).unwrap();
            let total = |loads: &[PackLoad]| loads.iter().map(|load| load.weight).sum::<f64>();
            assert!((total(&plan.before) - total(&plan.after)).abs() < 1e-6);
            for (before, after) in plan.before.iter().zip(&plan.after) {
                assert!(after.excess <= before.excess);
            }
        }
    }

    #[test]
    fn invalid_input() {
        assert_eq!(pack_plan(vec![], vec![]), None);
        assert_eq!(pack_plan(vec![Some(-1.)], vec![]), None);
        for broken in [item(0., 0), item(f64::NAN, 0), item(201., 0), item(1., 1)] {
            assert_eq!(pack_plan(vec![Some(1.)], vec![broken]), None);
        }
    }
}
