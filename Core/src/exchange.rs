//! Events between two trusted devices. Each ordered pair of devices has its own counter without gaps.
//! The caller signs and stores the bytes. This module has no keys and no clock.

const EVENT_MAGIC: &[u8; 4] = b"LUE1";
const RECEIPT_MAGIC: &[u8; 4] = b"LUR1";
pub(crate) const ID: usize = 16;
/// Enough for a plan with 99 members. A larger body is not an event.
const MAX_BODY: usize = 128 * 1024;
/// A trusted device can skip only this many events. This limits the list in a receipt.
const WINDOW: u64 = 1024;
/// A wrong or hostile order cannot push the local order to the end of its range.
const MAX_ORDER_STEP: u64 = 1_000_000;
const MAX_ANCESTORS: usize = 64;

#[derive(Debug, Clone, Copy, PartialEq, Eq, uniffi::Enum)]
pub enum EventKind {
    Status,
    Message,
    Plan,
    /// Keeps the place of an event that the sender took back. Without it, the sequence has a gap for ever.
    Withdrawn,
}

#[derive(Debug, Clone, PartialEq, Eq, uniffi::Record)]
pub struct Event {
    pub id: Vec<u8>,
    pub sender: Vec<u8>,
    pub recipient: Vec<u8>,
    pub kind: EventKind,
    /// The position in the sequence from this sender to this recipient. The first is 1.
    pub counter: u64,
    /// A Lamport clock. An answer always has a higher order than the event it answers.
    pub order: u64,
    pub created_ms: i64,
    pub body: Vec<u8>,
}

/// The events that a device stored: all up to `up_to`, and the separate ones in `beyond`.
#[derive(Debug, Clone, Default, PartialEq, Eq, uniffi::Record)]
pub struct Received {
    pub up_to: u64,
    pub beyond: Vec<u64>,
}

#[derive(Debug, Clone, PartialEq, Eq, uniffi::Record)]
pub struct Receipt {
    pub sender: Vec<u8>,
    pub recipient: Vec<u8>,
    pub received: Received,
}

#[derive(Debug, Clone, PartialEq, Eq, uniffi::Enum)]
pub enum Arrival {
    New {
        received: Received,
    },
    Duplicate,
    /// The counter or the order is outside its limits. The sender keeps the event.
    Refused,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, uniffi::Enum)]
pub enum Delivery {
    Saved,
    Sent,
    Received,
    Failed,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, uniffi::Enum)]
pub enum DeliverySignal {
    Written,
    Acknowledged,
    Failed,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, uniffi::Enum)]
pub enum PlanRelation {
    Same,
    /// The other plan is an earlier version of the local plan.
    Older,
    /// The other plan was made from the local plan.
    Newer,
    Conflict,
}

/// One plan version and the versions that it replaced, newest first.
#[derive(Debug, Clone, PartialEq, Eq, uniffi::Record)]
pub struct PlanLine {
    pub id: Vec<u8>,
    pub ancestors: Vec<Vec<u8>>,
}

#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord, uniffi::Record)]
pub struct EventPosition {
    pub order: u64,
    pub sender: Vec<u8>,
    pub counter: u64,
}

pub(crate) struct Reader<'a>(pub(crate) &'a [u8]);

impl<'a> Reader<'a> {
    pub(crate) fn take(&mut self, count: usize) -> Option<&'a [u8]> {
        let (head, tail) = self.0.split_at_checked(count)?;
        self.0 = tail;
        Some(head)
    }

    pub(crate) fn id(&mut self) -> Option<Vec<u8>> {
        self.take(ID).map(<[u8]>::to_vec)
    }

    pub(crate) fn u64(&mut self) -> Option<u64> {
        Some(u64::from_be_bytes(self.take(8)?.try_into().ok()?))
    }

    pub(crate) fn u32(&mut self) -> Option<u32> {
        Some(u32::from_be_bytes(self.take(4)?.try_into().ok()?))
    }
}

impl Received {
    fn valid(&self) -> bool {
        // `up_to + 1` is absent, or it would be part of the complete range.
        self.beyond.len() as u64 <= WINDOW
            && self.beyond.is_sorted_by(|a, b| a < b)
            && self
                .beyond
                .first()
                .is_none_or(|&first| self.up_to.checked_add(1).is_some_and(|next| first > next))
            // The receiver refuses an event that is further away, see `arrive`.
            && self
                .beyond
                .last()
                .is_none_or(|&last| last - self.up_to <= WINDOW)
    }

    fn covers(&self, counter: u64) -> bool {
        counter <= self.up_to || self.beyond.binary_search(&counter).is_ok()
    }

    fn add(&mut self, counter: u64) {
        if self.covers(counter) {
            return;
        }
        let place = self.beyond.partition_point(|&item| item < counter);
        self.beyond.insert(place, counter);
        self.close_gap();
    }

    fn close_gap(&mut self) {
        let mut closed = 0;
        for &item in &self.beyond {
            if item > self.up_to.saturating_add(1) {
                break;
            }
            self.up_to = self.up_to.max(item);
            closed += 1;
        }
        self.beyond.drain(..closed);
    }
}

/// The canonical bytes for the signature. No value if a field is outside its limits.
#[uniffi::export]
pub fn encode_event(event: &Event) -> Option<Vec<u8>> {
    let ids = [&event.id, &event.sender, &event.recipient];
    if ids.iter().any(|id| id.len() != ID)
        || event.sender == event.recipient
        || event.counter == 0
        || event.order == 0
        || event.body.len() > MAX_BODY
    {
        return None;
    }
    let mut out = Vec::with_capacity(81 + event.body.len());
    out.extend_from_slice(EVENT_MAGIC);
    out.push(match event.kind {
        EventKind::Status => 1,
        EventKind::Message => 2,
        EventKind::Plan => 3,
        EventKind::Withdrawn => 4,
    });
    ids.iter().for_each(|id| out.extend_from_slice(id));
    out.extend_from_slice(&event.counter.to_be_bytes());
    out.extend_from_slice(&event.order.to_be_bytes());
    out.extend_from_slice(&event.created_ms.to_be_bytes());
    out.extend_from_slice(&u32::try_from(event.body.len()).ok()?.to_be_bytes());
    out.extend_from_slice(&event.body);
    Some(out)
}

/// Accepts only the exact output of `encode_event`.
#[uniffi::export]
pub fn decode_event(bytes: &[u8]) -> Option<Event> {
    let mut reader = Reader(bytes);
    if reader.take(4)? != EVENT_MAGIC {
        return None;
    }
    let kind = match reader.take(1)?[0] {
        1 => EventKind::Status,
        2 => EventKind::Message,
        3 => EventKind::Plan,
        4 => EventKind::Withdrawn,
        _ => return None,
    };
    let (id, sender, recipient) = (reader.id()?, reader.id()?, reader.id()?);
    let (counter, order) = (reader.u64()?, reader.u64()?);
    let created_ms = i64::from_be_bytes(reader.take(8)?.try_into().ok()?);
    let length = usize::try_from(reader.u32()?).ok()?;
    if length > MAX_BODY || counter == 0 || order == 0 || sender == recipient {
        return None;
    }
    let body = reader.take(length)?.to_vec();
    reader.0.is_empty().then_some(Event {
        id,
        sender,
        recipient,
        kind,
        counter,
        order,
        created_ms,
        body,
    })
}

#[uniffi::export]
pub fn encode_receipt(receipt: &Receipt) -> Option<Vec<u8>> {
    let ids = [&receipt.sender, &receipt.recipient];
    if ids.iter().any(|id| id.len() != ID) || !receipt.received.valid() {
        return None;
    }
    let mut out = RECEIPT_MAGIC.to_vec();
    ids.iter().for_each(|id| out.extend_from_slice(id));
    out.extend_from_slice(&receipt.received.up_to.to_be_bytes());
    out.extend_from_slice(
        &u32::try_from(receipt.received.beyond.len())
            .ok()?
            .to_be_bytes(),
    );
    for item in &receipt.received.beyond {
        out.extend_from_slice(&item.to_be_bytes());
    }
    Some(out)
}

#[uniffi::export]
pub fn decode_receipt(bytes: &[u8]) -> Option<Receipt> {
    let mut reader = Reader(bytes);
    if reader.take(4)? != RECEIPT_MAGIC {
        return None;
    }
    let (sender, recipient) = (reader.id()?, reader.id()?);
    let up_to = reader.u64()?;
    let count = u64::from(reader.u32()?);
    if count > WINDOW {
        return None;
    }
    let beyond = (0..count)
        .map(|_| reader.u64())
        .collect::<Option<Vec<_>>>()?;
    let received = Received { up_to, beyond };
    (reader.0.is_empty() && received.valid()).then_some(Receipt {
        sender,
        recipient,
        received,
    })
}

/// Decides if an authenticated event is new. The caller stores the event and the result together.
#[uniffi::export]
pub fn arrive(received: &Received, local_order: u64, counter: u64, order: u64) -> Arrival {
    if received.covers(counter) {
        return Arrival::Duplicate;
    }
    if !received.valid()
        || counter > received.up_to.saturating_add(WINDOW)
        || order > local_order.saturating_add(MAX_ORDER_STEP)
    {
        return Arrival::Refused;
    }
    let mut next = received.clone();
    next.add(counter);
    Arrival::New { received: next }
}

/// Receipts can arrive late or in reverse order, so they only add to the known state.
/// No value if the receipt names an event that was never made or is outside the window.
#[uniffi::export]
pub fn merge_receipt(known: &Received, receipt: &Received, last_counter: u64) -> Option<Received> {
    let highest = receipt.beyond.last().copied().unwrap_or(receipt.up_to);
    if !receipt.valid() || highest > last_counter {
        return None;
    }
    let mut merged = Received {
        up_to: known.up_to.max(receipt.up_to),
        beyond: known
            .beyond
            .iter()
            .chain(&receipt.beyond)
            .copied()
            .collect(),
    };
    merged.beyond.sort_unstable();
    merged.beyond.dedup();
    merged.beyond.retain(|&item| item > merged.up_to);
    merged.close_gap();
    merged.valid().then_some(merged)
}

#[uniffi::export]
pub fn was_received(received: &Received, counter: u64) -> bool {
    received.covers(counter)
}

/// Only an acknowledgement makes an event received, and nothing takes this state away.
/// A failed attempt does not hide that an earlier attempt sent the event.
#[uniffi::export]
pub fn next_delivery(state: Delivery, signal: DeliverySignal) -> Delivery {
    match (state, signal) {
        (Delivery::Received, _) | (_, DeliverySignal::Acknowledged) => Delivery::Received,
        (_, DeliverySignal::Written) | (Delivery::Sent, DeliverySignal::Failed) => Delivery::Sent,
        (Delivery::Saved | Delivery::Failed, DeliverySignal::Failed) => Delivery::Failed,
    }
}

/// The indexes in one order that all devices share.
#[uniffi::export]
pub fn sorted_events(events: &[EventPosition]) -> Vec<u32> {
    let mut indexes: Vec<u32> = (0..).take(events.len()).collect();
    indexes.sort_by_key(|&index| &events[index as usize]);
    indexes
}

#[uniffi::export]
pub fn compare_plans(local: &PlanLine, other: &PlanLine) -> PlanRelation {
    if local.id == other.id {
        return PlanRelation::Same;
    }
    match (
        local.ancestors.contains(&other.id),
        other.ancestors.contains(&local.id),
    ) {
        (true, false) => PlanRelation::Older,
        (false, true) => PlanRelation::Newer,
        // A line that is too old for the list is also a conflict. The user decides.
        _ => PlanRelation::Conflict,
    }
}

/// The ancestors of a plan that replaces all these plans, newest first.
#[uniffi::export]
pub fn plan_ancestors(replaced: &[PlanLine]) -> Vec<Vec<u8>> {
    let mut result: Vec<Vec<u8>> = Vec::new();
    let longest = replaced
        .iter()
        .map(|line| line.ancestors.len() + 1)
        .max()
        .unwrap_or(0);
    for step in 0..longest {
        for line in replaced {
            let item = match step {
                0 => Some(&line.id),
                _ => line.ancestors.get(step - 1),
            };
            if let Some(item) = item
                && !result.contains(item)
            {
                result.push(item.clone());
            }
            if result.len() == MAX_ANCESTORS {
                return result;
            }
        }
    }
    result
}

#[cfg(test)]
mod tests {
    use super::*;
    use proptest::prelude::*;

    fn id(value: u8) -> Vec<u8> {
        vec![value; ID]
    }

    fn event(counter: u64) -> Event {
        Event {
            id: id(9),
            sender: id(1),
            recipient: id(2),
            kind: EventKind::Message,
            counter,
            order: counter,
            created_ms: -5,
            body: b"text".to_vec(),
        }
    }

    #[test]
    fn rejects_damaged_events() {
        let bytes = encode_event(&event(3)).unwrap();
        assert_eq!(decode_event(&bytes), Some(event(3)));
        for length in 0..bytes.len() {
            assert_eq!(decode_event(&bytes[..length]), None);
        }
        assert_eq!(decode_event(&[bytes.clone(), vec![0]].concat()), None);
        let mut kind = bytes;
        kind[4] = 9;
        assert_eq!(decode_event(&kind), None);
        let mut own = event(1);
        own.recipient = own.sender.clone();
        assert_eq!(encode_event(&own), None);
        let mut large = event(1);
        large.body = vec![0; MAX_BODY + 1];
        assert_eq!(encode_event(&large), None);
        assert_eq!(encode_event(&event(0)), None);
    }

    #[test]
    fn refuses_values_outside_the_window() {
        let empty = Received::default();
        assert_eq!(arrive(&empty, 0, WINDOW + 1, 1), Arrival::Refused);
        assert_eq!(
            arrive(&empty, 5, 1, 5 + MAX_ORDER_STEP + 1),
            Arrival::Refused
        );
        assert_eq!(arrive(&empty, 5, 0, 1), Arrival::Duplicate);
    }

    #[test]
    fn a_receipt_cannot_name_an_unknown_event() {
        let claim = Received {
            up_to: 4,
            beyond: vec![],
        };
        assert_eq!(merge_receipt(&Received::default(), &claim, 3), None);
        assert_eq!(
            merge_receipt(&Received::default(), &claim, 4),
            Some(claim.clone())
        );
        // An old receipt arrives after a new one.
        assert_eq!(merge_receipt(&claim, &Received::default(), 4), Some(claim));
    }

    #[test]
    fn a_receipt_outside_the_window_is_refused() {
        let received = |beyond: std::ops::RangeInclusive<u64>| Received {
            up_to: 0,
            beyond: beyond.collect(),
        };
        let known = received(2..=WINDOW);
        assert!(known.valid());
        // Together, the two lists would have more items than one receipt can hold.
        let far = received(2000..=2000 + WINDOW - 1);
        assert_eq!(merge_receipt(&known, &far, u64::MAX), None);
        assert_eq!(
            merge_receipt(&known, &received(2000..=2000), u64::MAX),
            None
        );
    }

    #[test]
    fn delivery_needs_an_acknowledgement() {
        use Delivery as D;
        use DeliverySignal as S;
        assert_eq!(next_delivery(D::Saved, S::Written), D::Sent);
        assert_eq!(next_delivery(D::Saved, S::Failed), D::Failed);
        assert_eq!(next_delivery(D::Failed, S::Written), D::Sent);
        assert_eq!(next_delivery(D::Sent, S::Failed), D::Sent);
        for signal in [S::Written, S::Failed, S::Acknowledged] {
            assert_eq!(next_delivery(D::Received, signal), D::Received);
        }
    }

    fn line(value: u8, ancestors: &[u8]) -> PlanLine {
        PlanLine {
            id: id(value),
            ancestors: ancestors.iter().copied().map(id).collect(),
        }
    }

    #[test]
    fn plan_lines_show_conflicts() {
        let (first, second) = (line(2, &[1]), line(3, &[1]));
        assert_eq!(compare_plans(&first, &second), PlanRelation::Conflict);
        assert_eq!(compare_plans(&line(1, &[]), &first), PlanRelation::Newer);
        assert_eq!(compare_plans(&first, &line(1, &[])), PlanRelation::Older);
        assert_eq!(compare_plans(&first, &first), PlanRelation::Same);
        let merged = PlanLine {
            id: id(4),
            ancestors: plan_ancestors(&[first.clone(), second.clone()]),
        };
        assert_eq!(merged.ancestors, [id(2), id(3), id(1)]);
        for old in [&first, &second] {
            assert_eq!(compare_plans(old, &merged), PlanRelation::Newer);
        }
        let long: Vec<u8> = (10..200).collect();
        assert_eq!(plan_ancestors(&[line(5, &long)]).len(), MAX_ANCESTORS);
    }

    /// One device in the model. `inbox` keeps what the app shows.
    #[derive(Default)]
    struct Phone {
        order: u64,
        sent: Vec<(Event, Delivery)>,
        peer: Received,
        received: Received,
        inbox: Vec<Event>,
    }

    impl Phone {
        fn write(&mut self, from: u8, to: u8) {
            self.order += 1;
            let mut event = event(self.sent.len() as u64 + 1);
            event.sender = id(from);
            event.recipient = id(to);
            event.order = self.order;
            event.body = vec![from, u8::try_from(self.sent.len()).unwrap()];
            self.sent.push((event, Delivery::Saved));
        }

        fn accept(&mut self, bytes: &[u8]) {
            let event = decode_event(bytes).unwrap();
            if let Arrival::New { received } =
                arrive(&self.received, self.order, event.counter, event.order)
            {
                self.received = received;
                self.order = self.order.max(event.order);
                self.inbox.push(event);
            }
        }

        fn acknowledge(&mut self, receipt: &Received) {
            self.peer = merge_receipt(&self.peer, receipt, self.sent.len() as u64).unwrap();
            for (event, state) in &mut self.sent {
                if was_received(&self.peer, event.counter) {
                    *state = next_delivery(*state, DeliverySignal::Acknowledged);
                }
            }
        }

        fn missing(&mut self) -> Vec<Vec<u8>> {
            let peer = &self.peer;
            self.sent
                .iter_mut()
                .filter(|(event, _)| !was_received(peer, event.counter))
                .map(|(event, state)| {
                    *state = next_delivery(*state, DeliverySignal::Written);
                    encode_event(event).unwrap()
                })
                .collect()
        }

        fn thread(&self) -> Vec<Vec<u8>> {
            let all: Vec<&Event> = self
                .sent
                .iter()
                .map(|(event, _)| event)
                .chain(&self.inbox)
                .collect();
            let places: Vec<EventPosition> = all
                .iter()
                .map(|event| EventPosition {
                    order: event.order,
                    sender: event.sender.clone(),
                    counter: event.counter,
                })
                .collect();
            sorted_events(&places)
                .iter()
                .map(|&index| all[index as usize].body.clone())
                .collect()
        }
    }

    #[derive(Debug, Clone)]
    enum Step {
        Write(bool),
        Offer(bool),
        /// Delivers one packet from any place in the network and keeps it for a repeat.
        Deliver(prop::sample::Index, bool),
        Acknowledge(bool),
        /// Loses all packets in the network.
        Drop,
    }

    fn step() -> impl Strategy<Value = Step> {
        prop_oneof![
            3 => any::<bool>().prop_map(Step::Write),
            2 => any::<bool>().prop_map(Step::Offer),
            6 => any::<(prop::sample::Index, bool)>().prop_map(|(at, keep)| Step::Deliver(at, keep)),
            1 => any::<bool>().prop_map(Step::Acknowledge),
            1 => Just(Step::Drop),
        ]
    }

    #[derive(Clone)]
    enum Packet {
        Event(usize, Vec<u8>),
        Receipt(usize, Vec<u8>),
    }

    proptest! {
        #[test]
        fn phones_converge(steps in prop::collection::vec(step(), 0..120)) {
            let mut phones = [Phone::default(), Phone::default()];
            let mut network: Vec<Packet> = vec![];
            for step in steps {
                match step {
                    Step::Write(second) => {
                        let from = u8::from(second);
                        phones[usize::from(from)].write(from + 1, 2 - from);
                    }
                    Step::Offer(second) => {
                        let from = usize::from(second);
                        let events = phones[from].missing();
                        network.extend(events.into_iter().map(|bytes| Packet::Event(1 - from, bytes)));
                    }
                    Step::Acknowledge(second) => {
                        let from = usize::from(second);
                        let receipt = Receipt {
                            sender: id(u8::from(second) + 1),
                            recipient: id(2 - u8::from(second)),
                            received: phones[from].received.clone(),
                        };
                        network.push(Packet::Receipt(1 - from, encode_receipt(&receipt).unwrap()));
                    }
                    Step::Deliver(at, keep) if !network.is_empty() => {
                        let index = at.index(network.len());
                        let packet = if keep { network[index].clone() } else { network.remove(index) };
                        match packet {
                            Packet::Event(to, bytes) => phones[to].accept(&bytes),
                            Packet::Receipt(to, bytes) => {
                                phones[to].acknowledge(&decode_receipt(&bytes).unwrap().received);
                            }
                        }
                    }
                    Step::Deliver(..) => {}
                    Step::Drop => network.clear(),
                }
                // Never show an event as received if the other phone does not have it.
                for index in 0..2 {
                    for (event, state) in &phones[index].sent {
                        let stored = phones[1 - index].inbox.contains(event);
                        prop_assert!(*state != Delivery::Received || stored);
                    }
                }
            }
            // One complete connection brings both phones to the same state.
            for from in [0, 1] {
                let events = phones[from].missing();
                for bytes in events.iter().rev().chain(&events) {
                    phones[1 - from].accept(bytes);
                }
                let receipt = phones[1 - from].received.clone();
                phones[from].acknowledge(&receipt);
            }
            prop_assert_eq!(phones[0].thread(), phones[1].thread());
            for index in 0..2 {
                prop_assert_eq!(phones[index].inbox.len(), phones[1 - index].sent.len());
                prop_assert!(phones[index].sent.iter().all(|(_, state)| *state == Delivery::Received));
                prop_assert!(phones[index].received.beyond.is_empty());
            }
        }

        #[test]
        fn receipts_do_not_depend_on_the_order(mut counters in prop::collection::vec(1u64..200, 0..80), seed in any::<prop::sample::Index>()) {
            let collect = |items: &[u64]| items.iter().fold(Received::default(), |seen, &counter| {
                match arrive(&seen, 0, counter, 1) {
                    Arrival::New { received } => received,
                    _ => seen,
                }
            });
            let first = collect(&counters);
            prop_assert!(first.valid());
            prop_assert!(counters.iter().all(|&item| first.covers(item)));
            if !counters.is_empty() {
                let middle = seed.index(counters.len());
                counters.rotate_left(middle);
            }
            counters.reverse();
            prop_assert_eq!(collect(&counters), first);
        }

        #[test]
        fn merged_receipts_cover_both(first in prop::collection::btree_set(2u64..90, 0..40), second in prop::collection::btree_set(2u64..90, 0..40)) {
            let build = |items: &std::collections::BTreeSet<u64>| {
                let mut result = Received::default();
                items.iter().for_each(|&item| result.add(item));
                result
            };
            let (one, two) = (build(&first), build(&second));
            let merged = merge_receipt(&one, &two, 100).unwrap();
            prop_assert_eq!(&merged, &merge_receipt(&two, &one, 100).unwrap());
            for counter in 1..100 {
                prop_assert_eq!(merged.covers(counter), one.covers(counter) || two.covers(counter));
            }
        }

        #[test]
        fn a_merged_receipt_stays_valid(known in 0u64..3000, receipt in 0u64..3000, first in prop::collection::btree_set(2..=WINDOW, 0..40), second in prop::collection::btree_set(2..=WINDOW, 0..40)) {
            let build = |up_to: u64, items: &std::collections::BTreeSet<u64>| Received { up_to, beyond: items.iter().map(|item| up_to + item).collect() };
            let merged = merge_receipt(&build(known, &first), &build(receipt, &second), u64::MAX).unwrap();
            prop_assert!(merged.valid());
        }

        #[test]
        fn changed_events_stay_canonical(body in prop::collection::vec(any::<u8>(), 0..40), place in any::<prop::sample::Index>(), value in any::<u8>(), cut in 0usize..4, kind in prop::sample::select(vec![EventKind::Status, EventKind::Message, EventKind::Plan, EventKind::Withdrawn])) {
            let event = Event { id: vec![1; 16], sender: vec![2; 16], recipient: vec![3; 16], kind, counter: 5, order: 9, created_ms: -1, body };
            let mut bytes = encode_event(&event).unwrap();
            prop_assert_eq!(decode_event(&bytes), Some(event));
            let index = place.index(bytes.len());
            bytes[index] = value;
            bytes.truncate(bytes.len() - cut);
            if let Some(event) = decode_event(&bytes) {
                prop_assert_eq!(encode_event(&event).unwrap(), bytes);
            }
        }

        #[test]
        fn untrusted_bytes_never_panic(bytes in prop::collection::vec(any::<u8>(), 0..300), event in any::<bool>()) {
            let magic = if event { EVENT_MAGIC } else { RECEIPT_MAGIC };
            let bytes = [magic.as_slice(), &bytes].concat();
            if let Some(event) = decode_event(&bytes) {
                prop_assert_eq!(encode_event(&event).unwrap(), bytes.clone());
            }
            if let Some(receipt) = decode_receipt(&bytes) {
                prop_assert_eq!(encode_receipt(&receipt).unwrap(), bytes);
            }
        }
    }
}
